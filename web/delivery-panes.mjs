// Each editor has a small row-number gutter and an optional window over
// large imports. Only an explicit Edit action mounts the entire long text.
const rowHeight = parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--row'))
const padding = parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--pad'))
const sides = ['expected', 'actual']
const panes = {}
let pairs = null

function createPane(side) {
  const field = $(side), preview = $(side + 'Preview'), edit = $(side + 'Edit')
  const ruler = $(side + 'Ruler')
  let text = '', starts = [], editing = false, active = 0
  let markers = new Map()
  const viewport = () => preview.hidden ? field : preview

  function range(line) {
    const start = starts[line - 1]
    const end = starts[line] ?? text.length
    return [start, end - Number(text[end - 1] === '\n')]
  }

  function paint() {
    if (!starts) {
      ruler.replaceChildren()
      return
    }
    const pane = viewport()
    const first = Math.max(0, Math.floor(pane.scrollTop / rowHeight) - 1)
    const last = Math.min(starts.length, first + Math.ceil(pane.clientHeight / rowHeight) + 3)
    const lines = document.createDocumentFragment(), numbers = document.createDocumentFragment()
    for (let i = first; i < last; i++) {
      const top = padding + i * rowHeight - 2
      const number = element('div', i + 1, markers.get(i + 1))
      number.style.top = top - pane.scrollTop + 'px'
      numbers.append(number)
      if (preview.hidden) continue
      const row = element('div', text.slice(...range(i + 1)), active === i + 1 ? 'active' : '')
      row.style.top = top + 'px'
      row.setAttribute('role', 'listitem')
      row.setAttribute('aria-posinset', i + 1)
      row.setAttribute('aria-setsize', starts.length)
      lines.append(row)
    }
    ruler.replaceChildren(numbers)
    if (!preview.hidden) preview.firstElementChild.replaceChildren(lines)
  }

  function label() {
    field.placeholder = t('paste')
    $(side + 'Count').textContent = starts ? count(starts.length) : '—'
    edit.textContent = t(preview.hidden ? 'preview' : 'edit')
    preview.setAttribute('aria-label', t(side) + ' · ' + t('preview'))
  }

  function show() {
    const large = starts && (starts.length > 1500 || text.length > 131072)
    if (!large) editing = false
    const virtual = large && !editing
    field.hidden = Boolean(virtual)
    preview.hidden = !virtual
    edit.hidden = !large
    edit.classList.toggle('preview-control', !!large)
    ruler.classList.toggle('wide', starts?.length > 999)
    if (virtual) {
      field.value = ''
      preview.firstElementChild.style.height = starts.length * rowHeight + padding * 2 - 4 + 'px'
    } else {
      preview.firstElementChild.replaceChildren()
      if (field.value !== text) field.value = text
    }
    label()
    paint()
  }

  function set(value, input = false) {
    text = value.replace(/\r\n?/g, '\n')
    starts = indexList(text)
    active = 0
    editing = input
    if (!input) {
      field.scrollTop = preview.scrollTop = 0
      field.scrollLeft = preview.scrollLeft = 0
    }
    show()
  }

  function jump(line) {
    const pane = viewport()
    active = line
    pane.focus({ preventScroll: true })
    if (preview.hidden) field.setSelectionRange(...range(line))
    pane.scrollTop = (line - 0.5) * rowHeight + padding - pane.clientHeight / 2
    pane.scrollLeft = 0
    paint()
    pane.scrollIntoView({ block: 'nearest' })
  }

  edit.onclick = () => {
    const top = viewport().scrollTop
    editing = !editing
    show()
    viewport().scrollTop = top
    if (active) jump(active)
    else viewport().focus({ preventScroll: true })
  }
  field.oninput = () => {
    pending.delete(side)
    set(field.value, true)
    sample = ''
    refresh(160)
  }
  preview.onpaste = event => {
    const value = event.clipboardData?.getData('text/plain')
    if (value) {
      event.preventDefault()
      replaceSide(side, value)
    }
  }
  field.onscroll = preview.onscroll = () => { paint(); draw() }
  return {
    set, jump, paint, label, mark(next = new Map()) { markers = next; paint() },
    get value() { return text }, get size() { return starts?.length },
    y(line) { return padding + (line - 0.5) * rowHeight - viewport().scrollTop },
    get markers() { return markers },
  }
}

function draw() {
  const svg = $('links'), width = svg.clientWidth
  svg.replaceChildren()
  if (!width || !pairs) return
  function shape(tag, parent, attrs) {
    const node = document.createElementNS(svg.namespaceURI, tag)
    for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value)
    parent.append(node)
    return node
  }
  const left = 7, right = width - 7
  const dot = (group, x, y) => shape('circle', group, { cx: x, cy: y, r: 3.8 })
  for (const [i, j] of pairs) {
    const a = panes.expected.y(i), b = panes.actual.y(j)
    const curve = 'M' + left + ' ' + a + ' C' + width * .48 + ' ' + a + ' ' + width * .52 + ' ' + b + ' ' + right + ' ' + b
    shape('path', svg, { d: curve })
    dot(svg, left, a)
    dot(svg, right, b)
  }
  for (const side of sides) {
    const x = side === 'expected' ? left : right
    const step = (side === 'expected' ? 1 : -1) * Math.min(22, width * .21)
    for (const [line, kind] of panes[side].markers) {
      const y = panes[side].y(line)
      const group = shape('g', svg, { class: kind })
      shape('path', group, { d: 'M' + x + ' ' + y + 'h' + step + 'm0 -4v8' })
      dot(group, x, y)
    }
  }
}
