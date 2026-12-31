// Use the exact worker and compiled engine embedded in the downloadable HTML.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { Worker } from 'node:worker_threads'
import { reference } from './benchmark-data.mjs'

const read = name => readFileSync(name, 'utf8')
const html = read('_build/site/benchmark.html')
assert.doesNotMatch(html, /<(?:img|script)\b[^>]*\bsrc="(?!data:)/)
assert.doesNotMatch(html, /<link\b[^>]*\bhref="(?!data:)/)
assert.match(html, /connect-src 'none'/)
assert.match(html, /Apache License/)
assert.match(html, /MIT License/)
const code = html.match(/<script type="text\/plain" id="worker">([\s\S]+?)<\/script>/)[1]
const url = code.match(/import\('(data:text\/javascript;base64,[A-Za-z0-9+/=]+)'\)/)[1]
const compiled = Buffer.from(url.split(',')[1], 'base64')
assert.deepEqual(compiled, readFileSync('_build/js/release/build/cmd/speed/speed.js'))
const fixtures = JSON.parse(html.match(/<script type="application\/json" id="fixtures">(.+?)<\/script>/)[1])
const { data, methods } = fixtures
assert.equal(createHash('sha256').update(compiled).digest('hex'), fixtures.engine)
const engine = await import(url)
const helpers = read('web/benchmark-logic.mjs')
assert.ok(html.includes(helpers.trim()))
const uri = 'data:text/javascript;base64,' + Buffer.from(helpers +
  '\nexport { median, orderAt, record, complete, exportCsv }').toString('base64')
const { median, orderAt, record, complete, exportCsv } = await import(uri)

assert.equal(median([]), null)
assert.equal(median([0, 0, 0, 0]), 0)
assert.equal(median([2, 40, 4, 1, 5, 3, 8, 6]), 4.5)
assert.deepEqual(methods, ['previous', 'cached', 'shared', 'adaptive'])
for (let step = 0; step < 40; step++) {
  assert.equal(engine.methodAt(step), methods[orderAt(Math.floor(step / 4))[step % 4]])
}
assert.equal(Object.keys(data).length, 8)
for (const sample of Object.values(data)) {
  const { input, sorted } = reference(sample.label)
  const batch = engine.prepare(sample.label)
  assert.equal(engine.lines(batch, false), input.join('\n'))
  assert.equal(engine.lines(batch, true), sorted.join('\n'))
  assert.equal(sample.n, input.length)
  for (const target of ['native', 'wasm', 'wasm-gc', 'js']) {
    const times = sample.samples[target]
    const lines = exportCsv(sample, target, fixtures.engine, times, methods).trim().split('\r\n')
    assert.equal(lines.length, 33)
    for (const line of lines.slice(1)) {
      const [src, build, kind, id, n, trial, position, method, ms, hash] = line.split(',')
      assert.deepEqual([src, build, kind, id, +n, hash],
        ['recorded', sample.commit, target, sample.label, sample.n, sample.input])
      const index = orderAt(+trial + 1)[+position - 1]
      assert.equal(method, methods[index])
      assert.equal(+ms, times[index][+trial - 1])
    }
  }
}

const thread = new Worker([
  "const { parentPort } = require('node:worker_threads')",
  'const self = { postMessage: message => parentPort.postMessage(message) }',
  code,
  "parentPort.on('message', data => self.onmessage({ data }))",
].join('\n'), { eval: true })

function run(sample, download = false) {
  return new Promise((resolve, reject) => {
    const messages = []
    function end() {
      clearTimeout(timeout)
      thread.off('message', onmessage)
      thread.off('error', onerror)
    }
    function onerror(err) { end(); reject(err) }
    function onmessage(msg) {
      messages.push(msg)
      if (['done', 'failure', 'input'].includes(msg.type)) {
        end()
        resolve(messages)
      }
    }
    const timeout = setTimeout(() => onerror(new Error('Worker did not reply')), 120000)
    thread.on('error', onerror)
    thread.on('message', onmessage)
    thread.postMessage({ sample, download })
  })
}

try {
  const [bad] = await run({ ...data.mixed, output: 'wrong-digest' })
  assert.equal(bad.type, 'failure')
  const [downloaded] = await run(data.exception, true)
  assert.equal(downloaded.input, reference('exception').input.join('\n') + '\n')
  const messages = await run(data.mixed)
  assert.equal(messages[0].type, 'ready', messages[0].reason)
  assert.equal(messages.at(-1).type, 'done')
  const state = { times: methods.map(() => []), next: 0 }
  assert.throws(() => record(state, messages[2], methods))
  assert.throws(() => record(state, { ...messages[1], ms: NaN }, methods))
  assert.equal(complete(state), false)
  for (const msg of messages.slice(1, -1)) record(state, msg, methods)
  assert.equal(complete(state), true)
  const rows = exportCsv(data.mixed, 'local', fixtures.engine, state.times, methods).trim().split('\r\n')
  assert.equal(rows.length, 33)
  for (let i = 0; i < 32; i++) {
    const cells = rows[i + 1].split(',')
    assert.equal(cells[0], 'browser')
    assert.equal(cells[7], messages[9 + i].method)
    assert.equal(+cells[8], messages[9 + i].ms)
  }
  assert.throws(() => record(state, messages[1], methods))
} finally {
  await thread.terminate()
}
console.log('Verified eight corpora, 32 historical exports, invalid digests and one complete 40-sort worker run.')
