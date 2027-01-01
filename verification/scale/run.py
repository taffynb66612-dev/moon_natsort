"""Paired native process measurements. No time or memory thresholds."""

import argparse
import csv
from contextlib import contextmanager
from hashlib import sha256
import json
from math import isfinite
import os
from pathlib import Path
import platform
import shutil
from statistics import median
import subprocess
import sys
from tempfile import TemporaryDirectory
import threading
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MODULE = 'taffynb66612-dev/moon_natsort'
PUBLIC = '0.5.0'
ARCHIVE = '40f4c9494c13a2e340719bed531288a70ba11fbe42a456d815da972990b3ae95'
# Frozen labels and digests for the original seven-case, 168-process series.
# Only the archived build may use that shorter schedule.
FIRST_CASES = ('captions', 'diverse', 'nested', 'collision', 'over-budget', 'sparse', 'two-fields')
FIRST_PROBE = '58ed1f0cbc120bc6934cbb13b4505a75ff911b3d6e5890f95ae8d6bbaf088e92'
FIRST_BUILD = 'fa59d484711ff9febf81feb7d38fe61b99d9522a7f68a876331cc2c1f368ac9d'
SECOND_CASES = FIRST_CASES + ('many-copies', 'late-tail')
SECOND_PROBE = '1947ed814aec7dce5a934381be9a56eae28d5d80a8a20e549cc0466bef020922'
SECOND_BUILD = 'f72ba5aa221c112877042e61f34342db42721307866f030166a313567b135127'
CASES = SECOND_CASES + ('first-tail', 'middle-tail', 'rare-tails', 'mixed-tails')
RELEASE_SOURCES = 'ab3d234894573866bba65ff70dbda9afd84f7db05e2041bb28cd1a61ba8ed8ac'
# Bind the selected reference to both the published bytes and the inputs
# to the compiler. Keep 0.5.0 the default for existing commands and reports.
REFERENCES = {
    PUBLIC: (ARCHIVE, RELEASE_SOURCES),
    '0.6.0': ('ddbbddaffc00a2b60505d49627049c7e643e29765a98c4dc7f236c713726fb84',
              '2dd7216a87803a7715bc77a9d556709731353a332c376edde8352a23960a88e9'),
}
ROUNDS = 6
PROBE = (HERE / 'probe/moon.pkg', HERE / 'probe/main.mbt')
COLUMNS = ['case', 'rows', 'pair', 'position', 'version', 'sort_ms', 'prepared_bytes', 'peak_bytes']


def schedule(cases=CASES, baseline=PUBLIC):
    for n in (100000, 1000000):
        for case in cases:
            for pair in range(ROUNDS):
                order = ('checkout', baseline) if pair % 2 else (baseline, 'checkout')
                for pos, version in enumerate(order, 1):
                    yield case, n, pair + 1, pos, version


def production(path):
    return [path / 'moon.mod', path / 'moon.pkg'] + sorted(
        p for p in path.glob('*.mbt') if not p.name.endswith(('_test.mbt', '_wbtest.mbt'))
    )


def fingerprint(paths):
    return sha256(b''.join(p.name.encode() + b'\0' + sha256(p.read_bytes()).digest()
                           for p in paths)).hexdigest()


def installed_archive(base, baseline):
    client = base / 'client'
    client.mkdir()
    (client / 'moon.mod').write_bytes(b'name = "local/attachment_check"\n')
    home = base / 'empty-home'
    home.mkdir()
    subprocess.run(['moon', 'add', f'{MODULE}@{baseline}'], cwd=client,
                   env=dict(os.environ, MOON_HOME=str(home)), check=True)
    archive, = (home / 'registry/cache').rglob(baseline + '.zip')
    return archive


def artifact(root, probe, messages):
    # Linux builds can have an .exe suffix too. Only the compiler knows
    # the output name, and a stale binary may still be present beside it.
    entries = [json.loads(line) for line in messages.splitlines() if line.strip()]
    paths = [Path(item['path']).resolve() for item in entries
             if item.get('$message_type') == 'artifact'
             and item.get('target_backend') == 'native'
             and item.get('package') == f'{MODULE}/{probe}']
    if (len(paths) != 1 or not paths[0].is_file()
            or not paths[0].is_relative_to((root / '_build').resolve())):
        raise ValueError(f'Expected one native build artifact for {probe}')
    return paths[0]


