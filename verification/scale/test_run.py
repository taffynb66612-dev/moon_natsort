"""Fast offline regression checks for the paired measurement harness."""

import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from run import (CASES, FIRST_CASES, FIRST_PROBE, HERE, MODULE, PROBE, artifact, fingerprint,
                 schedule, summarize)


def message(path, package='probe', target='native'):
    return json.dumps({'$message_type': 'artifact', 'package': f'{MODULE}/{package}',
                       'target_backend': target, 'path': str(path)}, ensure_ascii=False) + '\n'


class Measurements(unittest.TestCase):
    def test_compiler_path_over_stale_sibling(self):
        with TemporaryDirectory(prefix='片库 ') as root:
            folder = Path(root) / '_build/native/release/build/probe'
            folder.mkdir(parents=True)
            plain, exe = folder / 'probe', folder / 'probe.exe'
            plain.touch()
            exe.touch()
            noise = message(plain, 'other') + message(plain, target='wasm')
            for binary in (exe, plain):
                self.assertEqual(artifact(Path(root), 'probe', noise + message(binary)),
                                 binary.resolve())

    def test_reject_ambiguous_or_missing_artifacts(self):
        with TemporaryDirectory() as root:
            candidate = Path(root) / '_build/probe'
            candidate.parent.mkdir()
            candidate.touch()
            for output in ('', message(candidate) * 2, message(candidate, 'other'),
                           message(candidate, target='js'), message(candidate.with_suffix('.exe')),
                           message(Path(__file__))):
                with self.assertRaises(ValueError):
                    artifact(Path(root), 'probe', output)

    def test_probe_selects_complete_schedule(self):
        archive = HERE / 'samples/windows-zig'
        env = json.loads((archive / 'environment.json').read_text('utf8'))
        self.assertEqual(env['probe'], FIRST_PROBE)
        self.assertNotEqual(fingerprint(PROBE), FIRST_PROBE)
        self.assertEqual(CASES, FIRST_CASES + ('many-copies', 'late-tail'))
        self.assertEqual(len(list(schedule(FIRST_CASES))), 168)
        self.assertEqual(len(list(schedule())), 216)
        with TemporaryDirectory() as tmp:
            result = Path(tmp)
            (result / 'trials.csv').write_bytes((archive / 'trials.csv').read_bytes())
            for changes in ({'probe': 'unrecognized'}, {'checkout_sources': 'relabelled'},
                            {'probe': fingerprint(PROBE)}):
                (result / 'environment.json').write_text(json.dumps({**env, **changes}), 'utf8')
                with self.assertRaises(ValueError):
                    summarize(result)

    def test_require_all_pairs_in_recorded_order(self):
        samples = HERE / 'samples/windows-zig'
        rows = (samples / 'trials.csv').read_text('utf-8').splitlines()
        invalid = rows[1].split(',')
        invalid[5] = 'NaN'
        with TemporaryDirectory() as tmp:
            result = Path(tmp)
            (result / 'environment.json').write_bytes((samples / 'environment.json').read_bytes())
            for lines in (rows[:-1], rows + rows[-1:], [rows[0], rows[2], rows[1]] + rows[3:],
                          [rows[0], ','.join(invalid)] + rows[2:]):
                (result / 'trials.csv').write_text('\n'.join(lines) + '\n', encoding='utf-8')
                with self.assertRaises(ValueError):
                    summarize(result)


if __name__ == '__main__':
    unittest.main()
