"""Replay three public Git tree vs ZIP inventory comparisons without extraction."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import stat
import subprocess
import sys
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
ADAPTER = HERE.parents[1] / "scripts/verify-delivery.py"


def fetch(url, target, limit):
    request = Request(url, headers={"User-Agent": "moon-natsort-source-replay"})
    for attempt in range(3):
        try:
            with urlopen(request, timeout=90) as response:
                data = response.read(limit + 1)
            break
        except HTTPError as exc:
            if exc.code < 500 or attempt == 2:
                raise
        except (URLError, TimeoutError):
            if attempt == 2:
                raise
    if len(data) > limit:
        raise ValueError("Unexpected response size")
    target.write_bytes(data)


def verify(case, folder, download):
    repo, revision = case["repo"], case["revision"]
    name = repo.split("/")[1]
    index, archive, expected = (folder / (name + suffix) for suffix in (".tree.json", ".zip", ".txt"))
    if download:
        fetch(f"https://api.github.com/repos/{repo}/git/trees/{revision}?recursive=1",
              index, 2 << 20)
        fetch(f"https://codeload.github.com/{repo}/zip/{revision}", archive, 32 << 20)

    # Pin the upstream path set, independently of any ZIP encoder or archive order.
    tree = json.loads(index.read_bytes())
    if tree["sha"] != revision or tree["truncated"]:
        raise ValueError(f"Incomplete tree for {repo}")
    blobs = [row for row in tree["tree"] if row["type"] == "blob"]
    paths = sorted(row["path"] for row in blobs)
    links = sorted(row["path"] for row in blobs if row["mode"] == "120000")
    listing = "".join(path + "\n" for path in paths).encode()
    if (len(paths) != case["blobs"] or sha256(listing).hexdigest() != case["paths_sha256"]
            or len(set(paths)) != len(paths) or links != case["symbolic_links"]):
        raise ValueError(f"Path inventory changed for {repo}")

    prefix = f"{name}-{revision}/"
    payload = "".join(prefix + path + "\n" for path in paths).encode()
    if download:
        expected.write_bytes(payload)
    elif expected.read_bytes() != payload:
        raise ValueError(f"Expected list has changed for {repo}")
    with ZipFile(archive) as z:
        archived_links = sorted(o.orig_filename for o in z.infolist()
                                if stat.S_ISLNK(o.external_attr >> 16))
        if z.comment.decode() != revision or archived_links != [prefix + p for p in links]:
            raise ValueError(f"Wrong ZIP origin or link metadata for {repo}")

    def run(*args):
        return subprocess.run([sys.executable, "-I", "-B", str(ADAPTER), *args,
                               "--", str(expected), str(archive)], capture_output=True, timeout=240)

    result = run()
    if links:
        if (result.returncode != 2 or result.stdout
                or b"Unsupported ZIP entry:" not in result.stderr or links[0].encode() not in result.stderr):
            raise ValueError("The default policy did not reject the known ZIP symlink")
        print(name, "default policy rejected the expected link")
        result = run("--zip-links", "names")
    if result.returncode or result.stderr:
        raise ValueError(f"Comparison failed for {repo}: {result.stderr[:240]!r}")
    report = json.loads(result.stdout)
    if not report["clean"] or any(report[key] != len(paths)
                                  for key in ("matched", "expected_rows", "actual_rows")):
        raise ValueError(f"Path mismatch for {repo}")
    print(name, revision[:8], report["matched"], "names matched,", len(links), "link entries")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--fetch", type=Path, help="download pinned metadata and ZIPs to a fresh directory")
    mode.add_argument("--check", type=Path, help="replay the same directory without a network")
    args = parser.parse_args()
    if args.fetch:
        args.fetch.mkdir(parents=True)
    for item in json.loads((HERE / "source_exports.json").read_bytes()):
        verify(item, args.fetch or args.check, args.fetch is not None)
