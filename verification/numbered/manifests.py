"""Compare the actual CLI with a FIFO matching model, offline on both targets."""
import argparse
from collections import defaultdict, deque
import json
from pathlib import Path
import random
import re
import subprocess
from tempfile import TemporaryDirectory

from check import CATALOGS, ROOT, confirm, encode


ASCII = str.maketrans("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz")


def component(text):
    """A token tuple followed by a width tuple. No integer size bound."""
    chunks, widths = [], []
    for part in re.findall("[0-9]+|[^0-9]+", text):
        if "0" <= part[0] <= "9":
            significant = part.lstrip("0") or "0"
            chunks.append((1, len(significant), significant))
            widths.append(len(part))
        else:
            band = 0 if part[0] < "0" else 2
            chunks.append((band, part.encode("utf-16-be")))
    return chunks, widths


def reference(expected, actual, flags):
    paths = "--path-aware" in flags
    fold = "-i" in flags
    reverse = "-r" in flags

    def key(name):
        name = name.translate(ASCII) if fold else name
        return name.replace("\\", "/") if paths else name

    def rank(row):
        normalized = key(row["name"])
        parts = normalized.split("/") if paths else [normalized]
        return [component(part) for part in parts]

    report = dict(expected_rows=len(expected), actual_rows=len(actual), matched=0,
                  missing=[], extra_copies=[], unexpected=[], blank_expected_lines=[],
                  blank_actual_lines=[], path_aware=paths, ignore_case=fold, descending=reverse)
    # The oracle stores an explicit queue of positions, unlike the library.
    queues = defaultdict(deque)
    for line, name in enumerate(expected, 1):
        if name:
            queues[key(name)].append(dict(line=line, name=name))
        else:
            report["blank_expected_lines"].append(line)
    for line, name in enumerate(actual, 1):
        if not name:
            report["blank_actual_lines"].append(line)
        elif key(name) not in queues:
            report["unexpected"].append(dict(line=line, name=name))
        elif queues[key(name)]:
            queues[key(name)].popleft()
            report["matched"] += 1
        else:
            report["extra_copies"].append(dict(line=line, name=name))
    report["missing"] = [row for queue in queues.values() for row in queue]
    for kind in ("missing", "extra_copies", "unexpected"):
        report[kind].sort(key=lambda row: row["line"])
        report[kind].sort(key=rank, reverse=reverse)
    report["clean"] = bool(expected) and not any(report[k] for k in (
        "missing", "extra_copies", "unexpected", "blank_actual_lines", "blank_expected_lines"))
    return report


def execute(target, args, data=b""):
    return subprocess.run(["moon", "run", "cmd/main", "--target", target, "--release", "-j", "2",
                           "--", *args], input=data, cwd=ROOT, capture_output=True, timeout=180)


def check(target, wanted, args, data=b""):
    result = execute(target, args, data)
    code = int("--strict" in args and not wanted["clean"])
    if result.returncode != code or result.stderr:
        raise ValueError(f"{target}: expected {code}, got {result.returncode}, {result.stderr[:300]!r}")
    report = json.loads(result.stdout)
    if report != wanted:
        raise ValueError(f"{target}: report differs: {str(wanted)[:320]} != {str(report)[:320]}")


def verify(target, folder):
    expected = folder / "应交 清单🐇.txt"
    left = folder / "第一份.txt"

    def run(a, b, *flags):
        expected.write_bytes(encode(a))
        wanted = reference(a, b, flags)
        check(target, wanted, ["--strict", "--against", str(expected), *flags], encode(b))
        return wanted

    demo = ["examples/expected-delivery.txt", "examples/received.txt"]
    sample = reference(*[(ROOT / f).read_text("utf8").splitlines() for f in demo], [])
    readme = (ROOT / "README.md").read_text("utf8").split("### 交付清单核对 / Manifest comparison\n", 1)[1]
    if sample != json.loads(readme.split("```json\n", 1)[1].split("\n```", 1)[0]):
        raise ValueError("README example differs from the independent model")
    for flags in ([], ["--strict"]):
        check(target, sample, ["--against", *demo, *flags])

    run([], [])
    run([], ["", "x"])
    run(["", "file", ""], ["file", ""])
    run(["a", "a", "b"], ["a", "b", "a"])
    rng = random.Random(20270101)
    pool = ["a2", "A2", "a02", "a10", "a00", "x２", "a", " a", "a ", "É", "é", "e\u0301",
            "🐇", "\ue000", "", "x\t4", 'a"b', "d1/f3", "d01/f1", "D1\\F3", "d1//f3", "d1/./f3"]
    a = rng.choices(pool, k=380) + ["a" + "9" * 5000, "a1" + "0" * 5000]
    b = rng.choices(pool, k=410) + ["new10", "new2", "NEW2", "new2", ""]
    for paths in ([], ["--path-aware"]):
        for fold in ([], ["-i"]):
            for direction in ([], ["-r"]):
                run(a, b, *paths, *fold, *direction)

    expected.write_bytes("\ufeffx1\rx2\r\nEP/图3".encode())
    left.write_bytes(b"\xef\xbb\xbfx2\r\nX1\r")
    flags = ["-i", "--path-aware", "--strict"]
    wanted = reference(["x1", "x2", "EP/图3"], ["x2", "X1", "ep\\图3", "x1", "", "x9"], flags)
    check(target, wanted, [f"--against={expected}", *flags, str(left), "-", "-"],
          "\ufeffep\\图3\r\nx1\n\nx9".encode())
    for args in (["--against", "-"], ["--against", str(folder / "absent")],
                 ["--against", str(expected), str(left), str(folder / "absent")],
                 ["--against", str(expected), "-u"], ["--against", str(expected), "--audit"]):
        result = execute(target, args)
        if result.returncode != 2 or result.stdout or b"natsort:" not in result.stderr:
            raise ValueError(f"{target}: expected input error without partial JSON")
    print(target, "README, eight flag combinations, 5000 digits, CR/LF/BOM, stdin, strict and errors OK")

    # No media downloaded. These are the two verified catalog snapshots.
    cosmos, sintel = [confirm(catalog, False) for catalog in CATALOGS]
    both = cosmos + sintel
    shuffled = both.copy()
    rng.shuffle(shuffled)
    if not run(both, shuffled, "--path-aware")["clean"]:
        raise ValueError("A permutation must pass")
    # Remove an entire catalog from the demo copy. Every remaining frame
    # is consecutive, so looking for numeric gaps alone cannot catch this.
    missing = run(both, sintel, "--path-aware")
    if len(missing["missing"]) != len(cosmos) or missing["matched"] != len(sintel):
        raise ValueError("Incomplete missing-directory control")
    print(target, len(both), "verified paths and", len(cosmos), "simulated omissions checked individually")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=["wasm", "native", "both"], default="wasm")
    mode = parser.parse_args().target
    with TemporaryDirectory() as temp:
        for backend in (["wasm", "native"] if mode == "both" else [mode]):
            verify(backend, Path(temp))
