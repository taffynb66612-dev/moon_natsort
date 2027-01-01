# 一个镜头，多份附件 / Numbered attachment sets

同一镜头可能有 20 份不同语言的字幕。直接对 100 万行排序时，如果每个编号都重复比较同样的 20 个后缀，会做很多相同的工作。当前源码把附件排一次序，再为每条记录求位置。已发布的 0.5.0 使用[一般分组算法](../numbered/PARTITION.md)，这里拿它作对照。

A numbered shot may have the same 20 language tracks as every other shot. The checkout ranks the distinct tails once and writes each name to a slot. Both builds use the public sorted-copy API. Library consumers need no additional tools or dependencies.

[实现 / Implementation](../../grid.mbt) · [边界和穷举测试 / Tests](../../grid_wbtest.mbt) · [独立 BigInt 校验 / Differential model](../../scripts/test-order-model.mjs) · [三套环境 / Recorded trials](samples/comparison.md)

## 首轮三套环境的结果 / First paired native results

2027-01-01，`moonc 1.0.0-rc3`，Native release。下表是同一组 100 万行合成字幕名，在每套环境各跑六对所得的中位数。用同一个环境中的 0.5.0 与新实现比较。峰值含输入和运行时。

| 环境 / Runner | 耗时 / ms | 加速 / Speedup | 峰值 / MiB | 逐次记录 / Trials |
| --- | ---: | ---: | ---: | --- |
| [Ubuntu x64](samples/github-linux/results.md) | 256.94 → 35.30 | 7.28× | 79.39 → 64.25 | [CSV](samples/github-linux/trials.csv) · [环境](samples/github-linux/environment.json) |
| [Windows Server x64](samples/github-windows/results.md) | 639.96 → 92.24 | 6.94× | 92.49 → 80.93 | [CSV](samples/github-windows/trials.csv) · [环境](samples/github-windows/environment.json) |
| [Windows 11 x64 · Zig cc](samples/windows-zig/results.md) | 1,578.80 → 191.21 | 8.26× | 92.03 → 80.42 | [CSV](samples/windows-zig/trials.csv) · [环境](samples/windows-zig/environment.json) |

**首轮退化** · 第一版直接定位在末行才遇到第 65 条额外副本时，会回到通用分组，百万行耗时分别增加约 24%、31%、28%。稀疏编号和双字段对照也没有一致收益。[全部工作量和每对的波动范围](samples/comparison.md) 包含所有 504 次进程测量。

