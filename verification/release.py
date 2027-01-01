"""Exercise the packaged MoonBit library from a fresh project. Never publishes."""

import argparse
from hashlib import sha256
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
MODULE = "taffynb66612-dev/moon_natsort"
VERSION = re.search(r'^version = "([^"]+)"', (ROOT / "moon.mod").read_text("utf-8"), re.M)[1]
SPEC = f"{MODULE}@{VERSION}"


def moon(folder, *args):
    subprocess.run(["moon", *args], cwd=folder, check=True)


def unpack_local(folder):
    moon(ROOT, "package")
    archive = ROOT / "_build/publish" / f"{MODULE.replace('/', '-')}-{VERSION}.zip"
    # The independent, versioned inventory also catches a missing source
    # file when both the working tree and the resulting ZIP lost the file.
    subprocess.run(
        [sys.executable, "-B", "scripts/verify-delivery.py", "verification/delivery/mooncakes.txt", archive],
        cwd=ROOT, check=True)
    expected = {"moon.mod", "README.md", "LICENSE", "CHANGELOG.md", "examples/demo.sh"}
    for pattern in ("*.mbt", "moon.pkg", "pkg.generated.mbti"):
        for base in (ROOT, ROOT / "cmd/main"):
            expected.update(p.relative_to(ROOT).as_posix() for p in base.glob(pattern))
    expected.update(p.relative_to(ROOT).as_posix() for p in (ROOT / "examples").rglob("*.txt"))
    with ZipFile(archive) as package:
        names = package.namelist()
        if set(names) != expected or len(names) != len(expected):
            raise SystemExit(f"Unexpected, missing or duplicate entries: {set(names) ^ expected}")
        for name in names:
            payload = package.read(name)
            if b"\r\n" in payload:
                raise SystemExit(f"Expected LF line endings: {name}")
            if payload != (ROOT / name).read_bytes():
                raise SystemExit(f"Packaged file differs from source: {name}")
        package.extractall(folder)
    print(f"Verified {len(names)} archive entries against source.")
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as dest:
            print(f"archive={archive.relative_to(ROOT).as_posix()}", file=dest)


def example(readme, section, language):
    # An absent example must not fall through to the next section's code.
    _, found, rest = readme.partition(section + "\n")
    body = re.split(r"^#{1,6} ", rest, maxsplit=1, flags=re.M)[0]
    match = re.search(r"^```" + re.escape(language) + r"\n(.+?)\n```$", body, re.M | re.S)
    if not found or not match:
        raise SystemExit(f"Missing {language} example in {section}")
    return match[1] + "\n"


def registry_name(name):
    # ZIP names always use forward slashes. Check before host normalization.
    if not all(part and part not in (".", "..") and "\\" not in part
               and ":" not in part and "\\x00" not in part for part in name.split("/")):
        raise ValueError("Unexpected registry path")
    return name


def project_install(consumer, source):
    """Require the exact installed package even if the temp root has an alias."""
    # A Windows runner can spell its temp root using a short name. Comparing
    # only the resolved child against the original parent rejects a real install.
    project = consumer.resolve(strict=True)
    if not source.is_dir() or source.is_symlink():
        raise ValueError("Expected a project-local package directory")
    installed = source.resolve(strict=True)
    if installed != project / ".mooncakes" / MODULE:
        raise ValueError("Package resolved outside its expected installation directory")
    if project != consumer:
        print("Verified the exact package under a canonicalized project path.")
    return installed


def verify_install(archive, source, checkout=None):
    """Check installed bytes before compiling any code from the dependency."""
    checked = None
    if checkout is not None:
        checked = (checkout / "verification/delivery/mooncakes.txt").read_text("utf-8").splitlines()
    with ZipFile(archive) as package:
        files = [registry_name(entry.orig_filename) for entry in package.infolist()]
        if (not files or len(files) != len(set(files)) or "moon.mod" not in files
                or "moon.pkg" not in files or "README.md" not in files):
            raise ValueError("Incomplete or duplicate entries in the registry ZIP")
        if checked is not None and sorted(checked) != sorted(files):
            raise ValueError("Registry ZIP differs from the checkout inventory")
        installed_files = []
        for path in source.rglob("*"):
            if path.is_symlink() or (not path.is_dir() and not path.is_file()):
                raise ValueError("Unexpected entry in the installed package")
            if path.is_file():
                installed_files.append(path.relative_to(source).as_posix())
        if sorted(installed_files) != sorted(files):
            raise ValueError("Installed files differ from the registry inventory")
        for name in files:
            payload = package.read(name)
            for root in (source,) if checkout is None else (source, checkout):
                path = root / name
                if (not path.resolve().is_relative_to(root.resolve()) or not path.is_file()
                        or path.is_symlink() or payload != path.read_bytes()):
                    raise ValueError(f"Registry file differs from {root.name}: {name}")
        digest = sha256(archive.read_bytes()).hexdigest()
        print(f"Verified {len(files)} registry files. SHA-256 {digest}")
        return len(files), digest


def registry_receipt(count, digest, exact):
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if not summary:
        return
    with open(summary, "a", encoding="utf-8") as stream:
        stream.write(f"## Mooncakes · `{SPEC}`\n\n")
        stream.write("Installed into an empty project and an empty module cache.\n\n")
        scope = "ZIP, installed package and checkout" if exact else "ZIP and installed package"
        stream.write(f"- {count} matching files across the {scope}\n")
        stream.write(f"- SHA-256 `{digest}`\n")
        stream.write("- README tests and exact output on Wasm, Wasm-GC, JS and Native\n")
        stream.write("- File browser tests and sample output on JS\n")


