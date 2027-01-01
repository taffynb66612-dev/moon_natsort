"""Recompute all archived replays using each series' original build fingerprints."""

import argparse
import csv
from functools import cache
from hashlib import sha256
import json
from statistics import median
import subprocess
from typing import NamedTuple

from run import (CASES, FIRST_BUILD, FIRST_CASES, FIRST_PROBE, HERE, PUBLIC, REFERENCES, ROUNDS,
                 SECOND_BUILD, SECOND_CASES, SECOND_PROBE, summarize)

RECOVERY_BUILD = '02bc732954fb4d55fadf45d727bcb1fef307301ddb85c8312b9fb849b948eb4d'
RECOVERY_PROBE = 'a9200183eae0b7d849c22bed48e23a3415ef7018d3e5bcd5ce78cd51c2c383d5'
REPAIR_BUILD = '12930813b8c22febda75f57a43b9ba93e288743e16385b0ce03aa0dfa914fdfa'
INDEX_BUILD = 'baf42c7ebf72fbdb3b1de75c3389422fc95b7614b432b95c95829c71cd8314e2'


class Study(NamedTuple):
    revision: str
    baseline: str
    build: str
    probe: str
    cases: tuple[str, ...]


# A dual-reference study captures each baseline in separate processes.
# The reference determines the interpretation of every timing in its CSV.
SERIES = {
    'samples': Study('samples', PUBLIC, FIRST_BUILD, FIRST_PROBE, FIRST_CASES),
    'spill': Study('spill', PUBLIC, SECOND_BUILD, SECOND_PROBE, SECOND_CASES),
    'recovery': Study('recovery', PUBLIC, RECOVERY_BUILD, RECOVERY_PROBE, CASES),
    'repair-050': Study('repair', PUBLIC, REPAIR_BUILD, RECOVERY_PROBE, CASES),
    'repair': Study('repair', '0.6.0', REPAIR_BUILD, RECOVERY_PROBE, CASES),
    'index-050': Study('index', PUBLIC, INDEX_BUILD, RECOVERY_PROBE, CASES),
    'index': Study('index', '0.6.0', INDEX_BUILD, RECOVERY_PROBE, CASES),
}
BASE_COMMITS = {
    PUBLIC: '93126e6d1784452724fcb82a11a2baf72a3c81dc',
    '0.6.0': 'f2fbb6b77f5c488b2ca5668faa00f920bc54095a',
}
RUNS = {'github-linux': 'Linux', 'github-windows': 'Windows', 'windows-zig': 'Windows'}


# Keep a link to the source of each capture and seal all the original timings,
# including observations that would leave every displayed median unchanged.
ORIGIN = {
    'samples': ('89eea875c00f93427d308033dfe593cc62f4425d', '53084016708', '46ed6ce5d696f6ed3c79079d12efc049462230cd2f502e060232660d81c9a893'),
    'spill': ('07f402aa5f6bd0951b3eedd6890a63b55645602c', '53095440215', 'a5c1af52a1157fdbe0cb94a0ccf3785a4ab398f4a83006afff10a0a84871435d'),
    'recovery': ('f02df74803fe7fed6d77d5139cfa1f770820c682', '53100948102', '732176aef6bd4716efb22c53a94e0810daf555dc51f2c406228065130d662a3e'),
    'repair-050': ('584030b3af8df9c938e9c2e865fe7662541d5412', '53136216448', 'e30d4d2bb36109d78d3c4fa2cfeb554b9169d134504b0de9aac91d128614f667'),
    'repair': ('584030b3af8df9c938e9c2e865fe7662541d5412', '53136216448', 'fd86ed0de3bb32240ab2916c6b5c1c2824806429863b97407bcb61e966c21401'),
    'index-050': ('5a2b987e6daad8836dc6eee6bff85d76fe8004ea', '53143799402', 'd8df36e0cfaf49e931337c8dd641a5d64a24b1833993065cef73f70a3267840f'),
    'index': ('5a2b987e6daad8836dc6eee6bff85d76fe8004ea', '53143799402', '9f8918b96cb5808f8489086272155b466130787d2f563c23cb9dd772eef907db'),
}


def git(*args):
    return subprocess.check_output(['git', *args], cwd=HERE.parents[1])


def blobs(head, names):
    result = sha256()
    for name in names:
        content = git('show', f'{head}:{name}')
        result.update(name.rsplit('/', 1)[-1].encode() + b'\0' + sha256(content).digest())
    return result.hexdigest()


@cache
def library_hash(head):
    names = git('ls-tree', '-z', '--name-only', head).decode('utf-8').split('\0')
    library = ['moon.mod', 'moon.pkg'] + sorted(
        name for name in names if name.endswith('.mbt')
        and not name.endswith(('_test.mbt', '_wbtest.mbt'))
    )
    return blobs(head, library)