The hosted records come from [run 53084016708](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53084016708) at [89eea87](https://github.com/taffynb66612-dev/moon_natsort/tree/89eea875c00f93427d308033dfe593cc62f4425d). All three replays used the same production source and probe fingerprints. The million-caption case won all six pairs in each environment. The first implementation lost every pair when an extra copy exceeded the budget on the final row. That case motivated the linked repair below. The historical timings refer to the first implementation. These measurements concern synthetic workloads only. See the [placement proof and its limits](../placement/README.md).

## 三步复现 / Reproduce

在仓库根目录使用 MoonBit、Python 3 和 Native 编译环境。小样本不访问网络。完整对照会用独立的 `MOON_HOME` 下载 0.5.0 并核对 ZIP 的 SHA-256，也能用 `--archive PATH` 指向同一份原始 ZIP。输出目录必须尚未存在。

Run in a checkout on Linux or Windows with MoonBit, a native compiler and Python 3. On Windows use `python` in place of `python3`. Use a fresh output directory for each run. Only a full comparison without `--archive` fetches the reference package.

```sh
python3 -B verification/scale/recorded.py
python3 -B verification/scale/run.py --smoke
python3 -B verification/scale/run.py --capture _build/my-run
python3 -B verification/scale/run.py --check _build/my-run
```

- `--smoke` 用 9 组 1 万行样本检查当前源码。`recorded.py` 离线复算三套环境，检查测量顺序、生产源码指纹、所有中位数和配对比值范围。
- `--capture` 对每种工作量分别跑 10 万和 100 万行，各六对。双方各用三个先手和三个后手。两版分别构建，相同的 [MoonBit 驱动](probe/main.mbt) 每次在新进程运行。输入按 `(997 × i + 1034) mod n` 置换，997 与三种规模都互质。排序后按整数名次逐条检查结果和原输入，无需再调用待测比较器。
- `--smoke` runs nine 10k cases against the checkout. A capture runs six alternating pairs per size and case in fresh processes. An independent integer rank generates every expected output and the original permutation. A wrong result, changed input, missing record or invalid measurement fails the run. Timing is never a pass criterion.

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
| `late-tail` | 最后一行的 `.png` 换成 `.raw`，an unsampled sixth tail forces a full fallback |

当前每次完整采集包含 216 个新进程。首轮每套环境 168 次，只有原始驱动和生产代码的指纹都匹配时才接受旧格式。两轮的 `over-budget` 使用相同的名次和逐行核验。`late-tail` 只改名次 37，`.raw` 仍在 `.json` 和 `.txt` 之间，整数名次仍是独立的正确答案。

A full capture starts 216 fresh processes. The historical 168-process schedule is accepted only for the pinned first build and probe. The last extra copy still arrives on the last row in `over-budget`. A new last-row rejection case keeps the real fallback cost visible.

## 定位规则为何等价 / Correctness argument

**1. 采样只提候选。** 至少 4,096 行，沿用原分组策略识别的完整数字段。连续和间隔采样各 32 次，提出 `k` 个不超过 96 个 UTF-16 单元的原始后缀，要求 `5 ≤ k ≤ 32` 且 `k` 整除行数 `n`。相邻后缀若在当前比较规则下相等，直接退出。例如忽略大小写时 `.A` 和 `.a` 平局，不能用字面拼写强行给它们排先后。每一行都必须重新通过前缀、1–9 位完整数字段和后缀精确匹配检查。漏采一种后缀只会放弃加速。

**2. 先按编号，再按后缀。** 前缀逐单元相同，数字段起点之前没有被截断的数字。跨编号的比较由该完整数字段决定。同编号要求所有宽度固定或都无多余前导零，因此原始数字串相同。此时从后缀起比较，保留了所有可能影响结果的补零、目录和空段。仅文件名模式从不走这条路径。

**3. 先放入按余数编号的行，再把起点转到最前面。** 令 `h = n / k`。逐行验证 `high − low < h`，所以两个编号的差若为 `h` 的倍数只能是 0。升序用 `id mod h`，降序用 `h − 1 − (id mod h)`。列号按当前方向的后缀比较器决定。位置 `row × k + column` 始终在 `[0, n)` 内，不需要按最大编号分配数组。升序从最小编号的首列切开，降序从最大编号的首列切开。三次翻转交换两个连续块，各块内部顺序不变。切开后，同一编号的行号恰为 `id − low` 或 `high − id`。例如高度 4、编号 7、8、9、10，升序行号先为 3、0、1、2，切开后回到 0、1、2、3。

**4. 重复必须原样保留。** 相同槽意味着编号、原始数字串和原始后缀都相同。首份进槽，前 64 条额外副本暂存小表。若没有更多副本，稳定排列小表，再按原有办法先左移填洞、后从右侧插回。

**5. 超出小表怎么办。** 若第 65 条额外副本来自下标 `a`，令 `k = 64`、`d = a − k`。只分配 `n − d` 个整数，先记下小表中的槽号。此后每条额外副本把槽号写到 `row − d`，首次出现的行保留 −1。最后一行才切换时，这块空间恰好是 65 个整数。

逐行验证完成后，按写入顺序把这些槽号原地改成前驱下标。每个槽的表头指向最新副本。先把首份及表头一起往左紧凑排列，再从右向左展开。每条链从最新的副本读起，先写最右边，最后写首份，原有次序完全保留。若 `i` 为当前首份的位置，`end` 为右侧写入边界，则 `end − (i + 1)` 正好是剩余副本数。它为零时，左侧已经就位。

**6. 失败与成本。** 副本多少不再触发重排。任何一行的格式、跨度、补零或后缀验证失败，仍然丢弃临时输出，回到原有策略，调用者输入不变。成功路径在读取字符外只做线性工作。除返回值和有界小表外，切换后使用 `n − d` 个链接和 `n` 个表头，至多 `2n` 个 Int32。这个上限不含运行时、其他策略或输入本身。最后一行出现陌生后缀时，额外扫描仍可能拖慢排序。

**In English.** A sample proposes a vocabulary. Every row must share a complete numeric field after an exact prefix and match a raw tail. Widths must be uniform or unpadded. Distinct tails that tie under the requested comparison disable this path. The span is strictly less than the height, so equal residues imply equal IDs. Starting at the extreme ID unwraps the cyclic rows in the requested order. Within each row, the column rank uses exactly the original text or path comparison, including numeric padding. Each duplicate leaves one hole. Compacting the occupied cells preserves order, and backward expansion inserts later copies after their first occurrence without overwriting unread cells. If extra copies exceed 64, an offset maps subsequent collisions back to source rows. The slot array becomes a predecessor list in place. Reading newest first while writing from the end preserves original order. The two additional buffers together contain at most `2n` Int32 entries. The output stays private until all checks succeed. A late rejection costs another scan. Other strategies can still use linear scratch space.

## 读数与边界 / Interpreting the numbers

计时只含 `sorted` 或 `sorted_paths` 返回副本的过程，排除编译、样本生成、核验和文件读写。`Ratio` 为两组耗时中位数之比（旧版除以当前版），`Wins` 为当前版耗时更低的配对数。MiB 列为排序完成、结果仍在使用、核验尚未开始时的进程峰值中位数，包含输入和运行时。原始 CSV 同时记录生成输入后的读数和排序后的读数。

The probe pauses at both barriers. The parent records Linux [VmHWM](https://docs.kernel.org/filesystems/proc.html) or Windows [PeakWorkingSet64](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.peakworkingset64). Both are process high-water marks through the corresponding barrier. They cannot isolate the allocator or measure only the index buffers. Compare medians within a machine. The figures apply to generated workloads in native release mode and do not predict CLI latency or all distributions.

[完整复测工作流 / Paired replay workflow](../../.github/workflows/native_scale.yml) · [常规 CI / Daily checks](../../.github/workflows/moonbit_checks.yml)
