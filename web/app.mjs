// Both modes share the same controls, engine, worker code and fixtures.
// The prebuilt ZIP runs on file:// without browser extensions or a server.
async function openLab() {
  const offline = document.getElementById('offlineLab')
  if (offline) {
    const { engine, task, samples } = JSON.parse(offline.textContent)
    const { compareLines, captionExample } = await import(engine)
    const blob = new Blob(['self.engineURL = ' + JSON.stringify(engine) + '\n', task],
      { type: 'text/javascript' })
    const url = URL.createObjectURL(blob)
    const worker = new Worker(url)
    worker.addEventListener('message', () => URL.revokeObjectURL(url), { once: true })
    return { worker, samples, compareLines, captionExample }
  }
  const [{ compareLines, captionExample }, { default: samples }] = await Promise.all([
    import('./engine.mjs'), import('./samples.mjs'),
  ])
  const worker = new Worker(new URL('./sort-worker.mjs', import.meta.url), { type: 'module' })
  return { worker, samples, compareLines, captionExample }
}

const { worker, samples: fixtures, compareLines, captionExample } = await openLab()
const samples = { ...fixtures, captions: { path: '-', get text() { return captionExample() } } }
const $ = id => document.getElementById(id)
const source = $('source')
const output = $('output')
const maxBytes = 1024 * 1024
const maxRows = 10000
const labels = {
  allTools: ['把五个工具一起带走', 'Take all five tools offline'],
  trialLink: ['追踪一行的去向 ↗', 'Trace one row ↗'],
  openTools: ['解压后打开 index.html，断网也能排序、检查帧号、核对交付和测量性能。', 'Unzip and open index.html to sort, audit frames, check deliveries and benchmark offline.'],
  toolkit: ['下载离线包 · ZIP', 'Download tools · ZIP'],
  bench: ['性能对照', 'Benchmark'],
  delivery: ['交付核对', 'Delivery'],
  sequence: ['帧序列检查', 'Frame check'],
  title: ['自然排序实验室', 'Natural Sort Lab'],
  before: ['让', 'Put'], between: ['排在', 'before'], after: ['前面。粘贴清单，实时对比排序结果。', '· Paste a list and compare both orders live.'],
  docs: ['使用文档', 'Docs'], try: ['试试样例', 'Examples'],
  images: ['图片文件', 'Photos'], versions: ['版本号', 'Versions'], assets: ['素材路径', 'Paths'],
  captions: ['万行字幕', '10K captions'], captionTip: ['500 个镜头，每个镜头 20 种字幕。用管道把同样的 10,000 行交给命令行。', '500 shots in 20 languages. Pipe the same 10,000 lines into the CLI.'],
  logs: ['日志分片', 'Logs'], chapters: ['中文章节', 'Chapters'], reset: ['重置', 'Reset'],
  mode: ['自然排序模式', 'Natural sort mode'], plain: ['普通文本', 'Text'], path: ['路径分段', 'Path'], base: ['仅文件名', 'Filename'],
  ignore: ['忽略大小写', 'Ignore case'], ignoreHint: ['只折叠 ASCII 字母 A–Z', 'Fold ASCII letters A–Z only'],
  unique: ['去重', 'Unique'], uniqueHint: ['相等时保留输入中最早的一行', 'Keep the first input line in each tie'],
  asc: ['升序', 'Ascending'], desc: ['降序', 'Descending'], switchOrder: ['切换升序和降序', 'Toggle ascending or descending'],
  input: ['原始清单', 'Input'], import: ['导入', 'Import'], importHint: ['导入 UTF-8 文本文件', 'Import a UTF-8 text file'],
  clear: ['清空输入', 'Clear input'], placeholder: ['每行一项，或将文本文件拖到这里', 'One item per line, or drop a text file here'],
  order: ['结果排序方式', 'Result order'], natural: ['自然排序', 'Natural'], lexical: ['字典序', 'Lexical'],
  whole: ['字典序按整行逐字符比较', 'Lexical order compares whole lines'],
  result: ['排序结果', 'Sorted output'], copy: ['复制结果', 'Copy'], copyResult: ['复制完整结果', 'Copy all results'],
  save: ['下载为文本', 'Download text'], copied: ['已复制', 'Copied'], copyFail: ['请选中文本手动复制', 'Select the text and copy manually'],
  privacy: ['仅在浏览器本地处理', 'Processed locally in your browser'],
  feedback: ['反馈排序问题 ↗', 'Report a sorting issue ↗'],
  blank: ['在左侧或上方输入清单', 'Enter a list to see results'], ready: ['等待输入', 'Ready for input'],
  busy: ['排序中…', 'Sorting…'], done: ['排序完成', 'Sorted'], sorted: ['输入已有序', 'Already sorted'],
  limit: ['最多 10,000 行、1 MiB UTF-8 文本', 'Use up to 10,000 lines and 1 MiB of UTF-8 text'],
  failed: ['排序失败，请刷新后重试', 'Could not sort. Reload and retry.'],
  invalid: ['请选择有效的 UTF-8 文本文件', 'Choose a valid UTF-8 text file'],
  pair: ['比较两项', 'Compare two items'], first: ['第一项', 'First item'], second: ['第二项', 'Second item'],
  pairTip: ['跟随当前排序选项', 'Using the current options'],
  terminal: ['在终端复现', 'Try the CLI'], install: ['安装 MoonBit 库', 'Install the library'],
  terminalTip: ['在仓库根目录运行，用同一份样例核对结果。', 'Run in the repository root to sort this sample.'],
  customTip: ['将原始清单保存为 UTF-8 的 list.txt，在仓库根目录运行。', 'Save the input as UTF-8 in list.txt and run in the repository root.'],
  lexicalTip: ['字典序仅用作整行对照。CLI 使用自然排序。', 'Lexical order is a whole-line baseline. The CLI uses natural order.'],
  copyCommand: ['复制命令', 'Copy command'], locate: ['定位到输入中的第一处问题', 'Jump to the first violation in the input'],
  restore: ['撤销替换', 'Undo replace'], restored: ['已恢复原清单', 'List restored'],
}
const query = new URLSearchParams(location.search)
let lang = query.get('lang') === 'en' ? 1 : 0
const t = key => labels[key][lang]
const opts = { mode: 0, ignore: false, reverse: false, unique: false, lexical: false }
const pairs = {
  captions: ['shot2.zh.srt', 'shot10.en.srt'],
  images: ['file2', 'file10'], versions: ['v1.2.10', 'v1.10.0'],
  assets: ['ep2/clip10.mp4', 'ep10/clip2.mp4'], logs: ['Part_2.log', 'part_2.log'], chapters: ['第2章', '第10章'],
}
let selected = Object.hasOwn(samples, query.get('sample')) ? query.get('sample') : 'images'
let revision = 0
let sortedText = ''
let messageTimer, sortTimer, previous
let workerFailed = false

