"""Run in release mode, check every result and optionally retain raw timing CSVs."""

import argparse
from collections import defaultdict
import csv
import io
import math
from pathlib import Path
from statistics import median
import subprocess

ROOT = Path(__file__).resolve().parents[2]
TARGETS = ("wasm", "wasm-gc", "js", "native")
METHODS = ("previous", "cached", "shared", "adaptive")
DISTRIBUTIONS = ("short", "frames", "sparse", "widths", "deep", "ordered", "mixed", "late")
EXCEPTIONS = ("first", "center", "late", "exception", "sidecars", "embedded",
              "excess", "mixed", "irregular")
FIELDS = ("mixed", "mixed-ordered", "timeline", "version", "remote", "padding",
          "irregular", "exception")


def measure(backend, flags, sizes, label, directory):
    command = ["moon", "run", "verification/numbered", "--target", backend,
               "--release", "-j", "2", "--", *flags]
    raw = subprocess.check_output(command, cwd=ROOT, text=True, timeout=900)
    groups = defaultdict(list)
    for record in csv.DictReader(io.StringIO(raw)):
        sample = float(record["ms"])
        if (record["case"] not in sizes or int(record["rows"]) != sizes[record["case"]]
                or record["strategy"] not in METHODS or not math.isfinite(sample) or sample < 0):
            raise ValueError(f"Invalid measurement {record}")
        groups[record["case"], record["strategy"]].append((int(record["trial"]), sample))
    for case, size in sizes.items():
        times = []
        for method in METHODS:
            rows = groups[case, method]
            if sorted(i for i, _ in rows) != list(range(1, 9)):
                raise ValueError(f"Expected exactly eight rounds for {case}, {method}")
            times.append(median(ms for _, ms in rows))
        ratio = f"{times[0] / times[-1]:.2f}x" if times[-1] else "below clock resolution"
        print(f"{backend:<8} {case:<14} {size:>6}", *(f"{t:9.3f}" for t in times),
              f"{ratio:>9}", flush=True)
    if directory:
        directory.mkdir(parents=True, exist_ok=True)
        (directory / f"{backend}-{label}.csv").write_bytes(raw.encode("ascii"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=(*TARGETS, "all"), default="wasm")
    parser.add_argument("--out", type=Path, help="Write raw timings to this directory")
    parser.add_argument("--large", action="store_true", help="Also time 100,000 frame names")
    parser.add_argument("--catalogs", action="store_true", help="Also time two public frame lists")
    matrix = parser.add_mutually_exclusive_group()
    matrix.add_argument("--fields", action="store_true", help="Only time the multi-field matrix")
    matrix.add_argument("--exceptions", action="store_true", help="Only time sparse exceptions")
    args = parser.parse_args()
    if (args.fields or args.exceptions) and (args.large or args.catalogs):
        parser.error("--fields and --exceptions are separate matrices")
    ids = (ROOT / "verification/public_files/go.txt").read_text("ascii").split()
    if len(ids) != 1326 or len(set(map(int, ids))) != 1326:
        raise ValueError("Expected 1,326 distinct IDs from the public Go snapshot")
    print("backend  data             rows  previous    cached    shared  adaptive    old/new")
    for target in (TARGETS if args.target == "all" else (args.target,)):
        if args.exceptions:
            measure(target, ["--exceptions"], dict.fromkeys(EXCEPTIONS, 10_000), "exceptions", args.out)
            continue
        if args.fields:
            measure(target, ["--fields"], dict.fromkeys(FIELDS, 10_000), "fields", args.out)
            continue
        measure(target, ["--go", ",".join(sorted(ids, key=int))], {"go": len(ids)}, "go", args.out)
        measure(target, [], dict.fromkeys(DISTRIBUTIONS, 10_000), "10k", args.out)
        if args.catalogs:
            counts = {"cosmos": 18192, "cosmos-ordered": 18192,
                      "sintel": 21312, "sintel-ordered": 21312}
            measure(target, ["--catalogs"], counts, "catalogs", args.out)
        if args.large:
            measure(target, ["--large"], {"frames": 100_000, "deep": 100_000}, "100k", args.out)


if __name__ == "__main__":
    main()
