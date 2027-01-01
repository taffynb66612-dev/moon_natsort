"""Uneven groups of 1, 2, 5 and 8 copies. Reproduce a million-row CLI check without a data download."""

from argparse import ArgumentParser
from hashlib import sha256
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

TAILS = ("exr", "json", "png", "txt", "xml")
COPIES = (1, 2, 5, 8)


def name(group, n, alias):
    # Every fourth absolute rank is occupied. The ID and then the tail column
    # determine the expected order without inspecting a single string.
    ident, column = divmod(4 * group + 3, len(TAILS))
    stem = f"交付🎬/片段{1_000_000_000 - n // 5 + ident}"
    tail = TAILS[column]
    return (stem + ("\\" + tail.upper() if alias else "/" + tail)).encode()


def generate(source, n):
    # The stride is coprime to each size. The low bit stores the first
    # spelling in each group, even when the output is reversed.
    counts = bytearray(n // 4)
    masks = bytearray(n // 4)
    aliases = 0
    with source.open("wb") as stream:
        stream.write(b"\xef\xbb\xbf")
        for i in range(n):
            block, offset = divmod((65537 * i + 3103) % n, 16)
            group = 4 * block + (0 if offset < 1 else 1 if offset < 3 else 2 if offset < 8 else 3)
            alias = i > n // 4 and i % 79 == 4
            if alias:
                masks[group] |= 1 << counts[group]
                aliases += 1
            counts[group] += 1
            stream.write(name(group, n, alias))
            if i + 1 < n:
                stream.write(b"\r\n")
    if counts != bytearray(COPIES) * (n // 16) or not any(m & 1 for m in masks):
        raise ValueError("invalid permutation or missing first-spelling aliases")
    if not any(m != 0 and m != (1 << c) - 1 for m, c in zip(masks, counts)):
        raise ValueError("no mixed groups")
    return masks, aliases


def verify(output, n, masks, reverse, unique):
    groups = range(n // 4)
    digest = sha256()
    seen = 0
    with output.open("rb") as stream:
        for group in reversed(groups) if reverse else groups:
            for index in range(1 if unique else COPIES[group % len(COPIES)]):
                expected = name(group, n, (masks[group] >> index) & 1) + b"\n"
                actual = stream.readline()
                seen += 1
                if actual != expected:
                    raise ValueError(("first mismatch", seen, group, index, actual[:100], expected))
                digest.update(actual)
        if stream.read(1) or seen != (n // 4 if unique else n):
            raise ValueError(("wrong length", seen))
    return dict(lines=seen, sha256=digest.hexdigest())


def run(program, n):
    with TemporaryDirectory(prefix="natsort ") as tmp:
        source = Path(tmp) / "原始.txt"
        output = Path(tmp) / "输出.txt"
        masks, aliases = generate(source, n)
        result = dict(rows=n, aliases=aliases, groups=n // 4)
        for flags, reverse, unique in [("-i", False, False), ("-riu", True, True)]:
            cmd = [*program, "--path-aware", flags]
            with output.open("wb") as out:
                p = subprocess.run([*cmd, str(source)], stdout=out, stderr=subprocess.PIPE, timeout=240)
            if p.returncode != 0 or p.stderr:
                raise ValueError((flags, p.returncode, p.stderr[:160]))
            result[flags] = verify(output, n, masks, reverse, unique)
            # Expect the first repeated key at line 3, after one singleton.
            p = subprocess.run([*program, "--path-aware", "-riuc" if unique else "-iuc", str(output)],
                               capture_output=True, timeout=240)
            want = (0, b"", b"") if unique else (1, b"", b"natsort: line 3: duplicate\n")
            if (p.returncode, p.stdout, p.stderr) != want:
                raise ValueError(("check", p.returncode, p.stdout[:80], p.stderr[:160]))
        return result


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--cli", type=Path)
    group.add_argument("--wasm", type=Path)
    group.add_argument("--target", choices=("native", "wasm", "both"),
                       help="build the CLI in the source checkout")
    parser.add_argument("--rows", type=int, choices=[10000, 100000, 1000000], default=10000)
    args = parser.parse_args()
    if args.target:
        from replay_cli import built
        reference = None
        for backend in (["wasm", "native"] if args.target == "both" else [args.target]):
            checked = run(built(backend), args.rows)
            if reference is not None and checked != reference:
                raise ValueError("backends disagree")
            print(backend, json.dumps(checked))
            reference = checked
    else:
        command = [str(args.cli.resolve())] if args.cli else ["moonrun", str(args.wasm.resolve())]
        print(json.dumps(run(command, args.rows), indent=2))
