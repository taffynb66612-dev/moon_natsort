// The source rows are observations. Recompute every proposed order using
// the actual worker and the same compiled MoonBit engine shipped on Pages.
import assert from 'node:assert/strict'
import { once } from 'node:events'
import { readFileSync } from 'node:fs'
import { Worker } from 'node:worker_threads'
import { positions, trialInput, trialWindows } from '../web/trial-logic.mjs'

const site = '_build/site/'
const html = readFileSync(site + 'trial.html', 'utf8')
const code = html.match(/<script type="text\/plain" id="worker">([\s\S]+?)<\/script>/)[1]
const compiled = code.match(/import\('data:text\/javascript;base64,([A-Za-z0-9+/=]+)'\)/)[1]
assert.deepEqual(Buffer.from(compiled, 'base64'), readFileSync(site + 'engine.mjs'))
const { cases, kit } = JSON.parse(html.match(/<script type="application\/json" id="fixtures">(.+?)<\/script>/)[1])
assert.deepEqual(Buffer.from(kit, 'base64'), readFileSync(site + 'moon_natsort-trial.zip'))
assert.match(html, /connect-src 'none'/)
assert.match(html, /issues\/new\?template=trial-feedback.md"/)
assert.match(html, /<meta name="referrer" content="no-referrer">/)
assert.doesNotMatch(readFileSync('web/trial.mjs', 'utf8'), /localStorage|sessionStorage|innerHTML|sendBeacon|fetch\(/)
assert.deepEqual(trialInput('\uFEFFa\r\nb\r\r\n'), { names: ['a', 'b', ''] })
assert.deepEqual(trialInput('\n'), { names: [''] })
assert.deepEqual(trialInput('  \n a  \n'), { names: ['  ', ' a  '] })
assert.deepEqual(trialInput('\uFEFF'), { error: 'noRows' })
assert.equal(trialInput('a\n'.repeat(5001)).error, 'tooMany')
assert.equal(trialInput('二'.repeat(175000)).error, 'tooMany')
assert.equal(trialInput('x'.repeat(524288)).names.length, 1)
assert.throws(() => positions([2, 0], 2))
assert.throws(() => positions([0, 0], 2))
assert.throws(() => positions([0], 2))
assert.throws(() => positions([0, 1.5], 2))

const expected = {
  images: [0, 1, 4, 5, 2, 3],
  pages: [0, 1, 5, 4, 3, 2],
  media: [0, 4, 5, 1, 2, 3],
}
assert.deepEqual(Object.keys(cases).sort(), Object.keys(expected).sort())

const thread = new Worker([
  "const { parentPort } = require('node:worker_threads')",
  'const self = { postMessage: value => parentPort.postMessage(value) }',
  code,
  "parentPort.on('message', data => self.onmessage({ data }))",
].join('\n'), { eval: true })
let id = 0
async function check(names, descending, want) {
  const pending = once(thread, 'message', { signal: AbortSignal.timeout(30000) })
  thread.postMessage({ id: ++id, text: '\uFEFF' + names.join('\n') + '\n', descending })
  const [reply] = await pending
  assert.deepEqual(reply, { id, order: want })
  const inverse = positions(reply.order, names.length)
  for (let key = 0; key < names.length; key++) {
    const rows = trialWindows(reply.order, inverse, key)
    const edge = rows.edges.find(e => e.id === key)
    assert.ok(edge)
    assert.equal(rows.left[edge.i], key)
    assert.equal(rows.right[edge.j], key)
    assert.equal(rows.a + edge.i, key)
    assert.equal(rows.b + edge.j, inverse[key])
  }
  return inverse
}
try {
  for (const [key, data] of Object.entries(cases)) {
    assert.match(data.source, /^https:\/\/github\.com\/[^/]+\/[^/]+\/blob\/[0-9a-f]{40}\/.+#L\d+-L\d+$/)
    const inverse = await check(data.names, false, expected[key])
    await check(data.names, true, [...expected[key]].reverse())
    assert.equal(inverse[data.focus], key === 'media' ? 1 : 2)
  }
  await check(['clip2', 'clip10', 'clip2', 'clip10'], true, [1, 3, 0, 2])
  await check(['第10集', '', '第2集', ''], false, [1, 3, 2, 0])
  await check(['', ''], false, [0, 1])
  await check(['\uFEFFf1', 'f2'], false, [1, 0])
  await check(['p2-b10', 'p02-b1', 'p2-b1'], false, [2, 1, 0])
  const long = Array.from({ length: 5000 }, (_, i) => 'shot' + (5000 - i))
  await check(long, false, long.map((_, i) => 4999 - i))
  console.log('Trial kit verified. Three fixtures, stable IDs, both directions, size limits and 5,000 row traces passed.')
} finally {
  await thread.terminate()
}
