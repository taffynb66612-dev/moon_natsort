const $ = id => document.getElementById(id)
const fixtures = JSON.parse($('fixtures').textContent)
const params = new URLSearchParams(location.search)
const offline = location.protocol === 'file:'
const count = n => n.toLocaleString('en-US')
const switches = ['paths', 'fold', 'reverse']
const samples = [...document.querySelectorAll('[data-sample]')]
const limit = 32
let lang = Number(params.get('lang') === 'en')
const t = key => messages[key][lang]
let sample = '', previous = null, status = 'running', notice = ''
let report, findings, filter, page, revision = 0, worker, workerURL, timer
const pending = new Map()

function element(tag, text, className) {
  const node = document.createElement(tag)
  if (text !== undefined) node.textContent = text
  if (className) node.className = className
  return node
}

function showNotice(key) {
  notice = key
  $('notice').textContent = key ? t(key) : ''
  $('notice').hidden = !key
}

function showStatus(key) {
  status = key
  const state = $('state')
  state.textContent = t(key)
  state.className = key === 'ready' ? '' : (key === 'running' || key === 'reading') ? 'busy' : 'error'
  $('retry').hidden = key !== 'failed'
}

function translate() {
  document.documentElement.lang = lang ? 'en' : 'zh-CN'
  document.title = t('title') + ' · moon_natsort'
  $('language').textContent = lang ? '中文' : 'EN'
  $('language').setAttribute('aria-label', lang ? '切换到中文' : 'Switch to English')
  $('offline').hidden = offline
  $('local').hidden = !offline
  $('auditLink').href = (offline ? 'https://taffynb66612-dev.github.io/moon_natsort/' : './') + 'sequence.html' + (lang ? '?lang=en' : '')
  $('sortLink').href = (offline ? 'https://taffynb66612-dev.github.io/moon_natsort/' : './') + (lang ? '?lang=en' : '')
  for (const node of document.querySelectorAll('[data-t]')) node.textContent = t(node.dataset.t)
  for (const node of document.querySelectorAll('[data-tip]')) {
    node.title = t(node.dataset.tip)
    node.setAttribute('aria-label', node.title)
  }
  for (const side of sides) panes[side].label()
  showStatus(status)
  showNotice(notice)
  context()
  if (report) render()
}

function context() {
  const preset = samples.some(b => b.dataset.sample === sample)
  for (const b of samples) b.setAttribute('aria-pressed', b.dataset.sample === sample)
  $('undo').hidden = !previous
  $('hint').textContent = t((sample || 'custom') + 'Hint')
  if (sample === 'catalogs' || sample === 'delivery') {
    const action = element('button', t('restore'))
    action.onclick = () => replaceSide('actual', panes.expected.value, 'fixed')
    $('hint').append(action)
  }
  const standard = sample === 'delivery'
  const args = ['moon run cmd/main --target wasm --']
  if ($('paths').checked) args.push('--path-aware')
  if ($('fold').checked) args.push('-i')
  if ($('reverse').checked) args.push('-r')
  args.push('--against', standard ? 'examples/expected-delivery.txt examples/received.txt' : 'expected.txt received.txt')
  $('command').textContent = args.join(' ')
  $('how').textContent = t(standard ? 'how' : 'custom')
  $('exports').hidden = standard
  if (!offline) {
    const query = new URLSearchParams()
    if (lang) query.set('lang', 'en')
    if (preset && !standard) query.set('sample', sample)
    history.replaceState(null, '', location.pathname + (query.size ? '?' + query : ''))
  }
}

function renderRows() {
  const rows = findings.filters[filter], pages = Math.ceil(rows.length / limit)
  const list = $('findings')
  const begin = page * limit
  list.replaceChildren()
  list.start = begin + 1
  for (const { kind, line, side, name } of rows.slice(begin, begin + limit)) {
    const item = element('li')
    const location = t(side) + (lang ? ' · line ' + count(line) : ' · 第 ' + count(line) + ' 行')
    const jump = element('button', location + ' ↗')
    jump.onclick = () => panes[side].jump(line)
    const code = element('code', name || t('emptyRow'))
    code.dir = 'auto'
    item.append(element('b', t(kind), kind), code, jump)
    list.append(item)
  }
  $('pages').hidden = pages <= 1
  $('page').textContent = count(page + 1) + ' / ' + count(pages)
  $('prev').disabled = page === 0
  $('next').disabled = page + 1 >= pages
}

