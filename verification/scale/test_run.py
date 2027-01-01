"""Fast offline regression checks for the paired measurement harness."""

import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from run import (CASES, FIRST_CASES, FIRST_PROBE, HERE, MODULE, PROBE, SECOND_BUILD,
                 SECOND_CASES, SECOND_PROBE, artifact, fingerprint, schedule, summarize)


def message(path, package='probe', target='native'):
    return json.dumps({'$message_type': 'artifact', 'package': f'{MODULE}/{package}',
                       'target_backend': target, 'path': str(path)}, ensure_ascii=False) + '\n'


class Measurements(unittest.TestCase):
    def test_three_way_positions_and_source_identities(self):
        from collections import Counter
        from itertools import permutations
        from three_way import CASES, VERSIONS, recorded, schedule
        orders = {}
        for case, n, group, position, version in schedule():
            self.assertEqual(n, 1_000_000)
            current = orders.setdefault((case, group), [])
            self.assertEqual(position, len(current) + 1)
            current.append(version)
        self.assertEqual(len(orders), 12 * len(CASES))
        for case in CASES:
            observed = Counter(tuple(orders[case, k]) for k in range(1, 13))
            self.assertEqual(observed, {p: 2 for p in permutations(VERSIONS)})
        self.assertIn('12 trials per build', recorded())

    def test_three_way_rejects_invalid_timings_and_a_missing_build(self):
        from three_way import SAVED, SAVED_BUILD, digest, summary
        lines = (SAVED / 'trials.csv').read_text('utf-8').splitlines()
        original = (SAVED / 'environment.json').read_bytes()
        with TemporaryDirectory() as tmp:
            folder = Path(tmp)
            meta, raw = folder / 'environment.json', folder / 'trials.csv'
            meta.write_bytes(original)
            for field, value in [(4, 'checkout'), (5, 'inf'), (6, '0'), (7, '1')]:
                broken = lines[1].split(',')
                broken[field] = value
                raw.write_text('\n'.join([lines[0], ','.join(broken), *lines[2:]]), encoding='utf-8')
                with self.assertRaises(ValueError):
                    summary(folder, SAVED_BUILD)
            for bad in (lines[:-1], lines + lines[-1:], [lines[0], lines[2], lines[1], *lines[3:]]):
                raw.write_text('\n'.join(bad), encoding='utf-8')
                with self.assertRaises(ValueError):
                    summary(folder, SAVED_BUILD)
            raw.write_bytes((SAVED / 'trials.csv').read_bytes())
            self.assertEqual(digest(folder), digest(SAVED))
            with self.assertRaises(ValueError):
                summary(folder, '0' * 64)
            env = json.loads(original)
            env['versions'].reverse()
            meta.write_text(json.dumps(env), encoding='utf-8')
            self.assertNotEqual(digest(folder), digest(SAVED))
            with self.assertRaises(ValueError):
                summary(folder, SAVED_BUILD)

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
        self.assertEqual(SECOND_CASES, FIRST_CASES + ('many-copies', 'late-tail'))
        self.assertEqual(CASES, SECOND_CASES + ('first-tail', 'middle-tail', 'rare-tails', 'mixed-tails'))
        self.assertEqual(len(list(schedule(FIRST_CASES))), 168)
        self.assertEqual(len(list(schedule(SECOND_CASES))), 216)
        self.assertEqual(len(list(schedule())), 312)
        with TemporaryDirectory() as tmp:
            result = Path(tmp)
            (result / 'trials.csv').write_bytes((archive / 'trials.csv').read_bytes())
            for changes in ({'probe': 'unrecognized'}, {'checkout_sources': 'relabelled'},
                            {'probe': fingerprint(PROBE)}):
                (result / 'environment.json').write_text(json.dumps({**env, **changes}), 'utf8')
                with self.assertRaises(ValueError):
                    summarize(result)

    def test_second_series_cannot_be_relabelled(self):
        folder = HERE / 'spill/windows-zig'
        metadata = json.loads((folder / 'environment.json').read_bytes())
        self.assertEqual((metadata['checkout_sources'], metadata['probe']), (SECOND_BUILD, SECOND_PROBE))
        self.assertNotEqual(fingerprint(PROBE), SECOND_PROBE)
        self.assertEqual(summarize(folder), (folder / 'results.md').read_text('utf8'))
        with TemporaryDirectory() as tmp:
            result = Path(tmp)
            (result / 'trials.csv').write_bytes((folder / 'trials.csv').read_bytes())
            for changes in ({'probe': FIRST_PROBE}, {'checkout_sources': 'relabelled'},
                            {'probe': fingerprint(PROBE)}):
                (result / 'environment.json').write_text(json.dumps({**metadata, **changes}), 'utf8')
                with self.assertRaises(ValueError):
                    summarize(result)

    def test_detect_changed_nonmedian_samples_and_provenance(self):
        # Same timing medians and ratios after a one-byte change to the
        # prepared high-water mark. Downstream users still need exact bytes.
        import recorded
        from unittest.mock import patch
        from shutil import copytree
        with TemporaryDirectory() as tmp:
            dest = Path(tmp)
            folder = dest / 'recovery'
            copytree(HERE / 'recovery', folder)
            with patch.object(recorded, 'HERE', dest):
                observed = recorded.compare('recovery')
                archived = recorded.browser_series('recovery')
                self.assertEqual(len(archived['machines']), 3)
                csv = folder / 'windows-zig/trials.csv'
                raw = csv.read_bytes()
                lines = raw.decode().splitlines()
                first = lines[1].split(',')
                first[6] = str(int(first[6]) - 1)
                lines[1] = ','.join(first)
                csv.write_bytes(('\n'.join(lines) + '\n').encode())
                self.assertEqual(recorded.compare('recovery'), observed)
                with self.assertRaisesRegex(ValueError, 'provenance'):
                    recorded.browser_series('recovery')
                csv.write_bytes(raw)
                meta = folder / 'github-linux/environment.json'
                env = json.loads(meta.read_bytes())
                env['os_version'] = 'unknown'
                meta.write_text(json.dumps(env), encoding='utf-8')
                with self.assertRaisesRegex(ValueError, 'provenance'):
                    recorded.browser_series('recovery')

    def test_baseline_changes_reference_only_and_rejects_wrong_zip(self):
        from run import PUBLIC, REFERENCES, binaries
        current = '0.6.0'
        old, new = list(schedule()), list(schedule(baseline=current))
        self.assertEqual(len(new), 312)
        self.assertEqual(new, [(*entry[:4], current if entry[4] == PUBLIC else 'checkout')
                               for entry in old])
        self.assertNotEqual(REFERENCES[current][0], REFERENCES[PUBLIC][0])
        self.assertNotEqual(REFERENCES[current][1], REFERENCES[PUBLIC][1])
        with TemporaryDirectory() as tmp:
            bad = Path(tmp) / 'wrong.zip'
            bad.write_bytes(b'not a Mooncakes archive')
            with self.assertRaisesRegex(ValueError, 'Mooncakes 0.6.0'):
                binaries(Path(tmp), bad, current)
        with self.assertRaisesRegex(ValueError, 'release archive'):
            summarize(HERE / 'recovery/windows-zig', current)

    def test_reference_pins_cannot_be_combined_or_silently_relabelled(self):
        from run import REFERENCES
        with TemporaryDirectory() as tmp:
            output = Path(tmp)
            snapshot = HERE / 'recovery/windows-zig'
            meta = json.loads((snapshot / 'environment.json').read_bytes())
            new_zip, new_sources = REFERENCES['0.6.0']
            pointer = output / 'environment.json'
            for field, value in [('release_zip', new_zip), ('release_sources', new_sources)]:
                pointer.write_text(json.dumps({**meta, field: value}), 'utf8')
                for release in REFERENCES:
                    with self.assertRaisesRegex(ValueError, 'release archive'):
                        summarize(output, release)
            pointer.write_text(json.dumps({**meta, 'release_zip': new_zip,
                                            'release_sources': new_sources}), 'utf8')
            (output / 'trials.csv').write_bytes((snapshot / 'trials.csv').read_bytes())
            with self.assertRaisesRegex(ValueError, 'unexpected trial'):
                summarize(output, '0.6.0')

    def test_references_share_build_but_not_observations(self):
        import recorded
        for series in ('repair', 'index'):
            with self.subTest(series=series):
                old = recorded.browser_series(series + '-050')
                new = recorded.browser_series(series)
                self.assertEqual([entry['baseline'] for entry in (old, new)], ['0.5.0', '0.6.0'])
                for name in ('head', 'run', 'revision', 'cases'):
                    self.assertEqual(old[name], new[name])
                self.assertNotEqual(old['digest'], new['digest'])
                for machine_a, machine_b in zip(old['machines'], new['machines']):
                    self.assertEqual(machine_a['id'], machine_b['id'])
                    self.assertNotEqual(machine_a['data'], machine_b['data'])

    def test_three_build_capture_matches_study_five_sources_only(self):
        import recorded
        import three_way
        data = three_way.web_capture()
        self.assertEqual(data['head'], recorded.ORIGIN['index'][0])
        self.assertEqual(data['versions'][1], recorded.ORIGIN['repair'][0][:7])
        self.assertEqual(three_way.SAVED_BUILD, recorded.SERIES['index'].build)
        self.assertEqual(len(data['csv'].splitlines()), 253)
        self.assertEqual(len(data['cases']), 7)
        self.assertTrue(set(data['cases']) < set(recorded.SERIES['index'].cases))
        from unittest.mock import patch
        foreign = recorded.SERIES['index']._replace(build=recorded.REPAIR_BUILD)
        with patch.dict(recorded.SERIES, {'index': foreign}):
            with self.assertRaisesRegex(ValueError, 'different builds'):
                three_way.web_capture()

    def test_swapped_releases_are_rejected_even_for_the_same_build(self):
        import recorded
        from unittest.mock import patch
        for key, wrong in [('repair', '0.5.0'), ('repair-050', '0.6.0'),
                           ('index', '0.5.0'), ('index-050', '0.6.0')]:
            relabelled = recorded.SERIES[key]._replace(baseline=wrong)
            with patch.dict(recorded.SERIES, {key: relabelled}):
                with self.assertRaisesRegex(ValueError, 'release archive'):
                    recorded.compare(key)

    def test_integer_ranks_leave_both_neighbors_in_order(self):
        # Check the permutation independently of the MoonBit benchmark.
        for n in (10000, 100000, 1000000):
            def rank(index):
                return (1034 + 997 * index) % n
            self.assertEqual(rank(0), 1034)
            self.assertEqual(rank(n // 2 - 1), n // 2 + 37)
            self.assertEqual(rank(n - 1), 37)
            self.assertEqual(1034 % 5, 4)
            self.assertEqual((n // 2 + 37) % 5, 2)
            self.assertEqual(37 % 5, 2)
            self.assertLess(n // 100, n // 64)
            self.assertGreater(n // 50, n // 64)
        self.assertTrue('json' < 'raw' < 'txt' < 'zip')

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
