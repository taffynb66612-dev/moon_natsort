"""The public ZIP, the installed dependency and the release tree must agree."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZipFile

from release import registry_name, verify_install


class InstalledPackage(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        self.source, self.repo = base / "installed", base / "checkout"
        self.file = base / "test.zip"
        self.files = {"moon.mod": b'test', "moon.pkg": b'// test\n',
                      "README.md": b"doc", "cmd/main.mbt": b"// CLI"}
        for root in (self.source, self.repo):
            for name, data in self.files.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_bytes(data)
        index = self.repo / "verification/delivery/mooncakes.txt"
        index.parent.mkdir(parents=True)
        index.write_text("\n".join(self.files) + "\n", encoding="utf-8")
        self.archive(self.files)

    def archive(self, files):
        with ZipFile(self.file, "w") as out:
            for name, payload in files.items():
                out.writestr(name, payload)

    def test_installed_bytes_and_optional_tree(self):
        count, digest = verify_install(self.file, self.source, self.repo)
        self.assertEqual(count, 4)
        (self.repo / "README.md").write_bytes(b"newer notes")
        self.assertEqual(verify_install(self.file, self.source), (count, digest))
        with self.assertRaisesRegex(ValueError, "checkout: README"):
            verify_install(self.file, self.source, self.repo)

    def test_changed_install_even_when_list_matches(self):
        (self.source / "cmd/main.mbt").write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "installed: cmd/main"):
            verify_install(self.file, self.source)

    def test_substituted_path_even_when_count_matches(self):
        data = self.files.pop("cmd/main.mbt")
        self.archive({**self.files, "other.mbt": data})
        (self.source / "other.mbt").write_bytes(data)
        with self.assertRaisesRegex(ValueError, "inventory"):
            verify_install(self.file, self.source, self.repo)

    def test_missing_source_from_both_install_and_zip(self):
        self.files.pop("cmd/main.mbt")
        self.archive(self.files)
        (self.source / "cmd/main.mbt").unlink()
        with self.assertRaisesRegex(ValueError, "inventory"):
            verify_install(self.file, self.source, self.repo)

    def test_installed_files_absent_from_zip(self):
        (self.source / "extra.mbt").write_bytes(b"// local change")
        with self.assertRaisesRegex(ValueError, "Installed files"):
            verify_install(self.file, self.source)

    def test_repeated_member_does_not_overwrite_an_earlier_one(self):
        with ZipFile(self.file, "a") as out:
            with self.assertWarnsRegex(UserWarning, "Duplicate name"):
                out.writestr("moon.pkg", self.files["moon.pkg"])
        with self.assertRaisesRegex(ValueError, "duplicate entries"):
            verify_install(self.file, self.source, self.repo)

    def test_missing_module_configuration_without_checkout(self):
        self.files.pop("moon.pkg")
        self.archive(self.files)
        with self.assertRaisesRegex(ValueError, "Incomplete"):
            verify_install(self.file, self.source)

    def test_invalid_paths_in_archive(self):
        for name in ("../tmp", "./a", "/outside", "a//b", "C:other", "a\\b"):
            with self.subTest(name=name):
                with self.assertRaisesRegex(ValueError, "path"):
                    registry_name(name)
        self.archive({**self.files, "../tmp": b"x"})
        with self.assertRaisesRegex(ValueError, "path"):
            verify_install(self.file, self.source)


if __name__ == "__main__":
    unittest.main()
