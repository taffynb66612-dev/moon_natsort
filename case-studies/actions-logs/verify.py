"""Replay public Actions metadata without needing credentials or log contents."""
import argparse
import json
import os
from pathlib import Path
import struct
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def expected_paths():
    # This oracle uses only the Jobs API's numbers, never a parsed ZIP prefix.
    rows = []
    for line in (HERE / "steps.tsv").read_text(encoding="utf-8").splitlines():
        job, number, status, name = line.split("\t")
        if status == "skipped":
            continue
        rows.append((job, int(number), name))
    return step_paths(rows)


def step_paths(rows):
    return [
        f"{job.replace('/', '_')}/{number}_{name.replace('/', '_')}.txt"
        for job, number, name in sorted(rows)
    ]


def verify_run(run_id):
    """Opt-in cross-check for completed stable-check runs of this repository."""
    url = f"repos/taffynb66612-dev/moon_natsort/actions/runs/{run_id}"
    result = json.loads(subprocess.check_output(
        ["gh", "api", url + "/jobs?per_page=100"], timeout=60
    ))
    jobs = result["jobs"]
    if len(jobs) != result["total_count"] or not jobs or any(
        job["conclusion"] != "success" for job in jobs
    ):
        raise SystemExit("Expected a completed green run with at most 100 jobs.")
    expected = step_paths([
        (job["name"], step["number"], step["name"])
        for job in jobs for step in job["steps"] if step["conclusion"] != "skipped"
    ])
    if not expected:
        raise SystemExit("No executed steps found in the Jobs API.")
    # Stream to disk outside the checkout. Never extract or print payloads.
    with TemporaryDirectory() as folder:
        archive = Path(folder) / "logs.zip"
        with archive.open("wb") as target:
            subprocess.run(["gh", "api", url + "/logs"], stdout=target,
                           timeout=120, check=True)
        check(archive, expected)
    changed = sum(a != b for a, b in zip(sorted(expected), expected))
    print(f"Run {run_id}: {len(expected)} steps in {len(jobs)} jobs matched the Jobs API.")
    print(f"Lexical order would place {changed} steps at different positions.")


def check(archive, expected, *flags, code=0, message=""):
    # Avoid passing the user's full checkout path through a Windows code page.
    try:
        path = os.path.relpath(archive, ROOT)
    except ValueError:  # The ZIP is on another Windows drive.
        path = str(archive)
    result = subprocess.run(
        ["moon", "run", "cmd/logindex", "--target", "wasm", "--", *flags, path],
        cwd=ROOT, capture_output=True, encoding="utf-8", timeout=90, check=False,
    )
    if (result.returncode != code or result.stdout.splitlines() != expected
            or message not in result.stderr):
        raise SystemExit(
            f"logindex {flags} failed with exit {result.returncode}, "
            f"expected {code} and {len(expected)} paths.\n{result.stderr}"
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--archive", type=Path, help="Original run 52706252682 logs ZIP")
    mode.add_argument("--run-id", type=int, help="Download a green stable-check run using gh")
    args = parser.parse_args()
    if args.run_id is not None:
        verify_run(args.run_id)
        return
    names = (HERE / "members.txt").read_text(encoding="utf-8").splitlines()
    expected = expected_paths()
    if len(names) != 35 or len(expected) != 31 or sorted(expected) == expected:
        raise SystemExit("The recorded run or its lexical-order counterexample changed.")
    (ROOT / "_build").mkdir(exist_ok=True)
    with TemporaryDirectory(dir=ROOT / "_build") as tmp:
        archive = Path(tmp) / "metadata.zip"
        if args.archive:
            archive = args.archive.resolve()
            with ZipFile(archive) as original:
                if sorted(original.namelist()) != sorted(names):
                    raise SystemExit("Different archive. Expected run 52706252682.")
        else:
            # Simulate the order seen in a lexical file listing. No original logs.
            with ZipFile(archive, "w") as replay:
                for path in sorted(names):
                    replay.writestr(path, b"")
        check(archive, expected)
        tens = [p for p in expected if "/10_" in p]
        check(archive, tens, "--step", "10")
        check(archive, [], "--step", "99", code=1, message="no matching step logs")
        check(archive, [], "--step", "invalid", code=2, message="Usage: logindex")
        broken = Path(tmp) / "broken.zip"
        broken.write_bytes(b"not a ZIP")
        check(broken, [], code=1, message="cannot read ZIP directory")
        # A valid directory with an invalid payload CRC still has a usable index.
        safe_name = "job/4_Show.txt"
        with ZipFile(broken, "w") as unusual:
            unusual.writestr(safe_name, b"payload")
            unusual.writestr("../escape/2_Dont.txt", b"")
            unusual.writestr("job/3_Multi\nline.txt", b"")
        broken.write_bytes(broken.read_bytes().replace(b"payload", b"changed"))
        with ZipFile(broken) as damaged:
            if damaged.testzip() != safe_name:
                raise SystemExit("Expected bad CRC in the controlled test ZIP.")
        check(broken, [safe_name])
        # An empty ZIP directory may start at a non-word-aligned byte offset.
        for offset in (1, 2, 3):
            broken.write_bytes(b"x" * offset + struct.pack(
                "<4s4H2IH", b"PK\x05\x06", 0, 0, 0, 0, 0, offset, 0
            ))
            check(broken, [], code=1, message="no matching step logs")
    mode = "original" if args.archive else "metadata replay"
    print(f"{mode} / wasm: 31 step logs match Jobs API order, "
          "4 other files excluded. Step filter and error exits passed.")
    print(*tens, sep="\n")


if __name__ == "__main__":
    main()
