"""Replay 10 phases with a built natsort CLI. Python 3.10+, standard library only.

Run python replay_cli.py --cli path/to/natsort or pass --wasm path/to/main.wasm.
Each ID has five attachments. The expected output uses explicit integer ranks;
no code from the library, imitation natural-sort regex or locale collation.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

K = 5
N = 5000
OLD = ("/exr", "/json", "/png", "/txt", "/xml")
LABEL = "片库/第2季/镜头"


def fixture(phase, folded):
    items = []
    for i in range(N):
        rank = (997 * i + 1034) % N
        group, col = divmod(rank, K)
        tail = OLD[col]
        priority = col + 1
        if group % 10 == phase:
            if folded and col in (1, 3):
                # Both spellings compare equal between png and xml.
                tail = "/RAW" if col == 1 else "\\raw"
                priority = 4
            elif not folded and col == 2:
                # The replacement changes position within its ID.
                tail, priority = ("/zip", 6) if (group // 10) % 2 else ("/aac", 0)
        items.append(((group, priority), LABEL + str(999999000 + group) + tail))
    return items


def execute(program, options, payload, stdout=b"", stderr=b"", status=0):
    p = subprocess.run([*program, *options], input=payload, capture_output=True, timeout=120)
    if p.returncode != status or p.stdout != stdout or p.stderr != stderr:
        lines = p.stdout.splitlines()
        expected = stdout.splitlines()
        first = next((i+1 for i, (x, y) in enumerate(zip(lines,expected)) if x != y), None)
        raise ValueError((options, status, p.returncode, len(expected), len(lines),
                          first, p.stderr[:200]))


def run(program):
    digest = hashlib.sha256()
    passed = sorted_rows = emitted = 0
    for phase in range(10):
        for folded in (False, True):
            items = fixture(phase, folded)
            # For equal keys the earliest spelling in the input wins.
            by_key = dict(reversed(items))
            if len(by_key) != (4900 if folded else N):
                raise ValueError("Unexpected ID count")
            for reverse in (False, True):
                options = ["--path-aware"]
                if reverse:
                    options.append("-r")
                if folded:
                    options.append("-iu")
                order = sorted(by_key, reverse=reverse)
                expected = "".join(by_key[key] + "\n" for key in order).encode()
                # Check both an initial BOM and an unterminated last line.
                payload = b"\xef\xbb\xbf" + "\r\n".join(s for _, s in items).encode()
                execute(program, options, payload, stdout=expected)
                execute(program, [*options, "-c"], expected)
                digest.update(expected)
                sorted_rows += len(items)
                emitted += len(order)
                passed += 2
    # Force an equivalence spanning two files with different separators.
    with TemporaryDirectory(prefix="交付 ") as tmp:
        left, right = Path(tmp)/"一.txt", Path(tmp)/"二.txt"
        left.write_bytes((LABEL + "2/RAW\r\n").encode())
        right.write_bytes((LABEL + "2\\raw").encode())
        execute(program, ["-ciu", "--path-aware", str(left), str(right)], b"",
                stderr=b"natsort: line 2: duplicate\n", status=1)
        passed += 1
    return dict(phases=10, commands=passed, sorted_rows=sorted_rows,
                checked_rows=emitted, expected_sha256=digest.hexdigest())


def built(target):
    # Import the project driver only when building from a checkout.
    # The two explicit-file modes also work with just this script.
    from run import ROOT, build
    if target == "native":
        return [str(build(ROOT, "cmd/main"))]
    subprocess.run(["moon", "build", "cmd/main", "--target", "wasm", "--release",
                    "--deny-warn"], cwd=ROOT, check=True, timeout=300)
    return ["moonrun", str(ROOT / "_build/wasm/release/build/cmd/main/main.wasm")]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    binary = parser.add_mutually_exclusive_group(required=True)
    binary.add_argument("--cli", type=Path)
    binary.add_argument("--wasm", type=Path)
    binary.add_argument("--target", choices=("wasm", "native", "both"),
                        help="build in the source checkout before running")
    args = parser.parse_args()
    if args.target:
        for backend in (["wasm", "native"] if args.target == "both" else [args.target]):
            print(backend, json.dumps(run(built(backend))))
    else:
        program = [str(args.cli.resolve())] if args.cli else ["moonrun", str(args.wasm.resolve())]
        print(json.dumps(run(program), indent=2))
