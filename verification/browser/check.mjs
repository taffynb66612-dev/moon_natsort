// Verify each position with a separate BigInt model before counting moves.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { pathToFileURL } from 'node:url'
import { gunzipSync } from 'node:zlib'
import { cmp, tokenize, order } from '../../scripts/order-model.mjs'

const { entryOrder } = await import(pathToFileURL(process.argv[2]))
const bytes = gunzipSync(readFileSync(new URL('../rust_ui/paths.txt.gz', import.meta.url)))
assert.equal(createHash('sha256').update(bytes).digest('hex'),
  '9ef29cfdba7516c8d69e7d7a5dbf23621107f6dd6eacde0d8f8256e39296e89c')
const paths = bytes.toString('utf8').slice(0, -1).split('\n')
assert.equal(paths.length, 37572)
assert.equal(new Set(paths).size, paths.length)

const folders = new Map()
for (const path of paths) {
  const segments = path.split('/')
  let parent = ''
  for (const [i, name] of segments.entries()) {
    assert.ok(name && name !== '.' && name !== '..')
    if (!folders.has(parent)) folders.set(parent, new Set())
    folders.get(parent).add((i === segments.length - 1 ? 'F' : 'D') + name)
    parent += name + '/'
  }
}

// The independent model decomposes names with a regular expression.
// It never calls MoonBit to calculate the expected order.
function key(row, mode) {
  const name = row.slice(1)
  if (!mode) return name.replace(/[A-Z]/g, c => c.toLowerCase())
  const match = mode === 2 && row[0] === 'F' && /^(.+)\.([^.]+)$/su.exec(name)
  return (match ? [match[1], match[2]] : [name, '']).flatMap(s => tokenize(s, 0, true))
}

function check(parent, rows, mode, descending) {
  const expected = rows.map(row => ({ row, k: key(row, mode) }))
  expected.sort((a, b) => {
    const byKind = cmp(a.row[0], b.row[0])
    const byKey = mode ? order(a.k, b.k) : cmp(a.k, b.k)
    return byKind || (descending ? -1 : 1) * (byKey || cmp(a.row, b.row))
  })
  const actual = entryOrder(rows.join('\n'), mode, descending).split('\n')
  assert.equal(actual.length, rows.length)
  for (const [index, { row }] of expected.entries()) {
    if (row !== actual[index]) {
      assert.fail(JSON.stringify({ parent, mode, descending, index, expected: row, actual: actual[index] }))
    }
  }
  return actual
}

const modes = ['alphabetical', 'wholeName', 'stemFirst']
const digests = modes.map(() => createHash('sha256'))
const deltas = { wholeName: [0, 0], stemFirst: [0, 0], stemVsWhole: [0, 0] }
function count(label, a, b) {
  const shifted = a.reduce((n, row, i) => n + Number(row !== b[i]), 0)
  if (shifted) deltas[label][0]++
  deltas[label][1] += shifted
}

let entries = 0, nontrivial = 0
for (const [parent, items] of folders) {
  // Reverse insertion order so Git tree order cannot serve as the answer.
  const rows = [...items].reverse()
  entries += rows.length
  if (rows.length > 1) nontrivial++
  for (const desc of [false, true]) {
    const [alpha, whole, stem] = modes.map((_, mode) => {
      const result = check(parent, rows, mode, desc)
      digests[mode].update(JSON.stringify([parent, desc, result]) + '\n')
      return result
    })
    if (!desc) {
      count('wholeName', alpha, whole)
      count('stemFirst', alpha, stem)
      count('stemVsWhole', whole, stem)
    }
  }
}
assert.equal(entries, paths.length + folders.size - 1)
const fingerprints = Object.fromEntries(modes.map((name, i) => [name, digests[i].digest('hex')]))
const summary = { paths: paths.length, folders: folders.size, nontrivial, entries,
  lists: folders.size * 6, positions: entries * 6, deltas, fingerprints }
console.log(JSON.stringify(summary, null, 2))
assert.deepEqual(summary, JSON.parse(readFileSync(new URL('expected.json', import.meta.url), 'utf8')))
