// The complete tool, sample metadata and worker are bundled at build time.
// Only filename strings enter the worker. No storage or upload is needed.
const $ = id => document.getElementById(id)
const fixtures = JSON.parse($('fixtures').textContent)
const source = $('source')
const params = new URLSearchParams(location.search)
const offline = location.protocol === 'file:'
const limit = 50000
const maxBytes = 6 * 1024 * 1024
const labels = {
  title: ['帧序列检查', 'Frame sequence check'],
  subtitle: ['找出漏掉的编号和重复帧，点击行号回到原始清单。', 'Spot missing and repeated frames. Jump to the original line.'],
  bench: ['性能对照', 'Benchmark'], licenses: ['开源许可与声明', 'Licenses and notices'],
  delivery: ['担心整组缺交？对照两份清单 →', 'Missing a whole group? Compare two lists →'],
  sort: ['自然排序', 'Sort lab'], offline: ['下载离线版', 'Save offline'],
  offlineNow: ['离线版', 'Offline'], samples: ['试试样例', 'Examples'],
  small: ['镜头 02', 'Shot 02'], simulate: ['模拟缺帧和重号', 'Simulate defects'],
  names: ['文件清单', 'File list'], folder: ['选文件夹', 'Folder'],
  folderInfo: ['选择文件夹，只读取相对文件名', 'Select a folder using only relative filenames'],
  files: ['选文件', 'Files'], filesInfo: ['选择多个文件，只读取文件名', 'Select files using filenames only'],
  clear: ['清空清单', 'Clear list'], bounds: ['预期编号', 'Expected'],
  first: ['起始编号，包含该值', 'First number, inclusive'], last: ['结束编号，包含该值', 'Last number, inclusive'],
  auto: ['自动', 'Auto'], observed: ['自动范围', 'Auto range'],
  export: ['导出报告', 'Export JSON'], copy: ['复制 JSON 报告', 'Copy JSON report'],
  copyCommand: ['复制命令', 'Copy command'], undo: ['撤销', 'Undo'],
  privacy: ['仅在本机核对文件名', 'Names stay on this device'],
  rules: ['怎样识别编号', 'How IDs are found'],
  ruleText: ['只取文件名主体中最右边的数字。clip02.mp4 的编号为 2，和 clip2.mp4 重号。目录、大小写和其他文字不同的文件分开检查。', 'Use the rightmost number in the filename stem. clip02.mp4 and clip2.mp4 share ID 2. Different folders, case or surrounding text form separate groups.'],
  terminal: ['在终端复现', 'Reproduce in a terminal'], saveNames: ['下载清单', 'Save list'],
  sampleHint: ['在源码仓库根目录运行即可。', 'Run from the repository root.'],
  customHint: ['将 names.txt 放到源码仓库根目录后运行。', 'Save names.txt in the repository root before running.'],
  limits: ['使用范围与隐私', 'Limits and privacy'],
  about: ['每行一个路径，最多 50,000 行、6 MiB。选择文件夹时只取路径，包含子目录里的文件。不打开图片或视频，也无法判断文件损坏。长清单按需显示，编辑和导出使用完整数据。清单不会上传或写入网址。JSON 报告里包含路径，请谨慎分享。', 'Use one path per line, up to 50,000 lines and 6 MiB. Folder selection lists names in subdirectories too. Images and videos are never opened. A list cannot detect corrupted files. Long lists use a scrolling preview. Edit and download work on the full text. Names stay out of the URL. Review paths in exported JSON before sharing.'],
  precision: ['自动范围只检查每组实际最小值到最大值。手填范围会检查每组首尾，不能推断完全缺失的分组。只认 ASCII 数字。忽略以字母开头、其余为英文字母或数字的末尾扩展名。超长缺口只列区间。', 'Auto checks between observed endpoints. Explicit bounds apply to every observed group and cannot detect absent groups. IDs use ASCII digits. One final alphanumeric extension beginning with a letter is ignored. Huge gaps stay compact.'],
  disclosure: ['大样例按 Xiph.org 公开目录在本地重建。只包含文件名。开启模拟会改动样例副本，关闭可还原。', 'Large examples reconstruct public Xiph.org filenames locally. The switch introduces deliberate errors into a copy. Turn it off to restore the list.'],
  docs: ['规则和对照验证 ↗', 'Rules and checks ↗'], feedback: ['反馈问题 ↗', 'Send feedback ↗'],
  placeholder: ['每行一个文件名或相对路径', 'Paste one filename or path per line'],
  empty: ['等待清单', 'Waiting for a list'], emptyHint: ['粘贴文件名、选择文件夹，或点上方样例。', 'Paste names, choose a folder or try a sample above.'],
  pending: ['正在核对', 'Checking'], problem: ['发现异常', 'Issues found'],
  ok: ['编号完整', 'No issues'], invalid: ['范围有误', 'Invalid range'],
  rangeHelp: ['两端都填写非负整数，起点不能大于终点。留空两端即可自动检查。', 'Enter two nonnegative integers, first no greater than last, or leave both blank.'],
  tooBig: ['清单过大', 'List too large'], maxInfo: ['请分批检查，每批最多 50,000 行、6 MiB。', 'Use smaller batches of at most 50,000 rows and 6 MiB each.'],
  badName: ['所选文件名含换行符，无法按行核对。原清单已保留。', 'One name contains a newline. The current list was kept.'],
  error: ['无法核对', 'Check unavailable'], retry: ['请重新打开页面，或用终端命令检查同一份清单。', 'Reopen the page or use the terminal command on the same list.'],
  missing: ['缺失编号', 'Missing IDs'], spans: ['缺失区间', 'Gaps'], repeated: ['重复编号', 'Repeated IDs'],
  other: ['其他异常行', 'Other issues'], gap: ['缺号', 'Missing'], dup: ['重号', 'Repeated'],
  outside: ['范围外', 'Outside range'], skipped: ['无编号', 'No ID'],
  details: ['逐组检查详情', 'Findings by group'], allGood: ['区间内每个编号都恰好出现一次。', 'Each ID in the range appears exactly once.'],
  detected: ['按清单首尾检查', 'Observed range'], targeted: ['按预期范围检查', 'Specified range'],
  fake: ['模拟异常', 'Simulated defects'], original: ['完整样例', 'Intact sample'],
  more: ['继续查看', 'Show more'], moreGroups: ['显示其他分组', 'Show other groups'],
  unrecognized: ['没有可识别的文件编号。请检查文件名主体。', 'No IDs found. Check the filename stems.'],
  copied: ['已复制', 'Copied'], copyFailed: ['浏览器未允许复制，请使用下载按钮或手动选择。', 'Copy unavailable. Download or select the text instead.'],
  present: ['已找到', 'Present'], outsideSource: ['目录来源 ↗', 'Source index ↗'],
  fileLimit: ['最多选择 50,000 个文件，原清单已保留。', 'Select up to 50,000 files. The current list was kept.'],
  longList: ['长清单预览，可滚动或粘贴新清单', 'List preview. Scroll or paste a new list.'],
  edit: ['编辑', 'Edit'], preview: ['预览', 'Preview'],
  copyGaps: ['复制缺号区间', 'Copy ranges'],
  within: ['已见范围内连续', 'Observed IDs complete'],
  boundsNote: ['未指定首尾，无法判断两端是否缺帧。', 'Set bounds to check the start and end.'],
  capped: ['每端最多输入 128 位。更长的范围可用命令行核对。', 'Use up to 128 digits per bound, or use the CLI for longer ranges.'],
}
let lang = params.get('lang') === 'en' ? 1 : 0
const t = key => labels[key][lang]
const count = n => n.toLocaleString('en-US')
const lineName = n => lang ? 'Line ' + count(n) : '第 ' + count(n) + ' 行'
function element(tag, value, cls) {
  const node = document.createElement(tag)
  if (value !== undefined) node.textContent = value
  if (cls) node.className = cls
  return node
}
let revision = 0, timer, notice, worker, workerURL
let sample = null, previous = null, current = null, phase = 'empty'
let rows = [], offsets = []
const hasDirectories = 'webkitdirectory' in $('files')
function toast(message) {
  $('toast').textContent = message
  clearTimeout(notice)
  notice = setTimeout(() => { $('toast').textContent = '' }, 3200)
}
function translate() {
  document.documentElement.lang = lang ? 'en' : 'zh-CN'
  document.title = t('title') + ' · moon_natsort'
  $('language').textContent = lang ? '中文' : 'EN'
  $('language').setAttribute('aria-label', lang ? '切换到中文' : 'Switch to English')
  $('offline').hidden = offline
  $('local').hidden = !offline
  $('benchLink').href = (offline ? 'https://taffynb66612-dev.github.io/moon_natsort/' : './') + 'benchmark.html' + (lang ? '?lang=en' : '')
  $('deliveryLink').href = (offline ? 'https://taffynb66612-dev.github.io/moon_natsort/' : './') + 'delivery.html' + (lang ? '?lang=en' : '')
  $('sortLink').href = (offline ? 'https://taffynb66612-dev.github.io/moon_natsort/' : './') + (lang ? '?lang=en' : '')
  if (!hasDirectories) {
    $('pick').dataset.tip = 'filesInfo'
    $('pick').querySelector('span').dataset.t = 'files'
  }
  for (const node of document.querySelectorAll('[data-t]')) node.textContent = t(node.dataset.t)
  for (const node of document.querySelectorAll('[data-tip]')) {
    node.title = t(node.dataset.tip)
    node.setAttribute('aria-label', node.title)
  }
  $('first').placeholder = $('last').placeholder = t('auto')
  source.placeholder = t('placeholder')
  $('editMode').textContent = t(editing ? 'preview' : 'edit')
}

