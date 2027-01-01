const $ = id => document.getElementById(id)
const { cases, kit } = JSON.parse($('fixtures').textContent)
const buttons = document.querySelectorAll('[data-case]')
const url = new URL(location.href)
let lang = Number(url.searchParams.get('lang') === 'en')
const t = key => copy[key][lang]
let mode = url.searchParams.get('case')
if (!Object.hasOwn(cases, mode)) mode = 'images'
let descending = false
let names = cases[mode].names
let selected = cases[mode].focus
let order, index, moved, thread
let request = 0
const isLocal = location.protocol === 'file:'
$('kit').href = 'data:application/zip;base64,' + kit
const pad = i => String(i + 1).padStart(2, '0')
const page = i => Math.floor(i / 2) + 1
const pageName = n => lang ? 'Page ' + n : '第 ' + n + ' 页'

function writeURL() {
  if (isLocal) return
  // Never serialize input, selection, or private names, even as a fragment.
  const clean = new URL(location.pathname, location.origin)
  if (mode !== 'personal') clean.searchParams.set('case', mode)
  if (lang) clean.searchParams.set('lang', 'en')
  history.replaceState(null, '', clean)
}

function labels() {
  document.documentElement.lang = lang ? 'en' : 'zh-CN'
  document.title = (lang ? 'Integration lab' : '排序接入试验') + ' · moon_natsort'
  $('lang').textContent = lang ? '中文' : 'EN'
  for (const el of document.querySelectorAll('[data-t]')) el.textContent = t(el.dataset.t)
  for (const id of ['prev', 'next', 'reverse', 'close', 'steps']) $(id).setAttribute('aria-label', t(id))
  $('home').href = $('lab').href = toolLink('', lang)
  const demo = toolLink('delivery.html', lang)
  $('delivery').href = demo + (demo.includes('?') ? '&' : '?') + 'sample=rust'
  const speed = toolLink('benchmark.html', lang)
  $('bench').href = speed + (speed.includes('?') ? '&' : '?') + 'native=mixed-tails&revision=index'
  $('left').setAttribute('aria-label', t(mode === 'personal' ? 'pasted' : 'original'))
  $('leftTitle').textContent = $('left').getAttribute('aria-label')
  $('rightTitle').textContent = t(descending ? 'reversed' : 'after')
  $('right').setAttribute('aria-label', $('rightTitle').textContent)
  $('dir').textContent = t(descending ? 'desc' : 'asc')
  $('reverse').setAttribute('aria-pressed', String(descending))
  $('question').textContent = t(mode + 'Q')
  $('why').textContent = t(mode + 'Why')
  $('method').textContent = t(mode + 'How')
  $('source').hidden = mode === 'personal'
  if (mode !== 'personal') {
    $('source').href = cases[mode].source
    $('source').textContent = t('source')
  } else $('source').removeAttribute('href')
  for (const button of buttons) button.setAttribute('aria-pressed', String(button.dataset.case === mode))
  showToolkitLink(lang)
  writeURL()
}

function makeRow(id, row) {
  const button = document.createElement('button')
  button.className = 'row'
  button.type = 'button'
  button.dataset.id = id
  button.setAttribute('aria-pressed', String(id === selected))
  const pos = document.createElement('span')
  pos.className = 'rank'
  pos.textContent = pad(row)
  const name = document.createElement('bdi')
  name.textContent = names[id] || t('blank')
  button.append(pos, name)
  if (mode === 'media') {
    const tag = document.createElement('span')
    tag.className = 'page'
    tag.textContent = 'P' + page(row)
    button.append(tag)
  }
  button.title = (lang ? 'Source row ' : '原行号 ') + (id + 1)
  button.addEventListener('click', () => {
    select(id, button.parentElement.id)
  })
  return button
}

function linkRows(edges, count) {
  const svg = $('links')
  // Set a definite height. An intrinsic SVG aspect ratio must not stretch
  // the grid on a wide screen and move the links off the row centres.
  svg.style.height = 'calc(var(--row) * ' + count + ')'
  svg.setAttribute('viewBox', '0 0 180 ' + count * 46)
  svg.replaceChildren()
  for (const { id, i, j } of edges) {
    const y1 = 46 * i + 23, y2 = 46 * j + 23
    const path = document.createElementNS('http://www.w3.org/2000/svg', 'path')
    path.setAttribute('d', 'M0 ' + y1 + ' C80 ' + y1 + ' 100 ' + y2 + ' 180 ' + y2)
    if (id === selected) {
      path.classList.add('current')
      svg.append(path)
    } else svg.prepend(path)
  }
}

