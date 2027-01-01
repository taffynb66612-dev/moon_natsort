"""Recompute all archived replays using each series' original build fingerprints."""

import argparse
import csv
import json
from statistics import median

from run import (FIRST_BUILD, FIRST_CASES, FIRST_PROBE, HERE, PUBLIC, ROUNDS,
                 SECOND_BUILD, SECOND_CASES, SECOND_PROBE, summarize)

SERIES = {
    'samples': (FIRST_BUILD, FIRST_PROBE, FIRST_CASES),
    'spill': (SECOND_BUILD, SECOND_PROBE, SECOND_CASES),
}
RUNS = {'github-linux': 'Linux', 'github-windows': 'Windows', 'windows-zig': 'Windows'}


def records(series, name, platform):
    build, probe, _ = SERIES[series]
    folder = HERE / series / name
    env = json.loads((folder / 'environment.json').read_text('utf-8'))
    if (env['checkout_sources'] != build or env['probe'] != probe
            or env['platform'] != platform):
        raise ValueError(f'{name} has a different build or platform')
    if summarize(folder) != (folder / 'results.md').read_text('utf-8'):
        raise ValueError(f'{name} medians differ from the raw trials')
    bins = {}
    with (folder / 'trials.csv').open(newline='', encoding='utf-8') as stream:
        for trial in csv.DictReader(stream):
            key = (int(trial['rows']), trial['case'], trial['version'])
            bins.setdefault(key, []).append(float(trial['sort_ms']))
    return bins


def compare(series):
    _, _, cases = SERIES[series]
    runs = [records(series, name, system) for name, system in RUNS.items()]
    links = ' | '.join(f'[{name}]({name}/results.md)' for name in RUNS)
    lines = [
        '# Six pairs per cell / 每格六对',
        '',
        'Each cell shows the ratio of medians (0.5.0 / checkout), then the minimum '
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
        for case in cases:
            cells = []
            for trials in runs:
                a, b = (trials[size, case, v] for v in (PUBLIC, 'checkout'))
                ratios = [x / y for x, y in zip(a, b)]
                if len(ratios) != ROUNDS:
                    raise ValueError('Incomplete measurement pairs')
                cells.append(f'{median(a)/median(b):.2f}× ({min(ratios):.2f}–{max(ratios):.2f})')
            lines.append(f'| {size:,} | {case} | ' + ' | '.join(cells) + ' |')
    return '\n'.join(lines) + '\n'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true', help='refresh only the comparison table')
    args = parser.parse_args()
    for series in SERIES:
        summary = compare(series)
        report = HERE / series / 'comparison.md'
        if args.write:
            report.write_bytes(summary.encode('utf-8'))
        elif report.read_text('utf-8') != summary:
            raise ValueError(f'{series} table differs from its recorded replays')
        print(series, summary, sep='\n')
