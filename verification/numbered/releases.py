"""Compare published releases in independent projects, or replay the evidence offline."""

import argparse
import csv
from decimal import Decimal
from hashlib import sha256
import os
from pathlib import Path
import re
from statistics import median
import subprocess
from tempfile import TemporaryDirectory
from time import perf_counter_ns
from zipfile import ZipFile

from check import CATALOGS, ROOT, confirm, encode

HERE = Path(__file__).resolve().parent
MODULE = "taffynb66612-dev/moon_natsort"
ARCHIVES = {
    "0.3.0": "ac0799d40dd647f2b6e9094cc4e38a291ad2ba1edb99232cc09946250b5a91a0",
    "0.4.0": "6f88078d594dbe686646b6aa97ffc7dc405eec1813f91fa04f975637a58ce6eb",
}
CANDIDATE = ("0.4.0", "checkout")
TARGETS = ("native", "wasm", "wasm-gc", "js")
CASES = {c.name: c.count for c in CATALOGS}
CASES.update(mixed=10000, exception=10000, excess=10000, irregular=10000)
LAYOUT_CASES = dict(CASES)
LAYOUT_CASES.update(dict.fromkeys(("pairs", "pairs-ordered", "quartet", "fifth", "diverse"), 10000))


def cases_for(pair):
    return LAYOUT_CASES if pair == CANDIDATE else CASES


HEADER = ["target", "case", "rows", "round", "position", "release", "ms"]
ROUNDS = 8
CLIENT = r"""///|
fn main {
  let dump = @env.args().contains("--dump")
  for (label, n) in [CASES_HERE] {
    let (input, expected) = corpus(n, label)
    if dump {
      println(input.join("\n"))
      println(expected.join("\n"))
      continue
    }
    let before = input.copy()
    for trial in 0..<3 {
      let start = @bench.monotonic_clock_start()
      let result = @nat.sorted(input)
      let ms = @bench.monotonic_clock_end(start) / 1000.0
      guard! result == expected && input == before
      if trial == 2 {
        println("\{label},\{n},\{ms}")
      }
    }
  }
}
"""


