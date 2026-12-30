# 长公共前缀的收益和代价 / Shared-prefix sorting

同一批 10,000 行 TSV 素材清单，第二列是重复多级目录的文件名。Wasm 下，每次比较都取字段的中位耗时为 355.07 ms。每行只取一次是 186.36 ms，再预解析数字段是 53.24 ms，复用完整前缀后是 18.35 ms。数据来自下方固定输入。短键、分散的输入可能更慢。

For a batch with a long common prefix, `sorted_by_key_with_shared_prefix` can avoid parsing and comparing the same runs repeatedly. It preserves whole-string natural order. Use `sorted_paths` for path-component order. The original sort functions keep their existing strategies.

## 为什么不会切错 / Correctness

假设两条键是 `f19` 和 `f100`。直接删除共同开头 `f1` 会把排序变成比较 `9` 和 `00`，导致顺序反转。[实现](../../shared_prefix.mbt)仅跳过一段或多段完全相同且已结束的文本或数字。`x19a` 和 `x190b` 开头都有 `x19`，但后者的数字没有结束，也不能在这里切。

1. 每行按输入顺序取键一次。五个等距附近的样本按字典序排列，考察两个各含四项的连续窗口，从首尾键选出最长的完整候选前缀。少于五项直接采用原来的缓存排序。整批键完全相等时可直接复制数组。
2. 逐行核对前缀文本和切点两侧的类型变化。仅在至少八成记录确认匹配时启用。这个比例限制跨组比较开销，样本与门槛都不参与决定顺序。
3. 同组的两行略过的各段在文本、数值和前导零数量上均相同。其余两种情况分别比较两个完整缓存键或跨组比较两条原始字符串。忽略 ASCII 大小写时，跨组也可能平局。每次比较与完整比较器同序，稳定排序保留平局的原始次序。

Five sampled keys propose a prefix. Keys with an identical prefix are contiguous under lexical order, so two windows of four can tolerate one sampled exception. Each record is checked at a digit/text boundary, which also avoids splitting a UTF-16 surrogate pair. Below 80% verified coverage the algorithm uses full keys. Only two confirmed matches skip identical complete runs, including identical padding. Two outsiders compare as full keys. Mixed pairs use the original comparator. A poor sample can hurt performance without changing the result.

[黑盒测试](../../shared_prefix_test.mbt)使用 4 种选项、8 种开头、18 × 18 种片段与 5 个例外位置，逐个核对 51,840 组小数组。此外独立构造 7 种比例的万行记录，按整数名次检查每一项。[白盒测试](../../shared_prefix_wbtest.mbt)覆盖样本误判和前缀边界。
The differential test compares complete records including their original IDs. Independent ranks, adversarial samples, repeated digits, emoji, ties and callback counts are checked separately.

在独立副本上做过两次故障注入。删除逐行分段边界检查后，`x190b` 被排到 `x19a1` 前。把跨组比较改为直接比较截短的键后，忽略大小写的降序测试将 `X19a` 排到了 `x19c` 前。两处错误都能通过编译，新测试分别检出它们。
Two isolated mutations compiled but failed tests. Removing the per-row boundary check misordered `x190b`. Using shortened keys for mixed pairs violated the descending case-insensitive test.

## 复跑 / Reproduce

在仓库根目录逐条运行。Each run emits CSV. CI uses `--smoke` to check every output on smaller inputs, with no performance threshold.

```sh
moon run verification/prefix_bench --target wasm --release -- --smoke
moon run verification/prefix_bench --target wasm --release
moon run verification/prefix_bench --target wasm-gc --release
moon run verification/prefix_bench --target js --release
moon run verification/prefix_bench --target native --release
```

[基准](main.mbt)对每组 10,000 条记录用固定置换打乱。行号逆序，防止误按行号排序。四种策略共用同一第二列提取函数，均包含取键、排序、输出分配时间。数据生成和逐行断言不计时。每组预热 2 轮，轮换执行位置，随后 8 轮取中位数。每次都必须得到按数字名次独立生成的预期顺序，等键组必须返回原始次序。

All four strategies sort the same shuffled TSV rows. `direct` extracts the field during comparison. `raw` extracts once but compares strings directly. `cached` uses `sorted_by_cached_key`, and `shared` uses `sorted_by_key_with_shared_prefix`. Preparation is included. Data generation and correctness checks are outside the timer. Two warm-ups and eight measured rounds use balanced execution positions. Numbers are medians in milliseconds.

2026-12-30 · Windows x64 · Intel Core i7-14650HX · `moonc v1.0.0-rc3+59b6157b9` · Node.js 26.15.0 · Native via Zig.

### Wasm，逐项比较 / All strategies

| 第二列分布 / Keys | direct | raw | cached | shared |
|---|---:|---:|---:|---:|
| 同前缀 / common | 355.07 | 186.36 | 53.24 | 18.35 |
| 一条例外 / one-outlier | 367.05 | 182.80 | 52.45 | 17.75 |
| 99% | 344.05 | 188.52 | 53.46 | 18.72 |
| 90% | 338.08 | 174.60 | 52.40 | 18.36 |
| 50% | 246.01 | 101.14 | 34.47 | 34.43 |
| 混合目录 / mixed | 205.60 | 62.76 | 34.69 | 30.07 |
| 短键 / short | 167.70 | 34.58 | 16.49 | 16.90 |
| 全相等 / ties | 8.23 | 4.49 | 9.41 | 4.65 |

### 后端差异 / Backend results

每格按 `cached → shared` 给出毫秒数。Each pair compares the existing cache with the opt-in strategy on the same backend.

| 输入 / Keys | Wasm | Wasm-GC | JS | Native |
|---|---:|---:|---:|---:|
| common | 53.24 → 18.35 | 36.32 → 13.43 | 130.59 → 45.65 | 71.93 → 23.15 |
| one-outlier | 52.45 → 17.75 | 37.43 → 11.61 | 111.93 → 32.68 | 71.96 → 22.92 |
| 50% | 34.47 → 34.43 | 21.66 → 23.04 | 54.93 → 57.00 | 39.87 → 38.64 |
| short | 16.49 → 16.90 | 8.00 → 6.51 | 13.99 → 14.23 | 16.02 → 15.59 |

混合度高时，即使退回完整键，仍需取样和核验。少量跨组比较也可能重复扫描原始字符串。全相等输入可走提前返回。建议用自己的清单复测，避免把以上倍数套到全部输入。
Sampling and membership checks have a cost. Cross-group comparisons can rescan full strings. Exact ties have a fast return. These are local observations on synthetic inputs, not universal speedups.

## 进程内存 / Process memory

在 Windows 上使用 PowerShell 7 和可用的 Native 编译环境运行 [measure.ps1](measure.ps1)。Windows only, from the root with a working native compiler.

```powershell
./verification/prefix_bench/measure.ps1
```

每个策略分别启动 3 个独立进程，按轮次变换执行顺序。对 100,000 条长前缀记录，`raw`、`cached`、`shared` 的进程峰值工作集中位数分别为 **42.48、131.59、70.69 MiB**。脚本约每 10 ms 读取一次 Windows 历史峰值，可能漏掉临近退出时的变化。结果包含运行时、输入、预期结果和输出，不等同于算法堆内存。原始字节数写入 `_build/prefix-memory/peaks.csv`。

The script samples the process peak working set every 10 ms in three fresh processes per strategy. This includes input, reference output, runtime and sort allocations. A peak just before process exit may be missed. The algorithm retains keys, per-row metadata and parsed runs. It still uses extra space linear in their total size.
