// Pure reference model shared by the web engine and directory replay.
const cmp = (a, b) => a < b ? -1 : a > b ? 1 : 0
function tokenize(name, mode, ignoreCase) {
  const path = mode === 0 ? [name] : name.split(/[\\/]/)
  return (mode === 2 ? path.slice(-1) : path).map(part => {
    const chunks = part.match(/[0-9]+|[^0-9]+/g) || []
    return chunks.map(s => {
      if (/^[0-9]/.test(s)) return { band: 1, data: BigInt(s), width: s.length }
      const data = ignoreCase ? s.replace(/[A-Z]/g, x => x.toLowerCase()) : s
      return { band: s[0] < '0' ? 0 : 2, data }
    })
  })
}

// A component's numeric widths only matter after value/text equality.
function component(a, b) {
  let widths = 0
  for (let i = 0; i < Math.min(a.length, b.length); i++) {
    const x = a[i], y = b[i]
    const diff = cmp(x.band, y.band) || cmp(x.data, y.data)
    if (diff) return diff
    if (x.band === 1) widths ||= cmp(x.width, y.width)
  }
  return cmp(a.length, b.length) || widths
}

function order(a, b) {
  for (let i = 0; i < Math.min(a.length, b.length); i++) {
    const diff = component(a[i], b[i])
    if (diff) return diff
  }
  return cmp(a.length, b.length)
}

export { cmp, tokenize, order }