// Avoid selecting inside a multi-megabyte textarea just to jump to one
// finding. Only paint the visible rows. Editing and exports use the full list.
const preview = $('preview')
const view = $('window')
let raw = '', editing = false, activeLine = 0
const rowHeight = 30
function paint() {
  if (preview.hidden) return
  const first = Math.max(0, Math.floor(preview.scrollTop / rowHeight) - 3)
  const last = Math.min(rows.length, first + Math.ceil(preview.clientHeight / rowHeight) + 7)
  const fragment = document.createDocumentFragment()
  for (let i = first; i < last; i++) {
    const row = element('div', undefined, 'preview-row')
    row.style.top = (i * rowHeight + 12) + 'px'
    row.setAttribute('role', 'listitem')
    row.setAttribute('aria-posinset', i + 1)
    row.setAttribute('aria-setsize', rows.length)
    if (i + 1 === activeLine) row.setAttribute('aria-current', 'true')
    const name = rows[i]
    const shown = name.length > 1500 ? name.slice(0, 720) + ' … ' + name.slice(-720) : name
    row.append(element('small', String(i + 1)), element('bdi', shown))
    fragment.append(row)
  }
  view.replaceChildren(fragment)
}
function showList() {
  const large = rows.length > 1500 || raw.length > 131072
  const virtual = !editing && large && phase !== 'tooBig'
  $('editMode').hidden = !large || phase === 'tooBig'
  $('editMode').textContent = t(virtual ? 'edit' : 'preview')
  $('numbers').hidden = source.hidden = virtual
  preview.hidden = !virtual
  if (virtual) {
    if (source.value) source.value = ''
    $('numbers').textContent = ''
    view.style.height = (rowHeight * rows.length + 24) + 'px'
    paint()
  } else {
    view.replaceChildren()
    if (source.value !== raw) source.value = raw
    $('numbers').textContent = rows.map((_, i) => i + 1).join('\n')
    $('numbers').scrollTop = source.scrollTop
    if (!large) editing = false
  }
}
preview.onscroll = paint
preview.onpaste = event => {
  const text = event.clipboardData?.getData('text/plain')
  if (!text) return
  event.preventDefault()
  replaceList({ text: text.replace(/\r\n?/g, '\n') })
}
$('editMode').onclick = () => {
  editing = !editing
  showList()
  const pane = editing ? source : preview
  pane.focus({ preventScroll: true })
  if (activeLine) pane.scrollTop = rowHeight * (activeLine - 1) - pane.clientHeight / 2 + 24
}