function toast(text, undo = false) {
  clearTimeout(messageTimer)
  const box = $('notice')
  box.textContent = text
  if (undo) {
    const button = document.createElement('button')
    button.textContent = t('restore')
    button.onclick = () => {
      const snapshot = previous
      previous = null
      source.value = snapshot.text
      selected = snapshot.selected
      Object.assign(opts, snapshot.opts)
      ;[$('a').value, $('b').value] = snapshot.pair
      refresh()
      toast(t('restored'))
    }
    box.append(button)
  }
  box.hidden = false
  messageTimer = setTimeout(() => { box.hidden = true; previous = null }, undo ? 6500 : 2300)
}

function renderLabels() {
  $('benchLink').href = './benchmark.html' + (lang ? '?lang=en' : '')
  $('deliveryLink').href = './delivery.html' + (lang ? '?lang=en' : '')
  $('trialLink').href = './trial.html' + (lang ? '?lang=en' : '')
  $('sequenceLink').href = './sequence.html' + (lang ? '?lang=en' : '')
  document.documentElement.lang = lang ? 'en' : 'zh-CN'
  document.title = t('title') + ' · moon_natsort'
  $('lang').querySelector('span').textContent = lang ? '中文' : 'EN'
  $('lang').setAttribute('aria-label', lang ? '切换到中文' : 'Switch to English')
  for (const node of document.querySelectorAll('[data-t]')) node.textContent = t(node.dataset.t)
  for (const node of document.querySelectorAll('[data-label]')) {
    const name = t(node.dataset.label)
    node.setAttribute('aria-label', name)
    if (node.matches('a,button')) node.title = name
  }
  $('ignore').parentElement.title = t('ignoreHint')
  $('unique').parentElement.title = t('uniqueHint')
  $('direction').title = t('switchOrder')
  $('orders').lastElementChild.title = t('whole')
  source.placeholder = t('placeholder')
}

function updatePair() {
  const compare = lexical => compareLines($('a').value, $('b').value, opts.mode, opts.ignore, opts.reverse, lexical)
  const sign = n => n < 0 ? '<' : n > 0 ? '>' : '='
  const natural = sign(compare(false))
  const lexical = sign(compare(true))
  $('symbol').textContent = opts.lexical ? lexical : natural
  $('relation').textContent = t('natural') + ' ' + natural + '　·　' + t('lexical') + ' ' + lexical + '　·　' + t('pairTip')
}

