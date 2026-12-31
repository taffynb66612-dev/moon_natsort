// Exercise the exact worker and sample data in the downloadable HTML file.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { once } from 'node:events'
import { readFileSync } from 'node:fs'
import { Worker } from 'node:worker_threads'
import { example } from '../web/sequence-examples.mjs'

const html = readFileSync('_build/site/sequence.html', 'utf8')
assert.doesNotMatch(html, /<(?:img|script)\b[^>]*\bsrc="(?!data:)/)
assert.doesNotMatch(html, /<link\b[^>]*\bhref="(?!data:)/)
assert.match(html, /connect-src 'none'/)
const code = html.match(/<script type="text\/plain" id="worker">([\s\S]+?)<\/script>/)[1]
const compiled = code.match(/import\('data:text\/javascript;base64,([A-Za-z0-9+/=]+)'\)/)[1]
assert.deepEqual(Buffer.from(compiled, 'base64'), readFileSync('_build/site/engine.mjs'))
const fixtures = JSON.parse(html.match(/<script type="application\/json" id="fixtures">(.+?)<\/script>/)[1])
assert.equal(fixtures.frames, readFileSync('examples/frames.txt', 'utf8').trimEnd())
assert.equal(fixtures.catalogs.length, 2)

// Bridge browser message events to a real worker thread with no browser dependency.
const thread = new Worker([
  "const { parentPort } = require('node:worker_threads')",
  'const self = { postMessage: value => parentPort.postMessage(value) }',
  code,
  "parentPort.on('message', data => self.onmessage({ data }))",
].join('\n'), { eval: true })
let revision = 0
async function audit(text, bounds) {
  const received = once(thread, 'message', { signal: AbortSignal.timeout(30000) })
  thread.postMessage({ revision: ++revision, text, bounds })
  const [result] = await received
  assert.equal(result.revision, revision)
  assert.equal(result.failed, undefined)
  return JSON.parse(result.json)
}
async function sameAsCli(text, bounds) {
  const report = await audit(text, bounds)
  const extra = bounds ? ['--expect', bounds] : []
  const output = execFileSync('moon', ['run', 'cmd/main', '--target', 'wasm', '--', '--audit', ...extra],
    { input: text, encoding: 'utf8', maxBuffer: 12 * 1024 * 1024 })
  assert.deepEqual(report, JSON.parse(output))
  return report
}

try {
  for (const name of ['frames', 'cosmos', 'sintel']) {
    for (const defects of [false, true]) {
      const { text, first, last } = example(fixtures, name, defects)
      const report = await sameAsCli(text, first + '..' + last)
      assert.equal(report.clean, !defects)
      assert.equal(report.groups.length, 1)
      const group = report.groups[0]
      const catalog = fixtures.catalogs.find(x => x.name === name)
      if (catalog && !defects) {
        assert.equal(createHash('sha256').update(text + '\n').digest('hex'), catalog.digest)
        assert.equal(group.distinct, catalog.count)
      }
      if (defects) {
        assert.equal(group.duplicates.length, 1)
        assert.equal(group.missing.length, catalog ? 3 : 1)
        if (!catalog) {
          assert.deepEqual(group.missing, [{ first: '3', last: '4' }])
          assert.deepEqual(group.duplicates, [{ number: '2', lines: [3, 4] }])
        }
      }
    }
  }
  await sameAsCli('\uFEFF🐇/1.mp4\r\n🐇/2.mp4\rfile4\r\rfile04\n', '')
  await sameAsCli('x0\nx1' + '0'.repeat(4096), '')
  await sameAsCli('', '0..0')
  assert.equal(await audit('x1', '8..2'), null)
  console.log('Offline worker, two catalog digests and nine full CLI report comparisons passed.')
} finally {
  await thread.terminate()
}
