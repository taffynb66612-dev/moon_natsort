"""Exercise the count-only adapter as a consumer outside the checkout."""

import json
import os
from pathlib import Path
import runpy
import stat
import subprocess
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch
import warnings
from zipfile import ZipFile, ZipInfo

ADAPTER = Path(__file__).resolve().parents[2] / 'scripts/verify-delivery.py'
EXPECTED = '-清单 v1.txt'
PRIVATE = 'private-未公开'
FIELDS = ('expected', 'actual', 'matched', 'missing', 'extra_copies', 'unexpected')


def probe(work, source, status, counts=(), *options):
    with TemporaryDirectory(dir=work) as temp:
        output = Path(temp) / 'outputs'
        summary = Path(temp) / 'summary'
        for f in (summary, output):
            f.write_bytes(b'existing\n')
        env = dict(os.environ, GITHUB_OUTPUT=str(output), GITHUB_STEP_SUMMARY=str(summary))
        result = subprocess.run(
            [sys.executable, '-I', '-B', str(ADAPTER), '--github', *options, '--', EXPECTED, source.name],
            cwd=work, env=env, capture_output=True, timeout=240)
        plain = result.stdout.decode('utf-8')
        err = result.stderr.decode('utf-8')
        rows = output.read_text('utf-8').splitlines()
        note = summary.read_text('utf-8')
        if result.returncode != status:
            raise ValueError(f'Expected status {status}, got {result.returncode}')
        transcript = '\n'.join([plain, err, note] + rows)
        for forbidden in (PRIVATE, '::', 'LICENSE', str(work), source.name, EXPECTED, 'Traceback'):
            if forbidden in transcript:
                raise ValueError('A private name, command or exception leaked into the report')
        if status == 2:
            if (plain or not err.startswith('Cannot check delivery:')
                    or rows != ['existing'] or note != 'existing\n'):
                raise ValueError('Bad input produced a partial report')
            return
        expected = dict(zip(FIELDS, counts))
        table = '| ' + ' | '.join(str(n) for n in counts) + ' |'
        if (err or not note.startswith('existing\n') or table not in note.splitlines()
                or json.loads(plain.split(': ', 1)[1]) != expected
                or rows != ['existing'] + [f'{key}={n}' for key, n in expected.items()]):
            raise ValueError('Unexpected public counts')


def run(work):
    expected = work / EXPECTED
    expected.write_bytes(('\ufeffLICENSE\r\n' + PRIVATE + '/take 2\r\n').encode())
    folder = work / '-stage $ with spaces'
    (folder / PRIVATE).mkdir(parents=True)
    (folder / PRIVATE / 'take 2').touch()
    (folder / 'LICENSE').touch()
    probe(work, folder, 0, (2, 2, 2, 0, 0, 0))

    archive = work / '-release $ candidate.zip'

    def build(*names):
        with ZipFile(archive, 'w') as package, warnings.catch_warnings():
            warnings.filterwarnings('ignore', message='Duplicate name:', category=UserWarning)
            for name in names:
                package.writestr(name, b'')
        return archive

    take = PRIVATE + '/take 2'
    probe(work, build(take, 'LICENSE'), 0, (2, 2, 2, 0, 0, 0))
    probe(work, build(take, take), 1, (2, 2, 1, 1, 1, 0))
    probe(work, build('note::warning::' + PRIVATE, take), 1, (2, 2, 1, 1, 0, 1))
    probe(work, build('../' + PRIVATE), 2)
    probe(work, work / (PRIVATE + '.zip'), 2)
    for kind in (stat.S_IFLNK, stat.S_IFIFO, stat.S_IFDIR):
        entry = ZipInfo(take)
        entry.create_system = 3
        entry.external_attr = (kind | 0o644) << 16
        probe(work, build('LICENSE', entry), 2)
    # Neither a dangling link nor a cycle should cause target lookups.
    def symlink(name):
        item = ZipInfo(name)
        item.create_system = 3
        item.external_attr = (stat.S_IFLNK | 0o777) << 16
        return item

    names = '--zip-links=names'
    with ZipFile(archive, 'w') as z:
        z.writestr(symlink(take), b'LICENSE')
        z.writestr(symlink('LICENSE'), take.encode())
    probe(work, archive, 2)
    probe(work, archive, 0, (2, 2, 2, 0, 0, 0), names)
    inventory = runpy.run_path(str(ADAPTER))['inventory']
    with patch.object(ZipFile, 'open', side_effect=AssertionError('ZIP payload read')):
        if inventory(archive, 'names') != [take, 'LICENSE']:
            raise ValueError('Link paths were not preserved in archive order')
    probe(work, build(symlink(take), take), 1, (2, 2, 1, 1, 1, 0), names)
    probe(work, folder, 2, (), names)
    for wrong in ('../link', PRIVATE + '/', 'C:/bad', PRIVATE + '\n'):
        probe(work, build(symlink(wrong)), 2, (), names)
    # Windows normalizes a backslash while writing a ZIP. Store it in
    # both records after writing to exercise the actual validation rule.
    raw = build(symlink('bad@path'))
    raw.write_bytes(raw.read_bytes().replace(b'bad@path', b'bad\\path'))
    probe(work, raw, 2, (), names)
    for invalid in (0, stat.S_IFIFO, stat.S_IFDIR, stat.S_IFCHR):
        item = symlink(take)
        if not invalid:
            item.create_system = 0
        else:
            item.external_attr = (invalid | 0o700) << 16
        probe(work, build(item), 2, (), names)
    if os.name == 'posix':
        linked = work / 'link'
        linked.symlink_to(folder, target_is_directory=True)
        probe(work, linked, 2)
        (folder / 'link').symlink_to(expected)
        probe(work, folder, 2)
    expected.write_bytes(b'')
    probe(work, build(), 1, (0, 0, 0, 0, 0, 0))
    print('Count-only delivery checks passed outside the action directory.')


if __name__ == '__main__':
    with TemporaryDirectory(prefix='另一个项目 ') as temp:
        run(Path(temp))