def build(root, probe):
    output = subprocess.check_output(
        ['moon', 'build', probe, '--target', 'native', '--release',
         '--output-json', '--deny-warn', '-j', '2'], cwd=root, encoding='utf-8')
    return artifact(root, probe, output)


def binaries(base, archive, baseline=PUBLIC):
    # Neither version can reuse artifacts from the other or from the working tree.
    if archive is None:
        archive = installed_archive(base, baseline)
    expected_zip, expected_sources = REFERENCES[baseline]
    if sha256(archive.read_bytes()).hexdigest() != expected_zip:
        raise ValueError(f'Expected the exact Mooncakes {baseline} ZIP')
    with ZipFile(archive) as package:
        package.extractall(base / baseline)
    if fingerprint(production(base / baseline)) != expected_sources:
        raise ValueError('Unexpected production sources')
    candidate = base / 'checkout'
    candidate.mkdir()
    for path in production(ROOT):
        shutil.copyfile(path, candidate / path.name)
    versions = {}
    for version in (baseline, 'checkout'):
        folder = base / version
        (folder / 'probe').mkdir()
        for path in PROBE:
            shutil.copyfile(path, folder / 'probe' / path.name)
        versions[version] = build(folder, 'probe')
    return versions


@contextmanager
def peak_counter():
    """Read a live child's resident high-water mark in bytes."""
    if sys.platform == 'linux':
        def peak(pid):
            for line in Path(f'/proc/{pid}/status').read_text().splitlines():
                if line.startswith('VmHWM:') and line.endswith(' kB'):
                    return int(line.split()[1]) * 1024
            raise ValueError('VmHWM unavailable')
        yield peak
        return
    if os.name != 'nt':
        raise SystemExit('Peak measurement requires Windows or Linux')
    script = """$ErrorActionPreference = 'Stop'
while ($null -ne ($row = [Console]::ReadLine())) {
    $p = [System.Diagnostics.Process]::GetProcessById([int]$row)
    try { [Console]::WriteLine($p.PeakWorkingSet64) } finally { $p.Dispose() }
}"""
    shell = shutil.which('pwsh') or 'powershell.exe'
    with subprocess.Popen([shell, '-NoLogo', '-NonInteractive', '-NoProfile', '-Command', script],
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True) as counter:
        def peak(pid):
            print(pid, file=counter.stdin, flush=True)
            return int(counter.stdout.readline())
        try:
            yield peak
        finally:
            counter.stdin.close()


