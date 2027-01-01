// A classic worker also runs inside the standalone file. Only row IDs
// cross back to the UI. The original strings remain in the user's tab.
const engine = import('./engine.mjs')
self.onmessage = async ({ data }) => {
  const { id, text, descending } = data
  try {
    const { trialRows } = await engine
    const order = JSON.parse(trialRows(text, descending))
    self.postMessage({ id, order })
  } catch {
    self.postMessage({ id, error: true })
  }
}
