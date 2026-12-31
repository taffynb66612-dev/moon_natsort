"""Verify the committed timing tables and recompute ratios without running a benchmark."""
import argparse
import csv
from decimal import Decimal
from pathlib import Path
from statistics import median

from measure import DISTRIBUTIONS, EXCEPTIONS, FIELDS, METHODS, TARGETS

HERE = Path(__file__).resolve().parent
SERIES = {
    "observations": [(case, 10000) for case in DISTRIBUTIONS] + [
        ("go", 1326), ("deep", 100000), ("frames", 100000),
        ("cosmos", 18192), ("cosmos-ordered", 18192),
        ("sintel", 21312), ("sintel-ordered", 21312),
    ],
    "fields": [(case, 10000) for case in FIELDS],
    "exceptions": [(case, 10000) for case in EXCEPTIONS],
}


def check(series):
    pending = {("library", target, case, n, method) for target in TARGETS
               for case, n in SERIES[series] for method in METHODS}
    if series == "observations":
        pending.update(("cli", target, case, n, method)
                       for target in ("wasm", "native")
                       for case, n in (("cosmos", 18192), ("sintel", 21312))
                       for method in ("previous", "adaptive"))
    verified = {}
    with (HERE / f"{series}.csv").open(encoding="ascii", newline="") as file:
        for record in csv.DictReader(file):
            group = (record["scope"], record["target"], record["case"], int(record["rows"]))
            method = record["strategy"]
            key = (*group, method)
            if key not in pending or None in record:
                raise ValueError(f"Unexpected or duplicate timing {key}")
            pending.remove(key)
            values = [Decimal(record[f"ms_{i}"]) for i in range(1, 9)]
            reported = Decimal(record["median_ms"])
            if not all(t.is_finite() and t >= 0 for t in [*values, reported]):
                raise ValueError(f"Invalid duration for {key}")
            measured = median(values)
            if abs(measured - reported) > Decimal("0.00000001"):
                raise ValueError(f"Incorrect median for {key}")
            verified.setdefault(group, {})[method] = measured
    if pending:
        raise ValueError(f"Missing measurements for {min(pending)}")
    return verified


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--series", choices=SERIES, help="Show only this table")
    parser.add_argument("--target", choices=TARGETS, help="Show only this backend")
    parser.add_argument("--check", action="store_true", help="Verify without printing ratios")
    args = parser.parse_args()
    samples = 0
    if not args.check:
        print("series        scope   target   case                n     new_ms    old/new  best_previous/new")
    for series in SERIES:
        for (scope, target, case, n), times in sorted(check(series).items()):
            samples += len(times) * 8
            if args.check or (args.series and args.series != series) or (args.target and args.target != target):
                continue
            best = min(value for key, value in times.items() if key != "adaptive")
            new = times["adaptive"]
            ratios = (f"{times['previous']/new:9.2f}x  {best/new:16.2f}x"
                      if new else "below timer resolution")
            print(f"{series:<13} {scope:<7} {target:<8} {case:<15} {n:6} {new:10.3f}  {ratios}")
    print(f"{samples} recorded durations verified across {len(SERIES)} measurement series.")


if __name__ == "__main__":
    main()