def verify_sources(series):
    """Check both sides and the shared driver against Git objects, without checkout."""
    head, _, _ = ORIGIN[series]
    study = SERIES[series]
    reference = BASE_COMMITS[study.baseline]
    if library_hash(reference) != REFERENCES[study.baseline][1]:
        raise ValueError(f'Wrong reference sources at {reference}')
    driver = ['verification/scale/probe/moon.pkg', 'verification/scale/probe/main.mbt']
    if (library_hash(head), blobs(head, driver)) != (study.build, study.probe):
        raise ValueError(f'{series} does not match the sources at {head}')
    print(f'Verified {series} sources and driver at {head} against {study.baseline}')


def browser_series(series):
    head, run_id, sealed = ORIGIN[series]
    study = SERIES[series]
    digest = sha256()
    machines = []
    for name in RUNS:
        folder = HERE / series / name
        # LF canonicalization also supports a core.autocrlf checkout.
        meta = (folder / 'environment.json').read_text('utf-8')
        raw = (folder / 'trials.csv').read_text('utf-8')
        for part in (name, meta, raw):
            digest.update(part.encode('utf-8') + b'\0')
        env = json.loads(meta)
        groups = {}
        # compare() already enforced the exact AB/BA order and checked every
        # numeric field. Keep the original decimal strings for CSV download.
        for row in csv.DictReader(raw.splitlines()):
            block = groups.setdefault(row['case'], {}).setdefault(row['rows'], [])
            block.append([row[k] for k in ('sort_ms', 'prepared_bytes', 'peak_bytes')])
        machines.append(dict(id=name, platform=env['platform'], os=env['os_version'],
                             machine=env['machine'], compiler=env['toolchain'][1], data=groups))
    if digest.hexdigest() != sealed:
        raise ValueError(f'{series} recorded trials or provenance changed')
    return dict(id=series, revision=study.revision, baseline=study.baseline,
                head=head, run=run_id, cases=study.cases, machines=machines, digest=sealed)


def records(series, name, platform):
    study = SERIES[series]
    folder = HERE / series / name
    env = json.loads((folder / 'environment.json').read_text('utf-8'))
    if (env['checkout_sources'] != study.build or env['probe'] != study.probe
            or env['platform'] != platform):
        raise ValueError(f'{name} has a different build or platform')
    if summarize(folder, study.baseline) != (folder / 'results.md').read_text('utf-8'):
        raise ValueError(f'{name} medians differ from the raw trials')
    bins = {}
    with (folder / 'trials.csv').open(newline='', encoding='utf-8') as stream:
        for trial in csv.DictReader(stream):
            key = (int(trial['rows']), trial['case'], trial['version'])
            bins.setdefault(key, []).append(float(trial['sort_ms']))
    return bins


def compare(series):
    study = SERIES[series]
    runs = [records(series, name, system) for name, system in RUNS.items()]
    links = ' | '.join(f'[{name}]({name}/results.md)' for name in RUNS)
    lines = [
        '# Six pairs per cell / 每格六对',
        '',
        f'Each cell shows the ratio of medians ({study.baseline} / checkout), then the minimum '
        'and maximum over the six **individual** paired ratios. A value below 1 means '
        'the checkout took longer. The range is descriptive, not a confidence interval.',
        '',
        '每格先列两组耗时的中位数之比，再列六对逐对相除的最小值和最大值。'
        '低于 1 表示新实现用时更长。各列链接包含时间、峰值和获胜对数。',
        '',
        f'| Rows | Case | {links} |',
        '| ---: | --- | ---: | ---: | ---: |',
    ]
    for size in (100000, 1000000):
        for case in study.cases:
            cells = []
            for trials in runs:
                a, b = (trials[size, case, v] for v in (study.baseline, 'checkout'))
                ratios = [x / y for x, y in zip(a, b)]
                if len(ratios) != ROUNDS:
                    raise ValueError('Incomplete measurement pairs')
                cells.append(f'{median(a)/median(b):.2f}× ({min(ratios):.2f}–{max(ratios):.2f})')
            lines.append(f'| {size:,} | {case} | ' + ' | '.join(cells) + ' |')
    return '\n'.join(lines) + '\n'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--write', action='store_true', help='refresh only the comparison table')
    group.add_argument('--web', action='store_true', help='emit checked pairs for the offline viewer')
    group.add_argument('--sources', action='store_true', help='check historical Git blobs (full clone)')
    args = parser.parse_args()
    archive = []
    for series in SERIES:
        if args.sources:
            verify_sources(series)
        summary = compare(series)
        archive.append(browser_series(series))
        report = HERE / series / 'comparison.md'
        if args.write:
            report.write_bytes(summary.encode('utf-8'))
        elif report.read_text('utf-8') != summary:
            raise ValueError(f'{series} table differs from its recorded replays')
        if not args.web:
            print(series, summary, sep='\n')
    if args.web:
        print(json.dumps(archive, separators=(',', ':')))