function render() {
  const size = findings.filters.all.length
  const { matched, expected_rows: expected, actual_rows: actual, clean } = report
  $('results').hidden = false
  $('results').classList.toggle('clean', clean)
  $('verdict').textContent = clean ? t('clean') : !size ? t('empty') : lang
    ? count(size) + (size === 1 ? ' finding' : ' findings') : '发现 ' + count(size) + ' 处差异'
  $('description').textContent = !size && !clean ? t('emptyHint') : lang
    ? count(matched) + ' matched  ·  ' + count(expected) + ' expected  ·  ' + count(actual) + ' received'
    : '成功配对 ' + count(matched) + ' 份  ·  应交 ' + count(expected) + ' 行  ·  实收 ' + count(actual) + ' 行'
  $('bulk').hidden = !!pairs
  $('bulk').textContent = '✓ ' + count(matched)
  $('copy').hidden = !report.missing.length
  $('details').hidden = !size
  $('filters').replaceChildren()
  for (const [key, rows] of Object.entries(findings.filters)) {
    if (!rows.length) continue
    const button = element('button', t(key), key)
    button.append(element('span', count(rows.length)))
    button.setAttribute('aria-pressed', key === filter)
    button.onclick = () => {
      filter = key
      page = 0
      for (const b of $('filters').children) b.setAttribute('aria-pressed', b === button)
      renderRows()
    }
    $('filters').append(button)
  }
  renderRows()
  draw()
}

function stop() {
  clearTimeout(timer)
  if (worker) worker.terminate()
  if (workerURL) URL.revokeObjectURL(workerURL)
  worker = workerURL = null
}

function run(ticket) {
  function fail() {
    if (ticket !== revision) return
    stop()
    showStatus('failed')
  }
  try {
    workerURL = URL.createObjectURL(new Blob([$('worker').textContent], { type: 'text/javascript' }))
    worker = new Worker(workerURL)
    worker.onerror = worker.onmessageerror = fail
    worker.onmessage = ({ data }) => {
      if (ticket !== revision || data.revision !== ticket) return
      stop()
      if (data.failed) return fail()
      report = data.report
      pairs = data.pairs
      findings = findingsFor(report)
      for (const side of sides) panes[side].mark(findings.markers[side])
      filter = 'all'
      page = 0
      render()
      showStatus('ready')
    }
    worker.postMessage({ revision: ticket, expected: panes.expected.value, actual: panes.actual.value,
      paths: $('paths').checked, fold: $('fold').checked, reverse: $('reverse').checked })
  } catch {
    fail()
  }
}

function refresh(delay = 0, message = '') {
  const ticket = ++revision
  stop()
  report = findings = pairs = null
  $('results').hidden = $('bulk').hidden = true
  $('findings').replaceChildren()
  for (const side of sides) panes[side].mark()
  draw()
  showNotice(message)
  for (const b of document.querySelectorAll('[data-export]')) b.disabled = !!pending.size
  context()
  if (pending.size) return showStatus('reading')
  if (sides.some(side => panes[side].size === undefined)) return showStatus('tooBig')
  showStatus('running')
  timer = setTimeout(() => run(ticket), delay)
}

function snapshot() {
  return {
    sample, expected: panes.expected.value, actual: panes.actual.value,
    flags: switches.map(id => $(id).checked),
  }
}

function replaceLists(next, remember = true) {
  pending.clear()
  previous = remember ? snapshot() : null
  sample = next.sample
  for (const side of sides) panes[side].set(next[side])
  switches.forEach((id, i) => { $(id).checked = !!next.flags?.[i] })
  refresh()
}

function loadSample(name, remember = true) {
  replaceLists({ ...deliverySample(fixtures, name, example), sample: name }, remember)
}

function replaceSide(side, text, nextSample = '') {
  pending.delete(side)
  previous = snapshot()
  sample = nextSample
  panes[side].set(text)
  refresh()
}

