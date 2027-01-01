// An independent specification for the compiled public browser engine.
// Tokenize with ECMAScript regular expressions and compare BigInt keys.
// No MoonBit comparison code is used to construct the expected results.
import assert from 'node:assert/strict'
import { tokenize, order } from './order-model.mjs'
import { sortLines, compareLines } from '../_build/site/engine.mjs'

const seed = 20261231
let state = seed
function random(limit) {
  state = (Math.imul(state, 1664525) + 1013904223) >>> 0
  return Math.floor(state / 4294967296 * limit)
}

const pick = values => values[random(values.length)]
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
// Two to four number layouts exercise the stable merge, including ties
// across runs, interleaved suffixes and a late over-budget fifth shape.
for (const count of [2, 3, 4, 5]) {
  for (const grouped of [false, true]) {
    const shapes = ['cam', 'CAM', 'Cam', 'cAm', 'cam_extra']
    const input = Array.from({ length: 633 }, (_, i) => {
      const k = i === 631 ? count - 1 : random(Math.min(4, count))
      const dir = String(random(3)).padStart(1 + random(2), '0')
      const frame = String(random(17)).padStart(1 + random(3), '0')
      const prefix = grouped ? shapes[k] + dir + (k % 2 ? '/' : '\\') : '素材' + dir + '/'
      const suffix = grouped ? 'exr' : ['exr', 'json', 'tif', 'wav', 'xml'][k]
      return prefix + 'f' + frame + '.' + suffix
    })
    checkBatch(input)
  }
}
// A varying final suffix can be ranked only within one path component.
// Include both case-folded ties and paths whose zero tie wins earlier.
for (const suffixes of [
  ['', '.xml', '.XML', '.exr'], ['a', 'b', 'Z', '.exr'],
  ['/parts', '\\raw', '/RAW'], ['🐇', '.tif', '.声', '字幕'],
]) {
  for (const width of [1, 2, 6]) {
    const input = Array.from({ length: 529 }, () =>
      Array.from({ length: width }, (_, j) =>
        (j % 2 ? '/f' : '_f') + String(random(3)).padStart(1 + random(3), '0')
      ).join('') + pick(suffixes))
    checkBatch(input)
  }
}
// Already ordered and strictly reversed paths use an early exit. One
// equal pair with a different spelling forbids a whole-list reversal.
const ordered = Array.from({ length: 519 }, (_, i) =>
  'raw/' + Math.floor(i / 2) + (i % 2 ? '.json' : '.exr'))
checkBatch(ordered)
checkBatch(ordered.slice().reverse())
ordered[518] = ordered[517].toUpperCase().replace('/', '\\')
checkBatch(ordered)
checkBatch(ordered.slice().reverse())
// The first variable number can precede unbounded, unrelated tails.
// Cover buckets of different widths and path ties independently of the
// MoonBit partition, also at one row below/above its minimum size.
for (const n of [1023, 1024, 1025, 2047]) {
  const tails = ['', '/a1', '\\A1', '/a01', '.EXR', '.exr', '.json', '🐇', '翻译', '#', '///2']
  const files = Array.from({ length: n }, (_, i) => {
    const value = n === 2047 ? i * 400003 : random(31)
    const id = String(value).padStart(n === 1024 ? 6 : 1 + random(7), '0')
    return '素材/f2027/d' + id + pick(tails)
  })
  files[1] = '素材/f2027/d000099/a' + '9'.repeat(4096)
  files[n - 3] = '素材/f2027/d000099/a1' + '0'.repeat(4096)
  checkBatch(files)
  files[n - 2] = n % 2 ? '素材/f2027/d1234567890.jpg' : '素材/F2027/d2.exr'
  checkBatch(files)
}
// Complete grids, collisions on both sides of the small-table cutoff,
// and a normalized tie. All expectations still come from BigInt keys.
for (const tails of [
  ['.xml', '.PNG', '.json', '.exr', '.txt'],
  ['/a10', '\\a2', '.v02/a1', '.v2/b4', '', '/字幕2', '/字幕10', '🎬'],
]) {
  const n = tails.length * 1000
  const files = Array.from({ length: n }, (_, i) => {
    const rank = (7919 * i + 37) % n
    return '素材/seq8/clip' + (100007 + Math.floor(rank / tails.length)) + tails[rank % tails.length]
  })
  checkBatch(files)
  for (let i = 1; i <= 65; i++) {
    files[n - i] = files[i % 7]
    if (i === 1 || i === 64 || i === 65) checkBatch(files)
  }
}
checkBatch(Array.from({ length: 5000 }, (_, i) =>
  'clip' + Math.floor(i / 5) + ['/a', '\\A', '.x', '.y', '.z'][i % 5]))
