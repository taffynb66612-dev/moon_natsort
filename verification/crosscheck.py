"""Replay the pinned order matrix or run all three external implementations."""

import argparse
import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ("moon_natsort", "natsort", "GNU", "LIQWQ0318")

# Each digit is a one-based input position. The four columns in BOUNDARIES
# follow TOOLS. Expected orders are reviewed data, never learned during a run.
COMMON = [
    ("photos", "4213", ["img10.png", "img2.png", "img20.png", "img1.png"]),
    ("versions", "53214", ["v1.10.1", "v1.2.10", "v1.2.2", "v2.0.0", "v1.2.1"]),
    ("directories", "4312", ["ep2/clip10", "ep10/clip2", "ep2/clip2", "ep2/clip1"]),
    ("chapters", "2431", ["第20章", "第1章", "第12章", "第2章"]),
    ("logs", "3421", ["2026-12-1.log", "2026-2-18.log", "2025-12-23.log", "2026-2-3.log"]),
    ("zero", "23514", ["temp12", "temp0", "temp1", "temp100", "temp2"]),
    ("long", "4312", ["x" + "9" * 80, "x1" + "0" * 80, "x" + "8" * 80, "x3"]),
    ("mixed-runs", "3214", ["c2a10z2", "c2a2z5", "c2a2z1", "c10a1z2"]),
]
BOUNDARIES = [
    ("padding",     "4213 4123 4312 4312", ["a02", "a2", "a002", "a1"]),
    ("suffix",      "2341 2341 2341 2431", ["s1z", "s01a", "s1b", "s01c"]),
    ("tilde",       "1234 1234 2314 1234", ["v1", "v1~rc2", "v1~rc10", "v2"]),
    ("leading-dot", "3421 3421 4213 3421", ["a2", ".b1", "!a", ".a10"]),
    ("digit-band",  "25143 14253 14325 25143", ["2", "!", "a", "10", "-"]),
    ("non-ascii",   "321 132 321 321", ["item２", "item10", "item3"]),
    ("utf16",       "321 312 312 312", ["x\ue000", "x😀", "x中"]),
]


def cases():
    for name, order, rows in COMMON:
        yield name, rows, [order] * len(TOOLS)
    for name, orders, rows in BOUNDARIES:
        yield name, rows, orders.split()

    # Numeric ground truth, independent of all four sorters. The permutation
    # visits every index exactly once because 317 is odd and size is 2^10.
    expected = [f"ep{i}/shot{j}.png" for i in range(1, 33) for j in range(1, 33)]
    size = len(expected)
    shuffled = [expected[(317 * i + 17) % size] for i in range(size)]
    # Keep a separate reference here since 1,024 positions need more than a digit.
    yield "catalog", shuffled, [expected] * len(TOOLS)


def expected_output(rows, order):
    if isinstance(order, list):
        return order
    indices = [int(n) - 1 for n in order]
    if sorted(indices) != list(range(len(rows))):
        raise ValueError(f"Invalid permutation {order} for {rows!r}")
    return [rows[i] for i in indices]


def run_lines(command, rows):
    lines = ("\n".join(rows) + "\n").encode("utf-8")
    output = subprocess.check_output(command, input=lines, env={**os.environ, "LC_ALL": "C"})
    if not output.endswith(b"\n"):
        raise RuntimeError(f"{command[0]} did not terminate its output")
    return output.decode("utf-8").replace("\r\n", "\n")[:-1].split("\n")


def moon_cli(root, package):
    subprocess.run(["moon", "build", package, "--target", "wasm", "--release"],
                   cwd=root, check=True)
    name = Path(package).name + ".wasm"
    return ["moonrun", str(root / "_build/wasm/release/build" / package / name)]


def reference_cli(root):
    """Keep the external dependency outside the project and its build graph."""
    (root / "moon.mod").write_text(
        'name = "local/checksort"\nimport { "LIQWQ0318/natsort@0.1.0", }\n',
        encoding="utf-8",
    )
    consumer = root / "cmd/reference"
    consumer.mkdir(parents=True)
    (consumer / "moon.pkg").write_text(
        'import { "LIQWQ0318/natsort/src" @other, "moonbitlang/core/async/stdio", }\n'
        'pkgtype(kind: "executable")\n',
        encoding="utf-8",
    )
    (consumer / "main.mbt").write_text(r'''///|
async fn main {
  let lines : Array[String] = []
  while @stdio.stdin.text.read_line() is Some(line) {
    lines.push(line)
  }
  for line in @other.sort(lines) {
    @stdio.stdout.text.write_string(line + "\n")
  }
}
''', encoding="utf-8")
    return moon_cli(root, "cmd/reference")


def check(reference=None, gnu_sort="sort"):
    cli = moon_cli(ROOT, "cmd/main")
    implementations = [lambda rows: run_lines(cli, rows)]
    if reference is not None:
        import natsort

        if natsort.__version__ != "8.4.0":
            raise RuntimeError("Expected natsort==8.4.0")
        version = subprocess.check_output([gnu_sort, "--version"], env={**os.environ, "LC_ALL": "C"})
        if b"GNU coreutils" not in version:
            raise RuntimeError("Use --gnu-sort to supply GNU sort")
        if not version.splitlines()[0].endswith(b" 9.0"):
            print("NOTE: GNU sort differs from the 9.0 baseline. Checking identical expected orders.")
        other = reference_cli(reference)
        print("LIVE:", version.splitlines()[0].decode(), "natsort 8.4.0, LIQWQ0318/natsort 0.1.0")
        implementations.extend([
            natsort.natsorted,
            lambda rows: run_lines([gnu_sort, "-V"], rows),
            lambda rows: run_lines(other, rows),
        ])
    else:
        print("OFFLINE: testing moon_natsort against the recorded orders only")

    groups = total = shared = 0
    for name, rows, orders in cases():
        expected = [expected_output(rows, order) for order in orders]
        if len(expected) != len(TOOLS):
            raise ValueError(f"{name}: missing reference order")
        for tool, sort, wanted in zip(TOOLS, implementations, expected):
            actual = sort(rows.copy())
            if len(actual) != len(wanted):
                raise AssertionError(f"{name}/{tool}: got {len(actual)} rows, expected {len(wanted)}")
            for i, (got, want) in enumerate(zip(actual, wanted), start=1):
                if got != want:
                    raise AssertionError(f"{name}/{tool} row {i}: got {got!r}, expected {want!r}")
        groups += 1
        total += len(rows)
        shared += all(output == expected[0] for output in expected[1:])
        summary = "numeric ranks 1..1024" if name == "catalog" else " ".join(orders)
        print(f"{name:14} {summary}")
    print(f"PASS: {groups} cases, {total} rows per implementation, {len(implementations)} executed")
    print(f"Matrix: {shared} shared orders, {groups - shared} documented differences")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true", help="also execute the external implementations")
    parser.add_argument("--gnu-sort", default="sort", help="GNU sort executable for --live")
    args = parser.parse_args()
    if args.live:
        with tempfile.TemporaryDirectory(prefix="moon-natsort-check-") as folder:
            check(Path(folder), args.gnu_sort)
    else:
        check()
