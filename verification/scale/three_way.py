"""Direct Native comparison of Mooncakes 0.6.0, study 4 and one checkout.

No arguments checks the archived observations offline. Use --capture DIR on
a full clone to repeat the experiment with the current production sources.
"""
import argparse
import csv
from hashlib import sha256
import json
from math import isfinite
from pathlib import Path
import platform
import shutil
from statistics import median
import subprocess
from tempfile import TemporaryDirectory

from recorded import ORIGIN, SERIES, git
from run import (COLUMNS, HERE, PROBE, REFERENCES, ROOT, binaries, build,
                 fingerprint, one, peak_counter, production)

PREVIOUS = ORIGIN['repair'][0]
RELEASE, OLD, CURRENT = VERSIONS = ('0.6.0', PREVIOUS[:7], 'checkout')
CASES = ('many-copies', 'mixed-tails', 'diverse', 'captions', 'nested', 'rare-tails', 'sparse')
ROWS = 1_000_000
BLOCKS = 4
SAVED = HERE / 'three-way'
SAVED_BUILD = 'baf42c7ebf72fbdb3b1de75c3389422fc95b7614b432b95c95829c71cd8314e2'
SAVED_DIGEST = '214528758f12b0d77f33afb92861c25befa450fd307152e98d06362c4813aa81'


def schedule():
    """For each input use every permutation twice, four starts per version."""
    for case in CASES:
        for block in range(BLOCKS):
            order = VERSIONS if block % 2 == 0 else VERSIONS[::-1]
            for offset in range(3):
                for pos, version in enumerate(order[offset:] + order[:offset], 1):
                    yield case, ROWS, 3 * block + offset + 1, pos, version


def identities(current):
    return {RELEASE: REFERENCES[RELEASE][1], OLD: SERIES['repair'].build, CURRENT: current}


def previous_build(root):
    """Copy just the pinned library files from Git. No worktree switches."""
    prior = root / OLD
    prior.mkdir()
    names = git('ls-tree', '-z', '--name-only', PREVIOUS).decode('utf-8').split('\0')
    for name in names:
        if name in ('moon.mod', 'moon.pkg') or (
                name.endswith('.mbt') and not name.endswith(('_test.mbt', '_wbtest.mbt'))):
            (prior / name).write_bytes(git('show', f'{PREVIOUS}:{name}'))
    if fingerprint(production(prior)) != SERIES['repair'].build:
        raise ValueError('Study 4 source mismatch')
    (prior / 'probe').mkdir()
    for path in PROBE:
        shutil.copyfile(path, prior / 'probe' / path.name)
    return build(prior, 'probe')


def capture(dest, archive):
    if fingerprint(PROBE) != SERIES['repair'].probe:
        raise ValueError('Use the original measurement driver')
    dest.mkdir(parents=True, exist_ok=False)
    with TemporaryDirectory(prefix='natsort-compare-') as tmp:
        root = Path(tmp)
        programs = binaries(root, archive, RELEASE)
        programs[OLD] = previous_build(root)
        tools = subprocess.check_output(['moon', 'version', '--all'], encoding='utf-8')
        details = dict(platform=platform.platform(), machine=platform.machine(),
                       probe=fingerprint(PROBE), versions=VERSIONS, repeat=BLOCKS,
                       rows=ROWS, cases=CASES, toolchain=[x.split(')')[0] + ')'
                       for x in tools.splitlines() if ')' in x],
                       builds=identities(fingerprint(production(root / CURRENT))))
        (dest / 'environment.json').write_bytes((json.dumps(details, indent=2) + '\n').encode())
        with (dest / 'trials.csv').open('w', newline='', encoding='utf-8') as out, peak_counter() as peak:
            writer = csv.writer(out, lineterminator='\n')
            writer.writerow(COLUMNS)
            for case, size, group, position, version in schedule():
                timing = one(programs[version], case, size, peak)
                writer.writerow([case, size, group, position, version, *timing])
                out.flush()
                print(case, group, position, version, f'{timing[0]:.2f} ms', flush=True)