async function importList(side, file) {
  // A second import or a keystroke on the same side wins, even when the
  // first read resolves last. Imports on the opposite side are independent.
  const request = {}
  pending.set(side, request)
  refresh()
  let error = 'fileLarge'
  try {
    if (file.size <= byteLimit) {
      const bytes = await file.arrayBuffer()
      if (pending.get(side) !== request) return
      const value = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true }).decode(bytes)
      if (indexList(value.replace(/\r\n?/g, '\n'))) return replaceSide(side, value)
    }
  } catch {
    error = 'fileError'
  }
  if (pending.get(side) === request) {
    pending.delete(side)
    refresh(0, error)
  }
}

async function copy(value) {
  const ticket = revision
  let ok = false
  try {
    await navigator.clipboard.writeText(value)
    ok = true
  } catch {
    if (ticket !== revision) return
    const box = element('textarea')
    box.value = value
    box.style.cssText = 'position:fixed;left:-10000px;top:0'
    document.body.append(box)
    const current = document.activeElement
    box.select()
    try { ok = document.execCommand('copy') } catch { /* clipboard disabled */ }
    box.remove()
    current?.focus({ preventScroll: true })
  }
  if (ticket !== revision) return
  if (!ok) return showNotice('copyError')
  $('state').textContent = t('copied')
  setTimeout(() => {
    if (ticket === revision) showStatus(status)
  }, 1800)
}

$('copy').onclick = () => {
  if (report?.missing.length) copy(report.missing.map(row => row.name).join('\n') + '\n')
}
$('copyCommand').onclick = () => copy($('command').textContent)
function save(name, value, type) {
  const data = new Blob([value], { type })
  const link = element('a')
  link.href = URL.createObjectURL(data)
  link.download = name
  link.click()
  setTimeout(() => URL.revokeObjectURL(link.href), 5000)
}
$('json').onclick = () => {
  if (report) save('delivery-report.json', JSON.stringify(report, null, 2) + '\n', 'application/json')
}
for (const b of document.querySelectorAll('[data-export]')) {
  const side = b.dataset.export
  b.onclick = () => save(side === 'expected' ? 'expected.txt' : 'received.txt', panes[side].value, 'text/plain;charset=utf-8')
}
$('language').onclick = () => { lang = 1 - lang; translate() }
$('swap').onclick = () => replaceLists({ ...snapshot(), sample: '',
  expected: panes.actual.value, actual: panes.expected.value })
$('undo').onclick = () => { if (previous) replaceLists(previous, false) }
$('retry').onclick = () => refresh()
for (const name of ['prev', 'next']) {
  $(name).onclick = () => {
    page += name === 'prev' ? -1 : 1
    renderRows()
    $('filters').scrollIntoView({ block: 'start' })
    $('filters').querySelector('[aria-pressed=true]').focus({ preventScroll: true })
  }
}
for (const side of sides) {
  panes[side] = createPane(side)
  const panel = $(side + 'Panel')
  const file = $(side + 'File'), dir = $(side + 'Dir')
  const folder = panel.querySelector('[data-dir]')
  panel.querySelector('[data-file]').onclick = () => file.click()
  panel.querySelector('[data-clear]').onclick = () => replaceSide(side, '')
  folder.hidden = !('webkitdirectory' in dir)
  folder.onclick = () => dir.click()
  file.onchange = () => {
    const selected = file.files[0]
    file.value = ''
    if (selected) importList(side, selected)
  }
  dir.onchange = () => {
    const text = folderList(dir.files)
    dir.value = ''
    if (text === null) {
      pending.delete(side)
      return refresh(0, 'folderError')
    }
    replaceSide(side, text)
  }
  panel.ondragover = event => {
    if (event.dataTransfer?.types.includes('Files')) event.preventDefault()
  }
  panel.ondrop = event => {
    if (!event.dataTransfer?.types.includes('Files')) return
    event.preventDefault()
    const files = event.dataTransfer.files
    if (files.length === 1) importList(side, files[0])
    else showNotice('fileError')
  }
}
for (const id of switches) $(id).onchange = () => refresh()
for (const b of samples) b.onclick = () => loadSample(b.dataset.sample)
addEventListener('resize', () => {
  for (const side of sides) panes[side].paint()
  draw()
})
const initial = samples.find(b => b.dataset.sample === params.get('sample'))
loadSample(initial?.dataset.sample || 'delivery', false)
translate()
