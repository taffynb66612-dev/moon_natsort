"""Check public frame paths offline. --live reads two HTML indexes, never media."""

import argparse
from dataclasses import dataclass
import hashlib
from html.parser import HTMLParser
from pathlib import Path
import re
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[2]


@dataclass(frozen=True)
class Catalog:
    name: str
    directory: str
    stem: str
    extension: str
    width: int
    first: int
    count: int
    digest: str

    def paths(self):
        return [f"{self.directory}{self.stem}{i:0{self.width}d}{self.extension}"
                for i in range(self.first, self.first + self.count)]


CATALOGS = (
    Catalog("cosmos", "cosmoslaundromat/Cosmos_Laundromat_1-2k24p-HDR_P3PQ-exr/",
            "CosmosLaundromat_2k24p_HDR_P3PQ_", ".exr", 5, 0, 18192,
            "3e9599b40182505853568d3be90fc3241336410e5d54baacbe1ee7bec56b5807"),
    Catalog("sintel", "sintel/sintel-4k-tiff16/", "", ".tif", 8, 1, 21312,
            "5f3e556157f46569680db892ffa825658e3b3d249873614457c5e7b749f004e2"),
)


class Links(HTMLParser):
    def __init__(self, catalog):
        super().__init__()
        self.pattern = re.compile(re.escape(catalog.stem) + r"[0-9]+" + re.escape(catalog.extension))
        self.names = []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            href = dict(attrs).get("href") or ""
            if self.pattern.fullmatch(href):
                self.names.append(href)


def encode(names):
    return "".join(name + "\n" for name in names).encode("utf-8")


def confirm(catalog, live):
    paths = catalog.paths()
    if hashlib.sha256(encode(paths)).hexdigest() != catalog.digest:
        raise ValueError(f"Catalog checksum mismatch for {catalog.name}")
    if live:
        url = "https://media.xiph.org/" + catalog.directory
        request = urllib.request.Request(url, headers={"User-Agent": "moon_natsort catalog check"})
        with urllib.request.urlopen(request, timeout=60) as response:
            if response.headers.get_content_type() != "text/html":
                raise ValueError("Expected an HTML directory index")
            limit = 10 * 1024 * 1024
            index = response.read(limit + 1)
            if len(index) > limit:
                raise ValueError("Unexpectedly large directory index")
        parser = Links(catalog)
        parser.feed(index.decode("utf-8"))
        parser.close()
        if sorted(catalog.directory + name for name in parser.names) != paths:
            raise ValueError(f"Public index has changed for {catalog.name}")
    return paths


def run(package, target, args, expected, data=b""):
    cmd = ["moon", "run", package, "--target", target, "--release", "-j", "2", "--", *args]
    result = subprocess.run(cmd, cwd=ROOT, input=data, capture_output=True, timeout=180)
    if result.returncode or result.stderr or result.stdout.replace(b"\r\n", b"\n") != expected:
        raise RuntimeError(f"{package} / {target} {args}: output mismatch or {result.stderr[:400]!r}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true")
    parser.add_argument("--target", choices=["wasm", "native", "both"], default="wasm")
    args = parser.parse_args()
    print("Live directory check" if args.live else "Offline catalog replay")
    for catalog in CATALOGS:
        names = confirm(catalog, args.live)
        n = len(names)
        scrambled = [names[(i * 7919 + 37) % n] for i in range(n)]
        if len(set(scrambled)) != n or scrambled == names:
            raise ValueError("Expected a nontrivial permutation")
        for backend in (["wasm", "native"] if args.target == "both" else [args.target]):
            # Require the measurement tool to generate the exact public input.
            run("verification/numbered", backend, ["--dump", catalog.name], encode(scrambled))
            run("cmd/main", backend, [], encode(names), encode(scrambled))
            run("cmd/main", backend, ["--path-aware", "-ru"], encode(reversed(names)),
                encode(scrambled + [scrambled[0], scrambled[-1]]))
            run("cmd/main", backend, ["--check"], b"", encode(names))
            print(f"{catalog.name} / {backend}: {n} paths, order, reverse, unique and check OK")


if __name__ == "__main__":
    main()
