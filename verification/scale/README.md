# 一个镜头，多份附件 / Numbered attachment sets

同一镜头可能有 20 份不同语言的字幕。直接对 100 万行排序时，如果每个编号都重复比较同样的 20 个后缀，会做很多相同的工作。当前源码把附件排一次序，再为每条记录求位置。我们分别和使用[一般分组算法](../numbered/PARTITION.md)的 0.5.0、已有成套附件优化的 0.6.0 比较。

A numbered shot may have the same 20 language tracks as every other shot. The checkout ranks the distinct tails once and writes each name to a slot. Both builds use the public sorted-copy API. Library consumers need no additional tools or dependencies.

[实现 / Implementation](../../grid.mbt) · [边界和穷举测试 / Tests](../../grid_wbtest.mbt) · [独立 BigInt 校验 / Differential model](../../scripts/test-order-model.mjs) · [三套环境 / Recorded trials](index/comparison.md)

## 第五轮，重新检查重复文件 / Study 5, revisiting duplicate files

[在线复核](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies&revision=index) · [0.6.0 对照](index/comparison.md) · [0.5.0 对照](index-050/comparison.md) · [受测源码 5a2b987](https://github.com/taffynb66612-dev/moon_natsort/tree/5a2b987e6daad8836dc6eee6bff85d76fe8004ea/verification/scale) · [托管环境日志](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53143799402)

上轮的重复清单在两套 Windows 环境中变慢。第五轮把解析到的数字和结束位置按值返回，减少临时分配。如果一个字符的位置足以区分已采样的后缀，就先用该位置筛选，再核对完整后缀。找不到合适位置时仍使用原来的查找表。

2027-01-01，Native release。每格依次给出 0.6.0 和第五轮的排序耗时中位数（毫秒），随后为第五轮用时更短的对数。每台机器、每种输入、每个参照版都独立计时。

| 合成清单 | [Ubuntu](index/github-linux/results.md) | [Windows Server](index/github-windows/results.md) | [Windows 11](index/windows-zig/results.md) |
| --- | ---: | ---: | ---: |
| [75% 重复 · 100 万行](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies&revision=index&rows=1000000) | 47.16 → 33.40 · 6/6 | 136.70 → 82.70 · 6/6 | 237.22 → 168.88 · 6/6 |
| [2% 换后缀 · 100 万行](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=mixed-tails&revision=index&rows=1000000) | 198.99 → 35.78 · 6/6 | 533.13 → 81.34 · 6/6 | 573.41 → 162.73 · 6/6 |
| [20 种字幕 · 100 万行](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=captions&revision=index&rows=1000000) | 37.57 → 33.26 · 6/6 | 118.14 → 89.85 · 6/6 | 209.52 → 180.91 · 5/6 |
| [双编号 · 10 万行](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=two-fields&revision=index&rows=100000) | 4.13 → 4.24 · 1/6 | 7.14 → 7.01 · 4/6 | 9.59 → 8.97 · 5/6 |

与 0.6.0 比较，13 种清单 × 2 种规模 × 3 套环境共 78 个组合中，77 个中位耗时更短。唯一较慢的是 Ubuntu 上 10 万行双编号，六对中仅一对更快。改用 0.5.0 重新计时，73 个组合中位耗时更短。小幅差异可能来自运行波动。峰值内存也随输入变化，例如 Ubuntu 百万行中有 2% 换后缀时从 79.48 降至 65.24 MiB，1% 换后缀时却从 64.54 升至 64.95 MiB。

[同机三版复测](three-way/results.md)单独使用七份百万行清单。即使上方改选 0.5.0，该图仍展示 0.6.0、第四轮和第五轮各自的 12 次测量。图中每根条形表示中位数，三版共用刻度。没有对应测量的组合不显示此图。两处下载按钮分别导出当前清单的 36 条记录。

Study 5 reduces temporary allocations and checks the whole suffix after a one-position lookup. Against 0.6.0, median sort time fell in 77 of 78 cells. The exception was the 100,000-row two-field dataset on Ubuntu. Against 0.5.0, a separate comparison improved in 73 of 78 cells. The online and offline viewers preserve 5,832 process measurements across five studies. The direct Windows 11 experiment rotates three builds over 252 additional processes. It has its own scale and CSV. Do not divide ratios from different runs.

## 第四轮，两次独立对照 / Study 4, two separate baselines

[切换对照版本](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=mixed-tails&revision=repair) · [与 0.6.0 的全部结果](repair/comparison.md) · [与 0.5.0 的全部结果](repair-050/comparison.md) · [受测源码 584030b](https://github.com/taffynb66612-dev/moon_natsort/tree/584030b3af8df9c938e9c2e865fe7662541d5412/verification/scale) · [托管环境日志](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53136216448)

假设每个镜头交五个附件，十个镜头中有一个把 `.png` 换成 `.raw`。旧版会把已扫描的部分扔掉重排。第四轮先确认 `.raw` 不会和其他后缀打平，再试着填进原编号的空位。每个编号的文件数量都合适时，只需重排有变化的镜头。文件多交或漏交时会先撤回试填，保留原来的回退逻辑。

2027-01-01，Native release，每格为同机排序耗时中位数之比（0.6.0 ÷ 源码），后跟源码用时更短的对数。数值大于 1 表示更快。每台机器各跑六对，轮流先跑其中一个版本。点进表头可看毫秒和进程峰值内存。

| 100 万行 / 1M names | [Ubuntu](repair/github-linux/results.md) | [Windows Server](repair/github-windows/results.md) | [Windows 11](repair/windows-zig/results.md) |
| --- | ---: | ---: | ---: |
| [2% 新后缀 / 2% new extensions](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=mixed-tails&revision=repair) | 3.78× · 6/6 | 3.33× · 6/6 | 3.34× · 6/6 |
| [1% 新后缀 / 1% new extensions](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=rare-tails&revision=repair) | 2.15× · 6/6 | 1.98× · 6/6 | 2.25× · 6/6 |
| [五种附件 / Five attachments](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=diverse&revision=repair) | 1.03× · 6/6 | 1.02× · 3/6 | 1.05× · 4/6 |
| [75% 重复 / 75% duplicates](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies&revision=repair) | 1.06× · 6/6 | 0.90× · 0/6 | 0.79× · 0/6 |

两种规模、13 种合成清单、三套环境共 78 个组合。对照 0.6.0，42 个组合的中位数更短，36 个更长。两套 Windows 环境中，75% 重复这一组在百万行时 12 对全部更慢。对照 [0.5.0](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=mixed-tails&revision=repair-050)，71 个更短，7 个更长。两个版本各自重跑 936 个进程，不能用跨轮比值推算两版差距。接近 1× 的差别可能只是波动。

Study 4 measures the same checkout twice. Each release has its own paired timings, including fresh runs of the checkout. On synthetic lists with 2% changed extensions, sort time fell from 251.61 to 66.48 ms on Ubuntu, 419.51 to 125.86 ms on Windows Server and 833.67 to 249.38 ms on Windows 11 versus 0.6.0. The million-row [75% duplicates case](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=many-copies&revision=repair) lost every Windows pair. Across both sizes the checkout had a lower median in 42 of 78 cells against 0.6.0 and 71 of 78 against 0.5.0. No timing threshold gates CI. The online and offline viewers keep all 3,960 observations from the first four studies. The slower-case filter compares unrounded medians and shows a dataset if any machine slowed down.

## 第三轮的收益与边界 / Third paired study

[对照同一场景](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=late-tail&revision=recovery) · [切回第二轮](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=late-tail&revision=spill) · [全部 13 种输入与波动](recovery/comparison.md) · [测量源码](https://github.com/taffynb66612-dev/moon_natsort/tree/f02df74803fe7fed6d77d5139cfa1f770820c682/verification/scale) · [托管环境日志](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53100948102)

这次把新后缀放在首行、中间和末行，又加入分散的 1% 与 2% 两组。每格为同一环境中 0.5.0 与 [f02df74](https://github.com/taffynb66612-dev/moon_natsort/tree/f02df74803fe7fed6d77d5139cfa1f770820c682) 的排序耗时中位数之比，后跟新实现用时更短的对数。表中取 100 万行，10 万行的全部数据也已保留。

| 100 万行 / 1M names | [Ubuntu](recovery/github-linux/results.md) | [Windows Server](recovery/github-windows/results.md) | [Windows 11](recovery/windows-zig/results.md) |
| --- | ---: | ---: | ---: |
| [20 种字幕 / 20 languages](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=captions&revision=recovery) | 8.30× · 6/6 | 7.48× · 6/6 | 7.93× · 6/6 |
| [75% 重复 / 75% duplicates](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies&revision=recovery) | 2.06× · 6/6 | 1.71× · 6/6 | 1.65× · 6/6 |
| [第 65 份副本 / 65th duplicate](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=over-budget&revision=recovery) | 2.40× · 6/6 | 2.69× · 6/6 | 2.60× · 6/6 |
| [末行新后缀 / Last extension](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=late-tail&revision=recovery) | 2.58× · 6/6 | 2.69× · 6/6 | 2.84× · 6/6 |
| [1% 新后缀 / Rare tails](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=rare-tails&revision=recovery) | 1.46× · 6/6 | 1.52× · 6/6 | 1.45× · 6/6 |
| [2% 新后缀 / Over the limit](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=mixed-tails&revision=recovery) | 0.81× · 0/6 | 0.78× · 0/6 | 0.79× · 0/6 |

末行新后缀从第二轮的 0.69–0.77× 变为本轮的 2.58–2.84×，本轮 18 对测量全部更快。每一轮都重新计时 0.5.0，不能把跨轮比值相除当成两个提交的直接比较。2% 新后缀超过 1/64，重排时要承担前一次扫描的成本。三台机器共 78 个环境、规模和输入组合，其中 12 组的中位数慢于 0.5.0。接近 1× 的小差异可能来自计时波动。

In [study 3](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=late-tail&revision=recovery), the final-row change won 18 of 18 pairs on one million rows against a freshly timed 0.5.0. With [2% new extensions](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=mixed-tails&revision=recovery) the initial scan can be wasted. All 18 million-row pairs were slower in that case. Timing covers library sorting on synthetic names. Process startup and CLI I/O are excluded. The three studies retain all 504, 648 and 936 observations. The offline viewer rebuilds the charts from those timings and exports the original numeric fields in process order. It never borrows a sample from another study or combines native data with the browser timer.

## 首轮三套环境的结果 / First paired native results

2027-01-01，`moonc 1.0.0-rc3`，Native release。下表是同一组 100 万行合成字幕名，在每套环境各跑六对所得的中位数。用同一个环境中的 0.5.0 与新实现比较。峰值含输入和运行时。

| 环境 / Runner | 耗时 / ms | 加速 / Speedup | 峰值 / MiB | 逐次记录 / Trials |
| --- | ---: | ---: | ---: | --- |
| [Ubuntu x64](samples/github-linux/results.md) | 256.94 → 35.30 | 7.28× | 79.39 → 64.25 | [CSV](samples/github-linux/trials.csv) · [环境](samples/github-linux/environment.json) |
| [Windows Server x64](samples/github-windows/results.md) | 639.96 → 92.24 | 6.94× | 92.49 → 80.93 | [CSV](samples/github-windows/trials.csv) · [环境](samples/github-windows/environment.json) |
| [Windows 11 x64 · Zig cc](samples/windows-zig/results.md) | 1,578.80 → 191.21 | 8.26× | 92.03 → 80.42 | [CSV](samples/windows-zig/trials.csv) · [环境](samples/windows-zig/environment.json) |

**首轮退化** · 第一版直接定位在末行才遇到第 65 条额外副本时，会回到通用分组，百万行耗时分别增加约 24%、31%、28%。稀疏编号和双字段对照也没有一致收益。[全部工作量和每对的波动范围](samples/comparison.md) 包含所有 504 次进程测量。

The hosted records come from [run 53084016708](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53084016708) at [89eea87](https://github.com/taffynb66612-dev/moon_natsort/tree/89eea875c00f93427d308033dfe593cc62f4425d). All three replays used the same production source and probe fingerprints. The million-caption case won all six pairs in each environment. The first implementation lost every pair when an extra copy exceeded the budget on the final row. That case motivated the linked repair below. The historical timings refer to the first implementation. These measurements concern synthetic workloads only. See the [placement proof and its limits](../placement/README.md).

## 第二轮的收益与退化 / Second paired replay

[三组原始数据与配对范围](spill/comparison.md)来自 [07f402a](https://github.com/taffynb66612-dev/moon_natsort/tree/07f402aa5f6bd0951b3eedd6890a63b55645602c)，其中 Ubuntu 和 Windows Server 数据来自 [GitHub Actions](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53095440215)，第三组是 Windows 11 与 Zig cc。每格为同一环境中 0.5.0 的 6 次耗时中位数除以该次修改的 6 次耗时中位数。`1×` 表示用时相同，低于 `1×` 表示该次修改更慢。

| 输入 100 万行 / 1M names | Ubuntu | Windows Server | Windows 11 |
| --- | ---: | ---: | ---: |
| 第 65 份额外副本 / 65th duplicate | 2.56× | 2.02× | 2.11× |
| 四份一组 / 75% copies | 1.31× | 0.76× | 1.00× |
| 最后一行新后缀 / One new tail at the end | 0.77× | 0.69× | 0.71× |

第 65 份副本不再触发完整重排，但大批重复的效果取决于环境。最后一行才看到 `.raw` 时，三套环境的 18 对测量都变慢。下文的少量新后缀合并正是针对这类输入。保留两个历史版本的慢例，方便核对改动。

The second implementation used predecessor links for all overflows. It avoided a restart for duplicate copies, but an unrecognized extension on the last input row was still slower in every pair. The many-copy case had mixed results. These tables describe specific historical revisions. Use the same pinned package and protocol to measure any later checkout.

## 三步复现 / Reproduce

在仓库根目录使用 MoonBit、Python 3 和 Native 编译环境。小样本不访问网络。完整对照用独立的 `MOON_HOME` 下载指定版本，默认 0.5.0。可用 `--baseline 0.6.0` 直接和上一版比较，或加 `--archive PATH` 指向对应的原始 ZIP。程序核对整个压缩包及编译所用源码的 SHA-256。输出目录必须尚未存在。

Run in a checkout on Linux or Windows with MoonBit, a native compiler and Python 3. On Windows use `python` in place of `python3`. Use a fresh output directory for each run. Use the same `--baseline` on capture and check. Omit it on both commands to keep the original 0.5.0 comparison. Only a full comparison without `--archive` fetches the reference package. Both the archive and production sources must match their pinned fingerprints.

```sh
python3 -B verification/scale/recorded.py
python3 -B verification/scale/run.py --smoke
python3 -B verification/scale/replay_cli.py --target both
python3 -B verification/scale/run.py --baseline 0.6.0 --capture _build/my-run
python3 -B verification/scale/run.py --baseline 0.6.0 --check _build/my-run
```

完整克隆可再运行 `python3 -B verification/scale/recorded.py --sources`。它从五次受测提交和两个对照版本的 Git 对象重新计算库文件和测量驱动的指纹，不用切分支。普通复算只需当前文件。每轮另按 Ubuntu、Windows Server、Windows 11 的固定顺序，依次拼入环境标识、`environment.json`、`trials.csv`。文本统一为 UTF-8 与 LF，每段后加零字节，再核对 SHA-256。即使中位数不变，也能发现某行被改写。

With full Git history, run `python3 -B verification/scale/recorded.py --sources` to check the actual library and driver bytes at each recorded commit. In shallow clones omit `--sources`. The viewer embeds only the validated records. Its CSV keeps the original times and byte counts, adds the revision and environment, and leaves the hosted run blank for the local machine.

- `replay_cli.py` 用十种替换位置核对真实 CLI 的排序、逆序、去重和检查结果。每个后端 81 条命令，按整数名次生成期望值。Run both backends or pass `--cli PATH` for a prebuilt executable. The expected order is independent of the library comparator.
- `--smoke` 用 13 组 1 万行样本检查当前源码。`recorded.py` 离线复算三套环境，检查测量顺序、生产源码指纹、所有中位数和配对比值范围。
- `--capture` 对每种工作量分别跑 10 万和 100 万行，各六对。双方各用三个先手和三个后手。两版分别构建，相同的 [MoonBit 驱动](probe/main.mbt) 每次在新进程运行。输入按 `(997 × i + 1034) mod n` 置换，997 与三种规模都互质。排序后按整数名次逐条检查结果和原输入，无需再调用待测比较器。
- `--smoke` runs thirteen 10k cases against the checkout. A capture runs six alternating pairs per size and case in fresh processes. An independent integer rank generates every expected output and the original permutation. A wrong result, changed input, missing record or invalid measurement fails the run. Timing is never a pass criterion.

| 输入 / Case | 为什么要测 / Purpose |
| --- | --- |
| `captions` | 每个镜头 20 种语言，20 language tracks per shot |
| `diverse` | 每个编号有五种文件，five file types per ID |
| `nested` | 含中文的目录，编号从 100007 开始，path order with a nonzero cyclic cut |
| `collision` | 从 0 计数，名次 37 由下一条替换，最后一行才看到重复，one missing entry replaced by an extra copy |
| `over-budget` | 名次 37 到 165 的奇数项被下一条替换，the 65th extra copy on the final row switches from a small table to links |
| `sparse` | 编号跨度过大，sparse IDs reject the grid |
| `two-fields` | 目录和文件两组数字，earlier two-field strategy remains in use |
| `many-copies` | 每四个名次都用本组最后一个，75% of records are additional copies |
| `late-tail` | 最后一行的 `.png` 换成 `.raw`，one unsampled tail on the last input row |
| `first-tail` | 第一行的 `.xml` 换成 `.zip`，one new spelling among the probes |
| `middle-tail` | 中间一行换成 `.raw`，one unsampled tail just before the midpoint |
| `rare-tails` | 每 100 个名次有一个新后缀，1% distributed across the list |
| `mixed-tails` | 每 50 个名次有一个新后缀，2% recurring replacements, above the old cap |

当前每个对照版本在每套环境下启动 312 个独立进程。首轮每套 168 次，第二轮每套 216 次，只有原始驱动和生产代码的指纹同时匹配时才接受对应旧格式。`over-budget` 沿用相同的整数名次和逐行核验。所有后缀替换都不改变文件在每组的相对次序。`.raw` 仍在 `.json` 和 `.txt` 之间，`.zip` 仍是最后一个。

A capture starts 312 fresh processes on each machine. Historical schedules of 168 and 216 processes require matching source and probe fingerprints. Rank 1034 occurs first, `n/2 + 37` immediately before the midpoint and 37 last. Each replacement preserves the independently known rank. Version 0.6.0 restarts at 2% while the checkout can repair just the affected IDs. The public APIs, driver and expected ranks stay identical.

### 在同一台机器上直接比较三版 / Direct three-way comparison

[完整表格](three-way/results.md) · [252 次独立进程测量](three-way/trials.csv) · [环境与源码指纹](three-way/environment.json) · [复算与重新采集](three_way.py)

上一次托管测量中，百万行、75% 重复的清单在 Windows Server 和 Windows 11 上慢于 0.6.0。再换一批[托管机器](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53139720094)后，Ubuntu 和 Windows Server 上的中位数比为 0.98× 和 1.03×。本机 Windows 11 另做 18 对独立复测，第四轮在 18 对里都更慢。为避免把主机差异混进版本比较，这里只在同一台机器、同一组输入上轮流运行三份程序。

- A 为公开的 0.6.0，B 为第四轮 [584030b](https://github.com/taffynb66612-dev/moon_natsort/tree/584030b3af8df9c938e9c2e865fe7662541d5412)，C 为引入值类型和后缀索引的源码。三个程序都调用 `sorted` 或 `sorted_paths`。名次由整数独立给出，计时结束后逐行核对输入和结果。
- 每种输入 100 万行，一轮三个独立进程。轮换 ABC、BCA、CAB、CBA、BAC、ACB，整组做两遍。每个版本在每个位置都出现四次。CSV 沿用原表头，`pair` 在这里是三份程序共享的轮次编号，`position` 为执行顺序。
- 用 `python3 -B verification/scale/three_way.py` 离线复算并核对摘要。完整克隆可重新计时，默认下载并检查 0.6.0 原包。已有原包时在第一条命令末尾追加 `--archive PATH`。输出目录须尚不存在。

```sh
python3 -B verification/scale/three_way.py --capture _build/three-way
python3 -B verification/scale/three_way.py --check _build/three-way
```

This separate experiment uses seven synthetic million-row inputs on one Windows 11 machine. Each of the six orders of the three builds runs twice. Compare times within the same run only. A fresh capture builds the pinned release, the fourth study from Git objects, and your working copy in isolated directories. The stored table refers to the exact source fingerprints in its environment file. The viewer shows these measurements in a separate chart, outside the paired comparisons.

### 重复次数不均匀时 / Uneven copies

```sh
python3 -B verification/scale/uneven.py --target both --rows 1000000
```

把每 16 个名次分成四组，分别放入 1、2、5、8 个副本。每组的编号和后缀由整数直接确定。用 `(65537 × i + 3103) mod n` 打乱，后四分之三的输入中偶尔把 `/json` 这类后缀改写为 `\JSON`。每组只需一个字节记录原始拼写顺序。验证程序逐行比对 100 万行输出，检查第 3 行的首个重复项，再核对降序去重后的 25 万项。

The expected order is independent of the sorter. Under `--path-aware -i` the case and separator variants must stay in arrival order. With `-riu` the first spelling in each group wins even when groups are reversed. The checker covers a UTF-8 BOM, CRLF, an unterminated last line, Unicode paths, exact bytes, error text and exit status. CI uses 10,000 rows. Run the million-row command above or supply `--cli PATH` or `--wasm PATH` for a built program. The large run uses temporary files.

## 定位规则为何等价 / Correctness argument

**1. 采样只提候选。** 至少 4,096 行。先取连续 32 行，再按 ⌊n/32⌋ 的步长补 31 个不同位置，提出至多 32 个后缀，每个不超过 96 个 UTF-16 单元。要求列数 `5 ≤ k ≤ 32` 且 `k` 整除行数 `n`，样本编号跨度小于 `n / k`。若候选形状不成立，按样本频次从低到高整组剔除后缀，找到第一个符合条件的列数或放弃。出现次数一样的后缀一起处理。5,000 行清单里每 10 个镜头换一次附件，起点不同会使样本里命中 0 到 3 次。白盒测试逐一核对了全部 10 个起点。保留的两个原始后缀若排序平局，就放弃直接定位。每一行仍须单独核对前缀、1–9 位完整数字段、跨度、宽度和后缀长度。

**2. 先按编号，再按后缀。** 前缀逐单元相同，数字段起点之前没有被截断的数字。跨编号的比较由该完整数字段决定。同编号要求所有宽度固定或都无多余前导零，因此原始数字串相同。此时从后缀起比较，保留了所有可能影响结果的补零、目录和空段。仅文件名模式从不走这条路径。

编号和结束位置作为一个私有值返回。九位上限只决定能否使用快速路径，超长数字仍走原来的自然比较。若某个位置的 UTF-16 单元低 7 位能把所有候选后缀分开，就用一张 128 格的表选出候选列，再逐单元核对完整后缀。例如 `.png` 和 `.Űng` 的第二个单元映到同一格，必须核对整串才能排除误认。构表时若同一格被占用，撤回该位置的试填，继续找下一个位置。找不到就沿用原来的映射表。

For a usable offset, projecting the sampled keys is injective. Every exact key therefore reaches its own column. A shorter input or a mismatch at the only possible column rules out an exact hit. The usual alias and replacement handling still runs on a miss. With `k ≤ 32` and at most 96 units per key, construction takes `O(k × width)` plus 128 initial slots, independent of the number of filenames. Comparing the complete spelling remains essential even with a collision-free sample.

**3. 先放入按余数编号的行，再把起点转到最前面。** 令 `h = n / k`。逐行验证 `high − low < h`，所以两个编号的差若为 `h` 的倍数只能是 0。升序用 `id mod h`，降序用 `h − 1 − (id mod h)`。列号按当前方向的后缀比较器决定。位置 `row × k + column` 始终在 `[0, n)` 内，不需要按最大编号分配数组。升序从最小编号的首列切开，降序从最大编号的首列切开。三次翻转交换两个连续块，各块内部顺序不变。切开后，同一编号的行号恰为 `id − low` 或 `high − id`。例如高度 4、编号 7、8、9、10，升序行号先为 3、0、1、2，切开后回到 0、1、2、3。

**4. 重复必须原样保留。** 相同槽意味着编号和原始数字串相同，后缀在当前模式下排序平局。首份进槽，前 64 条额外副本暂存小表。若没有更多副本，稳定排列小表，再按原有办法先左移填洞、后从右侧插回。

**5. 从出现重复的位置选择恢复方式。** 若第 65 份额外副本出现在前四分之一的输入里，且之前所有后缀都精确命中，只需重读不到四分之一的输入就可以记录所有行的槽号和每槽宽度。按旋转切分点从右半块开始，再处理左半块，把宽度换成各槽的起始偏移。从原输入首行开始顺序写入，每放一份就向后移动对应游标。新后缀在槽号数组中保持 −1，留待最后合并。该路径使用两个各长 `n` 的 Int32 数组。

否则采用按需分配的前驱链。若第 65 条额外副本来自下标 `a`，令 `k = 64`、`d = a − k`。只分配 `n − d` 个整数，先记下小表中的槽号。此后每条额外副本把槽号写到 `row − d`，首次出现的行保留 −1。最后一行才切换时，这块空间恰好是 65 个整数。

逐行验证完成后，按写入顺序把这些槽号原地改成前驱下标。每个槽的表头指向最新副本。先把首份及表头一起往左紧凑排列，再从右向左展开。每条链从最新的副本读起，先写最右边，最后写首份，原有次序完全保留。若 `i` 为当前首份的位置，`end` 为右侧写入边界，则 `end − (i + 1)` 正好是剩余副本数。它为零时，左侧已经就位。

**6. 区分等价拼写和新附件。** 若启用了路径模式或忽略大小写，先用同一比较器查找等价列。例如 `/EN` 和 `\en` 在两个选项都打开时相等，进入同一槽，原始拼写和先后次序都保留。0.6.0 将所有样本外拼写计入 `⌊n/64⌋` 次查找预算。当前源码额外记住最先遇到的至多 `k` 个**不与原列等价**的拼写，再次精确命中时无需重查。等价拼写和未缓存的后缀仍消耗预算。缓存只判断是否可另存，不为新附件猜测列号。

**7. 只重排有变化的编号。** 设暂存了 `r` 个新附件。若出现缓存命中且没有常规列副本，表中恰有 `r` 个空位。按照输入顺序，把每个新附件试放到自己编号中最靠左的空位。任何一行都不能借用相邻编号的空位。若全部放得下，受影响的每行都恰好填满一次，逐行按原来的后缀规则稳定排序即可。新附件不会与常规列排平，新附件之间的平局则由从左向右填入的次序决定。最后整表按编号旋转。

例如同一编号的 `.png` 改为 `.raw`，原来的空位可以使用。如果换成 `.zip`，它会在这组内从原空位排到 `.xml` 之后。如果后来发现同一个编号多了一份附件、另一个少了一份，按记录的槽号撤回所有试填。直到所有附件都能放下才开始重排，所以撤回后每个常规槽都保持原样。

**8. 有限合并与回退。** 如果没有使用局部修复，`r` 仍不得超过 `⌊n/64⌋`。常规记录和副本恢复到前 `n − r` 个位置。对这 `r` 行单独做稳定排序。设还剩 `j + 1` 行待插入，未移动前缀为 `[0, stop)`。用完整比较规则二分查找插入点 `start`，从右向左把 `[start, stop)` 移动 `j + 1` 位，将新值放在 `start + j`，再把 `stop` 缩至 `start`。每条常规记录最多移动一次。超出预算或结构验证失败时，原输入仍完整，交给常规排序。

**9. 成本。** 除字符访问和哈希外，试填扫描至多 `r × k` 个槽。若 `b` 个编号受影响，局部稳定排序用 `O(b k log k)` 次比较，暂存记录和槽号使用 `O(r)` 额外空间。这里 `k ≤ 32`，但 `r` 可能超过总行数的 1/64。普通合并仍使用 `O(r log n)` 次比较，副本索引至多使用 `2n` 个 Int32。未命中的后缀至多比对 32 个候选列。输入不符合条件时仍可能付出一次额外扫描。

**In English.** The 63 distinct probes propose a width. If it fails, discard the least frequent sampled spellings together, stopping at the first admissible width. Each row must pass the prefix, numeric width and span checks. Distinct IDs have distinct remainders in the admitted interval. Rotation from the extreme ID restores numeric order. Extra copies are restored with the small table, an early forward count or late predecessor chains.

Unlike 0.6.0, this checkout remembers up to `k` unseen spellings once they have been checked for ties with all sampled columns. An exact hit avoids another lookup against the `floor(n/64)` allowance. Case or slash aliases still join the correct original column. With a cache hit and no regular duplicates, the number of vacancies equals the number of withheld names. Try the first free slot **within each ID** in arrival order. On success, stable-sort only completed groups. On failure, undo the writes before considering the bounded global merge. No original data is moved during that attempt. The scan costs at most `r k` slot visits and the `b` changed groups cost `O(b k log k)` comparisons with `k ≤ 32`. The old merge remains capped at `floor(n/64)` records. If neither approach applies, restart from the unchanged input. See [the loop contracts and their limits](../placement).

## 读数与边界 / Interpreting the numbers

计时只含 `sorted` 或 `sorted_paths` 返回副本的过程，排除编译、样本生成、核验和文件读写。`Ratio` 为两组耗时中位数之比（旧版除以当前版），`Wins` 为当前版耗时更低的配对数。MiB 列为排序完成、结果仍在使用、核验尚未开始时的进程峰值中位数，包含输入和运行时。原始 CSV 同时记录生成输入后的读数和排序后的读数。

The probe pauses at both barriers. The parent records Linux [VmHWM](https://docs.kernel.org/filesystems/proc.html) or Windows [PeakWorkingSet64](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.peakworkingset64). Both are process high-water marks through the corresponding barrier. They cannot isolate the allocator or measure only the index buffers. Compare medians within a machine. The figures apply to generated workloads in native release mode and do not predict CLI latency or all distributions.

[完整复测工作流 / Paired replay workflow](../../.github/workflows/native_scale.yml) · [常规 CI / Daily checks](../../.github/workflows/moonbit_checks.yml)
