// Read every original observation independently. A swapped AB/BA pair can
// preserve all medians, so compare exports with the raw input by position.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { createHash } from 'node:crypto'

const read = name => readFileSync(name, 'utf8').replaceAll('\r\n', '\n')
const html = read('_build/site/benchmark.html')
const { archives, direct } = JSON.parse(html.match(/<script type="application\/json" id="fixtures">(.+?)<\/script>/)[1])
const shared = ['benchmark-logic', 'native-trials', 'native-view'].map(name => {
  const code = read('web/' + name + '.mjs')
  assert.ok(html.includes(code))
  return code
})
const helpers = shared.join('\n') + '\nexport { nativeTrials, nativeCsv, nativeSelection, nativeMatrix, nativeNames, machineNames, directTrials }'
const { nativeTrials, nativeCsv, nativeSelection, nativeMatrix, nativeNames, machineNames, directTrials } =
  await import('data:text/javascript;base64,' + Buffer.from(helpers).toString('base64'))
const base = 'verification/scale/'
const middle = entries => {
  assert.equal(entries.length, 6)
  const values = entries.map(Number).sort((a, b) => b - a)
  return (values[2] + values[3]) / 2
}
assert.deepEqual(archives.map(a => a.id), ['samples', 'spill', 'recovery', 'repair-050', 'repair', 'index-050', 'index'])
assert.deepEqual(archives.map(a => a.cases.length), [7, 9, 13, 13, 13, 13, 13])
assert.deepEqual(archives.map(a => a.baseline), ['0.5.0', '0.5.0', '0.5.0', '0.5.0', '0.6.0', '0.5.0', '0.6.0'])
assert.deepEqual(archives.map(a => a.revision), ['samples', 'spill', 'recovery', 'repair', 'repair', 'index', 'index'])
for (const i of [3, 5]) {
  assert.equal(archives[i].head, archives[i + 1].head)
  assert.equal(archives[i].run, archives[i + 1].run)
  assert.notEqual(archives[i].digest, archives[i + 1].digest)
}
assert.throws(() => nativeTrials({ ...archives[4], baseline: 'unknown' }, 'mixed-tails', 100000),
  /Unknown reference/)
assert.deepEqual(Object.keys(nativeNames).sort(), archives[2].cases.slice().sort())
for (const names of Object.values(nativeNames)) {
  assert.equal(names.length, 4)
  assert.ok(names.every(label => label.length))
}
let count = 0, slower = 0, faster = 0
for (const archive of archives) {
  const root = base + archive.id + '/'
  const digest = createHash('sha256')
  const input = new Map()
  assert.match(archive.head, /^[0-9a-f]{40}$/)
  assert.match(archive.run, /^\d+$/)
  assert.deepEqual(archive.machines.map(m => m.id), Object.keys(machineNames))
  for (const machine of archive.machines) {
    const path = root + machine.id + '/'
    const env = read(path + 'environment.json'), raw = read(path + 'trials.csv')
    for (const piece of [machine.id, env, raw]) digest.update(piece + '\0')
    const saved = JSON.parse(env)
    assert.deepEqual([machine.platform, machine.os, machine.machine, machine.compiler],
      [saved.platform, saved.os_version, saved.machine, saved.toolchain[1]])
    input.set(machine.id, raw.trimEnd().split('\n').slice(1))
  }
  assert.equal(digest.digest('hex'), archive.digest)
  for (const rows of [100000, 1000000]) {
    const matrix = nativeMatrix(archive, rows)
    assert.deepEqual(matrix.entries.map(e => e.key), archive.cases)
    assert.equal(matrix.total, archive.cases.length * 3)
    const slowCounts = new Map(archive.cases.map(key => [key, 0]))
    for (const key of archives.at(-1).cases) {
      const view = nativeTrials(archive, key, rows)
      if (!archive.cases.includes(key)) {
        assert.deepEqual(view, [])
        assert.throws(() => nativeCsv(archive, key, rows), /No data/)
        continue
      }
      const query = new URLSearchParams({ native: key, revision: archive.id, rows })
      const state = nativeSelection(archives, query)
      assert.deepEqual(state, { open: true, scenario: key, archive, size: rows })
      assert.equal(view.length, 3)
      const [header, ...data] = nativeCsv(archive, key, rows).trimEnd().split('\n')
      assert.equal(data.length, 36)
      assert.equal(header, 'series,commit,hosted_run,environment,case,rows,pair,position,version,sort_ms,prepared_bytes,peak_bytes')
      for (const group of view) {
        const id = group.machine.id
        const hosted = id === 'windows-zig' ? '' : archive.run
        const ordered = input.get(id).splice(0, 12)
        assert.equal(ordered.length, 12)
        for (const raw of ordered) {
          assert.equal(data.shift(), [archive.id, archive.head, hosted, id, raw].join(','))
          count++
        }
        const trials = ordered.map(row => row.split(','))
        const old = trials.filter(r => r[4] === archive.baseline)
        const now = trials.filter(r => r[4] === 'checkout')
        for (const [record, results] of [[old, group.base], [now, group.candidate]]) {
          assert.equal(results.ms, middle(record.map(r => r[5])))
          assert.equal(results.mib, middle(record.map(r => r[7])) / 1048576)
        }
        const ratios = old.map((r, i) => r[5] / now[i][5])
        assert.deepEqual(group.pairs.map(x => x.ratio), ratios)
        assert.deepEqual(group.pairs.map(x => x.swapped), [false, true, false, true, false, true])
        assert.equal(group.wins, ratios.filter(r => r > 1).length)
        assert.equal(group.ratio, group.base.ms / group.candidate.ms)
        if (group.ratio < 1) slower++
        if (middle(old.map(r => r[5])) < middle(now.map(r => r[5]))) {
          slowCounts.set(key, slowCounts.get(key) + 1)
        }
        if (group.ratio > 1) faster++
      }
      assert.equal(data.length, 0)
    }
    assert.equal(matrix.slower, [...slowCounts.values()].reduce((sum, n) => sum + n, 0))
    assert.deepEqual(matrix.entries.map(e => e.slower), [...slowCounts.values()])
    assert.deepEqual(matrix.entries.filter(e => e.slower).map(e => e.key),
      archive.cases.filter(key => slowCounts.get(key) > 0))
  }
  for (const remaining of input.values()) assert.deepEqual(remaining, [])
}