function select(id, focus) {
  if (!order || id < 0 || id >= names.length) return
  selected = id
  const { left, right, edges, a, b } = trialWindows(order, index, selected)
  $('left').replaceChildren(...left.map((k, i) => makeRow(k, a + i)))
  $('right').replaceChildren(...right.map((k, i) => makeRow(k, b + i)))
  linkRows(edges, left.length)
  const pos = index[id]
  $('from').textContent = pad(id)
  $('to').textContent = pad(pos)
  $('name').textContent = names[id] || t('blank')
  const same = id === pos
  const shift = same ? (lang ? 'Unchanged' : '位置不变') :
    lang ? 'Moved ' + (pos < id ? 'up ' : 'down ') + Math.abs(pos - id) + ' ' + (Math.abs(pos - id) === 1 ? 'row' : 'rows') :
      (pos < id ? '上移 ' : '下移 ') + Math.abs(pos - id) + ' 行'
  const hint = mode === 'media' ? pageName(page(id)) + ' → ' + pageName(page(pos)) :
    (lang ? 'Source ID ' : '原行号 ') + (id + 1)
  $('note').textContent = shift + '  ·  ' + hint
  $('count').textContent = lang ? moved + ' of ' + names.length + ' rows moved · Names stay local' :
    names.length + ' 行中有 ' + moved + ' 行换位 · 仅在本机处理'
  $('prev').disabled = id === 0
  $('next').disabled = id === names.length - 1
  $('jump').hidden = mode !== 'personal' || names.length <= 6
  $('rowNum').max = names.length
  $('rowNum').value = id + 1
  if (focus) $(focus).querySelector('[data-id="' + id + '"]').focus({ preventScroll: true })
}

function failed() {
  $('chart').setAttribute('aria-busy', 'false')
  $('error').hidden = false
  $('error').textContent = t('problem')
  $('count').textContent = ''
  $('prev').disabled = $('next').disabled = true
  thread?.terminate()
  thread = undefined
}

function launch() {
  const objectURL = URL.createObjectURL(new Blob([$('worker').textContent], { type: 'text/javascript' }))
  try { thread = new Worker(objectURL) } finally { URL.revokeObjectURL(objectURL) }
  thread.onmessage = ({ data }) => {
    if (data.id !== request) return
    if (data.error) return failed()
    try {
      index = positions(data.order, names.length)
      order = data.order
      moved = order.filter((id, i) => id !== i).length
      $('chart').setAttribute('aria-busy', 'false')
      select(selected)
    } catch { failed() }
  }
  thread.onerror = thread.onmessageerror = failed
}

function run() {
  labels()
  order = undefined
  $('error').hidden = $('jump').hidden = true
  $('prev').disabled = $('next').disabled = true
  $('chart').setAttribute('aria-busy', 'true')
  for (const id of ['left', 'right', 'links', 'from', 'to', 'name', 'note']) $(id).replaceChildren()
  $('count').textContent = t('pending')
  try {
    if (!thread) launch()
    // A leading BOM and a final terminator protect a real first BOM or last blank row.
    thread.postMessage({ id: ++request, text: '\uFEFF' + names.join('\n') + '\n', descending })
  } catch { failed() }
}

for (const button of buttons) button.onclick = () => {
  mode = button.dataset.case
  names = cases[mode].names
  selected = cases[mode].focus
  $('text').value = ''
  descending = false
  run()
}
$('reverse').onclick = () => { descending = !descending; run() }
$('prev').onclick = () => select(selected - 1)
$('next').onclick = () => select(selected + 1)
$('jumpTo').onclick = () => {
  if ($('rowNum').reportValidity()) select(Number($('rowNum').value) - 1)
}
$('rowNum').onkeydown = event => { if (event.key === 'Enter') $('jumpTo').click() }
$('lang').onclick = () => {
  lang = 1 - lang
  labels()
  if (order) select(selected)
}
$('custom').onclick = () => {
  $('warning').textContent = ''
  $('text').value = mode === 'personal' ? names.join('\n') + '\n' : ''
  $('input').showModal()
  $('text').focus()
}
// Bound a large paste before asking the editor to lay out thousands of
// rows. Read only the plain-text payload of this explicit paste event.
$('text').onpaste = event => {
  const field = $('text')
  const value = event.clipboardData?.getData('text/plain')
  if (!value || value.length < 4000) return
  event.preventDefault()
  const patch = value.replace(/\r\n?/g, '\n')
  const composed = field.value.slice(0, field.selectionStart) + patch +
    field.value.slice(field.selectionEnd)
  const result = trialInput(composed)
  $('warning').textContent = result.error ? t(result.error) : ''
  if (!result.error) field.setRangeText(patch, field.selectionStart, field.selectionEnd, 'end')
}
$('clear').onclick = () => {
  $('text').value = $('warning').textContent = ''
  $('text').focus()
}
$('close').onclick = () => $('input').close()
$('input').onclose = () => { $('text').value = '' }
$('apply').onclick = () => {
  const result = trialInput($('text').value)
  if (result.error) {
    $('warning').textContent = t(result.error)
    return
  }
  mode = 'personal'
  names = result.names
  selected = 0
  descending = false
  $('input').close()
  run()
}

for (const side of ['left', 'right']) {
  $(side).classList.add('stack')
  $(side).setAttribute('role', 'group')
}
run()
