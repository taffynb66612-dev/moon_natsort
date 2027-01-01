# 一个镜头，多份附件 / Numbered attachment sets

同一镜头可能有 20 份不同语言的字幕。直接对 100 万行排序时，如果每个编号都重复比较同样的 20 个后缀，会做很多相同的工作。当前源码把附件排一次序，再为每条记录求位置。已发布的 0.5.0 使用[一般分组算法](../numbered/PARTITION.md)，这里拿它作对照。

A numbered shot may have the same 20 language tracks as every other shot. The checkout ranks the distinct tails once and writes each name to a slot. Both builds use the public sorted-copy API. Library consumers need no additional tools or dependencies.

[实现 / Implementation](../../grid.mbt) · [边界和穷举测试 / Tests](../../grid_wbtest.mbt) · [独立 BigInt 校验 / Differential model](../../scripts/test-order-model.mjs) · [三套环境 / Recorded trials](samples/comparison.md)

## 三套环境的结果 / Paired native results

2027-01-01，`moonc 1.0.0-rc3`，Native release。下表是同一组 100 万行合成字幕名，在每套环境各跑六对所得的中位数。用同一个环境中的 0.5.0 与新实现比较。峰值含输入和运行时。

| 环境 / Runner | 耗时 / ms | 加速 / Speedup | 峰值 / MiB | 逐次记录 / Trials |
| --- | ---: | ---: | ---: | --- |
| [Ubuntu x64](samples/github-linux/results.md) | 256.94 → 35.30 | 7.28× | 79.39 → 64.25 | [CSV](samples/github-linux/trials.csv) · [环境](samples/github-linux/environment.json) |
| [Windows Server x64](samples/github-windows/results.md) | 639.96 → 92.24 | 6.94× | 92.49 → 80.93 | [CSV](samples/github-windows/trials.csv) · [环境](samples/github-windows/environment.json) |
| [Windows 11 x64 · Zig cc](samples/windows-zig/results.md) | 1,578.80 → 191.21 | 8.26× | 92.03 → 80.42 | [CSV](samples/windows-zig/trials.csv) · [环境](samples/windows-zig/environment.json) |

**何时更慢** · 末行才遇到第 65 条额外副本时，必须回到通用分组，百万行耗时分别增加约 24%、31%、28%。稀疏编号和双字段对照也没有一致收益。[全部工作量和每对的波动范围](samples/comparison.md) 包含所有 504 次进程测量。