function snapshot() {
  return { text: raw, first: $('first').value, last: $('last').value,
    name: sample, defects: $('faults').checked }
}
function replaceList(next, remember = true) {
  previous = remember ? snapshot() : null
  raw = next.text
  activeLine = 0
  editing = false
  preview.scrollTop = preview.scrollLeft = 0
  source.scrollTop = source.scrollLeft = 0
  $('first').value = next.first || ''
  $('last').value = next.last || ''
  $('faults').checked = !!next.defects
  sample = next.name || null
  refresh()
}
function load(name, defects, remember = true) {
  replaceList({ ...example(fixtures, name, defects), name, defects }, remember)
}
function download(content, name, type) {
  const url = URL.createObjectURL(new Blob([content], { type }))
  const link = element('a')
  link.href = url
  link.download = name
  document.body.append(link)
  link.click()
  link.remove()
  setTimeout(() => URL.revokeObjectURL(url), 5000)
}
async function copy(text) {
  try {
    await navigator.clipboard.writeText(text)
    toast(t('copied'))
  } catch {
    toast(t('copyFailed'))
  }
}
function jump(line) {
  const start = offsets[line - 1]
  if (start === undefined) return
  activeLine = line
  if (editing) {
    editing = false
    showList()
  }
  if (!preview.hidden) {
    preview.focus({ preventScroll: true })
    preview.scrollTop = (line - 1) * rowHeight - preview.clientHeight / 2 + 24
    preview.scrollLeft = 0
    paint()
    preview.scrollIntoView({ block: 'nearest' })
    toast(lineName(line))
    return
  }
  source.focus({ preventScroll: true })
  source.setSelectionRange(start, start + rows[line - 1].length)
  source.scrollTop = (line - 1) * parseFloat(getComputedStyle(source).lineHeight) - source.clientHeight / 2 + 24
  source.scrollLeft = 0
  source.scrollIntoView({ block: 'nearest' })
  toast(lineName(line))
}


