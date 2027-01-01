"""Replay a path-only Rust UI test delivery. No network unless --live."""

import argparse
import gzip
from hashlib import sha256
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from urllib.request import Request, urlopen

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
META = json.loads((HERE / "source.json").read_text("utf-8"))


def github(path):
    url = "https://api.github.com/repos/rust-lang/rust/git/" + path
    req = Request(url, headers={"User-Agent": "moon-natsort-public-filename-replay"})
    with urlopen(req, timeout=90) as response:
        return json.loads(response.read(48 * 1024 * 1024))


def fetch_names():
    commit = github("commits/" + META["revision"])
    tree = commit["tree"]["sha"]
    if commit["sha"] != META["revision"] or tree != META["root"]:
        raise ValueError("Unexpected Rust commit")
    for name in ["tests", "ui"]:
        listing = github("trees/" + tree)
        if listing["sha"] != tree or listing["truncated"]:
            raise ValueError("Unexpected Git tree")
        [tree] = [row["sha"] for row in listing["tree"]
                  if row["path"] == name and row["type"] == "tree"]
        if tree != META[name]:
            raise ValueError("Directory differs from source.json")
    listing = github("trees/" + tree + "?recursive=1")
    if listing["sha"] != tree or listing["truncated"]:
        raise ValueError("Truncated or unexpected tests/ui tree")
    return sorted(r["path"] for r in listing["tree"] if r["type"] == "blob")


def fixture(live):
    data = gzip.decompress((HERE / "paths.txt.gz").read_bytes())
    if len(data) != META["bytes"] or sha256(data).hexdigest() != META["sha256"]:
        raise ValueError("Rust path fixture has changed")
    rows = data.decode().splitlines()
    if (len(rows) != 37572 or len(set(rows)) != META["names"]
            or any(not p for p in rows) or encode(rows) != data):
        raise ValueError("Expected 37,572 distinct filenames with LF endings")
    if live:
        if fetch_names() != rows:
            raise ValueError("The saved list differs from the GitHub tree")
        print("Live Git tree matched", META["revision"], META["ui"])
    return rows


def encode(rows):
    return ("\n".join(rows) + "\n").encode()


def run(rows, target):
    # The browser filters by directory. Independently replace the known range
    # using offsets, so an off-by-one bug in the sample cannot agree by accident.
    kept = rows[:1759] + rows[2536:]
    if [i for i, p in enumerate(rows, 1) if p.startswith("async-await/")] != list(range(1760, 2537)):
        raise ValueError("Expected the complete async-await directory")
    defective = kept + rows[:777]

    with TemporaryDirectory() as tmp:
        reference = Path(tmp) / "expected.txt"
        reference.write_bytes(encode(rows))

        def read(names, expected_code):
            result = subprocess.run(
                ["moon", "run", "cmd/main", "--target", target, "--release", "-j", "2", "--",
                 "--against", str(reference), "--folders", "--strict"],
                cwd=ROOT, input=encode(names), capture_output=True, timeout=180)
            if result.returncode != expected_code or result.stderr:
                raise ValueError((target, result.returncode, result.stderr[:200]))
            return json.loads(result.stdout)

        failure = read(defective, 1)
        r = failure["report"]
        if (r["expected_rows"], r["actual_rows"], r["matched"], r["clean"]) != (37572, 37572, 36795, False):
            raise ValueError("Wrong defective delivery counts")
        if r["blank_actual_lines"] or r["blank_expected_lines"] or r["unexpected"]:
            raise ValueError("Unexpected finding")
        for key, start, side in [("missing", 1760, rows), ("extra_copies", 36796, defective)]:
            found = sorted((item["line"], item["name"]) for item in r[key])
            if found != [(line, side[line - 1]) for line in range(start, start + 777)]:
                raise ValueError(f"Wrong {key} line or filename")
        if failure["missing_folders"] != [
            dict(path="async-await/", missing_rows=777, distinct_names=777, first_line=1760)
        ]:
            raise ValueError("Expected exactly the missing async-await directory")
        restored = kept + rows[1759:2536]
        fixed = read(restored, 0)
        correct = fixed["report"]
        if (not correct["clean"] or correct["matched"] != len(rows) or fixed["missing_folders"]
                or correct["missing"] or correct["extra_copies"] or correct["unexpected"]):
            raise ValueError("Repaired list was not accepted")
        print(target, "37,572 names, 777 missing, 777 extra, all 1,554 line references verified. "
              "Strict exit 1 before repair, 0 after.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true", help="compare names to the pinned GitHub tree")
    parser.add_argument("--target", choices=["both", "wasm", "native"], default="both")
    args = parser.parse_args()
    original = fixture(args.live)
    for backend in (("wasm", "native") if args.target == "both" else (args.target,)):
        run(original, backend)