function updateTools() {
  for (const btn of $('samples').children) btn.setAttribute('aria-pressed', btn.dataset.sample === selected)
  for (const btn of $('modes').children) btn.setAttribute('aria-pressed', !opts.lexical && Number(btn.dataset.mode) === opts.mode)
  for (const btn of $('orders').children) btn.setAttribute('aria-pressed', Boolean(Number(btn.dataset.lex)) === opts.lexical)
  $('direction').setAttribute('aria-pressed', opts.reverse)
  $('direction').querySelector('use').setAttribute('href', opts.reverse ? '#icon-down' : '#icon-up')
  $('direction').querySelector('span').textContent = t(opts.reverse ? 'desc' : 'asc')
  $('ignore').checked = opts.ignore
  $('unique').checked = opts.unique
  const flags = (opts.reverse ? 'r' : '') + (opts.ignore ? 'i' : '') + (opts.unique ? 'u' : '')
  const pipeline = selected === 'captions' ? 'moon run verification/numbered -- --dump captions | ' : ''
  const path = selected ? samples[selected].path : 'list.txt'
  const args = [flags ? '-' + flags : '', ['', '--path-aware', '--basename'][opts.mode], path].filter(Boolean)
  $('command').textContent = opts.lexical ? 'moon add taffynb66612-dev/moon_natsort'
    : pipeline + 'moon run cmd/main -- ' + args.join(' ')
  document.querySelector('.command h2 span').textContent = t(opts.lexical ? 'install' : 'terminal')
  document.querySelector('.command p').textContent = t(opts.lexical ? 'lexicalTip' : pipeline ? 'captionTip' : selected ? 'terminalTip' : 'customTip')
  updatePair()
}

function setNumbers(node, count) {
  node.classList.toggle('wide', count >= 1000)
  node.textContent = Array.from({ length: count }, (_, i) => i + 1).join('\n')
}

function showOutput(text, count, empty = false) {
  // Keep all lines selectable without constructing thousands of highlight spans.
  output.classList.toggle('empty', empty)
  if (empty || count > 500 || text.length > 24000 || opts.lexical) {
    output.textContent = text
  } else {
    const nodes = document.createDocumentFragment()
    const parts = text.split(/([0-9]+)/)
    for (let i = 0; i < parts.length; i++) {
      if (i % 2 === 0) nodes.append(parts[i])
      else {
        const mark = document.createElement('mark')
        mark.textContent = parts[i]
        nodes.append(mark)
      }
    }
    output.replaceChildren(nodes)
  }
  setNumbers($('ranks'), count)
  output.scrollTop = output.scrollLeft = $('ranks').scrollTop = 0
}

function status(key, error = false) {
  $('state').textContent = t(key)
  $('state').classList.toggle('error', error)
  $('stats').replaceChildren()
}

function lineCount(n) {
  return lang ? n + (n === 1 ? ' line' : ' lines') : n + ' 行'
}

function refresh(debounce = false) {
  const id = ++revision
  clearTimeout(sortTimer)
  updateTools()
  const input = source.value.replace(/^\uFEFF/, '')
  const text = input.replace(/\n$/, '')
  const count = input ? text.split('\n').length : 0
  $('countIn').textContent = lineCount(count)
  $('clear').disabled = !source.value
  $('copy').disabled = $('save').disabled = true
  const tooLarge = count > maxRows || new Blob([input]).size > maxBytes
  setNumbers($('numbers'), tooLarge ? 0 : count)
  $('numbers').scrollTop = source.scrollTop
  if (tooLarge || workerFailed || !count) {
    const error = tooLarge || workerFailed
    const key = tooLarge ? 'limit' : workerFailed ? 'failed' : 'ready'
    status(key, error)
    showOutput(t(error ? key : 'blank'), 0, true)
    return
  }
  status('busy')
  sortTimer = setTimeout(() => worker.postMessage({ id, text, ...opts }), debounce ? 95 : 0)
}

function jumpToLine(n) {
  let start = 0
  for (let i = 1; i < n; i++) start = source.value.indexOf('\n', start) + 1
  const end = source.value.indexOf('\n', start)
  source.focus()
  source.setSelectionRange(start, end === -1 ? source.value.length : end)
  source.scrollTop = Math.max(0, (n - 3) * parseFloat(getComputedStyle(source).lineHeight))
}

