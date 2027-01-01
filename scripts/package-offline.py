"""Package the five HTML tools deterministically from an already built site."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

BUILD = Path(__file__).resolve().parents[1] / "_build"
SITE = BUILD / "site"
DEST = SITE / "moon_natsort-offline.zip"


def bundled(name):
    # The marker changes navigation only. Keep the published inline engine,
    # worker, notices, sample data and UI byte-for-byte.
    html = (SITE / name).read_bytes()
    marker = b'<html lang="zh-CN">'
    if html.count(marker) != 1:
        raise ValueError(f"Unexpected root in {name}")
    return html.replace(marker, b'<html lang="zh-CN" data-suite>')


def package():
    files = {
        "index.html": (BUILD / "offline-lab.html").read_bytes(),
        "START.txt": Path(__file__).with_name("offline-guide.txt").read_bytes(),
        "licenses.txt": (SITE / "licenses.txt").read_bytes(),
    }
    for name in ("benchmark.html", "delivery.html", "sequence.html", "trial.html"):
        files[name] = bundled(name)
    files["SHA256SUMS"] = "".join(
        f"{sha256(files[name]).hexdigest()}  {name}\n" for name in sorted(files)
    ).encode()
    with ZipFile(DEST, "w") as archive:
        for name in sorted(files):
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, files[name], compress_type=ZIP_DEFLATED)
    with ZipFile(DEST) as archive:
        if archive.namelist() != sorted(files) or any(archive.read(n) != b for n, b in files.items()):
            raise ValueError("Unexpected files or bytes in the offline kit")
    digest = sha256(DEST.read_bytes()).hexdigest()
    (SITE / (DEST.name + ".sha256")).write_bytes(f"{digest}  {DEST.name}\n".encode())
    print(f"Verified {len(files)} offline files, SHA-256 {digest}")


if __name__ == "__main__":
    package()
