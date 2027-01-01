"""Exercise the packaged MoonBit library from a fresh project. Never publishes."""

import argparse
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


def verify(base, registry):
    consumer = base / "consumer"
    consumer.mkdir()
    manifest = consumer / "moon.mod"
    manifest.write_text('name = "local/release_client"\n', encoding="utf-8")
    if registry:
        moon(consumer, "add", SPEC)
        source = consumer / ".mooncakes" / MODULE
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
        ("sequence", "### 库内核对 / Sequence API"),
        ("manifest", "### 两份清单的库接口 / Manifest API"),
    ):
        files[f"{stem}_wbtest.mbt"] = example(readme, heading, "moonbit")
    if not registry:
        # Available in this checkout but not the published 0.5.0 archive.
        files["folders_wbtest.mbt"] = example(readme, "### 目录摘要接口 / Folder API", "moonbit")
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
    print(f"PASS {SPEC} from {'Mooncakes' if registry else 'local archive'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--registry", action="store_true",
                        help="install the pinned release from Mooncakes instead")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="natsort-consumer-") as tmp:
        if args.registry:
            # Do not satisfy the public install from a developer's existing cache.
            registry_home = Path(tmp) / "moon-home"
            registry_home.mkdir()
            os.environ["MOON_HOME"] = str(registry_home)
        verify(Path(tmp), args.registry)
