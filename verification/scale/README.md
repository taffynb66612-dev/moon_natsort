# 一个镜头，多份附件 / Numbered attachment sets

同一镜头可能有 20 份不同语言的字幕。直接对 100 万行排序时，如果每个编号都重复比较同样的 20 个后缀，会做很多相同的工作。当前源码把附件排一次序，再为每条记录求位置。已发布的 0.5.0 使用[一般分组算法](../numbered/PARTITION.md)，这里拿它作对照。

A numbered shot may have the same 20 language tracks as every other shot. The checkout ranks the distinct tails once and writes each name to a slot. Both builds use the public sorted-copy API. Library consumers need no additional tools or dependencies.

[实现 / Implementation](../../grid.mbt) · [边界和穷举测试 / Tests](../../grid_wbtest.mbt) · [独立 BigInt 校验 / Differential model](../../scripts/test-order-model.mjs) · [三套环境 / Recorded trials](recovery/comparison.md)

## 第三轮的收益与边界 / Third paired study

[对照同一场景](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=late-tail) · [切回第二轮](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=late-tail&revision=spill) · [全部 13 种输入与波动](recovery/comparison.md) · [测量源码](https://github.com/taffynb66612-dev/moon_natsort/tree/f02df74803fe7fed6d77d5139cfa1f770820c682/verification/scale) · [托管环境日志](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53100948102)

这次把新后缀放在首行、中间和末行，又加入分散的 1% 与 2% 两组。每格为同一环境中 0.5.0 与 [f02df74](https://github.com/taffynb66612-dev/moon_natsort/tree/f02df74803fe7fed6d77d5139cfa1f770820c682) 的排序耗时中位数之比，后跟新实现用时更短的对数。表中取 100 万行，10 万行的全部数据也已保留。

| 100 万行 / 1M names | [Ubuntu](recovery/github-linux/results.md) | [Windows Server](recovery/github-windows/results.md) | [Windows 11](recovery/windows-zig/results.md) |
| --- | ---: | ---: | ---: |
| [20 种字幕 / 20 languages](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=captions) | 8.30× · 6/6 | 7.48× · 6/6 | 7.93× · 6/6 |
| [75% 重复 / 75% duplicates](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies) | 2.06× · 6/6 | 1.71× · 6/6 | 1.65× · 6/6 |
| [第 65 份副本 / 65th duplicate](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=over-budget) | 2.40× · 6/6 | 2.69× · 6/6 | 2.60× · 6/6 |
| [末行新后缀 / Last extension](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=late-tail) | 2.58× · 6/6 | 2.69× · 6/6 | 2.84× · 6/6 |
| [1% 新后缀 / Rare tails](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=rare-tails) | 1.46× · 6/6 | 1.52× · 6/6 | 1.45× · 6/6 |
| [2% 新后缀 / Over the limit](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=mixed-tails) | 0.81× · 0/6 | 0.78× · 0/6 | 0.79× · 0/6 |

末行新后缀从第二轮的 0.69–0.77× 变为本轮的 2.58–2.84×，本轮 18 对测量全部更快。每一轮都重新计时 0.5.0，不能把跨轮比值相除当成两个提交的直接比较。2% 新后缀超过 1/64，重排时要承担前一次扫描的成本。三台机器共 78 个环境、规模和输入组合，其中 12 组的中位数慢于 0.5.0。接近 1× 的小差异可能来自计时波动。

In [study 3](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=late-tail), the final-row change won 18 of 18 pairs on one million rows against a freshly timed 0.5.0. With [2% new extensions](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=mixed-tails) the initial scan can be wasted. All 18 million-row pairs were slower in that case. Timing covers library sorting on synthetic names. Process startup and CLI I/O are excluded. The three studies retain all 504, 648 and 936 observations. The offline viewer rebuilds the charts from those timings and exports the original numeric fields in process order. It never borrows a sample from another study or combines native data with the browser timer.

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

在仓库根目录使用 MoonBit、Python 3 和 Native 编译环境。小样本不访问网络。完整对照会用独立的 `MOON_HOME` 下载 0.5.0 并核对 ZIP 的 SHA-256，也能用 `--archive PATH` 指向同一份原始 ZIP。输出目录必须尚未存在。

Run in a checkout on Linux or Windows with MoonBit, a native compiler and Python 3. On Windows use `python` in place of `python3`. Use a fresh output directory for each run. Only a full comparison without `--archive` fetches the reference package.

```sh
python3 -B verification/scale/recorded.py
python3 -B verification/scale/run.py --smoke
python3 -B verification/scale/run.py --capture _build/my-run
python3 -B verification/scale/run.py --check _build/my-run
```

完整克隆可再运行 `python3 -B verification/scale/recorded.py --sources`。它从三次提交的 Git 对象重新计算库文件和测量驱动的指纹，不用切分支。普通复算只需当前文件。每轮另按 Ubuntu、Windows Server、Windows 11 的固定顺序，依次拼入环境标识、`environment.json`、`trials.csv`。文本统一为 UTF-8 与 LF，每段后加零字节，再核对 SHA-256。即使中位数不变，也能发现某行被改写。

With full Git history, run `python3 -B verification/scale/recorded.py --sources` to check the actual library and driver bytes at each recorded commit. In shallow clones omit `--sources`. The viewer embeds only the validated records. Its CSV keeps the original times and byte counts, adds the revision and environment, and leaves the hosted run blank for the local machine.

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
| `mixed-tails` | 每 50 个名次有一个新后缀，2% exceeds the bounded slow path |

当前每套环境完整采集 312 个新进程。首轮每套 168 次，第二轮每套 216 次，只有原始驱动和生产代码的指纹同时匹配时才接受对应旧格式。`over-budget` 沿用相同的整数名次和逐行核验。所有后缀替换都不改变文件在每组的相对次序。`.raw` 仍在 `.json` 和 `.txt` 之间，`.zip` 仍是最后一个。

A capture starts 312 fresh processes on each machine. Historical schedules of 168 and 216 processes require matching source and probe fingerprints. Rank 1034 occurs first, `n/2 + 37` immediately before the midpoint and 37 last. Each replacement preserves the independently known rank. The 2% case still measures a real restart.

## 定位规则为何等价 / Correctness argument

**1. 采样只提候选。** 至少 4,096 行。连续和间隔采样各 32 次，提出至多 32 个后缀，每个不超过 96 个 UTF-16 单元。要求列数 `5 ≤ k ≤ 32` 且 `k` 整除行数 `n`，样本编号跨度小于 `n / k`。若候选形状不成立，去掉只来自单行的后缀，再试一次。同一行采到两次只算一次。保留的两个原始后缀若排序平局，就放弃直接定位。每一行仍须单独核对前缀、1–9 位完整数字段、跨度、宽度和后缀长度。

**2. 先按编号，再按后缀。** 前缀逐单元相同，数字段起点之前没有被截断的数字。跨编号的比较由该完整数字段决定。同编号要求所有宽度固定或都无多余前导零，因此原始数字串相同。此时从后缀起比较，保留了所有可能影响结果的补零、目录和空段。仅文件名模式从不走这条路径。

**3. 先放入按余数编号的行，再把起点转到最前面。** 令 `h = n / k`。逐行验证 `high − low < h`，所以两个编号的差若为 `h` 的倍数只能是 0。升序用 `id mod h`，降序用 `h − 1 − (id mod h)`。列号按当前方向的后缀比较器决定。位置 `row × k + column` 始终在 `[0, n)` 内，不需要按最大编号分配数组。升序从最小编号的首列切开，降序从最大编号的首列切开。三次翻转交换两个连续块，各块内部顺序不变。切开后，同一编号的行号恰为 `id − low` 或 `high − id`。例如高度 4、编号 7、8、9、10，升序行号先为 3、0、1、2，切开后回到 0、1、2、3。

**4. 重复必须原样保留。** 相同槽意味着编号和原始数字串相同，后缀在当前模式下排序平局。首份进槽，前 64 条额外副本暂存小表。若没有更多副本，稳定排列小表，再按原有办法先左移填洞、后从右侧插回。

**5. 从出现重复的位置选择恢复方式。** 若第 65 份额外副本出现在前四分之一的输入里，且之前所有后缀都精确命中，只需重读不到四分之一的输入就可以记录所有行的槽号和每槽宽度。按旋转切分点从右半块开始，再处理左半块，把宽度换成各槽的起始偏移。从原输入首行开始顺序写入，每放一份就向后移动对应游标。新后缀在槽号数组中保持 −1，留待最后合并。该路径使用两个各长 `n` 的 Int32 数组。

否则采用按需分配的前驱链。若第 65 条额外副本来自下标 `a`，令 `k = 64`、`d = a − k`。只分配 `n − d` 个整数，先记下小表中的槽号。此后每条额外副本把槽号写到 `row − d`，首次出现的行保留 −1。最后一行才切换时，这块空间恰好是 65 个整数。

逐行验证完成后，按写入顺序把这些槽号原地改成前驱下标。每个槽的表头指向最新副本。先把首份及表头一起往左紧凑排列，再从右向左展开。每条链从最新的副本读起，先写最右边，最后写首份，原有次序完全保留。若 `i` 为当前首份的位置，`end` 为右侧写入边界，则 `end − (i + 1)` 正好是剩余副本数。它为零时，左侧已经就位。

**6. 少量新后缀。** 字面查找至多允许 `⌊n/64⌋` 次未命中。若启用了路径模式或忽略大小写，先用同一比较器查找等价列。例如 `/EN` 和 `\en` 在两个选项都打开时相等，进入同一槽，原始拼写和先后次序都保留。等价列也计入查找预算。没有等价列时，另存该行，不猜列号。超过预算或遇到结构错误就使用未改动的输入回到原有策略。

**7. 向右合并。** 若另存了 `r` 行，常规记录和副本恢复到前 `n − r` 个位置。对这 `r` 行单独做稳定排序。设还剩 `j + 1` 行待插入，未移动前缀为 `[0, stop)`。用完整比较规则二分查找插入点 `start`，从右向左把 `[start, stop)` 移动 `j + 1` 位，将新值放在 `start + j`，再把 `stop` 缩至 `start`。两个集合之间没有平局，各自的平局由稳定排序和副本顺序保留。每条常规记录最多移动一次。

**8. 成本。** 除读取字符、哈希和比较字符串的成本外，移动与索引工作为 `O(n + r log n)`，二分查找和小集合排序合计 `O(r log n)` 次比较。未命中时至多比对 32 个候选后缀。切换后副本索引至多使用 `2n` 个 Int32，另需 `O(r)` 的引用和排序空间。不达条件的批次仍可能付出一次额外扫描。

**In English.** A failed sample shape can be retried once without singletons. Every primary field and width is checked. Within a span smaller than the grid height, distinct IDs have distinct remainders. Rotating from the extreme ID restores numeric order. If the first overflow occurs before the quarter mark with no prior lookup misses, replay that short prefix and count all cells. Scan the two sides of the cut to obtain disjoint output intervals. Walking the input forwards assigns each copy to its next position. Later switches use the predecessor chains described above. Up to `floor(n/64)` raw tail lookups can miss. Case or slash aliases enter the original cell in input order. Other new tails have no ties across the partition. After compacting and expanding all copies into the prefix, stable-sort the remaining `r` names, then insert them backwards by binary search. The sorted prefix shrinks with each insertion, so each regular row moves at most once during this merge. See [the loop contracts and their limits](../placement).

## 读数与边界 / Interpreting the numbers

计时只含 `sorted` 或 `sorted_paths` 返回副本的过程，排除编译、样本生成、核验和文件读写。`Ratio` 为两组耗时中位数之比（旧版除以当前版），`Wins` 为当前版耗时更低的配对数。MiB 列为排序完成、结果仍在使用、核验尚未开始时的进程峰值中位数，包含输入和运行时。原始 CSV 同时记录生成输入后的读数和排序后的读数。

The probe pauses at both barriers. The parent records Linux [VmHWM](https://docs.kernel.org/filesystems/proc.html) or Windows [PeakWorkingSet64](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.peakworkingset64). Both are process high-water marks through the corresponding barrier. They cannot isolate the allocator or measure only the index buffers. Compare medians within a machine. The figures apply to generated workloads in native release mode and do not predict CLI latency or all distributions.

[完整复测工作流 / Paired replay workflow](../../.github/workflows/native_scale.yml) · [常规 CI / Daily checks](../../.github/workflows/moonbit_checks.yml)
