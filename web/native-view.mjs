const nativeNames = {
  'late-tail': ['末行新后缀', 'Last extension', '最后一行从 .png 换为 .raw。普通行已全部检查，适合对照第二轮与第三轮。', 'The last row ends in .raw instead of .png. Compare studies 2 and 3 after all regular rows have been read.'],
  'first-tail': ['首行新后缀', 'First extension', '第一行从 .xml 换为 .zip，这条记录也会被间隔采样再次看到。', 'The first row changes from .xml to .zip. Two probes sample that same row.'],
  'middle-tail': ['中途新后缀', 'Middle extension', '读到清单的一半时遇到一个新的 .raw 后缀。', 'One new .raw extension appears halfway through the input.'],
  'rare-tails': ['1% 新后缀', '1% new tails', '每 100 个名次替换一项，低于第三轮的 1/64 慢查找上限。', 'One substitution per 100 ranks stays below the third study’s 1-in-64 limit.'],
  'mixed-tails': ['2% 新后缀', '2% new tails', '每 50 个名次替换一项。超过 1/64，第三轮也需要退回通用排序。', 'One substitution per 50 ranks exceeds 1 in 64. Study 3 must also fall back.'],
  'over-budget': ['第 65 份副本', '65th duplicate', '最后一行才超出小表容量。对照第一轮和第二轮的处理方式。', 'The last row exceeds the small buffer. Compare studies 1 and 2.'],
  'many-copies': ['75% 重复', '75% duplicates', '每四个名次都用本组最后一个。检查重复集中出现时的开销。', 'All four ranks in each group use the last filename. This stresses duplicate handling.'],
  collision: ['替换一行', 'One duplicate', '用名次 38 的内容覆盖名次 37，一缺一重，行数不变。', 'Replace rank 37 with rank 38. One missing name, one extra copy.'],
  captions: ['20 种字幕', '20 languages', '每个镜头都附带同样 20 种语言的字幕，例如 shot2.zh.srt。', 'Each shot has the same 20 subtitle tracks, such as shot2.zh.srt.'],
  diverse: ['五种附件', 'Five file types', '每个编号都对应 .exr、.json、.png、.txt、.xml 五种文件。', 'Each ID has five attachments ending in .exr, .json, .png, .txt and .xml.'],
  nested: ['中文多层路径', 'Nested paths', '从 100007 开始的连续目录编号，按路径段比较，目录名包含中文。', 'Compare path segments with Chinese names and consecutive IDs starting at 100007.'],
  sparse: ['稀疏编号', 'Sparse IDs', '编号跨度过大，不能把文件直接填入连续的位置。', 'Large gaps between IDs prevent direct placement into a compact array.'],
  'two-fields': ['两段编号', 'Two numbers', '每个目录下有 1,000 个编号文件，目录序号和文件序号都在变化。', 'Each folder has 1,000 numbered files. Both the folder and file numbers change.'],
}
const machineNames = {
  'github-linux': ['Ubuntu', 'GitHub Actions · x64'],
  'github-windows': ['Windows Server', 'GitHub Actions · MSVC'],
  'windows-zig': ['Windows 11', 'Zig cc · x64'],
}