// Keep very large reports usable without creating one DOM node per ID.
// Every record remains available in the exported MoonBit JSON.
function page(container, items, size, add, title = 'more') {
  let index = 0
  const more = element('button', '', 'more')
  function show() {
    more.remove()
    const stop = Math.min(items.length, index + size)
    while (index < stop) add(items[index++])
    if (index < items.length) {
      more.textContent = t(title) + ' (' + count(items.length - index) + ')'
      container.append(more)
    }
  }
  more.onclick = show
  show()
}
function lines(node, values) {
  page(node, values, 6, value => {
    const link = element('button', lineName(value), 'line')
    link.onclick = () => jump(value)
    node.append(link)
  })
}
function finding(article, label, values) {
  const row = element('div', undefined, 'finding')
  row.append(element('strong', t(label)))
  if (values) lines(row, values)
  article.append(row)
  return row
}
function timeline(article, group, interval) {
  if (interval.last.length > 4 || +interval.last - +interval.first >= 12) return
  const track = element('div', undefined, 'track')
  for (let id = +interval.first; id <= +interval.last; id++) {
    const gap = group.missing.some(range => id >= +range.first && id <= +range.last)
    const dup = group.duplicates.some(item => item.number === String(id))
    const key = gap ? 'gap' : dup ? 'dup' : 'present'
    const slot = element('span', String(id), 'slot ' + key)
    slot.title = t(key) + ' ' + id
    track.append(slot)
  }
  article.append(track)
}
function hasProblems(group) {
  return group.missing.length || group.duplicates.length || group.outside_lines.length
}
function showGroup(group) {
  const box = element('article')
  const heading = element('h3')
  const key = element('bdi')
  key.dir = 'ltr'
  key.append(group.prefix, element('b', '#'), group.suffix)
  const interval = current.expected || group
  const limits = interval.first + '–' + interval.last
  heading.append(key, element('small', limits))
  box.append(heading)
  timeline(box, group, interval)
  if (group.missing.length) {
    const gaps = finding(box, 'gap')
    page(gaps, group.missing, 8, span => {
      const text = span.first === span.last ? span.first : span.first + '–' + span.last
      gaps.append(element('code', text, 'gap'))
    })
  }
  page(box, group.duplicates, 6, dup => {
    const row = finding(box, 'dup')
    row.append(element('code', dup.number))
    lines(row, dup.lines)
  })
  if (group.outside_lines.length) finding(box, 'outside', group.outside_lines)
  if (group.missing.length) {
    const button = element('button', t('copyGaps'), 'copy-gaps')
    button.onclick = () => copy(group.missing.map(gap =>
      gap.first === gap.last ? gap.first : gap.first + '-' + gap.last).join(','))
    box.append(button)
  }
  if (!hasProblems(group)) {
    box.append(element('p', t(current.expected ? 'allGood' : 'boundsNote'), 'clean'))
  }
  $('details').append(box)
}
function metrics() {
  let missing = 0n, spans = 0, huge = false, duplicates = 0, other = 0
  if (current) {
    other = current.skipped_lines.length
    for (const group of current.groups) {
      duplicates += group.duplicates.length
      other += group.outside_lines.length
      spans += group.missing.length
      for (const gap of group.missing) {
        if (gap.last.length > 32) huge = true
        else missing += BigInt(gap.last) - BigInt(gap.first) + 1n
      }
    }
  }
  const key = huge || missing > 999999999n ? 'spans' : 'missing'
  $('summary').replaceChildren()
  for (const [name, value] of [[key, key === 'spans' ? spans : missing], ['repeated', duplicates], ['other', other]]) {
    const item = element('div', undefined, value ? 'metric hot' : 'metric')
    const text = current ? count(value) : '—'
    item.append(element('strong', text, text.length > 6 ? 'long' : ''), element('span', t(name)))
    $('summary').append(item)
  }
}
function range() {
  const a = $('first').value
  const b = $('last').value
  return (a || b) ? a + '..' + b : ''
}
function render() {
  const det = $('details')
  det.replaceChildren()
  det.scrollTop = 0
  $('count').textContent = phase === 'tooBig' ? '—' : count(rows.length) +
    (lang ? rows.length === 1 ? ' row' : ' rows' : ' 行')
  $('state').textContent = t(phase === 'ok' && !current.expected ? 'within' : phase)
  $('state').dataset.tone = phase === 'ok' ? 'good' : ['empty', 'pending'].includes(phase) ? '' : 'warn'
  $('copy').disabled = $('save').disabled = !current
  $('saveNames').disabled = !rows.length || phase === 'tooBig'
  $('undo').hidden = !previous
  $('simulate').hidden = !sample
  $('first').setAttribute('aria-invalid', phase === 'invalid')
  $('last').setAttribute('aria-invalid', phase === 'invalid')
  for (const btn of document.querySelectorAll('[data-sample]')) btn.setAttribute('aria-pressed', btn.dataset.sample === sample)
  const original = sample === 'frames' && $('faults').checked
  const bounds = range()
  $('cliHint').textContent = t(original ? 'sampleHint' : 'customHint')
  const allowed = !['invalid', 'error', 'tooBig'].includes(phase) && !!current
  $('copyCommand').disabled = !allowed
  $('command').textContent = allowed ? 'moon run cmd/main -- --audit' + (bounds ? ' --expect ' + bounds : '') + (original ? ' examples/frames.txt' : ' names.txt') : '—'
  metrics()
  const note = []
  if (sample) note.push(t($('faults').checked ? 'fake' : 'original'))
  if (current) {
    note.push(count(current.groups.length) + (lang ? current.groups.length === 1 ? ' group' : ' groups' : ' 组'))
    note.push(t(current.expected ? 'targeted' : 'detected'))
    const flagged = current.groups.filter(hasProblems)
    if (current.skipped_lines.length) {
      const article = element('article')
      if (!current.groups.length) article.append(element('p', t('unrecognized')))
      finding(article, 'skipped', current.skipped_lines)
      det.append(article)
    }
    if (flagged.length) {
      page(det, flagged, 10, showGroup)
      const others = current.groups.filter(g => !hasProblems(g))
      if (others.length) {
        const button = element('button', t('moreGroups') + ' (' + count(others.length) + ')', 'more')
        button.onclick = () => {
          button.remove()
          page(det, others, 12, showGroup)
        }
        det.append(button)
      }
    } else page(det, current.groups, 12, showGroup)
  } else {
    const help = { pending: 'pending', empty: 'emptyHint', invalid: 'rangeHelp', tooBig: 'maxInfo', error: 'retry' }
    const over = phase === 'invalid' && Math.max($('first').value.length, $('last').value.length) > 128
    det.append(element('p', t(over ? 'capped' : help[phase]), 'message'))
  }
  $('note').textContent = note.join(' · ')
  $('credit').replaceChildren()
  const catalog = fixtures.catalogs.find(x => x.name === sample)
  if (catalog) {
    const link = element('a', t('outsideSource'))
    link.href = 'https://media.xiph.org/' + catalog.directory
    link.target = '_blank'
    link.rel = 'noopener noreferrer'
    $('credit').append('Blender Foundation · ', sample === 'cosmos' ?
      'gooseberry.blender.org · CC BY-SA 4.0 · ' : 'durian.blender.org · CC BY 3.0 · ', link)
  }
}
function stopWorker() {
  if (worker) worker.terminate()
  if (workerURL) URL.revokeObjectURL(workerURL)
  worker = workerURL = null
}
function check(text, bounds) {
  function fail() {
    stopWorker()
    current = null
    phase = 'error'
    render()
  }
  try {
    if (!worker) {
      workerURL = URL.createObjectURL(new Blob([$('worker').textContent], { type: 'text/javascript' }))
      worker = new Worker(workerURL)
      worker.onerror = worker.onmessageerror = fail
      worker.onmessage = ({ data }) => {
        if (data.revision !== revision) return
        if (data.failed) return fail()
        try {
          current = JSON.parse(data.json)
          phase = current ? current.clean ? 'ok' : 'problem' : 'invalid'
          render()
        } catch { fail() }
      }
    }
    worker.postMessage({ revision, text, bounds })
  } catch { fail() }
}
function refresh(debounce = false) {
  revision++
  clearTimeout(timer)
  if (phase === 'pending') stopWorker()
  current = null
  // Textarea values already normalize CR and CRLF to LF. Leave exactly
  // one leading BOM for the engine, and retain original selection offsets.
  const text = raw
  const display = text.replace(/^\uFEFF/, '')
  const oversized = text.length > maxBytes || new TextEncoder().encode(text).length > maxBytes
  rows = !display || oversized ? [] : display.replace(/\n$/, '').split('\n', limit + 1)
  const excessRows = rows.length > limit
  if (excessRows) rows = []
  offsets = []
  let at = text.length - display.length
  for (const line of rows) {
    offsets.push(at)
    at += line.length + 1
  }
  const bounds = range()
  if (oversized || excessRows) phase = 'tooBig'
  else if (bounds && !/^[0-9]{1,128}\.\.[0-9]{1,128}$/.test(bounds)) phase = 'invalid'
  else if (!rows.length) phase = 'empty'
  else phase = 'pending'
  showList()
  render()
  if (phase === 'pending') timer = setTimeout(() => check(text, bounds), debounce ? 145 : 0)
}