def one(binary, case, n, peak):
    """One process per sort. The child verifies every row after the second barrier."""
    with subprocess.Popen([str(binary), case, str(n)], text=True,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
        timer = threading.Timer(150, proc.kill)
        timer.start()
        try:
            if proc.stdout.readline().strip() != 'prepared':
                raise ValueError('Missing input marker')
            before = peak(proc.pid)
            print('next', file=proc.stdin, flush=True)
            line = proc.stdout.readline().split()
            if len(line) != 2 or line[0] != 'sorted':
                raise ValueError(f'Bad timing marker: {line!r}')
            after = peak(proc.pid)
            print('next', file=proc.stdin, flush=True)
            if proc.stdout.read().splitlines() != [f'verified {case} {n}'] or proc.wait() != 0:
                raise ValueError('Verification failed')
            ms = float(line[1])
            if not (isfinite(ms) and ms >= 0 and 0 < before <= after):
                raise ValueError('Invalid timing or non-monotonic high-water marks')
            return ms, before, after
        finally:
            if proc.poll() is None:
                proc.kill()
            timer.cancel()


def capture(folder, archive, baseline=PUBLIC):
    folder.mkdir(parents=True, exist_ok=False)
    with TemporaryDirectory(prefix='natsort-scale-') as tmp:
        base = Path(tmp)
        programs = binaries(base, archive, baseline)
        tools = subprocess.check_output(['moon', 'version', '--all'], encoding='utf-8')
        details = dict(platform=platform.system(), os_version=platform.release(),
                       machine=platform.machine(), toolchain=[x.split(')')[0] + ')'
                       for x in tools.splitlines() if ')' in x],
                       release_zip=REFERENCES[baseline][0],
                       release_sources=fingerprint(production(base / baseline)),
                       checkout_sources=fingerprint(production(base / 'checkout')),
                       probe=fingerprint(PROBE))
        (folder / 'environment.json').write_bytes((json.dumps(details, indent=2) + '\n').encode())
        with (folder / 'trials.csv').open('w', newline='', encoding='utf-8') as stream, peak_counter() as peak:
            writer = csv.writer(stream, lineterminator='\n')
            writer.writerow(COLUMNS)
            for case, n, pair, position, version in schedule(baseline=baseline):
                values = one(programs[version], case, n, peak)
                writer.writerow([case, n, pair, position, version, *values])
                stream.flush()
                print(n, case, pair, version, f'{values[0]:.2f} ms', values[2], 'bytes', flush=True)


def summarize(folder, baseline=PUBLIC):
    env = json.loads((folder / 'environment.json').read_text('utf-8'))
    if (env['release_zip'], env['release_sources']) != REFERENCES[baseline]:
        raise ValueError('Unexpected release archive or library sources')
    if env['probe'] == fingerprint(PROBE):
        cases = CASES
    elif baseline == PUBLIC and env['probe'] == FIRST_PROBE and env['checkout_sources'] == FIRST_BUILD:
        cases = FIRST_CASES
    elif baseline == PUBLIC and env['probe'] == SECOND_PROBE and env['checkout_sources'] == SECOND_BUILD:
        cases = SECOND_CASES
    else:
        raise ValueError('Unknown measurement program or archived build')
    records = {}
    with (folder / 'trials.csv').open(newline='', encoding='utf-8') as stream:
        reader = csv.reader(stream)
        if next(reader) != COLUMNS:
            raise ValueError('Unexpected trial schema')
        for expected in schedule(cases, baseline):
            row = next(reader, [])
            if len(row) != len(COLUMNS) or row[:5] != list(map(str, expected)):
                raise ValueError(f'Missing or unexpected trial at {expected}')
            case, n, _, _, version = expected
            ms, before, after = float(row[5]), int(row[6]), int(row[7])
            if not (isfinite(ms) and ms > 0 and 0 < before <= after):
                raise ValueError(f'Invalid sample at {expected}')
            records.setdefault((n, case), {}).setdefault(version, []).append((ms, before, after))
        if next(reader, None) is not None:
            raise ValueError('Unexpected extra samples')
    title = '0.5' if baseline == PUBLIC else baseline
    lines = [f'| Rows | Case | {title} ms | New ms | Ratio | Wins | {title} MiB | New MiB |',
             '| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |']
    for (n, case), versions in records.items():
        old, new = versions[baseline], versions['checkout']
        wins = sum(a[0] > b[0] for a, b in zip(old, new))
        t0, t1 = (median(x[0] for x in group) for group in (old, new))
        m0, m1 = (median(x[2] for x in group) / 2**20 for group in (old, new))
        lines.append(f'| {n:,} | {case} | {t0:.2f} | {t1:.2f} | {t0/t1:.2f}× | '
                     f'{wins}/{ROUNDS} | {m0:.2f} | {m1:.2f} |')
    return '\n'.join(lines) + '\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--smoke', action='store_true', help='verify all 10k lists without a download')
    mode.add_argument('--capture', type=Path, help='run all pairs into a new folder')
    mode.add_argument('--check', type=Path, help='validate an existing report offline')
    parser.add_argument('--archive', type=Path, help='supply the original ZIP instead of using moon add')
    parser.add_argument('--baseline', choices=REFERENCES,
                        help='pinned reference for --capture and --check (default: 0.5.0)')
    args = parser.parse_args()
    if args.baseline and args.smoke:
        parser.error('--baseline requires --capture or --check')
    baseline = args.baseline or PUBLIC
    if args.archive and not args.capture:
        parser.error('--archive requires --capture')
    if args.smoke:
        binary = build(ROOT, 'verification/scale/probe')
        with peak_counter() as peak:
            for case in CASES:
                one(binary, case, 10000, peak)
                print('Verified', case, 10000)
        return
    folder = args.capture or args.check
    if args.capture:
        capture(folder, args.archive, baseline)
    summary = summarize(folder, baseline)
    report = folder / 'results.md'
    if args.capture:
        report.write_bytes(summary.encode('utf-8'))
    elif report.read_text('utf-8') != summary:
        raise ValueError('Recorded medians differ from the raw trials')
    print(summary)


if __name__ == '__main__':
    main()
