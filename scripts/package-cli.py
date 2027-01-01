"""Build and exercise exactly the native executable shipped in the CI artifact."""

from hashlib import sha256
import json
import os
from pathlib import Path
import platform
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
WINDOWS = os.name == "nt"
EXE = "natsort.exe" if WINDOWS else "natsort"
FIXTURES = [
    ("assets", ["--path-aware"], "path"),
    ("assets", ["--basename"], "basename"),
    ("versions", [], "versions"),
    ("logs", ["-iu"], "logs"),
]


def digest(data):
    return sha256(data).hexdigest()


def payload(target):
    subprocess.run(["moon", "build", "cmd/main", "--target", "native", "--release"],
                   cwd=ROOT, check=True)
    folder = ROOT / "_build/native/release/build/cmd/main"
    binary, = [p for p in (folder / "main.exe", folder / "main") if p.is_file()]
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT).decode().strip()
    compiler = subprocess.check_output(["moonc", "-v"], stderr=subprocess.STDOUT).decode().strip()
    build = (f"moon_natsort | Native Release | {target}\n{compiler}\n"
             f"https://github.com/taffynb66612-dev/moon_natsort/commit/{commit}\n")
    home = Path(os.environ.get("MOON_HOME") or Path.home() / ".moon")
    files = {
        EXE: binary.read_bytes(),
        "BUILD.txt": build.encode(),
        "START.txt": (ROOT / "scripts/cli-guide.txt").read_bytes(),
        "LICENSE": (ROOT / "LICENSE").read_bytes(),
        "MoonBit/LICENSE": (home / "lib/core/LICENSE").read_bytes(),
        "MoonBit/NOTICE": (home / "lib/core/NOTICE").read_bytes(),
        "MoonBit/CREDITS.md": (home / "CREDITS.md").read_bytes(),
        "examples/frames.txt": (ROOT / "examples/frames.txt").read_bytes(),
        "examples/expected-delivery.txt": (ROOT / "examples/expected-delivery.txt").read_bytes(),
        "examples/received.txt": (ROOT / "examples/received.txt").read_bytes(),
    }
    for src, _, expected in FIXTURES:
        for key in (f"examples/{src}.txt", f"examples/expected/{expected}.txt"):
            files[key] = (ROOT / key).read_bytes()
    files["SHA256SUMS"] = "".join(
        f"{digest(files[key])}  {key}\n" for key in sorted(files)
    ).encode()
    return files