// Shuffle the attachment vocabulary at both ends of the ID range.
// Replay with a separate seed so edits to earlier batches do not move it.
const attachmentSeed = 20270101
state = attachmentSeed
for (let iteration = 0; iteration < 21; ++iteration) {
  const width = [5, 7, 8, 10, 16, 31, 32][iteration % 7]
  const height = Math.floor(5911 / width)
  const n = width * height
  const group = Math.floor(iteration / 7)
  const start = [0, 917, 1000000000 - height][group]
  const prefix = pick(['', '生产/镜头8_', 'X/V1/f', '🎞', 'a000/'])
  const cols = Array.from({ length: width }, (_, col) =>
    ['Ⓐ', '/x', '\\Y', '.raw-a', '.名字', '🐇'][col % 6] +
    (width - col) + (col % 4 === 0 ? '.001' : ''))
  const files = Array.from({ length: n }, (_, i) =>
    prefix + (start + Math.floor(i / width)) + cols[i % width])
  for (let i = files.length - 1; i > 0; --i) {
    const j = random(i + 1)
    ;[files[i], files[j]] = [files[j], files[i]]
  }
  // Keep the consecutive sample complete. Holes and collisions appear
  // only after thousands of otherwise plausible input rows.
  for (let i = 0; i < width; i++) {
    const j = files.findIndex((s, idx) => idx >= i && s.endsWith(cols[i]))
    assert.ok(j >= i)
    ;[files[i], files[j]] = [files[j], files[i]]
  }
  const count = [0, 1, 7, 19, 32, 63, 64][(iteration + group) % 7]
  for (let i = 0; i < count; i++) files[n - i - 1] = files[random(width)]
  if (iteration % 7 === 4) files[n - 3] += 'a'.repeat(97)
  if (iteration % 7 === 5) files[n - 37] = prefix + '00000000000123' + cols[1]
  if (iteration % 7 === 6) files[n - 57] = prefix + '１' + cols[2]
  checkBatch(files)
}
// Keep the original cases and RNG stream above intact. Slot collisions now
// continue beyond the small table, including when an invalid row comes later.
const spillSeed = 20270102
state = spillSeed
for (const tails of [
  ['.exr', '.json', '.png', '.txt', '.xml'],
  ['/A', '\\b', '/c2', '/c02', '.v1', '.v10', '', '🎬'],
]) {
  const n = tails.length * 1024
  const name = rank => '素材/seq8/shot' + (999998976 + Math.floor(rank / tails.length)) +
    tails[rank % tails.length]
  const files = Array.from({ length: n }, (_, i) => name((997 * i + 1034) % n))
  const sparse = files.slice()
  for (let j = 1; j <= 66; ++j) sparse[n - j] = files[random(31)]
  checkBatch(sparse)
  const scattered = files.map((file, i) => i < 64 || i % 7 < 2 ? file : files[random(53)])
  checkBatch(scattered)
  const dense = files.map((file, i) => i < 64 ? file : files[0])
  checkBatch(dense)
  for (const last of [files[0] + '.new', '素材/seq8/shot0999998976' + tails[0]]) {
    scattered[n - 1] = last
    checkBatch(scattered)
  }
}
// Keep rank discovery separate from the comparator. Perturb an actual
// probe, the exact slow-lookup boundary and both sides of a spill. Unknown
// tails may tie each other or known ones only under a subset of options.
const recoverySeed = 20270103
state = recoverySeed
for (const root of ['镜头', '🎬/场008/seq']) {
  const tails = ['/A', '\\b', '/de2', '.png', '.txt']
  const n = 5120
  const regular = Array.from({ length: n }, (_, i) => {
    const rank = (997 * i + 1034) % n
    return root + (999998976 + Math.floor(rank / 5)) + tails[rank % 5]
  })
  const replacement = [
    '\\a', '/a', '\\B', '.PNG', '/de02', '/DE2', '/c0', '\\C0', '.新12', '',
  ]
  for (const at of [0, 160, n - 1]) {
    const rows = regular.slice()
    rows[at] += '.raw'
    checkBatch(rows)
  }
  for (const changes of [1, n / 64, n / 64 + 1]) {
    const rows = regular.slice()
    for (let i = 0; i < changes; i++) {
      rows[33 + i] = root + (999998976 + random(3)) + pick(replacement)
    }
    checkBatch(rows)
  }
  const collision = regular.slice()
  for (let i = 200; i < 4500; ++i) collision[i] = regular[random(24)]
  const base = root + '999998976'
  const variants = ['/a', '/A', '\\A', '/b', '/de02', '/De2', '/q2', '\\q2']
  for (let i = 0; i < 69; ++i) collision[n - 1 - i] = base + variants[i % variants.length]
  checkBatch(collision)
}
// Retain an intact five-column sample. Scatter recurring replacements
// without changing the number of files per ID, then make one ID overflow.
// The new tails can compare equal to one another but differ in spelling.
const replacementSeed = 0x5eed087
state = replacementSeed
for (const width of [5, 12, 32]) {
  const height = width === 32 ? 160 : 1024
  const n = width * height
  const prefix = '交付🎬/v7/镜头'
  const start = width === 5 ? 0 : 1000000000 - height
  const columns = Array.from({ length: width }, (_, i) => '.part' + (width - i))
  const extra = ['/a2', '\\A2', '/a02', '/a10', '']
  const files = []
  const touched = []
  // 37 is coprime to each size. Positions in either sample stay regular.
  for (let i = 0; i < n; ++i) {
    const rank = (37 * i + 1751) % n
    const id = String(start + Math.floor(rank / width))
    const eligible = i >= 32 && i % (n / 32) !== 0
    const changed = eligible && random(100) < 13
    const tail = changed ? pick(extra) : columns[rank % width]
    if (changed) touched.push(i)
    files.push(prefix + id + tail)
  }
  assert.ok(touched.length > n / 64)
  checkBatch(files)
  const uneven = files.slice()
  const first = touched[0]
  const other = touched.findLast(i =>
    Math.floor((37 * first + 1751) % n / width) !== Math.floor((37 * i + 1751) % n / width))
  assert.notEqual(other, undefined)
  uneven[other] = files[first]
  checkBatch(uneven)
}
// A table hit is only a candidate. Include names that differ after the
// selected unit and names whose code units coincide modulo 128. Keep
// duplicate-heavy, mixed-width and non-projectable inputs in the oracle.
const projectionSeed = 0x5eed091
state = projectionSeed
for (const labels of [
  ['.exr', '.json', '.png', '.txt', '.xml'],
  ['/🐇', '/🐈', '/🐉', '/🐊', '/🐋'],
  ['.aa', '.ab', '.ba', '.bb', '.cc'],
  ['.png', '.Űng', '.txt', '.exr', '.xml'],
  ['.p', '.z', '', '.raw', '.xx'],
  ['a', 'b', 'c', 'd', 'e'].map(x => '.'.repeat(95) + x),
]) {
  const n = 5120
  const prefix = '素材🎞️/shot'
  const tricky = ['.PNG', '.p', '.pNg', '.Űng', '.png2', '.xml2', '\\🐈', '/🐈', '']
  const input = Array.from({ length: n }, (_, i) => {
    const raw = (197 * i + 311) % n
    // One, two, five and eight copies per four distinct inputs.
    const lane = raw % 16
    const slot = 16 * Math.floor(raw / 16) + (lane < 1 ? 3 : lane < 3 ? 7 : lane < 8 ? 11 : 15)
    const id = 97 + Math.floor(slot / 5)
    const replace = i > n / 4 && i % (n / 32) !== 0 && random(100) === 1
    return prefix + id + (replace ? pick(tricky) : labels[slot % 5])
  })
  checkBatch(input)
  input[n - 1] = prefix + '1000000000.p'
  checkBatch(input)
}

console.log('BigInt order model matched', {
  seed, attachmentSeed, spillSeed, recoverySeed, replacementSeed, projectionSeed, pairs, lists, rows,
})
