// Dedicated classic worker. The build embeds the same release engine in
// an offline-safe URL. No user data or measurement leaves the browser.
const moduleReady = import('./speed.mjs')
const sha = async text => {
  const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text))
  return Array.from(new Uint8Array(hash), x => x.toString(16).padStart(2, '0')).join('')
}

self.onmessage = async event => {
  try {
    const { sample, download } = event.data
    const engine = await moduleReady
    const batch = engine.prepare(sample.label)
    const input = engine.lines(batch, false) + '\n'
    if (await sha(input) !== sample.input ||
        await sha(engine.lines(batch, true) + '\n') !== sample.output) {
      throw new Error('Unexpected corpus or reference digest')
    }
    if (download) {
      self.postMessage({ type: 'input', input })
      return
    }
    self.postMessage({ type: 'ready' })
    for (let step = 0; step < 40; step++) {
      const method = engine.methodAt(step)
      // The MoonBit function checks the entire output and original input
      // after stopping its clock. A failed guard rejects the whole run.
      const ms = engine.timeMs(batch, step)
      if (!Number.isFinite(ms) || ms < 0) throw new Error('Invalid time')
      self.postMessage({ type: 'pass', step, method, ms })
    }
    self.postMessage({ type: 'done' })
  } catch (error) {
    self.postMessage({ type: 'failure', reason: String(error.message || error) })
  }
}
