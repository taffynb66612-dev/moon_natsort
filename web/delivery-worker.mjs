// This classic worker also runs from the downloaded HTML, without a network.
const engine = import('./engine.mjs')

function lines(text) {
  const plain = text.replace(/^\uFEFF/, '')
  if (!plain) return []
  return plain.replace(/\r\n?/g, '\n').replace(/\n$/, '').split('\n')
}

// The actual verdict and every finding come from MoonBit. Only a small
// diagram needs pair coordinates. Derive them with the same comparator,
// omitting all reported indices. Large reports never take this nested loop.
function links(compare, input, result) {
  const { expected, actual, paths, fold } = input
  if (Math.max(result.expected_rows, result.actual_rows) > 64 ||
      expected.length + actual.length > 32768) return null
  const a = lines(expected), b = lines(actual)
  const excluded = new Set([...result.blank_expected_lines, ...result.missing.map(x => x.line)])
  const used = new Set([...result.blank_actual_lines, ...result.unexpected.map(x => x.line),
    ...result.extra_copies.map(x => x.line)])
  const matches = []
  for (let i = 0; i < a.length; i++) {
    if (excluded.has(i + 1)) continue
    const j = b.findIndex((name, k) => !used.has(k + 1) &&
      compare(a[i], name, paths ? 1 : 0, fold, false, false) === 0)
    if (j === -1) return null
    used.add(j + 1)
    matches.push([i + 1, j + 1])
  }
  return matches.length === result.matched ? matches : null
}

self.onmessage = async ({ data }) => {
  const { revision, expected, actual, paths, fold, reverse } = data
  try {
    const { inspectDelivery, compareLines } = await engine
    const { report, missing_folders } = JSON.parse(inspectDelivery(expected, actual, paths, fold, reverse))
    self.postMessage({ revision, report, missing_folders, pairs: links(compareLines, data, report) })
  } catch {
    self.postMessage({ revision, failed: true })
  }
}
