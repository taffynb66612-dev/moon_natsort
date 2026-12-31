"""Check the file names in one ZIP or directory using the local MoonBit CLI.

Run from a checkout with Python 3 and MoonBit. The expected list is independent
of the build script. ZIP contents are never extracted or executed.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
from zipfile import BadZipFile, ZipFile

ROOT = Path(__file__).resolve().parents[1]


def validate(name):
    # A one-line manifest cannot encode a newline, an initial BOM or an
    # undecodable file name. Keep all other whitespace and all occurrences.
    if (not name or name[1:2] == ":" or name.startswith("\ufeff") or any(c in name for c in "\r\n\0\\")
            or any(part in ("", ".", "..") for part in name.split("/"))):
        raise ValueError(f"Not a relative single-line path: {name!r}")
    return name


def unreadable(error):
    raise error


def inventory(source):
    if source.is_dir():
        rows = []
        for base, directories, files in os.walk(source, onerror=unreadable):
            for entry in directories + files:
                path = Path(base) / entry
                if path.is_symlink():
                    raise ValueError(f"Unexpected symlink: {path}")
            for entry in files:
                path = Path(base) / entry
                rows.append(validate(path.relative_to(source).as_posix()))
        return sorted(rows)
    # Preserve the archive order, including repeated names. Reading through
    # a dict or extracting first could silently collapse duplicate entries.
    with ZipFile(source) as archive:
        rows = []
        for entry in archive.infolist():
            name = entry.orig_filename
            if name.endswith("/"):
                validate(name[:-1])
            else:
                rows.append(validate(name))
        return rows


def check(expected, source):
    text = expected.read_text(encoding="utf-8-sig")
    # Inventory contracts deal in unique file names. This restriction does
    # not apply to the public manifest API or to the received list.
    wanted = text.removesuffix("\n").split("\n") if text else []
    for name in wanted:
        validate(name)
    if len(set(wanted)) != len(wanted):
        raise ValueError("Duplicate in expected inventory")
    actual = inventory(source)
    data = "".join(row + "\n" for row in actual).encode("utf-8")
    p = subprocess.run(
        ["moon", "run", "cmd/main", "--target", "wasm", "--release", "--",
         "--against", str(expected.resolve()), "--strict"],
        input=data, cwd=ROOT, capture_output=True, timeout=180)
    if p.returncode not in (0, 1) or not p.stdout:
        raise ValueError(f"Cannot compare files ({p.returncode}): {p.stderr[:400]!r}")
    result = json.loads(p.stdout)
    if (result["expected_rows"] != len(wanted) or result["actual_rows"] != len(actual)
            or p.returncode != int(not result["clean"])):
        raise ValueError("CLI row counts or strict exit code disagree with the report")
    sys.stdout.buffer.write(p.stdout)
    return p.returncode


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("expected", type=Path, help="versioned UTF-8 list, one relative path per line")
    parser.add_argument("source", type=Path, help="ZIP archive or output directory")
    args = parser.parse_args()
    try:
        sys.exit(check(args.expected, args.source))
    except (BadZipFile, ValueError, OSError, subprocess.SubprocessError) as error:
        print(f"Cannot check delivery: {error}", file=sys.stderr)
        sys.exit(2)
