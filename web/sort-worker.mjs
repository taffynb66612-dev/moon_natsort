const engine = import(self.engineURL || './engine.mjs')

// Use the same compiled comparator for checking and ordering the original rows.
self.onmessage = async ({ data }) => {
  const { id, text, mode, ignore, reverse, unique, lexical } = data
  try {
    const { sortLines, compareLines } = await engine
    const start = performance.now()
    const sorted = sortLines(text, mode, ignore, reverse, unique, lexical)
    const lines = text.split('\n')
    let violation = 0
    for (let i = 1; i < lines.length; i++) {
      const cmp = compareLines(lines[i - 1], lines[i], mode, ignore, reverse, lexical)
      if (cmp > 0 || (cmp === 0 && unique)) {
        violation = cmp === 0 ? -(i + 1) : i + 1
        break
      }
    }
    self.postMessage({ id, sorted, violation, ms: performance.now() - start })
  } catch {
    self.postMessage({ id, error: true })
  }
}
