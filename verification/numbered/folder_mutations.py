"""Check that the folder tests catch seven specific faults in a temporary copy."""

from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
VARIANTS = (
    ("omit right-to-left sweep", "cover[i - 1] = cover[i - 1].max(cover[i].min(adjacent[i]))",
     "cover[i - 1] = cover[i - 1]"),
    ("omit left-to-right sweep", "cover[i] = cover[i].max(cover[i - 1].min(adjacent[i]))",
     "cover[i] = cover[i]"),
    ("ignore prefix cap", "cover[i].max(cover[i - 1].min(adjacent[i]))",
     "cover[i].max(cover[i - 1])"),
    ("include boundary", "adjacent[end] > cut", "adjacent[end] >= cut"),
    ("shortlex sort", "a.0.lexical_compare(b.0)", "a.0.compare(b.0)"),
    ("count identical copies", "if distinct >= 2 {", "if end - i >= 2 {"),
    ("take latest line", "first = first.min(rows[end].1)", "first = first.max(rows[end].1)"),
)


def run(folder, label, *, control=None):
    proc = subprocess.run(
        ["moon", "test", ".", "--target", "wasm", "-j", "2", "--filter", "folders:*"],
        cwd=folder, capture_output=True, timeout=240)
    output = (proc.stdout + proc.stderr).decode("utf-8", errors="replace")
    match = re.search(r"Total tests: (\d+), passed: (\d+), failed: (\d+)", output)
    if not match:
        raise RuntimeError(f"{label} did not complete the tests\n{output[-800:]}")
    total, passed, failed = map(int, match.groups())
    if total < 14 or total != passed + failed:
        raise RuntimeError(f"Unexpected test inventory for {label}")
    if control is None:
        if proc.returncode or failed:
            raise RuntimeError(f"{label} must pass before evaluating mutations\n{output[-800:]}")
    else:
        # A compilation error, missing tests, timeout or crash is not a detection.
        hit = any("folders:" in line and "FAILED:" in line for line in output.splitlines())
        if proc.returncode == 0 or total != control or not failed or not hit:
            raise RuntimeError(f"Expected an assertion failure for {label}\n{output[:800]}")
    print(label, match[0])
    return total


def main():
    with TemporaryDirectory(prefix="folder-comparison-") as tmp:
        folder = Path(tmp)
        for path in [ROOT / "moon.mod", ROOT / "moon.pkg", *ROOT.glob("*.mbt")]:
            shutil.copyfile(path, folder / path.name)
        source = folder / "folders.mbt"
        original = source.read_text("utf-8")
        count = run(folder, "original")
        for label, old, new in VARIANTS:
            if original.count(old) != 1:
                raise ValueError(f"Recheck {label} against the updated source")
            source.write_bytes(original.replace(old, new).encode())
            run(folder, label, control=count)
        source.write_bytes(original.encode())
        if run(folder, "restored") != count:
            raise ValueError("Test count changed in the clean rerun")
    print("All seven mutations triggered existing assertions in isolated copies.")


if __name__ == "__main__":
    main()
