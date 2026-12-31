"""Offline CLI checks using Python integers, a regex and deterministic inputs."""

import argparse
import json
from pathlib import Path
import random
import re
import subprocess
from tempfile import TemporaryDirectory

from check import CATALOGS, ROOT, confirm, encode


def interval(first, last):
    return {"first": str(first), "last": str(last)}


def reference(paths, bounds=None):
    """Use independent Python integer arithmetic, never MoonBit's comparator."""
    groups, skipped = {}, []
    for line, path in enumerate(paths, 1):
        filename = re.split(r"[/\\]", path)[-1]
        stem = re.sub(r"(?<=.)\.[A-Za-z][A-Za-z0-9]*\Z", "", filename)
        match = re.search(r"([0-9]+)[^0-9]*\Z", stem)
        if not match:
            skipped.append(line)
            continue
        offset = len(path) - len(filename)
        key = path[:offset + match.start(1)], path[offset + match.end(1):]
        records = groups.setdefault(key, {})
        records.setdefault(int(match[1]), []).append(line)

    report = {"rows": len(paths), "groups": [], "skipped_lines": skipped,
              "clean": bool(groups) and not skipped}
    if bounds:
        report["expected"] = interval(*bounds)
    for (prefix, suffix), records in groups.items():
        ids = sorted(records)
        low, high = bounds or (ids[0], ids[-1])
        inside = [i for i in ids if low <= i <= high]
        missing = [interval(a + 1, b - 1)
                   for a, b in zip([low - 1, *inside], [*inside, high + 1]) if b - a > 1]
        duplicates = [{"number": str(i), "lines": records[i]}
                      for i in ids if len(records[i]) > 1]
        outside = sorted(line for i in ids if not low <= i <= high for line in records[i])
        report["groups"].append({
            "prefix": prefix, "suffix": suffix, "entries": sum(map(len, records.values())),
            "distinct": len(ids), "first": str(ids[0]), "last": str(ids[-1]),
            "missing": missing, "duplicates": duplicates, "outside_lines": outside,
        })
        if missing or duplicates or outside:
            report["clean"] = False
    return report


def execute(target, flags, data):
    command = ["moon", "run", "cmd/main", "--target", target, "--release", "-j", "2",
               "--", "--audit", *flags]
    return subprocess.run(command, cwd=ROOT, capture_output=True, input=data, timeout=180)


def check_report(target, paths, bounds=None, *, strict=True, files=(), data=None):
    expected = reference(paths, bounds)
    flags = ["--strict"] if strict else []
    if bounds:
        flags += ["--expect", f"{bounds[0]}..{bounds[1]}"]
    result = execute(target, [*flags, *files], encode(paths) if data is None else data)
    code = int(strict and not expected["clean"])
    if result.returncode != code or result.stderr:
        raise RuntimeError(f"Expected exit {code}, got {result.returncode}, {result.stderr[:300]!r}")
    actual = json.loads(result.stdout)
    if actual != expected:
        raise ValueError(f"{target}: report mismatch. Expected {str(expected)[:450]}, "
                         f"received {str(actual)[:450]}")
    return actual


def verify(target):
    for catalog in CATALOGS:
        names = confirm(catalog, False)
        bounds = catalog.first, catalog.first + len(names) - 1
        # These are intact filenames. The defects below are synthetic.
        check_report(target, names, bounds)
        damaged = names[1:82] + names[85:-1]
        damaged.extend([damaged[2], "README.txt"])
        random.Random(20261231).shuffle(damaged)
        result = check_report(target, damaged, bounds)
        group = result["groups"][0]
        if len(group["missing"]) != 3 or len(group["duplicates"]) != 1:
            raise AssertionError("The test must inject three holes and one duplicate")
        print(f"{target} / {catalog.name}: {len(names)} complete paths, injected "
              "start/middle/end gaps, duplicate and skipped line OK")

    fixture = "examples/frames.txt"
    paths = (ROOT / fixture).read_text("utf-8").splitlines()
    sample = check_report(target, paths, (1, 8), strict=False, files=[fixture], data=b"")
    readme = (ROOT / "README.md").read_text("utf-8")
    block = readme.split("### 帧序列核对 / Sequence audit\n", 1)[1]
    if sample != json.loads(block.split("```json\n", 1)[1].split("\n```", 1)[0]):
        raise AssertionError("The documented frame report differs from the CLI")
    check_report(target, [])
    check_report(target, ["dir24/movie.mp4", "README", "", "图３.png"])
    check_report(target, ["img0", "img1" + "0" * 1024], strict=False)
    check_report(target, ["f2", "f0", "f02", "f4", "f4"], (1, 1))
    rng = random.Random(319)
    names = [f'场景{rng.randrange(5)}/cam{rng.randrange(3)}_"🐇{rng.randrange(111):04d}_L.mp4'
             for _ in range(1500)]
    names.extend(["y7\\summary", "A12.tif", "a12.tif", "💫5", "a13.TIF", "file.001", "f2\t#.png"])
    check_report(target, names, (9, 98))

    with TemporaryDirectory() as folder:
        # Exercise the filename passed through argv separately from UTF-8 data.
        left = Path(folder) / "清单 01🐇.txt"
        left.write_bytes(b"\xef\xbb\xbfx01\rx3\r\n")
        check_report(target, ["x01", "x3", "", "x1", "x4"], files=[str(left), "-", "-"],
                     data=b"\xef\xbb\xbf\nx1\rx4")
        for flags in [["--expect=8..1"], ["--expect"], ["-u"], ["--path-aware"],
                      [str(left), str(Path(folder) / "missing.txt")]]:
            result = execute(target, flags, b"")
            if result.returncode != 2 or result.stdout or b"natsort:" not in result.stderr:
                raise ValueError(f"{target}: expected a diagnostic without partial JSON for {flags}")
    print(f"{target}: examples, UTF-8, large integers, multi-file, empty and error paths OK")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=["wasm", "native", "both"], default="wasm")
    target = parser.parse_args().target
    for backend in (["wasm", "native"] if target == "both" else [target]):
        verify(backend)
