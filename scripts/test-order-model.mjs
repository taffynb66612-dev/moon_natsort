// An independent specification for the compiled public browser engine.
// Tokenize with ECMAScript regular expressions and compare BigInt keys.
// No MoonBit comparison code is used to construct the expected results.
import assert from 'node:assert/strict'
import { sortLines, compareLines } from '../_build/site/engine.mjs'

const seed = 20261231
let state = seed
function random(limit) {
  state = (Math.imul(state, 1664525) + 1013904223) >>> 0
  return Math.floor(state / 4294967296 * limit)
}

const pick = values => values[random(values.length)]
const cmp = (a, b) => a < b ? -1 : a > b ? 1 : 0
function tokenize(name, mode, ignoreCase) {
  const path = mode === 0 ? [name] : name.split(/[\\/]/)
  return (mode === 2 ? path.slice(-1) : path).map(part => {
    const chunks = part.match(/[0-9]+|[^0-9]+/g) || []
    return chunks.map(s => {
      if (/^[0-9]/.test(s)) return { band: 1, data: BigInt(s), width: s.length }
      const data = ignoreCase ? s.replace(/[A-Z]/g, x => x.toLowerCase()) : s
      return { band: s[0] < '0' ? 0 : 2, data }
    })
  })
}

// A component's numeric widths only matter after value/text equality.
function component(a, b) {
  let widths = 0
  for (let i = 0; i < Math.min(a.length, b.length); i++) {
    const x = a[i], y = b[i]
    const diff = cmp(x.band, y.band) || cmp(x.data, y.data)
    if (diff) return diff
    if (x.band === 1) widths ||= cmp(x.width, y.width)
  }
  return cmp(a.length, b.length) || widths
}

function order(a, b) {
  for (let i = 0; i < Math.min(a.length, b.length); i++) {
    const diff = component(a[i], b[i])
    if (diff) return diff
  }
  return cmp(a.length, b.length)
}

let pairs = 0, lists = 0, rows = 0
function checkBatch(input) {
  for (const mode of [0, 1, 2]) {
    for (const insensitive of [false, true]) {
      const keyed = input.map(name => ({ name, key: tokenize(name, mode, insensitive) }))
      for (const desc of [false, true]) {
        const compare = (a, b) => order(a.key, b.key) * (desc ? -1 : 1)
        for (let j = 0; j < Math.min(keyed.length * 2, 3000); j++) {
          const a = pick(keyed), b = pick(keyed)
          const expected = compare(a, b) || 0
          const actual = compareLines(a.name, b.name, mode, insensitive, desc, false)
          if (actual !== expected) {
            throw new Error(JSON.stringify({ seed, a: a.name, b: b.name, mode, insensitive, desc, expected, actual }))
          }
          pairs++
        }
        const sorted = keyed.slice().sort(compare)
        for (const unique of [false, true]) {
          const oracle = sorted.filter((r, i) => !unique || !i || compare(sorted[i - 1], r))
          const actual = sortLines(input.join('\n'), mode, insensitive, desc, unique, false)
          assert.equal(actual, oracle.map(r => r.name).join('\n'),
            JSON.stringify({ seed, mode, insensitive, desc, unique, lists }))
          lists++
          rows += input.length
        }
      }
    }
  }
}

const alphabet = [
  '', '.', ':', '0', '001', '01', '10', '100', '0', '/', '\\', '|', '-', '<',
  'b', 'A', 'AB', 'B', 'a', 'aa', 'bB', '🐇', 'é', 'e\u0301', '０', '\t', '\uE000',
  '👨‍💻', '第', '๓', '１', '💡', 'Z', '\x60', '\uFEFF', '#', ' ',
]
const names = Array.from({ length: 1800 }, () =>
  Array.from({ length: random(14) }, () => pick(alphabet)).join(''))
names.push('1' + '0'.repeat(4096), '9'.repeat(4096), '0'.repeat(4000))
checkBatch(names)

// These include valid 2–6 column batches, 7-column fallbacks and a late
// exception. Most fields use different widths and occasional leading zeros.
for (let i = 0; i < 24; i++) {
  const fields = 2 + random(6), n = 327 + random(300)
  const literals = Array.from({ length: fields }, () =>
    pick(['ep', '/f', '\\f', '::', '-', '🐇', '_', '/', '.', '第', ' ']))
  const bound = pick([9, 67, 263, 100030, 999999999])
  const input = Array.from({ length: n }, () => {
    let s = ''
    for (const prefix of literals) {
      s += prefix + String(random(bound)).padStart(i % 3 === 0 ? 0 : random(10), '0')
    }
    return s + '.exr'
  })
  if (i % 5 === 0) input[n - 2] += '!'
  checkBatch(input)
}
// A minority can tie the main group after folding case or slashes.
// Compare the entire resulting text, including which spelling survives -u.
for (const variant of ['file', 'folder', 'fixed', 'over']) {
  const input = Array.from({ length: 512 }, (_, i) => {
    const frame = 'f' + (i % 13) + '.exr'
    if (variant === 'file') return frame
    if (variant === 'fixed') return 's1/v2/ch3/e4/c5/t6/' + frame
    return 'd' + String(i % 3).padStart(1 + i % 2, '0') + '/' + frame
  })
  for (const i of [0, 23, 211, 256, 510]) {
    input[i] = input[i].replaceAll('/', '\\').toUpperCase()
  }
  if (variant === 'over') {
    for (let i = 330; i < 350; i++) input[i] = 'NOTES-' + i + '.txt'
  }
  input[43] = 'f' + '9'.repeat(4096)
  input[44] = '.DS_Store'
  checkBatch(input)
}
console.log('BigInt order model matched', { seed, pairs, lists, rows })