The hosted records come from [run 53084016708](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/53084016708) at [89eea87](https://github.com/taffynb66612-dev/moon_natsort/tree/89eea875c00f93427d308033dfe593cc62f4425d). All three replays used the same production source and probe fingerprints. The million-caption case won all six pairs in each environment. With an extra copy exceeding the budget on the final row the new path lost every pair. These measurements concern synthetic workloads only. See the [placement proof and its limits](../placement/README.md).

## 三步复现 / Reproduce

在仓库根目录使用 MoonBit、Python 3 和 Native 编译环境。小样本不访问网络。完整对照会用独立的 `MOON_HOME` 下载 0.5.0 并核对 ZIP 的 SHA-256，也能用 `--archive PATH` 指向同一份原始 ZIP。输出目录必须尚未存在。

Run in a checkout on Linux or Windows with MoonBit, a native compiler and Python 3. On Windows use `python` in place of `python3`. Use a fresh output directory for each run. Only a full comparison without `--archive` fetches the reference package.

```sh
python3 -B verification/scale/recorded.py
python3 -B verification/scale/run.py --smoke
python3 -B verification/scale/run.py --capture _build/my-run
python3 -B verification/scale/run.py --check _build/my-run
```

- `--smoke` 用 7 组 1 万行样本检查当前源码。`recorded.py` 离线复算三套环境，检查测量顺序、生产源码指纹、所有中位数和配对比值范围。
- `--capture` 对每种工作量分别跑 10 万和 100 万行，各六对。双方各用三个先手和三个后手。两版分别构建，相同的 [MoonBit 驱动](probe/main.mbt) 每次在新进程运行。输入按 `(997 × i + 1034) mod n` 置换，997 与三种规模都互质。排序后按整数名次逐条检查结果和原输入，无需再调用待测比较器。
- `--smoke` runs seven 10k cases against the checkout. A capture runs six alternating pairs per size and case in fresh processes. An independent integer rank generates every expected output and the original permutation. A wrong result, changed input, missing record or invalid measurement fails the run. Timing is never a pass criterion.

| 输入 / Case | 为什么要测 / Purpose |
| --- | --- |
| `captions` | 每个镜头 20 种语言，20 language tracks per shot |
| `diverse` | 每个编号有五种文件，five file types per ID |
| `nested` | 含中文的目录，编号从 100007 开始，path order with a nonzero cyclic cut |
| `collision` | 从 0 计数，名次 37 由下一条替换，最后一行才看到重复，one missing entry replaced by an extra copy |
| `over-budget` | 名次 37 到 165 的奇数项被下一条替换，65th extra copy on the final input row forces a restart |
| `sparse` | 编号跨度过大，sparse IDs reject the grid |
| `two-fields` | 目录和文件两组数字，earlier two-field strategy remains in use |

## 定位规则为何等价 / Correctness argument

**1. 采样只提候选。** 至少 4,096 行，沿用原分组策略识别的完整数字段。连续和间隔采样各 32 次，提出 `k` 个不超过 96 个 UTF-16 单元的原始后缀，要求 `5 ≤ k ≤ 32` 且 `k` 整除行数 `n`。相邻后缀若在当前比较规则下相等，直接退出。例如忽略大小写时 `.A` 和 `.a` 平局，不能用字面拼写强行给它们排先后。每一行都必须重新通过前缀、1–9 位完整数字段和后缀精确匹配检查。漏采一种后缀只会放弃加速。

**2. 先按编号，再按后缀。** 前缀逐单元相同，数字段起点之前没有被截断的数字。跨编号的比较由该完整数字段决定。同编号要求所有宽度固定或都无多余前导零，因此原始数字串相同。此时从后缀起比较，保留了所有可能影响结果的补零、目录和空段。仅文件名模式从不走这条路径。

**3. 先放入按余数编号的行，再把起点转到最前面。** 令 `h = n / k`。逐行验证 `high − low < h`，所以两个编号的差若为 `h` 的倍数只能是 0。升序用 `id mod h`，降序用 `h − 1 − (id mod h)`。列号按当前方向的后缀比较器决定。位置 `row × k + column` 始终在 `[0, n)` 内，不需要按最大编号分配数组。升序从最小编号的首列切开，降序从最大编号的首列切开。三次翻转交换两个连续块，各块内部顺序不变。切开后，同一编号的行号恰为 `id − low` 或 `high − id`。例如高度 4、编号 7、8、9、10，升序行号先为 3、0、1、2，切开后回到 0、1、2、3。

**4. 重复必须原样保留。** 相同槽意味着编号、原始数字串和原始后缀都相同。首份写入，后续份保留到最多 64 条的记录表。同一槽内按到达顺序稳定排列。每多一份就恰好多一个空槽。先左移填洞，记录首份的新位置，再从后往前插入副本。每次写入都在未读部分右侧，副本跟在首份之后。用不同标签穷举 5 条记录写入 5 个槽的全部 `5⁵` 种情况和 5 个切分点，能发现仅看相同文件名无法察觉的次序错误。

**5. 失败与成本。** 任何一行验证失败或副本超限，都丢弃这份临时输出，由现有流程重排原输入。部分结果从不写回调用者。只计本策略，成功时除输出外只需有界的后缀表和副本表。扫描开销随读取的字符总量线性增长。其它策略、输入、返回数组和运行时仍然占用空间。最后一行才失败时，额外的一趟扫描可能拖慢排序。

**In English.** A sample proposes a vocabulary. Every row must share a complete numeric field after an exact prefix and match a raw tail. Widths must be uniform or unpadded. Distinct tails that tie under the requested comparison disable this path. The span is strictly less than the height, so equal residues imply equal IDs. Starting at the extreme ID unwraps the cyclic rows in the requested order. Within each row, the column rank uses exactly the original text or path comparison, including numeric padding. Each duplicate leaves one hole. Compacting the occupied cells preserves order, and backward expansion inserts later copies after their first occurrence without overwriting unread cells. The output and bounded tables are private until all checks succeed. A late rejection costs another scan. Other strategies can still use linear scratch space.

## 读数与边界 / Interpreting the numbers

计时只含 `sorted` 或 `sorted_paths` 返回副本的过程，排除编译、样本生成、核验和文件读写。`Ratio` 为两组耗时中位数之比（旧版除以当前版），`Wins` 为当前版耗时更低的配对数。MiB 列为排序完成、结果仍在使用、核验尚未开始时的进程峰值中位数，包含输入和运行时。原始 CSV 同时记录生成输入后的读数和排序后的读数。

The probe pauses at both barriers. The parent records Linux [VmHWM](https://docs.kernel.org/filesystems/proc.html) or Windows [PeakWorkingSet64](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.peakworkingset64). Both are process high-water marks through the corresponding barrier. They cannot isolate the allocator or measure only the index buffers. Compare medians within a machine. The figures apply to generated workloads in native release mode and do not predict CLI latency or all distributions.

[完整复测工作流 / Paired replay workflow](../../.github/workflows/native_scale.yml) · [常规 CI / Daily checks](../../.github/workflows/moonbit_checks.yml)
