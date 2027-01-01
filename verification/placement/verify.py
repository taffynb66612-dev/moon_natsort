"""Verify slot arithmetic with the MoonBit compiler, Why3 and Z3, offline."""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
GRID = HERE.parents[1] / 'grid.mbt'
TARGETS = {
    'order': ('grid_row rotated_slot one_turn span index_of block cells position mirror reverse_blocks rank_order link_copies'),
    'machine': ('grid_row rotated_slot raw_index machine_cell backfill off_by_one '
                'spill_index source_row spill_write link_copies'),
}
PROVER = '4.15.3'


def sources():
    """Insert contracts around actual functions without replacing either body."""
    code = GRID.read_text('utf-8')
    contracts = (HERE / 'contracts.mbt.in').read_text('utf-8')
    bodies = {}
    for name in ('grid_row', 'rotated_slot'):
        match, = re.findall(r'^(fn ' + name + r'\([^{}]*?\) -> Int32) (\{.*?^\})', code, re.M | re.S)
        header, body = match
        contracts = contracts.replace('{{' + name + '}}', 'pub ' + header)
        contracts = contracts.replace('{{' + name + '_body}}', body)
        bodies[name] = header + ' ' + body
    # Catch changes in the glue between the extracted functions and the arithmetic models.
    compact = re.sub(r'\s+', '', re.sub(r'//.*', '', code))
    for fragment in (
        'letrows=n/columns',
        'guardhigh-low<rowselse',
        'letindex=grid_row(id,rows,opts.descending)*columns+column',
        'letfirst=ifopts.descending{high}else{low}',
        'letcut=grid_row(first,rows,opts.descending)*columns',
        'grid_reverse(out,0,cut)grid_reverse(out,cut,n)grid_reverse(out,0,n)',
        'rotated_slot(n,cut,pair.0)',
        'letoffset=at-copies.length()letslots=FixedArray::make(n-offset,-1)',
        'spill=start_spill(n,row,copies)}spill[row-(n-spill.length())]=index',
        'letoffset=n-links.length()letheads=link_copies(links,n,cut)',
        'out[used]=out[i]heads[used]=heads[i]',
        'fori=used-1;i>=0&&end>i+1;i=i-1{letmutnode=heads[i]',
        'whilenode>=0{end-=1out[end]=ifnode<copies.length(){copies[node].1}'
        'else{source[offset+node]}node=links[node]}end-=1out[end]=out[i]',
        'whileused>base+1{used-=1end-=1out[end]=out[used]}end-=1out[end]=name',
    ):
        if compact.count(fragment) != 1:
            raise ValueError(f'Review the placement model against grid.mbt: {fragment}')
    return contracts, bodies['grid_row']


def link_source():
    code = GRID.read_text('utf-8')
    (header, body), = re.findall(
        r'^(fn link_copies\([^{}]*?\) -> FixedArray\[Int32\]) (\{.*?^\})',
        code, re.M | re.S)
    return header, body


def insert_link_loop(source, model):
    """Use the executable loop and result from the library in both models."""
    header, body = link_source()
    loop, result, suffix = body.partition('\n  heads\n}')
    if not result or suffix or loop.count('for node = ') != 1:
        raise ValueError('Review the loop contract against link_copies')
    if model == 'order':
        # The logical reference array is never read by production statements.
        # Reconstruct its alignment with each slot in the proof itself.
        header = header.replace('link_copies(', 'link_copies(\n  target : FixedArray[Int32],')
        line = 'let cell = rotated_slot(n, cut, slot)'
        if loop.count(line) != 1:
            raise ValueError('Review the rotated slot definition')
        loop = loop.replace(line, line + '\n      proof_assert cell == target[node]')
    for name, value in (('link_signature', 'pub ' + header), ('link_loop', loop),
                        ('link_result', result[1:])):
        marker = '{{' + name + '}}'
        if source.count(marker) != 1:
            raise ValueError(f'Expected one {marker}')
        source = source.replace(marker, value)
    return source


def config(home, solver, negative):
    # The same Why3 driver as the CLI. Use a relative executable name on
    # Windows so the solver subprocess can also work under a Unicode home.
    driver = Path(solver).name if os.name == 'nt' else solver
    strategy = 'c Z3,4.15.3 1 1000' if negative else (
        'c Z3,4.15.3 5 1000\nt split_vc start\nc Z3,4.15.3 5 1000')
    return f'''[main]
magic = 14
datadir = "{(home / 'share/why3').as_posix()}"
libdir = "{(home / 'lib/why3').as_posix()}"
memlimit = 1000
running_provers_max = 2
timelimit = 5.000000

[partial_prover]
name = "Z3"
path = "{driver}"
version = "{PROVER}"

[strategy]
code = "start:
{strategy}
"
desc = "Check@ placement@ arithmetic"
name = "MoonBit_Auto"
shortcut = "4"
'''


