"""Replay real sibling lists using local sources or a pinned external comparator."""

import argparse
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
EXAMPLE = ROOT / "examples/file_browser"
LIB = "taffynb66612-dev/moon_natsort"
REV = "d2fcd6c9d4e35f9e8f12cdaedf2740f1235e3643"
DIGEST = "9c0455c887273eddc2bea8543144ba4e6ceaec1b96aa8de80ca60eb78d960776"


def upstream(dest):
    # Only use the two source packages, manifest and license. Check the
    # independent tree fingerprint before writing or building any files.
    url = f"https://codeload.github.com/kokic/tuzi/zip/{REV}"
    with urllib.request.urlopen(url, timeout=60) as response:
        body = response.read(12_000_000)
    if len(body) == 12_000_000:
        raise ValueError("Unexpected archive size")
    sources = {}
    pattern = r"(app/browser/presentation/)?(moon\.mod|moon\.pkg|LICENSE|[\w.-]+\.mbti?)"
    with zipfile.ZipFile(io.BytesIO(body)) as archive:
        for item in archive.infolist():
            key = item.filename.removeprefix(f"tuzi-{REV}/")
            if not re.fullmatch(pattern, key, re.ASCII):
                continue
            if key in sources or len(sources) >= 31 or item.file_size > 300_000:
                raise ValueError(f"Unexpected archive member {key!r}")
            sources[key] = archive.read(item)
    digest = hashlib.sha256()
    for key in sorted(sources):
        digest.update(key.encode() + b"\0" + hashlib.sha256(sources[key]).digest())
    if len(sources) != 31 or digest.hexdigest() != DIGEST:
        raise ValueError("Pinned comparator source fingerprint changed")
    for key, data in sources.items():
        (dest / key).parent.mkdir(parents=True, exist_ok=True)
        (dest / key).write_bytes(data)
    print(f"Verified kokic/tuzi at {REV}, {len(sources)} files", flush=True)


def replay(base, live, release):
    client = base / "client"
    home = base / "cache"
    client.mkdir()
    home.mkdir()
    env = dict(os.environ, MOON_HOME=str(home), MOON_NO_COLOR="1")

    def moon(*args):
        return subprocess.check_output(["moon", *args], cwd=client, env=env, timeout=240)

    manifest = client / "moon.mod"
    name = 'name = "local/natural_compat"\n'
    manifest.write_text(name, "utf-8")
    imports = [f'"{LIB}" @nat']
    modules = []
    templates = ["policy"]
    shutil.copyfile(EXAMPLE / "names.mbt", client / "names.mbt")
    if live:
        upstream(base / "tuzi")
        version = release
        moon("add", f"{LIB}@{version}")
        published = (client / ".mooncakes" / LIB / "moon.mod").read_text("utf-8")
        if f'version = "{version}"' not in published or f'name = "{LIB}"' not in published:
            raise ValueError(f"Expected {LIB}@{version}")
        modules.append('"kokic/tuzi@0.5.4"')
        imports.extend(['"kokic/tuzi" @tuzi', '"kokic/tuzi/app/browser/presentation" @pane'])
        templates.extend(["live", "live_wbtest"])
        workspace = "../tuzi"
    else:
        lib = base / "library"
        lib.mkdir()
        for f in [ROOT / "moon.mod", ROOT / "moon.pkg", *ROOT.glob("*.mbt")]:
            if not f.name.endswith(("_test.mbt", "_wbtest.mbt")):
                shutil.copyfile(f, lib / f.name)
        version = re.search(r'^version = "([^"]+)"', (lib / "moon.mod").read_text("utf-8"), re.M)[1]
        shutil.copyfile(EXAMPLE / "listing.mbt", client / "listing.mbt")
        templates.append("local")
        workspace = "../library"
    modules.append(f'"{LIB}@{version}"')
    manifest.write_text(name + "import {\n  " + ",\n  ".join(modules) + ',\n}\npreferred_target = "js"\n', "utf-8")
    (client / "moon.pkg").write_text(
        "import {\n  " + ",\n  ".join(imports) + ',\n}\nsupported_targets = "js"\n'
        'pkgtype(kind: "foreign_library")\n', "utf-8")
    for stem in templates:
        shutil.copyfile(HERE / f"{stem}.mbt.in", client / f"{stem}.mbt")
    moon("work", "init", ".", workspace)
    moon("check", ".", "--target", "js", "--deny-warn")
    if live:
        print(moon("test", ".", "--target", "js", "--release").decode().strip(), flush=True)
    output = moon("build", ".", "--target", "js", "--release", "--deny-warn", "--output-json")
    [entry] = [item for item in map(json.loads, output.splitlines())
               if item.get("package") == "local/natural_compat" and item.get("target_backend") == "js"]
    program = client / "probe.mjs"
    shutil.copyfile(client / entry["path"], program)
    print(f"Checking {LIB}@{version} ({'Mooncakes + Tuzi' if live else 'local'})", flush=True)
    subprocess.run(["node", HERE / "check.mjs", program], check=True, timeout=120, cwd=base)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true", help="fetch pinned Tuzi sources and use Mooncakes")
    parser.add_argument("--release", help="published version for --live (default 0.5.0)")
    args = parser.parse_args()
    if args.release is not None and (not args.live or not re.fullmatch(r"\d+\.\d+\.\d+", args.release)):
        parser.error("use --release X.Y.Z with --live")
    with tempfile.TemporaryDirectory(prefix="nat-browser-") as temp:
        replay(Path(temp), args.live, args.release or "0.5.0")
