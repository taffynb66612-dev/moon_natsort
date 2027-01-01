const $ = id => document.getElementById(id)
const fixtures = JSON.parse($('fixtures').textContent)
const params = new URLSearchParams(location.search)
const offline = location.protocol === 'file:'
const count = n => n.toLocaleString('en-US')
const switches = ['paths', 'fold', 'reverse']
const samples = [...document.querySelectorAll('[data-sample]')]
const limit = 32
let groups = [], groupPage = 0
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
  state.className = key === 'ready' ? '' : ['running', 'reading', 'readingSample'].includes(key) ? 'busy' : 'error'
  $('retry').hidden = key !== 'failed'
}

function translate() {
  document.documentElement.lang = lang ? 'en' : 'zh-CN'
  document.title = t('title') + ' · moon_natsort'
  $('language').textContent = lang ? '中文' : 'EN'
  $('language').setAttribute('aria-label', lang ? '切换到中文' : 'Switch to English')
  $('offline').hidden = offline
  $('local').hidden = !offline
  showToolkitLink(lang)
  $('auditLink').href = toolLink('sequence.html', lang)
  $('sortLink').href = toolLink('', lang)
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
  if (sample === 'rust' || sample === 'repaired') {
    const button = element('button', t(sample === 'rust' ? 'repair' : 'repeat'))
    button.id = 'repair'
    button.disabled = !report
    button.onclick = () => {
      if (sample === 'repaired') return loadSample('rust')
      if (sample !== 'rust' || !report) return
      try {
        replaceSide('actual', repairExample(panes.actual.value, report), 'repaired')
      } catch {
        showNotice('repairError')
      }
    }
    const source = element('a', t('original'))
    source.href = 'https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/rust_ui'
    source.target = '_blank'
    source.rel = 'noopener noreferrer'
    $('hint').append(button, source)
  }
  const standard = sample === 'delivery'
  const args = ['moon run cmd/main --target wasm --']
  if ($('paths').checked) args.push('--path-aware')
  if ($('fold').checked) args.push('-i')
  if ($('reverse').checked) args.push('-r')
  if (sample === 'rust' || sample === 'repaired') args.push('--folders')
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

function markOverview(side) {
  const panel = $(side + 'Overview')
  const markers = findings.markers[side]
  panel.hidden = Math.max(report.expected_rows, report.actual_rows) <= 64
  panel.replaceChildren()
  if (panel.hidden) return
  const overview = rowOverview(panes[side].size, markers)
  const bar = element('span', undefined, 'track')
  bar.setAttribute('aria-hidden', 'true')
  panel.append(bar)
  if (!overview) return panel.append(element('span', t('noMark')))
  for (const [from, length] of overview.ranges) {
    const mark = element('i')
    mark.style.left = (from * 100) + '%'
    mark.style.width = (length * 100) + '%'
    bar.append(mark)
  }
  const which = t(side === 'expected' ? 'leftMark' : 'rightMark')
  const jump = element('button', which + ' · ' + count(overview.first) + ' ↗')
  jump.onclick = () => panes[side].jump(overview.first)
  panel.append(jump)
}

// Render a bounded number of hints, even when a large custom import
// contains thousands of separate folders. The JSON includes every group.
function renderGroups() {
  const n = groups.length
  $('groups').hidden = !n
  const list = $('groupList')
  list.replaceChildren()
  if (!n) return
  $('groupTitle').textContent = lang
    ? (n === 1 ? 'Missing folder' : count(n) + ' missing folders')
    : '疑似整组缺交 · ' + count(n) + ' 个目录'
  const perPage = 5
  const start = groupPage * perPage
  const pages = Math.ceil(n / perPage)
  for (const group of groups.slice(start, start + perPage)) {
    const item = element('li')
    const code = element('code', group.path)
    code.dir = 'auto'
    const rows = count(group.missing_rows), names = count(group.distinct_names)
    const label = lang ? rows + ' missing rows · ' + names + ' names'
      : '少 ' + rows + ' 行 · ' + names + ' 个文件名'
    const line = count(group.first_line)
    const jump = element('button', (lang ? 'Expected · line ' + line : '应交 · 第 ' + line + ' 行') + ' ↗')
    jump.onclick = () => panes.expected.jump(group.first_line)
    item.append(code, element('span', label), jump)
    list.append(item)
  }
  $('groupNav').hidden = pages < 2
  $('groupPage').textContent = count(groupPage + 1) + ' / ' + count(pages)
  $('groupPrev').disabled = groupPage === 0
  $('groupNext').disabled = groupPage + 1 === pages
}

function render() {
  const size = findings.filters.all.length
  const { matched, expected_rows: expected, actual_rows: actual, clean } = report
  $('results').hidden = false
  $('results').classList.toggle('clean', clean)
  $('verdict').textContent = clean ? t('clean') : !size ? t('empty') : lang
    ? count(size) + (size === 1 ? ' finding' : ' findings') : '发现 ' + count(size) + ' 处差异'
  const description = $('description')
  if (!size && !clean) description.textContent = t('emptyHint')
  else {
    const metrics = lang
      ? [count(matched) + ' matched', count(expected) + ' expected', count(actual) + ' received']
      : ['成功配对 ' + count(matched) + ' 份', '应交 ' + count(expected) + ' 行', '实收 ' + count(actual) + ' 行']
    description.replaceChildren(...metrics.map(value => element('span', value)))
  }
  $('bulk').hidden = !!pairs
  $('bulk').textContent = '✓ ' + count(matched)
  $('copy').hidden = !report.missing.length
  for (const side of sides) markOverview(side)
  renderGroups()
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
      groups = data.missing_folders
      groupPage = 0
      const repair = $('hint').querySelector('button')
      if (repair) repair.disabled = false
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
  groups = []
  for (const side of sides) $(side + 'Overview').hidden = true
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

async function loadSample(name, remember = true) {
  if (name !== 'rust') {
    return replaceLists({ ...deliverySample(fixtures, name, example), sample: name }, remember)
  }
  // Never overwrite a newer import or edit when decompression finishes.
  const ticket = ++revision
  pending.clear()
  stop()
  showStatus('readingSample')
  try {
    const lists = await rustExample(fixtures.rust)
    if (ticket === revision) replaceLists({ ...lists, sample: name }, remember)
  } catch {
    if (ticket !== revision) return
    if (!remember) loadSample('delivery', false)
    else refresh()
    showNotice('sampleError')
  }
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
$('reviewJSON').onclick = () => {
  if (report) save('delivery-review.json', JSON.stringify({ report, missing_folders: groups }, null, 2) + '\n', 'application/json')
}
for (const id of ['groupPrev', 'groupNext']) {
  $(id).onclick = () => {
    groupPage += id === 'groupPrev' ? -1 : 1
    renderGroups()
    $('groupList').querySelector('button')?.focus()
  }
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
