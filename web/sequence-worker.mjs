// Embedded in the same HTML document as the compiled MoonBit module.
// A classic worker also runs from a file: document with the network disabled.
// The build embeds the module as a data URL. No engine fetch is necessary.
const engine = import('./engine.mjs')

self.onmessage = async ({ data: { revision, text, bounds } }) => {
  try {
    const { auditLines } = await engine
    const json = auditLines(text, bounds)
    self.postMessage({ revision, json })
  } catch {
    self.postMessage({ revision, failed: true })
  }
}
