"""Compare two real CLI builds. Requires a Git clone containing the baseline."""

import argparse
import csv
import io
import os
from pathlib import Path
from statistics import median
import subprocess
from tempfile import TemporaryDirectory
from time import perf_counter_ns
from zipfile import ZipFile

from check import CATALOGS, ROOT, confirm, encode

BEFORE = "ee3621628c12f50531e842d56daa006f2053a2d7"


def build(folder, target):
    subprocess.run(["moon", "build", "cmd/main", "--target", target, "--release", "-j", "2"],
                   cwd=folder, check=True, timeout=300)
    binary = folder / "_build" / target / "release/build/cmd/main/main"
    if target == "wasm":
        return ["moonrun", str(binary.with_suffix(".wasm"))]
    return [str(binary.with_suffix(".exe") if os.name == "nt" else binary)]


def time_cli(command, data, expected):
    start = perf_counter_ns()
    child = subprocess.run(command, cwd=ROOT, input=data, capture_output=True, timeout=120)
    elapsed_ms = (perf_counter_ns() - start) / 1_000_000
    if child.returncode or child.stderr or child.stdout != expected:
        raise RuntimeError(f"CLI output mismatch or {child.stderr[:400]!r}")
    return elapsed_ms


def compare(target, previous, script_output):
    commands = {"previous": build(previous, target), "adaptive": build(ROOT, target)}
    for catalog in CATALOGS:
        paths = confirm(catalog, False)
        n = len(paths)
        data = encode(paths[(i * 7919 + 37) % n] for i in range(n))
        expected = encode(paths)
        times = {name: [] for name in commands}
        for trial in range(10):
            for label in (reversed(commands) if trial % 2 else commands):
                value = time_cli(commands[label], data, expected)
                if trial >= 2:
                    times[label].append(value)
                    script_output.append((target, catalog.name, n, trial - 1, label, value))
        before, after = (median(times[key]) for key in ("previous", "adaptive"))
        print(f"{target:6} {catalog.name:8} {n} rows: {before:.3f} -> {after:.3f} ms,"
              f" {before / after:.2f}x, all bytes matched", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=["wasm", "native", "both"], default="wasm")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    files = subprocess.check_output(["git", "archive", "--format=zip", BEFORE], cwd=ROOT)
    observations = []
    with TemporaryDirectory(prefix="natsort-before-") as folder:
        with ZipFile(io.BytesIO(files)) as archive:
            archive.extractall(folder)
        for backend in (["wasm", "native"] if args.target == "both" else [args.target]):
            compare(backend, Path(folder), observations)
    if args.out:
        args.out.parent.mkdir(exist_ok=True, parents=True)
        with args.out.open("w", encoding="ascii", newline="") as csv_file:
            writer = csv.writer(csv_file)
            writer.writerow(["target", "case", "rows", "trial", "strategy", "ms"])
            writer.writerows(observations)


if __name__ == "__main__":
    main()