def exercise(folder):
    # No MoonBit, Python, node or developer tools on the executable's search path.
    env = {"PATH": "/usr/bin:/bin"}
    if WINDOWS:
        system = os.environ["SystemRoot"]
        env = {"SystemRoot": system, "PATH": str(Path(system) / "System32")}

    def run(*args, data=b"", code=0, err=b""):
        result = subprocess.run([folder / EXE, *args], cwd=folder, input=data,
                                capture_output=True, env=env, timeout=20)
        if result.returncode != code or result.stderr.replace(b"\r\n", b"\n") != err:
            raise ValueError((args, result.returncode, result.stderr[:300]))
        return result.stdout.replace(b"\r\n", b"\n")

    help_text = run("--help")
    if b"natsort [OPTIONS]" not in help_text or b"--folders" not in help_text:
        raise ValueError("Missing standalone usage")
    if run(data=b"file10\r\nfile02\rfile2") != b"file2\nfile02\nfile10\n":
        raise ValueError("Incorrect stdin order")
    for source, options, output in FIXTURES:
        actual = run(*options, f"examples/{source}.txt")
        expected = (folder / f"examples/expected/{output}.txt").read_bytes()
        if actual != expected.replace(b"\r\n", b"\n") or run("-c", *options, data=actual):
            raise ValueError(f"Incorrect output for {output}")

    name = "清单 01🐇.txt"
    (folder / name).write_bytes(b"\xef\xbb\xbfx1\r\nx10\r")
    if run("-c", name, "-", data=b"x2", code=1, err=b"natsort: line 3: out of order\n"):
        raise ValueError("Check mode emitted a sorted list")
    args = ["--audit", "--expect", "1..8", "examples/frames.txt"]
    report = run(*args)
    if run("--strict", *args, code=1) != report:
        raise ValueError("Strict mode changed the report")
    group, = json.loads(report)["groups"]
    if (group["missing"] != [{"first": "3", "last": "4"}] or
            group["duplicates"] != [{"number": "2", "lines": [3, 4]}]):
        raise ValueError("Unexpected missing interval or duplicate locations")

    against = ["--against", "examples/expected-delivery.txt"]
    diff = run(*against, "examples/received.txt")
    if run("--strict", *against, "examples/received.txt", code=1) != diff:
        raise ValueError("Strict delivery report changed")
    parsed = json.loads(diff)
    if (parsed["matched"] != 3 or [r["line"] for r in parsed["missing"]] != [3, 4] or
            parsed["extra_copies"] != [{"line": 3, "name": "ep1/clip2.exr"}] or
            parsed["unexpected"] != [{"line": 5, "name": "notes.txt"}]):
        raise ValueError("Delivery example mismatch")
    expected = (folder / against[1]).read_bytes()
    if not json.loads(run("--strict", *against, data=expected))["clean"]:
        raise ValueError("Identical lists must pass")

    # Exercise the guide's --folders example using the extracted binary.
    # It must wrap exactly the old report and preserve its strict status.
    grouped = run(*against, "--folders", "examples/received.txt")
    received = (folder / "examples/received.txt").read_bytes()
    if run("--strict", *against, "--folders", data=received, code=1) != grouped:
        raise ValueError("File and strict stdin folder reports differ")
    missing = {"path": "ep2/", "missing_rows": 2, "distinct_names": 2, "first_line": 3}
    if json.loads(grouped) != {"report": parsed, "missing_folders": [missing]}:
        raise ValueError("Incorrect folder summary or changed row report")
    partial = received.replace(b"notes.txt", b"ep2/notes.txt")
    review = json.loads(run(*against, "--folders", "--strict", data=partial, code=1))
    if (review["missing_folders"] or review["report"]["missing"] != parsed["missing"] or
            review["report"]["unexpected"] != [{"line": 5, "name": "ep2/notes.txt"}]):
        raise ValueError("A present folder must not hide missing files")
    clean = json.loads(run(*against, "--folders", "--strict", data=expected))
    if not clean["report"]["clean"] or clean["missing_folders"]:
        raise ValueError("Matching lists should have no missing folders")
    print("Extracted CLI: folder guide, stdin, partial delivery and strict exits passed.")


def package(target):
    files = payload(target)
    output = ROOT / "_build/cli" / f"moon_natsort-{target}.zip"
    output.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(output, "w") as archive:
        for name, contents in sorted(files.items()):
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = (0o100755 if name == EXE else 0o100644) << 16
            archive.writestr(entry, contents, compress_type=ZIP_DEFLATED)

    with TemporaryDirectory(prefix="cli check ") as tmp, ZipFile(output) as archive:
        if sorted(archive.namelist()) != sorted(files):
            raise ValueError("Unexpected or duplicate entries")
        folder = Path(tmp)
        archive.extractall(folder)
        for name, expected in files.items():
            if (folder / name).read_bytes() != expected:
                raise ValueError(f"Archive mismatch for {name}")
        # Python's ZipFile extraction does not restore the Unix execute bit.
        mode = archive.getinfo(EXE).external_attr >> 16
        if mode != 0o100755:
            raise ValueError("Missing executable mode")
        (folder / EXE).chmod(mode & 0o777)
        exercise(folder)

    checksum = digest(output.read_bytes())
    print(f"Verified {len(files)} entries and extracted CLI on {target}")
    print(f"{checksum}  {output.name}")
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf8") as stream:
            print(f"archive={output.relative_to(ROOT).as_posix()}", file=stream)
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf8") as stream:
            print(f"**{output.name}**  \nSHA-256 `{checksum}`", file=stream)


if __name__ == "__main__":
    if platform.system() not in ("Linux", "Windows") or platform.machine().lower() not in (
            "amd64", "x86_64"):
        raise SystemExit("The trial builds currently target Windows and Linux x64.")
    package("windows-x64" if WINDOWS else "linux-x64")
