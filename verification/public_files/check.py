"""Verify the CLI and the TSV example with public numeric filenames (Python 3.9+)."""

import argparse
from dataclasses import dataclass
import hashlib
import json
import math
from pathlib import Path
import re
import subprocess
import urllib.request

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


@dataclass(frozen=True)
class Case:
    repo: str
    commit: str
    prefix: str
    suffix: str
    count: int
    sha256: str


CASES = [
    Case("moonbitlang/moonbit-docs", "3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965",
         "next/sources/language/src/data/__snapshot__/enum_", "", 4,
         "676dd71252dc0b92ba7a377b58d00acf21a553f431d0fddb453b74443adcd337"),
    Case("golang/go", "7e6bb52768a80e5a21fb3d2f7ec7d33cd06131a5",
         "test/fixedbugs/issue", ".go", 1326,
         "1179ef85c1d1d669bf0c894d5d4ab6a40151884f7fe7e45384b2d8289932d86c"),
]


def lines(rows):
    return "".join(row + "\n" for row in rows).encode("utf-8")


def load(case, live):
    ids = (HERE / (case.repo.split("/")[-1] + ".txt")).read_text("ascii").split()
    if len(ids) != case.count or not all(re.fullmatch("[0-9]+", s) for s in ids):
        raise ValueError(f"Invalid numeric fixture for {case.repo}")
    ranks = {case.prefix + s + case.suffix: int(s) for s in ids}
    if len(set(ranks.values())) != case.count:
        raise ValueError(f"Duplicate ID in {case.repo}")
    if live:
        url = f"https://api.github.com/repos/{case.repo}/git/trees/{case.commit}?recursive=1"
        req = urllib.request.Request(url, headers={"User-Agent": "moon-natsort-verification"})
        with urllib.request.urlopen(req, timeout=45) as response:
            tree = json.load(response)
        pattern = re.compile(re.escape(case.prefix) + "[0-9]+" + re.escape(case.suffix))
        paths = [p["path"] for p in tree["tree"]
                 if p["type"] == "blob" and pattern.fullmatch(p["path"])]
        if tree["truncated"] or tree["sha"] != case.commit or sorted(paths) != sorted(ranks):
            raise ValueError(f"Incomplete or different tree for {case.repo}")
    expected = sorted(ranks, key=ranks.get)
    if hashlib.sha256(lines(expected)).hexdigest() != case.sha256:
        raise ValueError(f"Unexpected ordered paths for {case.repo}")
    return ranks, expected


def invoke(target, package, data, *flags, code=0, error=b""):
    cmd = ["moon", "run", package, "--target", target, "--release", "-j", "2", "--", *flags]
    result = subprocess.run(cmd, cwd=ROOT, input=data, capture_output=True, timeout=180)
    if (result.returncode, result.stderr) != (code, error):
        raise RuntimeError(f"{cmd}: exit {result.returncode}, stderr {result.stderr[:600]!r}")
    return result.stdout


def check(target, package, data, expected, *flags, code=0, error=b""):
    actual = invoke(target, package, data, *flags, code=code, error=error)
    if actual != expected:
        offset = next((i for i, pair in enumerate(zip(actual, expected))
                       if pair[0] != pair[1]), min(len(actual), len(expected)))
        raise ValueError(f"{package} / {target} {flags}: stdout differs at byte {offset}")


def replay(case, ranks, ordered, target):
    lexical = sorted(ranks)
    first = next(i + 1 for i in range(1, len(lexical))
                 if ranks[lexical[i - 1]] > ranks[lexical[i]])
    check(target, "cmd/main", lines(lexical), b"", "--path-aware", "--check", code=1,
          error=f"natsort: line {first}: out of order\n".encode())
    check(target, "cmd/main", lines(lexical), lines(ordered), "--path-aware")
    check(target, "cmd/main", lines(ordered), b"", "--path-aware", "--check")

    # IDs and notes follow the original rows, even when their positions change.
    records = {p: f"item-{i}\t{p}\tnote {case.count - i}" for i, p in enumerate(lexical)}
    check(target, "examples/manifest", lines(records[p] for p in lexical),
          lines(records[p] for p in ordered))
    print(f"{case.repo} / {target}: {case.count} paths and TSV records, first inversion {first}")


def check_manifest(target):
    rows = ["z\t片2/f10\tred", "c\t片2/f2\tfirst\tok", "b\t片2/f2\tsecond",
            "d\t片2/f02", "a\t片2/f1\tend "]
    check(target, "examples/manifest", "\r\n".join(rows).encode(),
          lines(rows[i] for i in (4, 1, 2, 3, 0)))
    check(target, "examples/manifest", b"", b"")
    for invalid, reason in [("no-tab", "expected ID and path"),
                            ("\tfile2", "expected ID and path"), ("ID\t\tbad", "empty path")]:
        check(target, "examples/manifest", lines(["ID\tfile1", invalid]), b"", code=2,
              error=f"manifest: line 2: {reason}\n".encode())
    print(f"manifest / {target}: stable ties, UTF-8, CRLF, EOF and invalid records passed")


def check_profile(target, paths):
    """Check the shape of the report, never require a particular speed."""
    package = "verification/profile"
    for data in (b"", b"single\n"):
        check(target, package, data, b"", code=2,
              error=b"profile: provide at least two lines\n")
    check(target, package, b"", b"", "--unknown", code=2,
          error=b"usage: profile [--raw] < names.txt\n")

    def report(data, count, *flags):
        output = invoke(target, package, data, *flags).decode("ascii").splitlines()
        if (len(output) != (13 if flags else 2)
                or output[0] != "rows,direct_ms,cached_ms,shared_ms"):
            raise ValueError("Unexpected timing report")
        for row in output[1:]:
            fields = row.split(",")
            if len(fields) != 4 or fields[0] != str(count):
                raise ValueError("Invalid profile row count")
            for cell in fields[1:]:
                if not math.isfinite(float(cell)) or float(cell) < 0:
                    raise ValueError("Invalid duration")
        return output

    # Raw output must contain only measurements even with blank lines,
    # tied records, a leading BOM, CRLF and a missing final line break.
    report("\ufeff片2\r\n\r\n片10\r\n片02\r\n片2".encode(), 5, "--raw")
    print(f"Go filenames / {target}, median milliseconds per sort")
    print(*report(lines(sorted(paths)), len(paths)), sep="\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=["wasm", "native", "both"], default="wasm")
    parser.add_argument("--live", action="store_true", help="Also compare IDs with GitHub trees")
    parser.add_argument("--profile", action="store_true",
                        help="Time direct, cached and shared keys on the Go filenames")
    args = parser.parse_args()
    print("LIVE: checking pinned GitHub trees" if args.live else "OFFLINE: replaying recorded IDs")
    inputs = [(case, *load(case, args.live)) for case in CASES]
    for target in (["wasm", "native"] if args.target == "both" else [args.target]):
        for item in inputs:
            replay(*item, target)
        check_manifest(target)
        if args.profile:
            paths = next(ranks for case, ranks, _ in inputs if case.repo == "golang/go")
            check_profile(target, paths)


if __name__ == "__main__":
    main()