def verify(base, registry, exact=False):
    consumer = base / "consumer"
    consumer.mkdir()
    manifest = consumer / "moon.mod"
    manifest.write_text('name = "local/release_client"\n', encoding="utf-8")
    if registry:
        moon(consumer, "add", SPEC)
        source = project_install(consumer, consumer / ".mooncakes" / MODULE)
        cache = Path(os.environ["MOON_HOME"]) / "registry/cache"
        archive, = cache.rglob(f"{VERSION}.zip")
        count, digest = verify_install(archive, source, ROOT if exact else None)
    else:
        source = base / "package"
        unpack_local(source)
        with manifest.open("a", encoding="utf-8") as output:
            output.write(f'import {{ "{SPEC}", }}\n')
        moon(consumer, "work", "init", ".", "../package")

    installed = (source / "moon.mod").read_text("utf-8")
    if (f'name = "{MODULE}"' not in installed or f'version = "{VERSION}"' not in installed
            or f'"{SPEC}"' not in manifest.read_text("utf-8")):
        raise SystemExit(f"Expected {SPEC}")
    readme = (source / "README.md").read_text("utf-8")
    for requirement in (f"moon add {MODULE}\n", f"moon add {SPEC}\n"):
        if requirement not in readme:
            raise SystemExit(f"Missing install command: {requirement.strip()}")
    # Compile the consumer snippets verbatim, including the documented alias.
    files = {
        "moon.pkg": example(readme, "## 安装 / Installation", "text")
                    + 'pkgtype(kind: "executable")\n',
        "main.mbt": example(readme, "## 库代码用法示例 / Library Usage Examples", "moonbit"),
        "cache_wbtest.mbt": example(readme, "### 重复取键的成本 / When to cache keys", "moonbit"),
    }
    # These sections all describe published APIs. A missing example is a failure.
    for stem, heading in (
        ("sort", "## 安装 / Installation"),
        ("prefix", "### 长公共前缀 / Shared prefixes"),
        ("batch", "### 批量编号 / Numbered batches"),
        ("attachments", "### 成套附件示例 / Attachment example"),
        ("sequence", "### 库内核对 / Sequence API"),
        ("manifest", "### 两份清单的库接口 / Manifest API"),
        ("folders", "### 目录摘要接口 / Folder API"),
    ):
        files[f"{stem}_wbtest.mbt"] = example(readme, heading, "moonbit")
    for name, text in files.items():
        (consumer / name).write_text(text, encoding="utf-8")
    moon(consumer, "check", "--target", "all", "--deny-warn")
    moon(consumer, "test", ".", "--target", "all", "-j", "2")
    expected = ["file1.txt", "file2.txt", "file02.txt", "file10.txt",
                "V10", "第2章", "ep2/clip10.mp4", "ep10/clip2.mp4"]
    for target in ("wasm", "wasm-gc", "js", "native"):
        result = subprocess.check_output(
            ["moon", "run", ".", "--target", target, "-j", "2"], cwd=consumer
        ).decode("utf-8").splitlines()
        if result != expected:
            raise SystemExit(f"Unexpected {target} output: {result!r}")
        print(f"{target}: all {len(expected)} output lines matched.")
    # Use the copied example inside the consumer to catch accidental use
    # of package-private helpers or a dependency on the source checkout.
    app = consumer / "browser"
    app.mkdir()
    example_root = ROOT / "examples/file_browser"
    for name in ("moon.pkg", "main.mbt", "names.mbt", "listing.mbt", "order_wbtest.mbt"):
        (app / name).write_bytes((example_root / name).read_bytes())
    moon(consumer, "test", "browser", "--target", "js")
    actual = subprocess.check_output(
        ["moon", "run", "browser", "--target", "js"], cwd=consumer
    ).decode("utf-8").splitlines()
    guide = (example_root / "README.md").read_text(encoding="utf-8")
    if actual != guide.split("```text\n", 1)[1].split("\n```", 1)[0].splitlines():
        raise SystemExit(f"File browser output differs from the guide: {actual!r}")
    print("File browser: directory partition, selected row and exact output matched.")
    if registry:
        registry_receipt(count, digest, exact)
    print(f"PASS {SPEC} from {'Mooncakes' if registry else 'local archive'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--registry", action="store_true",
                        help="install the pinned release from Mooncakes instead")
    parser.add_argument("--verify-tree", action="store_true",
                        help="also compare every downloaded file with the release checkout")
    args = parser.parse_args()
    if args.verify_tree and not args.registry:
        parser.error("--verify-tree requires --registry")
    with tempfile.TemporaryDirectory(prefix="natsort-consumer-") as tmp:
        if args.registry:
            # Do not satisfy the public install from a developer's existing cache.
            registry_home = Path(tmp) / "moon-home"
            registry_home.mkdir()
            os.environ["MOON_HOME"] = str(registry_home)
            for key in ("MOON_WORK", "MOON_TOKEN", "MOONCAKES_TOKEN", "MOON_REGISTRY",
                        "MOON_REGISTRY_API", "MOON_REGISTRY_URL"):
                os.environ.pop(key, None)
        verify(Path(tmp), args.registry, args.verify_tree)