for (const btn of document.querySelectorAll('[data-sample]')) {
  btn.onclick = () => load(btn.dataset.sample, btn.dataset.sample === 'frames')
}
$('faults').onchange = () => {
  if (sample) {
    const state = $('faults').checked
    $('faults').checked = !state
    load(sample, state)
  }
}
$('language').onclick = () => {
  lang = 1 - lang
  translate()
  render()
}
$('clear').onclick = () => { replaceList({ text: '' }); source.focus() }
$('undo').onclick = () => { if (previous) replaceList(previous, false) }
$('pick').onclick = () => $('files').click()
$('files').onchange = () => {
  const names = []
  for (const file of $('files').files) {
    const name = file.webkitRelativePath || file.name
    if (/[\r\n]/.test(name) || names.length === limit) {
      $('files').value = ''
      toast(t(names.length === limit ? 'fileLimit' : 'badName'))
      return
    }
    names.push(name)
  }
  $('files').value = ''
  if (names.length) {
    const text = names.join('\n')
    if (new TextEncoder().encode(text).length > maxBytes) return toast(t('maxInfo'))
    replaceList({ text })
  }
}
source.oninput = () => {
  raw = source.value
  activeLine = 0
  sample = null
  previous = null
  refresh(true)
}
source.onscroll = () => { $('numbers').scrollTop = source.scrollTop }
for (const input of [$('first'), $('last')]) input.oninput = () => refresh(true)
$('observed').onclick = () => {
  $('first').value = $('last').value = ''
  refresh()
}
$('copy').onclick = () => { if (current) copy(JSON.stringify(current, null, 2)) }
$('save').onclick = () => { if (current) download(JSON.stringify(current, null, 2) + '\n', 'sequence-report.json', 'application/json') }
$('copyCommand').onclick = () => copy($('command').textContent)
$('saveNames').onclick = () => download(raw, 'names.txt', 'text/plain;charset=utf-8')
translate()
const initial = ['cosmos', 'sintel'].includes(params.get('sample')) ? params.get('sample') : 'frames'
load(initial, initial === 'frames', false)