worker.onerror = () => { workerFailed = true; refresh() }
worker.onmessage = ({ data }) => {
  if (data.id !== revision) return
  if (data.error) {
    status('failed', true)
    showOutput(t('failed'), 0, true)
    return
  }
  const count = data.sorted.split('\n').length
  sortedText = data.sorted + '\n'
  showOutput(data.sorted, count)
  $('copy').disabled = $('save').disabled = false
  status(data.violation ? 'done' : 'sorted')
  const n = Math.abs(data.violation)
  if (n) {
    const button = document.createElement('button')
    const reason = data.violation > 0 ? ['乱序', 'out of order'] : ['重复', 'duplicate']
    button.textContent = lang ? 'Input line ' + n + ' ' + reason[1] : '原清单第 ' + n + ' 行' + reason[0]
    button.title = t('locate')
    button.onclick = () => jumpToLine(n)
    $('stats').append(button, ' · ')
  }
  $('stats').append(lineCount(count) + ' · ' + (data.ms < 0.1 ? '<0.1' : data.ms.toFixed(1)) + ' ms')
}

function replaceInput(text, example = null) {
  const previousText = source.value
  if (previousText && !selected && previousText !== text) {
    previous = { text: previousText, opts: { ...opts }, selected, pair: [$('a').value, $('b').value] }
    toast(lang ? 'List replaced' : '清单已替换', true)
  }
  selected = example
  if (example) {
    Object.assign(opts, { mode: example === 'assets' ? 1 : 0, ignore: example === 'logs', unique: example === 'logs', lexical: false, reverse: false })
    ;[$('a').value, $('b').value] = pairs[example]
  }
  source.value = text
  source.scrollTop = source.scrollLeft = 0
  refresh()
}

async function importFile(file) {
  if (!file) return
  if (file.size > maxBytes) return toast(t('limit'))
  const id = revision
  try {
    const data = new TextDecoder('utf-8', { fatal: true }).decode(await file.arrayBuffer())
    if (id !== revision) return
    if (data.includes('\0')) return toast(t('invalid'))
    const text = data.replace(/\r\n?/g, '\n')
    if (text.replace(/\n$/, '').split('\n').length > maxRows) return toast(t('limit'))
    replaceInput(text)
  } catch { toast(t('invalid')) }
}

async function copy(text) {
  try {
    await navigator.clipboard.writeText(text)
    toast(t('copied'))
  } catch { toast(t('copyFail')) }
}

$('lang').onclick = () => {
  lang = 1 - lang
  const url = new URL(location.href)
  url.searchParams.set('lang', lang ? 'en' : 'zh')
  if (location.protocol !== 'file:') history.replaceState(null, '', url)
  renderLabels()
  refresh()
}
$('samples').onclick = event => {
  const id = event.target.closest('button')?.dataset.sample
  if (id) replaceInput(samples[id].text, id)
}
$('modes').onclick = event => {
  const button = event.target.closest('button')
  if (!button) return
  opts.mode = Number(button.dataset.mode)
  opts.lexical = false
  refresh()
}
$('orders').onclick = event => {
  const button = event.target.closest('button')
  if (!button) return
  opts.lexical = button.dataset.lex === '1'
  refresh()
}
$('direction').onclick = () => { opts.reverse = !opts.reverse; refresh() }
for (const id of ['ignore', 'unique']) {
  $(id).onchange = () => { opts[id] = $(id).checked; refresh() }
}
$('a').oninput = $('b').oninput = updatePair
$('reset').onclick = () => replaceInput(samples.images.text, 'images')
$('clear').onclick = () => { replaceInput(''); source.focus() }
$('import').onclick = () => $('fileInput').click()
$('fileInput').onchange = event => { importFile(event.target.files[0]); event.target.value = '' }
$('dropzone').ondragover = event => { event.preventDefault(); $('dropzone').classList.add('drag') }
$('dropzone').ondragleave = () => $('dropzone').classList.remove('drag')
$('dropzone').ondrop = event => {
  $('dropzone').classList.remove('drag')
  if (!event.dataTransfer.files.length) return
  event.preventDefault()
  importFile(event.dataTransfer.files[0])
}
$('copy').onclick = () => copy(sortedText)
$('copyCommand').onclick = () => copy($('command').textContent)
$('save').onclick = () => {
  const url = URL.createObjectURL(new Blob([sortedText], { type: 'text/plain;charset=utf-8' }))
  const anchor = document.createElement('a')
  anchor.href = url
  anchor.download = 'moon_natsort.txt'
  anchor.click()
  setTimeout(() => URL.revokeObjectURL(url), 1000)
}
source.oninput = () => { selected = null; refresh(true) }
source.onscroll = () => { $('numbers').scrollTop = source.scrollTop }
output.onscroll = () => { $('ranks').scrollTop = output.scrollTop }
renderLabels()
replaceInput(samples[selected].text, selected)