const select = query => nativeSelection(archives, new URLSearchParams(query))
assert.equal(select('native=__proto__').open, false)
assert.equal(select('native=constructor').open, false)
assert.equal(select('sample=cosmos').open, false)
assert.equal(select('native=late-tail&revision=bad&rows=-1').archive.id, 'index')
assert.equal(select('').scenario, 'many-copies')
assert.equal(select('native=mixed-tails&revision=index-050').archive.baseline, '0.5.0')
assert.equal(select('native=mixed-tails&revision=repair').archive.id, 'repair')
assert.equal(select('native=mixed-tails').archive.baseline, '0.6.0')
assert.equal(select('native=mixed-tails&revision=repair-050').archive.baseline, '0.5.0')
assert.equal(select('native=mixed-tails&revision=recovery').archive.id, 'recovery')
assert.equal(select('native=late-tail&revision=bad&rows=-1').size, 1000000)
assert.equal(select('native=late-tail&revision=samples').archive.id, 'samples')
const mutation = apply => {
  const broken = structuredClone(archives[2])
  apply(broken.machines[1].data.captions[100000])
  assert.throws(() => nativeTrials(broken, 'captions', 100000), /six pairs|Invalid Native/)
}
mutation(rows => rows.pop())
mutation(rows => rows.push(rows[0]))
for (const field of ['0', '-1', 'NaN', 'Infinity']) mutation(rows => { rows[1][0] = field })
mutation(rows => { rows[1][2] = '1' })
mutation(rows => { rows[1][1] = '0' })
assert.equal(count, 5832)
assert.equal(slower + faster, 486)
assert.ok(slower > 0 && faster > 0)
console.log('Native viewer verified', { observations: count, faster, slower })

// Reconstruct the separate direct experiment by version name and round
// instead of relying on the browser's rotation or the rendered table.
const original = read(base + 'three-way/trials.csv')
assert.equal(direct.csv, original)
assert.equal(direct.head, archives[6].head)
assert.deepEqual(direct.versions, ['0.6.0', archives[4].head.slice(0, 7), 'checkout'])
const [header, ...input] = original.trimEnd().split('\n')
assert.equal(input.length, 252)
assert.deepEqual(direct.cases, [...new Set(input.map(line => line.split(',')[0]))])
for (const archive of archives) {
  for (const scenario of archive.cases) {
    assert.equal(directTrials(direct, archive, scenario, 100000), null)
    const view = directTrials(direct, archive, scenario, 1000000)
    if (archive.revision !== 'index' || !direct.cases.includes(scenario)) {
      assert.equal(view, null)
      continue
    }
    const selected = input.filter(row => row.split(',')[0] === scenario)
    assert.equal(view.csv, [header, ...selected, ''].join('\n'))
    const rounds = new Map()
    for (const line of selected) {
      const [, , round, , version, ms] = line.split(',')
      if (!rounds.has(round)) rounds.set(round, {})
      rounds.get(round)[version] = Number(ms)
    }
    assert.equal(rounds.size, 12)
    const records = [...rounds.values()]
    const medians = direct.versions.map(id => {
      const ordered = records.map(r => r[id]).sort((a, b) => b - a)
      return (ordered[5] + ordered[6]) / 2
    })
    assert.deepEqual(view.ms, medians)
    const wins = direct.versions.slice(0, 2).map(v => records.filter(r => r.checkout < r[v]).length)
    assert.deepEqual(view.wins, wins)
  }
}
for (const change of [rows => rows.pop(), rows => rows.reverse(),
  rows => { rows[1] = rows[0] }, rows => { rows[0] = rows[0].replace('0.6.0', '0.5.0') },
  rows => { const row = rows[1].split(','); row[5] = 'NaN'; rows[1] = row.join(',') }]) {
  const modified = input.slice()
  change(modified)
  const broken = { ...direct, csv: [header, ...modified].join('\n') }
  assert.throws(() => direct.cases.forEach(key => directTrials(broken, archives[6], key, 1000000)),
    /three-build/)
}
console.log('Three-build experiment verified', { observations: input.length, datasets: direct.cases.length })
