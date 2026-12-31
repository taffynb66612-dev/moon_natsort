"""Reconstruct the frozen Linux 6.x patch filename sample, without downloading archives."""
import argparse
import hashlib
from html.parser import HTMLParser
import os
import re
import shutil
import subprocess

from check import encode, fetch_index, run

INDEX = "https://www.kernel.org/pub/linux/kernel/v6.x/"
# Last *included* patch level for each minor version at capture. New releases
# do not invalidate this sample. Deletion of an included filename does.
LAST = (19, 197, 16, 13, 16, 13, 167, 12, 12, 12, 14, 11, 124, 12, 11, 11, 12, 13, 71, 14)
SHA256 = "8d8f83f434e16b4d4e19ed3486bedddd32cd1d3644654ff1fcf68a2e94e23368"


class PatchLinks(HTMLParser):
    def __init__(self):
        super().__init__()
        self.names = set()

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            name = dict(attrs).get("href") or ""
            if re.fullmatch(r"linux-6\.[0-9]+\.[0-9]+\.tar\.xz", name):
                self.names.add(name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=["wasm", "native", "both"], default="wasm")
    parser.add_argument("--live", action="store_true", help="Check links in the current HTML index")
    parser.add_argument("--gnu", action="store_true", help="Also compare with GNU sort -V on Linux")
    args = parser.parse_args()
    # Construct the expected output using integers alone. Exclude two-part
    # base releases and all non-xz archives, signatures and incremental diffs.
    names = [f"linux-6.{minor}.{patch}.tar.xz" for minor, last in enumerate(LAST)
             for patch in range(1, last + 1)]
    expected = encode(names)
    if len(names) != 770 or hashlib.sha256(expected).hexdigest() != SHA256:
        raise ValueError("Broken snapshot")
    if args.live:
        links = PatchLinks()
        links.feed(fetch_index(INDEX))
        links.close()
        missing = set(names) - links.names
        if missing:
            raise ValueError(f"Missing {len(missing)} filenames, including {min(missing)}")
        print(f"{len(names)} frozen names found among {len(links.names)} current links")
    lexical = sorted(names)
    wrong = sum(a != b for a, b in zip(names, lexical))
    if not wrong:
        raise ValueError("Need a non-trivial test input")
    if args.gnu:
        executable = shutil.which("sort")
        if executable is None:
            raise FileNotFoundError("Put GNU coreutils sort on PATH to run --gnu")
        process = subprocess.run([executable, "-V"], env={**os.environ, "LC_ALL": "C"},
                                 input=encode(lexical), capture_output=True, check=True, timeout=30)
        if process.stdout != expected:
            raise ValueError("Version-sort disagreement")
        print("GNU sort -V agrees on this restricted set of filenames")
    for target in (["wasm", "native"] if args.target == "both" else [args.target]):
        run("cmd/main", target, [], expected, encode(lexical))
        run("cmd/main", target, ["--check"], b"", expected)
        run("cmd/main", target, ["-ru"], encode(reversed(names)), encode(lexical + lexical[::7]))
        print(f"Linux / {target}: {len(names)} names, {wrong} positions changed, check and -ru OK")


if __name__ == "__main__":
    main()
