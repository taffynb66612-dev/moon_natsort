// Exercise the bytes shipped in the ZIP. No extraction or browser dependency.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { once } from 'node:events'
import { readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { Worker } from 'node:worker_threads'
import { toolLink } from '../web/tool-links.mjs'

const folder = '_build/site/'
const archive = 'moon_natsort-offline.zip'
const checksum = createHash('sha256').update(readFileSync(folder + archive)).digest('hex')
assert.equal(readFileSync(folder + archive + '.sha256', 'utf8'), checksum + '  ' + archive + '\n')
const site = readFileSync(folder + 'index.html', 'utf8')
assert.ok(site.includes('href="./' + archive + '" download'))
const python = process.platform === 'win32' ? 'python' : 'python3'
// Fixed entry order, timestamps and file modes make repeats on the same
// build inputs and compression implementation directly comparable.
execFileSync(python, ['-B', 'scripts/package-offline.py'])
assert.equal(createHash('sha256').update(readFileSync(folder + archive)).digest('hex'), checksum)
function read(name) {
  return execFileSync(python, ['-c',
    'import sys,zipfile; sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]))',
    folder + archive, name], { maxBuffer: 4 * 1024 * 1024 })
}
const hashes = read('SHA256SUMS').toString().trimEnd().split('\n')
const names = readFileSync('verification/delivery/offline.txt', 'utf8').trimEnd().split(/\r?\n/)
const files = {}
for (const line of hashes) {
  const [digest, name] = line.split('  ')
  const payload = read(name)
  assert.ok(names.includes(name) && !Object.hasOwn(files, name))
  assert.equal(createHash('sha256').update(payload).digest('hex'), digest)
  files[name] = payload.toString('utf8')
}
assert.deepEqual(Object.keys(files).sort(), names.filter(x => x !== 'SHA256SUMS').sort())
assert.equal(files['licenses.txt'], readFileSync(folder + 'licenses.txt', 'utf8'))
for (const name of names.filter(n => n.endsWith('.html'))) {
  const html = files[name]
  assert.doesNotMatch(html, /<(?:img|script)\b[^>]*\bsrc="(?!data:)/)
  assert.doesNotMatch(html, /<link\b[^>]*\bhref="(?!data:)/)
  assert.match(html, /connect-src 'none'/)
  const [, application] = html.match(/<script type="module">([\s\S]+?)<\/script>/)
  execFileSync(process.execPath, ['--input-type=module', '--check'], { input: application })
  if (name !== 'index.html') {
    assert.match(html, /<html lang="zh-CN" data-suite>/)
    assert.equal(html.replace(' data-suite>', '>'), readFileSync(folder + name, 'utf8'))
  }
  for (const english of [false, true]) {
    const dest = name === 'index.html' ? '' : name
    const query = english ? '?lang=en' : ''
    assert.equal(toolLink(dest, english, 'file:', true), './' + name + query)
    assert.equal(toolLink(dest, english, 'https:', false), './' + dest + query)
    assert.equal(toolLink(dest, english, 'file:', false),
      'https://taffynb66612-dev.github.io/moon_natsort/' + dest + query)
  }
}

const listing = files['delivery.html']
assert.match(listing, /data-sample="rust"/)
assert.match(listing, /The Rust Project Contributors/)
assert.match(files['licenses.txt'], /The Rust Project Contributors/)
const data = JSON.parse(listing.match(/<script type="application\/json" id="fixtures">(.+?)<\/script>/)[1])
assert.deepEqual(Buffer.from(data.rust, 'base64'), readFileSync('verification/rust_ui/paths.txt.gz'))
const lab = files['index.html']
assert.doesNotMatch(lab, /moon_natsort-offline\.zip/)
assert.ok(lab.includes(readFileSync(folder + 'app.mjs', 'utf8')))
const [, payload] = lab.match(/<script type="application\/json" id="offlineLab">(.+?)<\/script>/)
const { engine, task, samples } = JSON.parse(payload)
assert.ok(engine.startsWith('data:text/javascript;base64,'))
assert.deepEqual(Buffer.from(engine.split(',')[1], 'base64'), readFileSync(folder + 'engine.mjs'))
assert.equal(task, readFileSync(folder + 'sort-worker.mjs', 'utf8'))
assert.deepEqual(samples, (await import(pathToFileURL(folder + 'samples.mjs'))).default)
const thread = new Worker([
  "const { parentPort, workerData } = require('node:worker_threads')",
  'const self = { engineURL: workerData, postMessage: value => parentPort.postMessage(value) }',
  task,
  "parentPort.on('message', data => self.onmessage({ data }))",
].join('\n'), { eval: true, workerData: engine })
let id = 0
async function sort(text, options = {}) {
  const received = once(thread, 'message', { signal: AbortSignal.timeout(30000) })
  thread.postMessage({ id: ++id, text, mode: 0, ignore: false, reverse: false,
    unique: false, lexical: false, ...options })
  const [result] = await received
  assert.equal(result.id, id)
  assert.ok(!result.error && Number.isFinite(result.ms))
  return result
}
try {
  for (const [sample, fixture, options] of [
    ['assets', 'path', { mode: 1 }], ['assets', 'basename', { mode: 2 }],
    ['versions', 'versions', {}], ['logs', 'logs', { ignore: true, unique: true }],
  ]) {
    const expected = readFileSync('examples/expected/' + fixture + '.txt', 'utf8')
      .replaceAll('\r\n', '\n').replace(/\n$/, '')
    const result = await sort(samples[sample].text, options)
    assert.equal(result.sorted, expected)
  }
  assert.equal((await sort('x10\nx2')).violation, 2)
  assert.equal((await sort('x10\nx2', { lexical: true })).violation, 0)
  assert.equal((await sort('A2\na2', { ignore: true, unique: true })).violation, -2)
  assert.equal((await sort('图10\n图2\n图02', { reverse: true })).sorted, '图10\n图02\n图2')
  const ordered = Array.from({ length: 10000 }, (_, i) => 'frame' + Math.floor(i / 2) + (i % 2 ? '.json' : '.exr'))
  const shuffled = ordered.map((_, i) => ordered[(i * 7919) % ordered.length])
  assert.equal((await sort(shuffled.join('\n'))).sorted, ordered.join('\n'))
  const { captionExample } = await import(engine)
  const captions = captionExample()
  const cli = execFileSync('moon', ['run', 'verification/numbered', '--target', 'wasm', '--', '--dump', 'captions'],
    { encoding: 'utf8' }).replaceAll('\r\n', '\n').replace(/\n$/, '')
  assert.equal(captions, cli)
  const langs = 'ar de en es fi fr hi id it ja ko nl pl pt ru sv th tr vi zh'.split(' ')
  const answer = Array.from({ length: 500 }, (_, id) =>
    langs.map(lang => 'shot' + id + '.' + lang + '.srt')).flat()
  assert.equal((await sort(captions)).sorted, answer.join('\n'))
  assert.equal((await sort(captions, { reverse: true })).sorted, answer.reverse().join('\n'))
  console.log('Offline ZIP: all digests, five applications, navigation and ' + id + ' worker runs passed')
} finally {
  await thread.terminate()
}
