// Keep offsets into the original text for jump-to-line. A final delimiter
// ends a row, while a second delimiter adds an empty row, just like the CLI.
export function indexList(text) {
  if (text.length > byteLimit || new TextEncoder().encode(text).length > byteLimit) return null
  const starts = []
  for (let i = text.startsWith('\uFEFF') ? 1 : 0; i < text.length;) {
    if (starts.length >= rowLimit) return null
    starts.push(i)
    const end = text.indexOf('\n', i)
    if (end === -1) break
    i = end + 1
  }
  return starts
}

export const rowLimit = 50000
export const byteLimit = 6 * 1024 * 1024

export function folderList(files) {
  if (!files.length || files.length > rowLimit) return null
  const rows = []
  let length = 0
  for (const file of files) {
    const path = file.webkitRelativePath
    const root = path?.indexOf('/')
    if (!root || root < 0 || /[\r\n]/.test(path) || root + 1 === path.length) return null
    const row = path.slice(root + 1)
    length += row.length + Number(rows.length > 0)
    if (length > byteLimit) return null
    rows.push(row)
  }
  // No media data is accessed. Sorting gives a reproducible order even if
  // two browsers enumerate a directory differently.
  const text = rows.sort().join('\n')
  return text.startsWith('\uFEFF') || !indexList(text) ? null : text
}

export function deliverySample(fixtures, name, makeExample) {
  if (name === 'catalogs') {
    const cosmos = makeExample(fixtures, 'cosmos', false).text
    const sintel = makeExample(fixtures, 'sintel', false).text
    return { expected: cosmos + '\n' + sintel, actual: sintel }
  }
  if (name === 'paths') {
    return {
      expected: 'Day2/Shot1.exr\nDay2/Shot2.exr\nDay10/Shot1.exr\n片头/Title.srt',
      actual: 'day10\\shot1.exr\nDay2\\Shot1.exr\n片头/title.srt\nDay2/Shot2.exr',
    }
  }
  return { expected: fixtures.expected, actual: fixtures.actual }
}

// Preserve the engine's ordering within each category. A blank line has
// no filename, but still belongs to one side and has a real line number.
export function findingsFor(report) {
  const categories = { missing: [], extra_copies: [], unexpected: [], blank: [] }
  const markers = { expected: new Map(), actual: new Map() }
  function push(kind, side, line, name) {
    categories[kind].push({ kind, side, line, name })
    markers[side].set(line, kind)
  }
  for (const kind of ['missing', 'extra_copies', 'unexpected']) {
    const side = kind === 'missing' ? 'expected' : 'actual'
    for (const row of report[kind]) push(kind, side, row.line, row.name)
  }
  for (const side of ['expected', 'actual']) {
    for (const line of report['blank_' + side + '_lines']) push('blank', side, line, '')
  }
  return { markers, filters: { all: Object.values(categories).flat(), ...categories } }
}

// Only the optional Rust fixture needs gzip support. Other samples, pasted
// names and file imports can run even in a browser without this API.
export async function rustExample(base64) {
  const bytes = Uint8Array.from(atob(base64), c => c.charCodeAt(0))
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))
  const expected = await new Response(stream).text()
  const paths = expected.split('\n')
  if (paths.pop() !== '' || paths.length !== 37572) throw new Error('Unexpected Rust list')
  const kept = paths.filter(path => !path.startsWith('async-await/'))
  if (kept.length !== 36795) throw new Error('Unexpected Rust directory')
  // A copy of the public list is deliberately wrong. No upstream files are read.
  return { expected, actual: kept.concat(kept.slice(0, 777)).join('\n') + '\n' }
}

// Used only for the built-in example. Keep every matched row at its original
// position and fill surplus slots with the reported missing names.
export function repairExample(actual, report) {
  const rows = actual.split('\n')
  if (report.missing.length !== report.extra_copies.length || !report.missing.length ||
      report.unexpected.length || report.blank_expected_lines.length || report.blank_actual_lines.length) {
    throw new Error('The demonstration needs one replacement per extra copy')
  }
  report.extra_copies.forEach(({ line, name }, i) => {
    if (rows[line - 1] !== name) throw new Error('Example changed')
    rows[line - 1] = report.missing[i].name
  })
  return rows.join('\n')
}

// The overview locates evidence in input order, independent of report order.
// At most 160 marks are painted per side. A mark represents a nonempty bin.
export function rowOverview(length, markers) {
  if (!length || !markers.size) return null
  const bins = new Array(Math.min(length, 160)).fill(false)
  let first = length
  for (const line of markers.keys()) {
    bins[Math.floor((line - 1) * bins.length / length)] = true
    first = Math.min(first, line)
  }
  const ranges = []
  for (let start = 0; start < bins.length; start++) {
    if (!bins[start]) continue
    let end = start + 1
    while (bins[end]) end++
    ranges.push([start / bins.length, (end - start) / bins.length])
    start = end - 1
  }
  return { first, ranges }
}
