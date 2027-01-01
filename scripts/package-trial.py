"""Build the downloadable, stand-alone Mooncakes consumer. No compiled artifacts."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo
import argparse
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "examples/order_trial"
DEST = ROOT / "_build/site/moon_natsort-trial.zip"
VERSION = "0.7.0"


def files():
    mod = f'''name = "demo/order_trial"

import {{
  "taffynb66612-dev/moon_natsort@{VERSION}",
}}
'''
    return {
        "moon.mod": mod.encode(),
        "moon.pkg": SOURCE.joinpath("moon.pkg").read_bytes().rstrip()
        + b'\n\npkgtype(kind: "executable")\n',
        "main.mbt": SOURCE.joinpath("main.mbt.in").read_bytes(),
        "trial.mbt": SOURCE.joinpath("trial.mbt").read_bytes(),
        "trial_wbtest.mbt": SOURCE.joinpath("trial_wbtest.mbt").read_bytes(),
        "README.md": SOURCE.joinpath("README.md").read_bytes(),
        "LICENSE": ROOT.joinpath("LICENSE").read_bytes(),
    }


def package():
    entries = files()
    DEST.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(DEST, "w") as archive:
        for name, payload in sorted(entries.items()):
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, payload, compress_type=ZIP_DEFLATED)
    print(f"Trial kit for {VERSION} {sha256(DEST.read_bytes()).hexdigest()}")


def verify():
    # Check the bytes shipped with Pages. The isolated workspace uses this
    # checkout, so PR checks need no registry access or publishing credentials.
    expected = files()
    with tempfile.TemporaryDirectory(prefix="trial-kit-") as temp:
        root = Path(temp)
        home = root / "home"
        home.mkdir()
        app = root / "sample"
        with ZipFile(DEST) as archive:
            if archive.namelist() != sorted(expected):
                raise ValueError("Unexpected trial kit inventory")
            if any(archive.read(n) != b for n, b in expected.items()):
                raise ValueError("Trial kit differs from the example")
            archive.extractall(app)
        lib = root / "lib"
        lib.mkdir()
        for p in [ROOT / "moon.mod", ROOT / "moon.pkg", *ROOT.glob("*.mbt")]:
            (lib / p.name).write_bytes(p.read_bytes())

        def moon(*args):
            return subprocess.check_output(
                ["moon", *args], cwd=app, env={**os.environ, "MOON_HOME": str(home)}
            ).decode().splitlines()

        moon("work", "init", ".", "../lib")
        moon("check", "--deny-warn", "--target", "all")
        moon("test", ".", "--target", "wasm,js")
        expected_rows = [
            "1 <- 1  cam1-10.jpg", "2 <- 2  cam1-11.jpg",
            "3 <- 5  cam2-10.jpg", "4 <- 6  cam2-11.jpg",
            "5 <- 3  cam10-1.jpg", "6 <- 4  cam10-2.jpg",
        ]
        for target in ("wasm", "js"):
            if moon("run", ".", "--target", target) != expected_rows:
                raise ValueError(f"Trial kit output changed on {target}")
        print("Extracted kit passed on Wasm and JS against the checkout")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--verify", action="store_true")
    if parser.parse_args().verify:
        verify()
    else:
        package()
