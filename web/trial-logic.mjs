// The default order in each case is a recorded sequence. All live proposed
// orders, including custom data, come from the embedded MoonBit worker.
export function trialInput(text) {
  if (text.length > 524288 || new TextEncoder().encode(text).length > 524288) return { error: 'tooMany' }
  const normalized = text.replace(/^\uFEFF/, '').replace(/\r\n?/g, '\n')
  if (!normalized) return { error: 'noRows' }
  const names = normalized.replace(/\n$/, '').split('\n')
  if (names.length > 5000) return { error: 'tooMany' }
  return { names }
}

export function positions(order, count) {
  if (!Array.isArray(order) || order.length !== count) throw new Error('Unexpected size')
  const index = Array(count).fill(-1)
  order.forEach((id, pos) => {
    if (!Number.isInteger(id) || id < 0 || id >= count || index[id] !== -1) {
      throw new Error('Invalid source ID')
    }
    index[id] = pos
  })
  return index
}

export function windowStart(focus, length) {
  return Math.max(0, Math.min(length - 6, focus - 2))
}

export function trialWindows(order, index, selected) {
  const a = windowStart(selected, order.length)
  const b = windowStart(index[selected], order.length)
  const left = Array.from({ length: Math.min(6, order.length) }, (_, i) => a + i)
  const right = order.slice(b, b + 6)
  const edges = left.map((id, i) => ({ id, i, j: index[id] - b }))
    .filter(edge => edge.j >= 0 && edge.j < right.length)
  return { left, right, edges, a, b }
}