def reference(cases=CASES):
    """Check every exported input and rank against independently built byte strings."""
    catalogs = {c.name: confirm(c, False) for c in CATALOGS}
    result = bytearray()
    for label, n in cases.items():
        if label in catalogs:
            ranked = catalogs[label]
        elif label in ("pairs", "pairs-ordered", "quartet", "fifth", "diverse"):
            suffixes = ["exr", "json"] if label.startswith("pairs") else ["exr", "json", "png", "txt"]
            if label == "diverse":
                suffixes.append("xml")
            ranked = [f"clip{i}.{ext}" for i in range(n // len(suffixes)) for ext in suffixes]
            if label == "fifth":
                ranked[-1] = "z0"
        elif label == "irregular":
            ranked = [f"a{i}/frame1" if i < n // 2 else f"d{i}/raw" for i in range(n)]
        else:
            ranked = [f"dir{i // 100}/file{i % 100}.txt" for i in range(n)]
            if label == "exception":
                ranked[-1] = "z-end"
            if label == "excess":
                ranked[:400] = [f".note{i}.md" for i in range(400)]
        shuffled = [ranked[(i * 7919 + 37) % n] for i in range(n)]
        if label == "pairs-ordered":
            shuffled = ranked.copy()
        if label in ("exception", "fifth"):
            j = shuffled.index(ranked[-1])
            shuffled[j], shuffled[-2] = shuffled[-2], shuffled[j]
        if len(set(shuffled)) != n:
            raise ValueError(f"Not a permutation: {label}")
        result.extend(encode(shuffled))
        result.extend(encode(ranked))
    return bytes(result)


class Client:
    """Only the module version changes. Each registry install has a new MOON_HOME."""

    def __init__(self, base, version=None, cases=CASES):
        self.cases = cases
        self.path = base / (version or "checkout")
        self.path.mkdir()
        self.env = os.environ.copy()
        manifest = self.path / "moon.mod"
        manifest.write_text('name = "demo/compare"\n', encoding="utf-8")
        if version is None:
            local = re.search(r'^version = "(.*?)"', (ROOT / "moon.mod").read_text("utf-8"), re.M)
            with manifest.open("a", encoding="utf-8") as stream:
                stream.write(f'import {{ "{MODULE}@{local[1]}", }}\n')
            self.moon("work", "init", ".", str(ROOT))
        else:
            home = base / ("empty-" + version)
            home.mkdir()
            self.env["MOON_HOME"] = str(home)
            self.moon("add", f"{MODULE}@{version}")
            package = self.path / ".mooncakes" / MODULE
            if (f'"{MODULE}@{version}"' not in manifest.read_text("utf-8")
                    or f'version = "{version}"' not in (package / "moon.mod").read_text("utf-8")):
                raise ValueError(f"Unexpected resolution for {version}")
            archive, = (home / "registry/cache").rglob(version + ".zip")
            digest = sha256(archive.read_bytes()).hexdigest()
            if digest != ARCHIVES[version]:
                raise ValueError(f"Unexpected Mooncakes ZIP for {version}: {digest}")
            self.archive = archive
            print(version, "SHA-256", digest, flush=True)
        (self.path / "moon.pkg").write_text(
            f'import {{ "{MODULE}" @nat, "moonbitlang/core/env", "moonbitlang/core/bench", }}\n'
            'pkgtype(kind: "executable")\n', encoding="utf-8")
        inputs = ", ".join(f'("{k}", {v})' for k, v in cases.items())
        (self.path / "main.mbt").write_text(CLIENT.replace("CASES_HERE", inputs), encoding="utf-8")
        # Copy the data generator alone. No comparator or sort implementation is copied.
        (self.path / "corpus.mbt").write_bytes((HERE / "trials/corpus.mbt").read_bytes())
        self.moon("check", "--target", "all", "--deny-warn")

    def moon(self, *args):
        result = subprocess.run(["moon", *args], cwd=self.path, env=self.env,
                                capture_output=True, timeout=900)
        if result.returncode:
            raise RuntimeError(result.stderr.decode("utf-8", errors="replace")[-1800:])
        return result.stdout.replace(b"\r\n", b"\n")

    def run(self, target, *options):
        return self.moon("run", ".", "--release", "--target", target, "-j", "2", "--", *options)

    def check_data(self, target, expected):
        if self.run(target, "--dump") != expected:
            raise ValueError(f"Input or reference mismatch on {target}")

    def measure(self, target):
        values = list(csv.reader(self.run(target).decode("ascii").splitlines()))
        if [(key, int(n)) for key, n, _ in values] != list(self.cases.items()):
            raise ValueError("Missing or unexpected cases")
        return [(label, int(n), duration(raw)) for label, n, raw in values]


def duration(raw):
    ms = Decimal(raw)
    if not ms.is_finite() or ms < 0:
        raise ValueError(f"Invalid duration: {raw}")
    return ms


def schedule(targets, pair=ARCHIVES):
    for target in targets:
        for i in range(ROUNDS):
            versions = list(pair)
            if i % 2:
                versions.reverse()
            for slot, version in enumerate(versions, 1):
                yield target, i + 1, slot, version


def native_cli(root, version):
    """Compile the command in the verified ZIP, not the CLI in the current checkout."""
    client = Client(root, version)
    target = root / ("src-" + version)
    with ZipFile(client.archive) as package:
        package.extractall(target)
    subprocess.run(["moon", "build", "cmd/main", "--target", "native", "--release", "-j", "2"],
                   cwd=target, check=True, timeout=900, stdout=subprocess.PIPE)
    folder = target / "_build/native/release/build/cmd/main"
    binary, = [p for p in (folder / "main.exe", folder / "main") if p.is_file()]
    return binary


def measure_commands(root):
    """Include process startup, input and output. Verify all bytes after timing."""
    programs = {v: native_cli(root, v) for v in ARCHIVES}
    lines = reference().splitlines(keepends=True)
    start = 0
    rows = []
    for label, count in CASES.items():
        data = b"".join(lines[start:start + count])
        expected = b"".join(lines[start + count:start + 2 * count])
        start += 2 * count
        for i in range(ROUNDS + 2):
            order = list(ARCHIVES)
            if i % 2:
                order.reverse()
            for slot, version in enumerate(order, 1):
                command = [programs[version]]
                tick = perf_counter_ns()
                process = subprocess.run(command, input=data, capture_output=True, timeout=90)
                elapsed = perf_counter_ns() - tick
                if (process.returncode or process.stderr or
                        process.stdout.replace(b"\r\n", b"\n") != expected):
                    raise RuntimeError(f"CLI output mismatch: {label} {version}")
                if i >= 2:
                    rows.append(["cli", label, count, i - 1, slot, version, elapsed / 1_000_000])
        print(label, "both CLI outputs checked on every round", flush=True)
    return rows


def expected_order(targets, pair=ARCHIVES):
    if targets == ("cli",):
        # Complete all paired process measurements for a case before switching inputs.
        for case, n in CASES.items():
            for target, number, slot, version in schedule(targets):
                yield target, case, str(n), str(number), str(slot), version
    else:
        # One library client process measures all cases in this order.
        for target, number, slot, version in schedule(targets, pair):
            for case, n in cases_for(pair).items():
                yield target, case, str(n), str(number), str(slot), version


def record(targets, output, pair=ARCHIVES):
    if output.exists():
        raise FileExistsError(f"Choose a new path: {output}")
    with TemporaryDirectory(prefix="natsort-versions-") as tmp:
        root = Path(tmp)
        rows = measure_commands(root) if targets == ("cli",) else measure_library(root, targets, pair)
    with output.open("x", encoding="ascii", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(HEADER)
        writer.writerows(rows)
    print(table(output, targets, pair))


def measure_library(root, targets, pair=ARCHIVES):
    cases = cases_for(pair)
    clients = {v: Client(root, None if v == "checkout" else v, cases) for v in pair}
    expected = reference(cases)
    rows = []
    for target in targets:
        for client in clients.values():
            client.check_data(target, expected)
        for _, number, slot, version in schedule([target], pair):
            for case, n, ms in clients[version].measure(target):
                rows.append([target, case, n, number, slot, version, ms])
            print(target, number, slot, version, len(cases), "results checked", flush=True)
    return rows


def table(source, targets, pair=ARCHIVES):
    """Require all trials, the alternating order and the exact pair of versions."""
    base, candidate = pair
    result = [f"| Target | Case | Rows | {base} ms | {candidate} ms | Old / new | Faster rounds |",
              "| --- | --- | ---: | ---: | ---: | ---: | ---: |"]
    with source.open(encoding="ascii", newline="") as stream:
        reader = csv.reader(stream)
        if next(reader) != HEADER:
            raise ValueError("Invalid header")
        samples = {}
        for expected in expected_order(targets, pair):
            row = next(reader, [])
            if len(row) != len(HEADER) or tuple(row[:-1]) != expected:
                raise ValueError(f"Expected sample {expected}, got {row}")
            target, case, _, _, _, version = expected
            samples.setdefault((target, case, version), []).append(duration(row[-1]))
        if next(reader, None) is not None:
            raise ValueError("Unexpected trailing samples")
    for target in targets:
        for case, n in cases_for(pair).items():
            old, new = (samples[target, case, v] for v in pair)
            a, b = median(old), median(new)
            faster = sum(y < x for x, y in zip(old, new))
            factor = f"{a / b:.2f}x" if b else "below resolution"
            result.append(f"| {target} | {case} | {n} | {a:.3f} | {b:.3f} | "
                          f"{factor} | {faster}/{ROUNDS} |")
    return "\n".join(result)


def check():
    for name, targets, pair, document in [
        ("releases.csv", TARGETS, ARCHIVES, "RELEASES.md"),
        ("releases-cli.csv", ("cli",), ARCHIVES, "RELEASES.md"),
        ("layouts.csv", TARGETS, CANDIDATE, "LAYOUTS.md"),
    ]:
        readme = (HERE / document).read_text("utf-8")
        if any(ARCHIVES[v] not in readme for v in pair if v != "checkout"):
            raise ValueError("Package checksums disagree")
        csv_path = HERE / name
        summary = table(csv_path, targets, pair)
        csv_digest = sha256(csv_path.read_bytes().replace(b"\r\n", b"\n")).hexdigest()
        if summary not in readme or csv_digest not in readme:
            raise ValueError(f"Recorded values disagree: {name}")
        print(summary)
    with TemporaryDirectory(prefix="natsort-replay-") as tmp:
        local = Client(Path(tmp), cases=LAYOUT_CASES)
        local.check_data("wasm", reference(LAYOUT_CASES))
        local.measure("wasm")
    print("Offline consumer, ranks, 1,088 library and 96 CLI samples verified. No timing threshold.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="verify recorded results offline")
    mode.add_argument("--live", choices=(*TARGETS, "all", "cli"),
                      help="compare one backend, all four library targets, or full Native CLI processes")
    parser.add_argument("--checkout", action="store_true",
                        help="compare the current library to the published 0.4.0 instead")
    parser.add_argument("--out", type=Path, help="a new CSV path for the live comparison")
    args = parser.parse_args()
    if args.checkout and (args.check or args.live == "cli"):
        parser.error("--checkout requires --live with a library target")
    if args.check:
        if args.out:
            parser.error("--out requires --live")
        check()
    elif not args.out:
        parser.error("--live requires --out")
    else:
        record(TARGETS if args.live == "all" else (args.live,), args.out,
               CANDIDATE if args.checkout else ARCHIVES)


if __name__ == "__main__":
    main()