def verify(folder, model, source, solver, compiler):
    home = Path(compiler).resolve().parents[1]
    lib = home / 'lib'
    core = lib / 'core/_build/wasm/release/bundle'
    prelude = lib / ('prelude_proof_machine_int' if model == 'machine' else 'prelude_proof')
    negative = model == 'mutation'
    folder.mkdir()
    (folder / 'moon.mod').write_text('name = "local/placement"\n', encoding='utf-8')
    (folder / 'moon.pkg').write_text('proof_enabled = true\n', encoding='utf-8')
    (folder / 'placement.mbt').write_text(source, encoding='utf-8')
    (folder / 'why3.conf').write_text(config(home, solver, negative), encoding='utf-8')
    subprocess.run(['moon', 'check', '--deny-warn', '--target', 'wasm'], cwd=folder, check=True)
    # Run both stages of moon prove explicitly. Relative filenames avoid
    # the Windows long-path prefix reaching the bundled Why3 file manager.
    subprocess.run([compiler, './placement.mbt', '-whyml-output-path', './placement.mlw',
                    '-emit-only', '-pkg', 'local/placement', '-pkg-type', 'library',
                    '-i', f'{core}/builtin/builtin.mi:moonbitlang/core/builtin',
                    '-i', f'{core}/prelude/prelude.mi:prelude',
                    '-pkg-sources', 'local/placement:.', '-workspace-path', '.'],
                   cwd=folder, check=True)
    theory = (folder / 'placement.mlw').read_text('utf-8')
    for tag, clause in (('proof_require:', 'requires'), ('proof_ensure:', 'ensures'),
                        ('proof_assert ', 'assert'), ('proof_invariant:', 'invariant')):
        compiled = len(re.findall(r'\b' + clause + r'\s*\{', theory))
        if compiled < source.count(tag):
            raise ValueError(f'Missing {clause} in WhyML output')
    goals = ['grid_row'] if negative else TARGETS[model].split()
    for name in goals:
        if not re.search(r'^\s*let ' + name + r' \(', theory, re.M):
            raise ValueError(f'No executable proof target for {name}')
    env = dict(os.environ, WHY3DATA=str(home / 'share/why3'), WHY3LIB=str(lib / 'why3'))
    if os.name == 'nt':
        env.update(TEMP='.', TMP='.', TMPDIR='.')
    process = subprocess.run([compiler, '-prove-whyml', './placement.mlw',
                              '-proof-report-output-path', './placement.proof.json',
                              '-why3-config', './why3.conf', '-why3-loadpath', str(prelude)],
                             cwd=folder, env=env, timeout=150)
    report = json.loads((folder / 'placement.proof.json').read_text('utf-8'))
    if 'summary' not in report:
        raise ValueError(f'{model} failed before verification: {report}')
    counts = report['summary']
    if negative:
        # A timeout is never a proof of incorrectness. The executable
        # witness below establishes the error, this checks refusal only.
        if (report['result'] != 'proof_failure' or not report['failures']
                or counts['valid'] or counts['oom'] or counts['failure'] or counts['step_limit']
                or any(item['goal'] != "grid_row'vc" for item in report['failures'])):
            raise ValueError('Off-by-one mutation was not rejected on the expected goal')
        print('Negative control (expected unproved row contract):', counts)
        return
    process.check_returncode()
    if (report['result'] != 'success' or report['failures'] or counts['valid'] < len(goals)
            or any(n != 0 for k, n in counts.items() if k != 'valid')):
        raise ValueError(f'Incomplete proof for {model}: {counts}')
    print(f'{model}: verified {len(goals)} functions, {counts["valid"]} valid goals', flush=True)


def main():
    solver = shutil.which('z3')
    compiler = shutil.which('moonc-prove')
    if not solver or not compiler:
        raise SystemExit('Put z3 and moonc-prove on PATH (see verification/placement).')
    version = subprocess.check_output([solver, '-version'], text=True).split()
    if version[:3] != ['Z3', 'version', PROVER]:
        raise ValueError(f'Replay requires Z3 {PROVER}')
    contracts, original = sources()
    if original.count('height - 1 - row') != 1:
        raise ValueError('Review the negative control against grid_row')
    witness = original.replace('grid_row(', 'off_by_one(').replace('height - 1 - row', 'height - row')
    header, body = witness.split(' {', 1)
    with TemporaryDirectory(prefix='placement-') as temp:
        root = Path(temp)
        for model in TARGETS:
            source = contracts + '\n' + (HERE / f'{model}.mbt.in').read_text('utf-8')
            source = insert_link_loop(source, model)
            source = source.replace('{{mutant_header}}', 'pub ' + header)
            source = source.replace('{{mutant_body}}', '{' + body)
            if 'proof_axiomatized' in source:
                raise ValueError('Unchecked proof assumption')
            verify(root / model, model, source, solver, compiler)
        mutant = contracts.split('///|')[1].replace('height - 1 - row', 'height - row')
        verify(root / 'mutation', 'mutation', mutant, solver, compiler)
        test = (HERE / 'witness.mbt.in').read_text('utf-8').replace('{{mutant}}', witness)
        signature, implementation = link_source()
        if implementation.count('slots[node] = heads[cell]') != 1:
            raise ValueError('Review the lost-link control')
        lost = signature.replace('link_copies(', 'lost_link(') + ' ' + implementation.replace(
            'slots[node] = heads[cell]', 'slots[node] = -1')
        test = test.replace('{{lost_link}}', lost)
        (root / 'order/witness_wbtest.mbt').write_text(test, encoding='utf-8')
        subprocess.run(['moon', 'test', '--target', 'wasm'], cwd=root / 'order', check=True)
        print('Executable counterexamples: cell 4096 instead of 4064, and a dropped predecessor.')


if __name__ == '__main__':
    main()
