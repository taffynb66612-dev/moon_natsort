// Run the actual worker bytes shipped in the single-file delivery checker.
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import { once } from 'node:events'
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { Worker } from 'node:worker_threads'
import { example } from '../web/sequence-examples.mjs'
import { byteLimit, deliverySample, findingsFor, folderList, indexList, rowLimit,
  repairExample, rowOverview, rustExample } from '../web/delivery-data.mjs'

const html = readFileSync('_build/site/delivery.html', 'utf8')
assert.doesNotMatch(html, /<(?:img|script)\b[^>]*\bsrc="(?!data:)/)
assert.doesNotMatch(html, /<link\b[^>]*\bhref="(?!data:)/)
assert.match(html, /connect-src 'none'/)
const code = html.match(/<script type="text\/plain" id="worker">([\s\S]+?)<\/script>/)[1]
const compiled = code.match(/import\('data:text\/javascript;base64,([A-Za-z0-9+/=]+)'\)/)[1]
assert.deepEqual(Buffer.from(compiled, 'base64'), readFileSync('_build/site/engine.mjs'))
const fixtures = JSON.parse(html.match(/<script type="application\/json" id="fixtures">(.+?)<\/script>/)[1])
const sample = name => deliverySample(fixtures, name, example)
const read = file => readFileSync('examples/' + file + '.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, '')
assert.deepEqual(sample('delivery'), { expected: read('expected-delivery'), actual: read('received') })

assert.deepEqual(indexList('\uFEFF🎞\n\nab\n'), [1, 4, 5])
assert.deepEqual(indexList('\uFEFF'), [])
assert.deepEqual(indexList('\n'), [0])
assert.equal(indexList('x\n'.repeat(rowLimit)).length, rowLimit)
assert.equal(indexList('x\n'.repeat(rowLimit) + 'x'), null)
assert.deepEqual(indexList('界'.repeat(byteLimit / 3)), [0])
assert.equal(indexList('界'.repeat(byteLimit / 3) + 'x'), null)
// Folder import must never access the contents of a selected file.
const file = webkitRelativePath => ({ webkitRelativePath, get arrayBuffer() { throw Error('read contents') } })
assert.equal(folderList(['root/片头/a', 'root/z10', 'root/intro a'].map(file)), 'intro a\nz10\n片头/a')
for (const rows of [[], ['flat'], ['r/'], ['r/a\nb'], ['r/a\rb'], ['r/\uFEFFx']]) {
  assert.equal(folderList(rows.map(file)), null)
}

const thread = new Worker([
  "const { parentPort } = require('node:worker_threads')",
  'const self = { postMessage: value => parentPort.postMessage(value) }',
  code,
  "parentPort.on('message', data => self.onmessage({ data }))",
].join('\n'), { eval: true })
const temp = mkdtempSync(join(tmpdir(), 'moon delivery '))
const path = join(temp, 'expected.txt')
let revision = 0, latestGroups

async function check({ expected, actual }, paths = false, fold = false, reverse = false) {
  const received = once(thread, 'message', { signal: AbortSignal.timeout(60000) })
  thread.postMessage({ revision: ++revision, expected, actual, paths, fold, reverse })
  const [result] = await received
  assert.equal(result.revision, revision)
  assert.equal(result.failed, undefined)
  const { report, pairs } = result
  const args = ['run', 'cmd/main', '--target', 'wasm', '--', '--against', path]
  if (paths) args.push('--path-aware')
  if (fold) args.push('-i')
  if (reverse) args.push('-r')
  writeFileSync(path, expected, 'utf8')
  const output = execFileSync('moon', args, { input: actual, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024 })
  assert.deepEqual(report, JSON.parse(output))
  latestGroups = result.missing_folders
  assert.ok(Array.isArray(latestGroups))
  if (latestGroups.length || report.expected_rows === 37572) {
    const wrapped = execFileSync('moon', [...args, '--folders'],
      { input: actual, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024 })
    assert.deepEqual({ report, missing_folders: latestGroups }, JSON.parse(wrapped))
  }

  // Independently pair occurrences from the start, including duplicate keys.
  const { markers, filters } = findingsFor(report)
  assert.equal(filters.all.length, report.expected_rows + report.actual_rows - report.matched * 2)
  const small = Math.max(report.expected_rows, report.actual_rows) <= 64 && expected.length + actual.length <= 32768
  if (!small) assert.equal(pairs, null)
  else {
    function keys(text) {
      const normalized = text.replace(/\r\n?/g, '\n')
      return indexList(normalized).map(start => {
        const end = normalized.indexOf('\n', start)
        let value = normalized.slice(start, end === -1 ? undefined : end)
        if (paths) value = value.replaceAll('\\', '/')
        if (fold) value = value.replace(/[A-Z]/g, c => c.toLowerCase())
        return value
      })
    }
    const a = keys(expected), b = keys(actual)
    const links = []
    for (const [i, name] of a.entries()) {
      const k = name ? b.indexOf(name) : -1
      if (k < 0) assert.equal(markers.expected.get(i + 1), name ? 'missing' : 'blank')
      else {
        links.push([i + 1, k + 1])
        b[k] = null
      }
    }
    for (const [i, name] of b.entries()) {
      const kind = name === null ? undefined : !name ? 'blank' : a.includes(name) ? 'extra_copies' : 'unexpected'
      assert.equal(markers.actual.get(i + 1), kind)
    }
    assert.deepEqual(pairs, links)
    assert.equal(pairs.length, report.matched)
  }
  return report
}

try {
  const delivery = await check(sample('delivery'))
  assert.equal(delivery.matched, 3)
  assert.deepEqual(latestGroups, [{ path: 'ep2/', first_line: 3, missing_rows: 2, distinct_names: 2 }])
  assert.deepEqual(delivery.missing.map(r => r.line), [3, 4])
  assert.deepEqual(delivery.extra_copies.map(r => r.line), [3])
  assert.deepEqual(delivery.unexpected.map(r => r.line), [5])
  for (const paths of [false, true]) {
    for (const fold of [false, true]) {
      for (const reverse of [false, true]) {
        assert.equal((await check(sample('paths'), paths, fold, reverse)).clean, paths && fold)
        await check({
          expected: '\uFEFFz/a2\r\nz/a2\rz/a10\r\rz/a02\n \n🐇\n<script>\n',
          actual: '\uFEFFZ\\A2\nz/a2\nz/a2\nz/a2\n\n \n<script>\nZ/a02\n🐇',
        }, paths, fold, reverse)
      }
    }
  }
  assert.equal((await check({ expected: '', actual: '\uFEFF' })).clean, false)
  for (const text of ['x\n'.repeat(64), 'x\n'.repeat(65), '1' + '0'.repeat(20000)]) {
    assert.equal((await check({ expected: text, actual: text })).clean, true)
  }
  const catalogs = sample('catalogs')
  const gap = await check(catalogs)
  assert.equal(gap.expected_rows, 39504)
  assert.equal(gap.matched, 21312)
  assert.equal(gap.missing.length, 18192)
  assert.equal((await check({ ...catalogs, actual: catalogs.expected })).clean, true)
  const lists = await rustExample(fixtures.rust)
  assert.equal(createHash('sha256').update(lists.expected).digest('hex'),
    '9ef29cfdba7516c8d69e7d7a5dbf23621107f6dd6eacde0d8f8256e39296e89c')
  assert.ok(html.includes('The Rust Project Contributors'))
  const originals = lists.expected.trimEnd().split('\n')
  const kept = originals.slice(0, 1759).concat(originals.slice(2536))
  assert.equal(lists.actual, kept.concat(originals.slice(0, 777)).join('\n') + '\n')
  const rust = await check(lists)
  assert.equal(rust.matched, 36795)
  assert.equal(rust.expected_rows, 37572)
  assert.equal(rust.actual_rows, 37572)
  assert.equal(rust.unexpected.length, 0)
  assert.equal(rust.clean, false)
  assert.deepEqual(latestGroups, [
    { path: 'async-await/', first_line: 1760, missing_rows: 777, distinct_names: 777 },
  ])
  for (const [key, start, offset] of [['missing', 1760, 1759], ['extra_copies', 36796, 0]]) {
    const rows = [...rust[key]].sort((a, b) => a.line - b.line)
    assert.deepEqual(rows, originals.slice(offset, offset + 777).map((name, i) => ({ name, line: i + start })))
  }
  const { markers } = findingsFor(rust)
  const first = rowOverview(rust.expected_rows, markers.expected)
  const last = rowOverview(rust.actual_rows, markers.actual)
  assert.equal(first.first, 1760)
  assert.equal(last.first, 36796)
  assert.equal(first.ranges.length, 1)
  assert.equal(last.ranges.length, 1)
  assert.equal(last.ranges[0][0] + last.ranges[0][1], 1)
  assert.equal(rowOverview(0, new Map()), null)
  assert.deepEqual(rowOverview(5, new Map([[4, 1], [2, 1], [5, 1]])),
    { first: 2, ranges: [[1 / 5, 1 / 5], [3 / 5, 2 / 5]] })
  assert.throws(() => repairExample(lists.actual, delivery))
  assert.throws(() => repairExample(lists.expected, rust))
  const fixed = repairExample(lists.actual, rust)
  assert.notEqual(fixed, lists.expected)
  assert.deepEqual(fixed.split('\n').slice(0, 36795), kept)
  const corrected = await check({ ...lists, actual: fixed })
  assert.equal(corrected.clean, true)
  assert.equal(corrected.matched, 37572)
  assert.deepEqual(latestGroups, [])
  const reversed = await check(lists, true, true, true)
  assert.equal(reversed.missing.length, 777)
  assert.equal((await check({ ...lists, actual: repairExample(lists.actual, reversed) }, true, true, true)).clean, true)
  await assert.rejects(rustExample('invalid+'))
  console.log('Rust UI: matched all 1,554 path and line references, unchanged good rows and successful repair')
  console.log('Delivery HTML: ' + revision + ' embedded worker / Wasm CLI checks, original lines, pairs and folder limits passed')
} finally {
  await thread.terminate()
  rmSync(temp, { recursive: true })
}
