"""Check the optional folder summary by literal scans of all received rows."""

import argparse
from itertools import product
import json
from pathlib import Path
import random
import re
from tempfile import TemporaryDirectory

from manifests import ASCII, ROOT, component, encode, execute, reference


def model(expected, actual, flags):
    # Reuse the independent FIFO model for the underlying report. For each
    # missing row, find the first prefix absent from every received name.
    report = reference(expected, actual, flags)
    paths = report["path_aware"]

    def normalize(text):
        if report["ignore_case"]:
            text = text.translate(ASCII)
        return text.replace("\\", "/") if paths else text

    received = [normalize(s) for s in actual]
    groups = {}
    for row in sorted(report["missing"], key=lambda r: r["line"]):
        key = normalize(row["name"])
        if (re.match(r"^(?:[a-zA-Z]:|[\\/])", key)
                or any(x in ("", ".", "..") for x in key.split("/"))):
            continue
        for i, unit in enumerate(key):
            if unit != "/":
                continue
            prefix = key[:i + 1]
            if not any(s.startswith(prefix) for s in received):
                groups.setdefault(prefix, []).append((row, key))
                break

    def rank(prefix):
        return [component(s) for s in (prefix.split("/") if paths else [prefix])]

    folders = []
    for prefix in sorted(groups, key=rank, reverse=report["descending"]):
        members = groups[prefix]
        distinct = len({key for _, key in members})
        if distinct > 1:
            first = members[0][0]
            folders.append(dict(path=first["name"][:len(prefix)], first_line=first["line"],
                                missing_rows=len(members), distinct_names=distinct))
    return dict(report=report, missing_folders=folders)


def corpus():
    rng = random.Random(20270101)
    left = ["", "folderless", "zip/./a", "zip/./b", "C:/a/x", "C:/a/y",
            r"\\server\share\a", "//abs/x", "../z/x", "./a", "/abs/1", "/abs/2"]
    right = ["", "unexpected", "cover//file"]
    left += ["cover/x", "cover/y"]
    for i in range(120):
        stem = f"镜头{i % 7}/ep{i}"
        entries = [stem + rng.choice(["/", "\\"]) + rng.choice(
            ["F2", "f2", "F02", "f10", "分镜/🔥.png", "分镜/🐇.exr", "Other/a", "Other/b"]
        ) for _ in range(rng.randrange(2, 10))]
        left.extend(entries)
        if i % 4 == 1:
            right.append(stem + "/unlisted")
        elif i % 4 == 2:
            right.extend([entries[0], entries[0]])
        elif i % 4 == 3:
            right.extend(s.replace("/", "\\").swapcase() for s in entries)
    rng.shuffle(left)
    rng.shuffle(right)
    return left, right


def run(target, folder):
    expected = folder / "应交 folders.txt"

    def check(a, b, flags):
        expected.write_bytes(encode(a))
        wanted = model(a, b, flags)
        args = ["--against", str(expected), "--folders", *flags]
        data = execute(target, args, encode(b))
        code = int("--strict" in flags and not wanted["report"]["clean"])
        if data.returncode != code or data.stderr:
            raise ValueError((target, args, data.returncode, data.stderr[:200]))
        got = json.loads(data.stdout)
        if got != wanted:
            raise ValueError((target, flags, str(wanted["missing_folders"])[:220],
                              str(got.get("missing_folders"))[:220]))
        return len(wanted["missing_folders"])

    a, b = corpus()
    total = 0
    for flags in product((None, "--path-aware"), (None, "-i"), (None, "-r")):
        total += check(a, b, ["--strict"] + [f for f in flags if f])
    if total == 0:
        raise ValueError("The corpus did not produce any folder findings")
    if check(a, list(reversed(a)), []) != 0:
        raise ValueError("Unexpected finding on a permutation")
    check(["ok/1", "ok/2"], ["ok/2", "ok/1"], ["--strict"])
    check([], [], ["--strict"])
    demo = [(ROOT / f"examples/{name}.txt").read_text("utf-8").splitlines()
            for name in ("expected-delivery", "received")]
    if check(*demo, []) != 1:
        raise ValueError("Expected one folder in the documented example")
    print(target, "folder summary: 8 modes,", total, "groups, full reports and strict exits matched")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=("wasm", "native", "both"), default="both")
    args = parser.parse_args()
    with TemporaryDirectory() as base:
        for backend in (("wasm", "native") if args.target == "both" else (args.target,)):
            run(backend, Path(base))