def summary(folder, current):
    env = json.loads((folder / 'environment.json').read_text('utf-8'))
    if (env['builds'] != identities(current) or env['probe'] != SERIES['repair'].probe
            or env['versions'] != list(VERSIONS) or env['cases'] != list(CASES)
            or env['repeat'] != BLOCKS or env['rows'] != ROWS):
        raise ValueError('Unexpected comparison inputs')
    data = {(case, v): [] for case in CASES for v in VERSIONS}
    with (folder / 'trials.csv').open(newline='', encoding='utf-8') as stream:
        reader = csv.reader(stream)
        if next(reader, None) != COLUMNS:
            raise ValueError('Missing column names')
        for tag in schedule():
            row = next(reader, [])
            if len(row) != len(COLUMNS) or row[:5] != list(map(str, tag)):
                raise ValueError(f'Incomplete or reordered measurement at {tag}')
            ms, before, after = float(row[5]), int(row[6]), int(row[7])
            if not (0 < ms and isfinite(ms) and 0 < before <= after):
                raise ValueError(f'Invalid timing or memory at {tag}')
            data[tag[0], tag[4]].append((ms, after))
        if next(reader, None) is not None:
            raise ValueError('Unexpected measurement')

    lines = [
        '# Three-way Native replay',
        '',
        f"{env['platform']} · {env['machine']} · {ROWS:,} rows · 12 trials per build per dataset",
        '',
        'Every build runs first, second and third four times each. Times are median sort ms. '
        'Ratios divide each reference median by the checkout median. Parentheses count the '
        'rounds in which the checkout was faster, using the same three-process round.',
        '',
        f'| Input | {RELEASE} | {OLD} | Checkout | vs {RELEASE} | vs {OLD} |',
        '| --- | ---: | ---: | ---: | ---: | ---: |',
    ]
    peaks = []
    for case in CASES:
        ms = {v: [x for x, _ in data[case, v]] for v in VERSIONS}
        cells = [case] + [f'{median(ms[v]):.2f}' for v in VERSIONS]
        for v in (RELEASE, OLD):
            wins = sum(t < ref for t, ref in zip(ms[CURRENT], ms[v], strict=True))
            cells.append(f'{median(ms[v])/median(ms[CURRENT]):.2f}× ({wins}/{len(ms[v])})')
        lines.append('| ' + ' | '.join(cells) + ' |')
        memory = [f'{median(x for _, x in data[case, v]) / 2**20:.2f}' for v in VERSIONS]
        peaks.append('| ' + ' | '.join([case, *memory]) + ' |')
    lines += ['', 'Median process peak through the sort barrier, including input and runtime, in MiB.',
              '', f'| Input | {RELEASE} | {OLD} | Checkout |', '| --- | ---: | ---: | ---: |', *peaks]
    return '\n'.join(lines) + '\n'


def digest(folder):
    return sha256(b'\0'.join((folder / f).read_text('utf-8').encode()
                             for f in ('environment.json', 'trials.csv'))).hexdigest()


def recorded():
    if digest(SAVED) != SAVED_DIGEST:
        raise ValueError('Archived three-way observations changed')
    report = summary(SAVED, SAVED_BUILD)
    if (SAVED / 'results.md').read_text('utf-8') != report:
        raise ValueError('Three-way table differs from the raw records')
    return report


def web_capture():
    """Keep the direct three-build CSV independent of the two-release series."""
    recorded()
    study = SERIES['index']
    if (study.build != SAVED_BUILD or study.probe != SERIES['repair'].probe or
            study.baseline != RELEASE):
        raise ValueError('The paired and three-way studies use different builds')
    return dict(head=ORIGIN['index'][0], versions=VERSIONS, cases=CASES,
                csv=(SAVED / 'trials.csv').read_text('utf-8'))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    cmd = parser.add_mutually_exclusive_group()
    cmd.add_argument('--web', action='store_true', help='emit checked three-build records')
    cmd.add_argument('--capture', type=Path, help='fresh output directory')
    cmd.add_argument('--check', type=Path, help='check a fresh run against this checkout')
    parser.add_argument('--archive', type=Path, help='original Mooncakes 0.6.0 ZIP')
    args = parser.parse_args()
    if args.archive and not args.capture:
        parser.error('--archive requires --capture')
    if args.web:
        result = json.dumps(web_capture(), separators=(',', ':'))
    elif args.capture:
        capture(args.capture, args.archive)
        result = summary(args.capture, fingerprint(production(ROOT)))
        (args.capture / 'results.md').write_bytes(result.encode('utf-8'))
    elif args.check:
        result = summary(args.check, fingerprint(production(ROOT)))
    else:
        result = recorded()
    print(result, end='')