// Render only same-run comparisons. Switching to an older study with
// no measurement leaves the selection intact and shows an explicit gap.
function setupNative(archives, params) {
  const state = nativeSelection(archives, params)
  const repo = 'https://github.com/taffynb66612-dev/moon_natsort/'
  const name = key => nativeNames[key][lang]
  const box = (tag, style, content) => {
    const el = node(tag, content)
    el.className = style
    return el
  }
  const tone = r => r > 1 ? 'faster' : r < 1 ? 'slower' : 'equal'
  const stamp = r => r !== 1 && r.toFixed(2) === '1.00'
    ? (r > 1 ? '>1.00×' : '<1.00×') : r.toFixed(2) + '×'
  const number = n => n.toFixed(2)
  const peak = bytes => number(bytes / 2 ** 20)
  const machineLabel = id => machineNames[id][0]

  function card(group) {
    const { machine, pairs, base, candidate, ratio, wins } = group
    const el = box('article', 'nativeCard')
    el.dataset.host = machine.id
    const head = box('div', 'machine')
    head.append(node('h3', machineLabel(machine.id)), node('span', machineNames[machine.id][1]))
    const result = box('div', 'relative')
    result.dataset.tone = tone(ratio)
    result.append(node('strong', stamp(ratio)), node('span', t(tone(ratio))))
    el.append(head, result)
    for (const [index, stats] of [base, candidate].entries()) {
      const line = box('div', 'nativeLine')
      line.append(node('span', index ? t('selected') : '0.5.0'), node('b', number(stats.ms) + ' ms'))
      const meter = box('div', 'nativeBar'), bar = node('i')
      bar.style.width = stats.ms * 100 / Math.max(base.ms, candidate.ms) + '%'
      meter.setAttribute('aria-hidden', 'true')
      meter.append(bar)
      el.append(line, meter)
    }
    const memory = box('div', 'nativeLine memory')
    memory.append(node('span', t('peak')), node('span', number(base.mib) + ' → ' + number(candidate.mib) + ' MiB'))
    const outcomes = box('div', 'outcomes')
    const score = box('span', 'score', wins + '/6 ' + choose('对更快', 'wins'))
    pairs.forEach((pair, i) => {
      const mark = box('span', 'pairMark', pair.ratio > 1 ? '+' : pair.ratio < 1 ? '−' : '=')
      mark.dataset.tone = tone(pair.ratio)
      mark.title = t('trial') + ' ' + (i + 1) + ' · ' + stamp(pair.ratio)
      mark.setAttribute('aria-label', mark.title)
      outcomes.append(mark)
    })
    outcomes.append(score)
    el.append(memory, outcomes)
    return el
  }

  function rawRows(groups) {
    const table = node('table')
    const head = table.createTHead().insertRow()
    for (const title of [t('measuredBy'), t('trial'), t('prior'), '0.5.0 ms',
      t('selected') + ' ms', t('timeRatio'), '0.5.0 MiB', t('selected') + ' MiB']) {
      const th = node('th', title)
      th.scope = 'col'
      head.append(th)
    }
    for (const { machine, pairs } of groups) {
      const body = table.createTBody()
      pairs.forEach(({ base, candidate, swapped, ratio }, i) => {
        const row = body.insertRow()
        for (const field of [machineLabel(machine.id), i + 1, swapped ? t('selected') : '0.5.0',
          (+base[0]).toFixed(4), (+candidate[0]).toFixed(4), stamp(ratio), peak(base[2]), peak(candidate[2])]) {
          row.insertCell().textContent = field
        }
      })
    }
    $('nativeRows').replaceChildren(table)
  }

  function matrix() {
    const { archive, size, scenario } = state
    text('matrixTitle', t('allLists') + ' · ' + t(archive.id) + ' · ' + rows(size))
    const headings = box('div', 'matrixHead')
    headings.append(node('span', t('scenario')), ...archive.machines.map(m => node('span', machineLabel(m.id))))
    $('matrix').replaceChildren(headings)
    for (const key of archive.cases) {
      const row = box('button', 'matrixRow')
      row.dataset.key = key
      row.setAttribute('aria-pressed', String(key === scenario))
      row.append(node('span', name(key)))
      const label = [name(key)]
      for (const { machine, ratio } of nativeTrials(archive, key, size)) {
        const cell = node('span', stamp(ratio))
        cell.dataset.tone = tone(ratio)
        row.append(cell)
        label.push(machineLabel(machine.id) + ' ' + stamp(ratio))
      }
      row.setAttribute('aria-label', label.join(' · '))
      row.onclick = () => {
        state.scenario = key
        refresh()
        $('scenario').focus({ preventScroll: true })
        $('nativePane').scrollIntoView({ block: 'start' })
      }
      $('matrix').append(row)
    }
  }

  function render() {
    const { archive, size, scenario } = state
    const option = key => new Option(name(key), key, false, key === scenario)
    $('scenario').replaceChildren(...Object.keys(nativeNames).map(option))
    for (const btn of $('sizes').children) {
      btn.textContent = rows(Number(btn.dataset.size))
      btn.setAttribute('aria-pressed', String(Number(btn.dataset.size) === size))
    }
    for (const btn of $('revisions').children) {
      btn.textContent = t(btn.dataset.revision)
      btn.setAttribute('aria-pressed', String(btn.dataset.revision === archive.id))
    }
    text('nativeTitle', name(scenario))
    text('nativeCount', rows(size))
    text('scenarioHelp', nativeNames[scenario][2 + lang])
    text('nativeCommit', t(archive.id) + ' · ' + archive.head.slice(0, 7) + ' ↗')
    $('nativeCommit').href = repo + 'commit/' + archive.head
    const groups = nativeTrials(archive, scenario, size)
    $('noTrials').hidden = !!groups.length
    $('nativeReport').hidden = $('rawPanel').hidden = !groups.length
    $('nativeCharts').replaceChildren(...groups.map(card))
    rawRows(groups)
    matrix()
    const total = archive.cases.length * 2 * archive.machines.length * 12
    text('nativeStamp', archive.head.slice(0, 7) + ' · ' + total + choose(' 次独立进程测量', ' process measurements'))
    text('machineInfo', archive.machines.map(m => [machineLabel(m.id), m.os, m.machine, m.compiler].join(' · ')).join('\n'))
    text('nativeHash', 'SHA-256 · ' + archive.id + ' · environment.json + trials.csv\n' + archive.digest)
    $('nativeArchive').href = repo + 'tree/main/verification/scale/' + archive.id
    $('nativeWorkflow').href = repo + 'actions/runs/' + archive.run
    $('nativeCode').href = repo + 'tree/' + archive.head + '/verification/scale'
  }

  $('strategyTab').onclick = () => { state.open = false; refresh() }
  $('nativeTab').onclick = () => { state.open = true; refresh() }
  $('scenario').onchange = () => { state.scenario = $('scenario').value; refresh() }
  $('showLatest').onclick = () => {
    state.archive = archives.at(-1)
    refresh()
    $('scenario').focus()
  }
  for (const btn of $('sizes').children) {
    btn.onclick = () => { state.size = Number(btn.dataset.size); refresh() }
  }
  for (const archive of archives) {
    const btn = node('button')
    btn.dataset.revision = archive.id
    btn.onclick = () => { state.archive = archive; refresh() }
    $('revisions').append(btn)
  }
  $('trialDownload').onclick = () => {
    const { archive, size, scenario } = state
    save(['natsort', archive.id, scenario, size].join('-') + '.csv',
      nativeCsv(archive, scenario, size), 'text/csv;charset=utf-8')
  }
  return function showNative(busy) {
    $('nativeTab').disabled = busy
    $('nativeTab').setAttribute('aria-pressed', String(state.open))
    $('strategyTab').setAttribute('aria-pressed', String(!state.open))
    $('nativePane').hidden = !state.open
    $('strategyPane').hidden = state.open
    document.querySelector('footer [data-t="history"]').href =
      repo + 'tree/main/verification/' + (state.open ? 'scale' : 'numbered')
    if (!state.open) return null
    document.title = t('nativeTitle') + ' · moon_natsort'
    document.querySelector('[data-t="lead"]').textContent = t('nativeLead')
    render()
    return { native: state.scenario, revision: state.archive.id, rows: state.size }
  }
}
