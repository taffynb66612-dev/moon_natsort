"""Reproduce the three recorded input orders from reviewed upstream functions.

No third-party source is stored in this repository. Requires an explicit source
choice. Check the entire source file against its pinned SHA-256 before selecting
any lines. The application code, build scripts and servers are not run.
"""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
from urllib.request import Request, urlopen
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
FIXTURES = json.loads((ROOT / "web/trial-cases.json").read_bytes())
PUBLIC = "8502cf7bb93a11387bd67c7f7ef9828fc9ec64b1bac4ef42080fa6a2ea90bd6a"
SOURCES = {
    "labeler": (
        "riantr/moonbit-labeler", "62414af48904e36de325b21630b68a8ba448e61f",
        "extensions/labeler/labeler.mbt",
        "8a5c8bcc56be5af1d185c1223c2e8a5d861a017ba0b99caa6fc496cf83114cf6",
        [(16, 38), (236, 240), (520, 531), (547, 556), (569, 597), (599, 625), (711, 733)],
    ),
    "util": (
        "UNKN0WNi/moonread", "e9fe3ce71124bd972b30226099b927aa40fefe70",
        "src/util/util.mbt",
        "25ab312519eb47597f09280166342c952da0dfc8a3f8748b4da1af3dced78540",
        [(16, 20), (34, 53), (583, 674)],
    ),
    "container": (
        "UNKN0WNi/moonread", "e9fe3ce71124bd972b30226099b927aa40fefe70",
        "src/container/container.mbt",
        "9364f3c0e812441aea384217729aa05b560541c36b115e43451bf9dbfd91f151",
        [(339, 356)],
    ),
    "press": (
        "furukawa1020/MoonPress", "c0461bca605dbc1912be1bc0a66a0d30c30727f9",
        "rest_media.mbt",
        "8dea127289751bca3e61f234d87c69466256d4ede3a1c1386c10db5a74d7f376",
        [(148, 160)],
    ),
}
INPUTS = {
    "images": ["cam10-2.jpg", "cam2-11.jpg", "cam1-10.jpg", "cam2-10.jpg", "cam10-1.jpg", "cam1-11.jpg"],
    "pages": ["p2147483650.jpg", "p2147483649.jpg", "p2147483648.jpg", "p2147483647.jpg", "p10.jpg", "p2.jpg"],
    "media": ["set10-img2.png", "set2-img11.png", "set1-img10.png", "set2-img10.png", "set10-img1.png", "set11-img1.png"],
}


def source(key, base):
    repo, revision, file, digest, spans = SOURCES[key]
    if base:
        data = (base / repo / file).read_bytes()
    else:
        url = f"https://raw.githubusercontent.com/{repo}/{revision}/{file}"
        with urlopen(Request(url, headers={"User-Agent": "moon_natsort-trial/1"}), timeout=45) as response:
            data = response.read(1_000_000)
    if sha256(data).hexdigest() != digest:
        raise ValueError(f"Source mismatch for {repo} {file}. Use the pinned revision with LF endings.")
    lines = data.decode("utf-8").splitlines()
    return "\n\n".join("\n".join(lines[a - 1:b]) for a, b in spans) + "\n"


def harness(case, app, base):
    data = json.dumps(INPUTS[case])
    if case == "images":
        folder = app / "photos"
        folder.mkdir()
        for name in INPUTS[case] + ["not_image.txt", "notes.json"]:
            (folder / name).write_bytes(b"")
        return source("labeler", base) + """
///|
async fn main {
  let reply = op_list_images({ path: "photos", extensions: None })
  let sorted = @nat.sorted_by_key(reply.images, row => row.name)
  for row in sorted {
    guard row.path == "photos/" + row.name else { fail("identity") }
  }
  println(reply.images.map(row => row.name).join("|"))
  println(sorted.map(row => row.name).join("|"))
}
"""
    if case == "pages":
        (app / "util").mkdir()
        (app / "util/moon.pkg").write_bytes(b"")
        (app / "util/util.mbt").write_text(source("util", base), encoding="utf-8")
        return source("container", base) + """
///|
fn main {
  let names : Array[String] = """ + data + """
  sort_natural(names)
  println(names.join("|"))
  println(@nat.sorted(names).join("|"))
  println(@util.natural_cmp("p2147483648.jpg", "p2147483649.jpg") == @util.Equal)
  println(@nat.compare("p2147483648.jpg", "p2147483649.jpg"))
  println(@util.natural_cmp("p02-b1.jpg", "p2-b10.jpg") == @util.Greater)
  println(@nat.compare("p02-b1.jpg", "p2-b10.jpg"))
}
"""
    return """
///|
struct Row { name : String; bytes : Int32 }

///|
fn main {
  let names : Array[String] = """ + data + """
  let rows : Array[Row] = names.map(name => { name, bytes: 1 })
  let orderby = "name"
  let order = "asc"
""" + source("press", base) + """
  let sorted = @nat.sorted_by_key(rows, row => row.name)
  println(rows.map(row => row.name).join("|"))
  println(sorted.map(row => row.name).join("|"))
  println(sorted[:2].map(row => row.name).join("|"))
  println(sorted[2:4].map(row => row.name).join("|"))
  println(sorted[4:].map(row => row.name).join("|"))
}
"""


