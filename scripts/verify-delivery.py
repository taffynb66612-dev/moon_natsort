"""Check the file names in one ZIP or directory using the local MoonBit CLI.

Run from a checkout with Python 3 and MoonBit. The expected list is independent
of the build script. ZIP contents are never extracted or executed.
"""
import argparse
import json
import os
from pathlib import Path
import stat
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


def directory(path):
    """Classify normal filesystem entries without following a link or junction."""
    info = path.lstat()
    if getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
        raise ValueError(f"Unsupported reparse point: {path}")
    if stat.S_ISDIR(info.st_mode):
        return True
    if not stat.S_ISREG(info.st_mode):
        raise ValueError(f"Not a regular file or directory: {path}")
    return False


def inventory(source, zip_links="reject"):
    if directory(source):
        if zip_links != "reject":
            raise ValueError("The name-only link policy is for ZIP archives")
        rows = []
        for base, directories, files in os.walk(source, onerror=unreadable):
            for entries, is_dir in ((directories, True), (files, False)):
                for entry in entries:
                    path = Path(base) / entry
                    if directory(path) != is_dir:
                        raise ValueError(f"Entry changed while listing: {path}")
                    name = validate(path.relative_to(source).as_posix())
                    if not is_dir:
                        rows.append(name)
        return sorted(rows)
    # Preserve the archive order, including repeated names. Reading through
    # a dict or extracting first could silently collapse duplicate entries.
    with ZipFile(source) as archive:
        rows = []
        for entry in archive.infolist():
            name = entry.orig_filename
            kind = stat.S_IFMT(entry.external_attr >> 16)
            is_dir = name.endswith("/")
            # Permission-only ZIPs have kind 0. Under the opt-in policy,
            # a marked Unix symlink contributes exactly one
            # literal path. Do not open the entry or resolve its payload.
            link_name = (zip_links == "names" and not is_dir and entry.create_system == 3
                         and kind == stat.S_IFLNK)
            if ((not link_name and kind not in (0, stat.S_IFDIR if is_dir else stat.S_IFREG))
                    or entry.external_attr & stat.FILE_ATTRIBUTE_REPARSE_POINT
                    or (not is_dir and entry.external_attr & stat.FILE_ATTRIBUTE_DIRECTORY)):
                raise ValueError(f"Unsupported ZIP entry: {name!r}")
            if is_dir:
                validate(name[:-1])
            else:
                rows.append(validate(name))
        return rows


def check(expected, source, github=False, zip_links="reject"):
    if directory(expected):
        raise ValueError("Expected a plain text inventory")
    text = expected.read_text(encoding="utf-8-sig")
    # Inventory contracts deal in unique file names. This restriction does
    # not apply to the public manifest API or to the received list.
    wanted = text.removesuffix("\n").split("\n") if text else []
    for name in wanted:
        validate(name)
    if len(set(wanted)) != len(wanted):
        raise ValueError("Duplicate in expected inventory")
    actual = inventory(source, zip_links)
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
    if github:
        publish_counts(result)
    else:
        sys.stdout.buffer.write(p.stdout)
    return p.returncode


def publish_counts(report):
    # All keys are constants. Never pass file names, CLI output or stderr
    # to workflow commands, Markdown, step logs or the environment files.
    counts = {
        "expected": report["expected_rows"], "actual": report["actual_rows"],
        "matched": report["matched"], "missing": len(report["missing"]),
        "extra_copies": len(report["extra_copies"]), "unexpected": len(report["unexpected"]),
    }
    if (any(type(n) is not int or n < 0 for n in counts.values())
            or counts["expected"] != counts["matched"] + counts["missing"]
            or counts["actual"] != counts["matched"] + counts["extra_copies"] + counts["unexpected"]):
        raise ValueError("Inconsistent delivery counts")
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as stream:
        for name, n in counts.items():
            print(f"{name}={n}", file=stream)
    verdict = "pass" if report["clean"] else "failed"
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as stream:
        print(f"### Delivery inventory · {verdict}\n", file=stream)
        print("| Expected | Actual | Matched | Missing | Extra copies | Unexpected |", file=stream)
        print("| ---: | ---: | ---: | ---: | ---: | ---: |", file=stream)
        print("| " + " | ".join(map(str, counts.values())) + " |", file=stream)
    print(f"Delivery inventory {verdict}:", json.dumps(counts))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--zip-links", choices=("reject", "names"), default="reject",
                        help="optional name-only handling of Unix ZIP symlinks")
    parser.add_argument("--github", action="store_true", help="write counts only to GitHub Actions")
    parser.add_argument("expected", type=Path, help="versioned UTF-8 list, one relative path per line")
    parser.add_argument("source", type=Path, help="ZIP archive or output directory")
    args = parser.parse_args()
    try:
        sys.exit(check(args.expected, args.source, args.github, args.zip_links))
    except Exception as error:
        if args.github:
            print("Cannot check delivery: verify inputs, Python and MoonBit locally.", file=sys.stderr)
        elif isinstance(error, (BadZipFile, ValueError, OSError, subprocess.SubprocessError)):
            print(f"Cannot check delivery: {error}", file=sys.stderr)
        else:
            raise
        sys.exit(2)
