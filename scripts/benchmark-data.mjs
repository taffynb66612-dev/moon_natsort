// Assemble a compact record from the published raw CSVs. Reconstruct the
// reference independently here so a regression in MoonBit's corpus generator
// cannot quietly change the benchmark being measured in the browser.
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
const dir = 'verification/numbered/'
const read = name => readFileSync(dir + name, 'utf8')
const sha256 = bytes => createHash('sha256').update(bytes).digest('hex')
const methods = ['previous', 'cached', 'shared', 'adaptive']
const catalogs = JSON.parse(read('catalogs.json'))
const inputs = ['mixed', 'exception', 'irregular', 'excess', 'cosmos',
  'cosmos-ordered', 'sintel', 'sintel-ordered']

export function reference(label) {
  const catalog = catalogs.find(c => label.split('-')[0] === c.name)
  const n = catalog?.count ?? 10000
  const sorted = Array.from({ length: n }, (_, i) => {
    if (catalog) {
      const number = String(i + catalog.first).padStart(catalog.width, '0')
      return catalog.directory + catalog.stem + number + catalog.extension
    }
    if (label === 'exception' && i === n - 1) return 'z-end'
    if (label === 'irregular') return i < n / 2 ? 'a' + i + '/frame1' : 'd' + i + '/raw'
    if (label === 'excess' && i < n / 25) return '.note' + i + '.md'
    return 'dir' + Math.floor(i / 100) + '/file' + (i % 100) + '.txt'
  })
  if (catalog && sha256(sorted.join('\n') + '\n') !== catalog.digest) {
    throw new Error('Catalog digest changed for ' + label)
  }
  const input = label.endsWith('-ordered')
    ? sorted.slice() : sorted.map((_, i) => sorted[(i * 7919 + 37) % n])
  if (label === 'exception') {
    const index = input.indexOf('z-end')
    const next = input[n - 2]
    input[n - 2] = 'z-end'
    input[index] = next
  }
  return { input, sorted }
}

function timings(file) {
  // The checked-in files only use simple ASCII identifiers and decimal numbers.
  const [header, ...lines] = read(file).trim().split(/\r?\n/)
  if (header !== 'scope,target,case,rows,strategy,median_ms,ms_1,ms_2,ms_3,ms_4,ms_5,ms_6,ms_7,ms_8') {
    throw new Error('Unexpected CSV schema in ' + file)
  }
  return lines.map(line => {
    const [scope, target, label, rows, method, median, ...values] = line.split(',')
    const ms = values.map(Number)
    const sorted = ms.slice().sort((a, b) => a - b)
    if (ms.length !== 8 || ms.some(x => !Number.isFinite(x) || x < 0)
      || !Number.isFinite(+median) || Math.abs((sorted[3] + sorted[4]) / 2 - median) > 1e-8) {
      throw new Error('Invalid measurement row in ' + file)
    }
    return { scope, target, label, rows: Number(rows), method, ms }
  })
}

export function records(engine) {
  const data = {}
  const initial = timings('observations.csv'), latest = timings('exceptions.csv')
  for (const label of inputs) {
    const { input, sorted } = reference(label)
    const catalog = catalogs.some(x => label.startsWith(x.name))
    const rows = catalog ? initial : latest
    const samples = {}
    for (const backend of ['native', 'wasm', 'wasm-gc', 'js']) {
      const choose = (scope, method) => {
        const found = rows.filter(r => r.scope === scope && r.label === label &&
          r.target === backend && r.method === method && r.rows === input.length)
        if (found.length !== 1) throw new Error('Missing or duplicate sample ' + label)
        return found[0].ms
      }
      samples[backend] = methods.map(m => choose('library', m))
      if (backend === 'native' && catalog && !label.endsWith('-ordered')) {
        samples.cli = ['previous', 'adaptive'].map(m => choose('cli', m))
      }
    }
    data[label] = {
      label, n: input.length, samples,
      commit: catalog ? 'b86b8cb' : '1e4d760',
      input: sha256(input.join('\n') + '\n'),
      output: sha256(sorted.join('\n') + '\n'),
      first: input[0], last: input.at(-1),
    }
  }
  return { data, engine: sha256(engine), methods }
}