def run(case, args):
    with tempfile.TemporaryDirectory(prefix="ordering-") as temp:
        root = Path(temp)
        app, lib, home = (root / name for name in ("app", "lib", "home"))
        for folder in (app, lib, home):
            folder.mkdir()
        if args.archive:
            if sha256(args.archive.read_bytes()).hexdigest() != PUBLIC:
                raise ValueError("Expected the unmodified 0.7.0 Mooncakes ZIP")
            with ZipFile(args.archive) as z:
                z.extractall(lib)
        else:
            for path in [ROOT / "moon.mod", ROOT / "moon.pkg", *ROOT.glob("*.mbt")]:
                (lib / path.name).write_bytes(path.read_bytes())
        mod = 'name = "trial/observe"\nimport {\n  "taffynb66612-dev/moon_natsort@0.7.0",\n}\n'
        pkg = 'import {\n  "taffynb66612-dev/moon_natsort" @nat,\n'
        if case == "images":
            pkg += '  "moonbitlang/core/async/fs",\n'
        if case == "pages":
            pkg += '  "trial/observe/util",\n'
        pkg += '}\npkgtype(kind: "executable")\n'
        if case == "images":
            pkg += 'supported_targets = "native"\noptions("allow-experimental-packages": ["moonbitlang/core/async/fs"],)\n'
        (app / "moon.mod").write_text(mod, encoding="utf-8")
        (app / "moon.pkg").write_text(pkg, encoding="utf-8")
        (app / "main.mbt").write_text(harness(case, app, args.sources), encoding="utf-8")

        def moon(*cmd):
            return subprocess.check_output(
                ["moon", *cmd], env={**os.environ, "MOON_HOME": str(home)}, cwd=app
            ).decode().splitlines()

        moon("work", "init", ".", "../lib")
        targets = ["native"] if case == "images" else ["native", "wasm", "wasm-gc", "js"]
        for target in targets:
            rows = moon("run", ".", "--target", target, "--release", "--deny-warn")
            old, new = [line.split("|") for line in rows[:2]]
            # This independent oracle is for the three ASCII fixtures only.
            expected = sorted(INPUTS[case], key=lambda s: [
                int(p) if p.isdigit() else p for p in re.split(r"([0-9]+)", s)
            ])
            if sorted(old) != sorted(INPUTS[case]) or old != FIXTURES[case]["names"] or new != expected:
                raise ValueError((case, target, rows))
            if case == "pages" and rows[2:] != ["true", "-1", "true", "-1"]:
                raise ValueError("Unexpected long-run or leading-zero policy")
            if case == "media" and rows[2:] != ["|".join(new[i:i + 2]) for i in (0, 2, 4)]:
                raise ValueError("Pagination mismatch")
            print(case, target, "OK", rows[0], "=>", rows[1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source_mode = parser.add_mutually_exclusive_group(required=True)
    source_mode.add_argument("--sources", type=Path, help="Local parent of OWNER/REPO trees")
    source_mode.add_argument("--fetch", action="store_true", help="Read the pinned public files from GitHub")
    parser.add_argument("--archive", type=Path, help="Optional, exact Mooncakes 0.7.0 ZIP instead of checkout")
    parser.add_argument("--case", choices=INPUTS)
    args = parser.parse_args()
    print("Library:", "Mooncakes 0.7.0" if args.archive else "working tree")
    for case in [args.case] if args.case else INPUTS:
        run(case, args)


if __name__ == "__main__":
    main()
