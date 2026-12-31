"""Regression tests for the inventory check. Run from the repository root."""
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import warnings
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]


def verify(expected, source, code):
    result = subprocess.run(
        [sys.executable, "-B", "scripts/verify-delivery.py", expected, source],
        capture_output=True, cwd=ROOT, timeout=240)
    if result.returncode != code:
        raise ValueError((source.name, result.returncode, result.stderr[:400], result.stdout[:400]))
    if code == 2:
        if result.stdout or not result.stderr.startswith(b"Cannot check delivery:"):
            raise ValueError("Expected an input error without a report")
        return None
    if result.stderr:
        raise ValueError(result.stderr[:400])
    return json.loads(result.stdout)


def run(work):
    wanted = work / "expected.txt"
    wanted.write_bytes("LICENSE\n片头/shot2.txt\n片头/shot10.txt\n".encode())
    output = work / "live tree"
    nested = output / "片头"
    nested.mkdir(parents=True)
    (output / "LICENSE").touch()
    for name in ("shot10.txt", "shot2.txt"):
        (nested / name).touch()
    if verify(wanted, output, 0)["matched"] != 3:
        raise ValueError("Reordered directory should pass")

    def build(*names):
        target = work / "release candidate.zip"
        with ZipFile(target, "w") as package, warnings.catch_warnings():
            warnings.filterwarnings("ignore", message="Duplicate name:", category=UserWarning)
            for name in names:
                package.writestr(name, b"")
        return target

    two, ten = "片头/shot2.txt", "片头/shot10.txt"
    if verify(wanted, build("片头/", ten, "LICENSE", two), 0)["matched"] != 3:
        raise ValueError("Directory marker should not be counted as a file")
    report = verify(wanted, build(ten, two, two), 1)
    if (report["matched"] != 2 or report["missing"] != [{"line": 1, "name": "LICENSE"}]
            or report["extra_copies"] != [{"line": 3, "name": two}]
            or report["unexpected"]):
        raise ValueError("Equal entry counts conceal a missing license and a duplicate")
    report = verify(wanted, build("LICENSE", two, ten, ".tmp"), 1)
    if report["unexpected"] != [{"line": 4, "name": ".tmp"}]:
        raise ValueError("Unlisted file not detected")
    if len(verify(wanted, build(), 1)["missing"]) != 3:
        raise ValueError("Empty archive accepted")
    wanted.write_bytes(b"")
    if verify(wanted, build(), 1)["clean"]:
        raise ValueError("Two empty inventories must not pass")
    for invalid in ("x\nLICENSE", "a\rb", "\ufeffx", "../x", "C:/absolute"):
        verify(wanted, build(invalid), 2)
    # The Windows ZIP writer converts a backslash to '/' before encoding,
    # and all platforms truncate at NUL. Put a single byte in both stored
    # names directly, leaving the lengths and zero-byte payload unchanged.
    for separator in (b"\\", b"\0"):
        archive = build("dir@file")
        archive.write_bytes(archive.read_bytes().replace(b"dir@file", b"dir" + separator + b"file"))
        verify(wanted, archive, 2)
    wanted.write_bytes(b"x\nx\n")
    verify(wanted, build("x", "x"), 2)
    wanted.write_bytes(b"x\n")
    verify(wanted, work / "not-found.zip", 2)
    print("Inventory checks passed for ZIP and directory, same-count substitution, "
          "unlisted or missing files, duplicate or empty inventories and invalid input.")


if __name__ == "__main__":
    with TemporaryDirectory(prefix="test delivery ") as tmp:
        run(Path(tmp))
