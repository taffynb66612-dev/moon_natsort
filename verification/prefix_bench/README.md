# 长公共前缀的收益和代价 / Shared-prefix sorting

同一批 10,000 行 TSV 素材清单，第二列是重复多级目录的文件名。Wasm 下，每次比较都取字段的中位耗时为 584.28 ms。每行只取一次是 389.65 ms，再预解析数字段是 115.53 ms，复用完整前缀后是 27.75 ms。数据来自下方固定输入。对于混合目录和短键，请用自己的数据复查，额外检查有时会让排序更慢。

For a batch with a long common prefix, `sorted_by_key_with_shared_prefix` can avoid parsing and comparing the same runs repeatedly. It preserves whole-string natural order. Use `sorted_paths` for path-component order. The original sort functions keep their existing strategies.

## 为什么不会切错 / Correctness

假设两条键是 `f19` 和 `f100`。直接删除共同开头 `f1` 会把排序变成比较 `9` 和 `00`，导致顺序反转。[实现](../../shared_prefix.mbt)仅跳过一段或多段完全相同且已结束的文本或数字。`x19a` 和 `x190b` 开头都有 `x19`，但后者的数字没有结束，也不能在这里切。`clip2` 和 `clip19` 首次不同时，两边都已从文本转为数字，因而可以一起跳过 `clip`。使用[公开编号文件名](../profile)亦可复核这条边界。

1. 每行按输入顺序取键一次。五个等距附近的样本按字典序排列，考察两个各含四项的连续窗口，从首尾键选出最长的完整候选前缀。少于五项直接采用原来的缓存排序。整批键完全相等时可直接复制数组。
2. 逐行核对前缀文本和切点两侧的类型变化。仅在至少八成记录确认匹配时启用。这个比例限制跨组比较开销，样本与门槛都不参与决定顺序。
3. 同组的两行略过的各段在文本、数值和前导零数量上均相同。其余两种情况分别比较两个完整缓存键或跨组比较两条原始字符串。忽略 ASCII 大小写时，跨组也可能平局。每次比较与完整比较器同序，稳定排序保留平局的原始次序。

Five sampled keys propose a prefix. Keys with an identical prefix are contiguous under lexical order, so two windows of four can tolerate one sampled exception. The first difference itself is a valid cut if both keys begin a new run there. Each record is checked at a digit/text boundary, which also avoids splitting a UTF-16 surrogate pair. Below 80% verified coverage the algorithm uses full keys. Only two confirmed matches skip identical complete runs, including identical padding. Two outsiders compare as full keys. Mixed pairs use the original comparator. A poor sample can hurt performance without changing the result.

[黑盒测试](../../shared_prefix_test.mbt)使用 4 种选项、8 种开头、18 × 18 种片段与 5 个例外位置，逐个核对 51,840 组小数组。此外独立构造 7 种比例的万行记录，按整数名次检查每一项。[白盒测试](../../shared_prefix_wbtest.mbt)覆盖样本误判和前缀边界。
The differential test compares complete records including their original IDs. Independent ranks, adversarial samples, repeated digits, emoji, ties and callback counts are checked separately.

在独立副本上做过三次故障注入，每次只改一处。三种修改都能通过编译，测试分别检出了以下问题。

- 略去逐行边界检查后，恰好八成的记录共用前缀时，`x190b` 被排到 `x19a1` 前。
- 对跨组记录直接比较截短的键后，忽略大小写的降序测试将 `X19a` 排到了 `x19c` 前。
- 只检查一个样本的切点时，候选搜索将 `clip19a` 和 `clip190` 的可用前缀误判为 `clip19`。白盒测试能在逐行检查之前发现这个问题。

Three isolated mutations compiled but failed tests. Removing per-row checks misordered `x190b`. Using shortened keys for mixed pairs broke a descending case-insensitive tie. Checking just one sample at the first difference proposed a cut inside the other key's number.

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
| 同前缀 / common | 584.28 | 389.65 | 115.53 | 27.75 |
| 一条例外 / one-outlier | 613.90 | 360.94 | 112.00 | 27.21 |
| 99% | 544.85 | 339.35 | 107.84 | 27.81 |
| 90% | 529.61 | 308.62 | 108.42 | 31.10 |
| 50% | 381.89 | 183.37 | 66.29 | 73.20 |
| 混合目录 / mixed | 265.41 | 82.28 | 45.57 | 43.90 |
| 短键 / short | 215.64 | 51.70 | 26.43 | 21.51 |
| 全相等 / ties | 14.65 | 8.18 | 16.39 | 8.33 |

### 后端差异 / Backend results

每格按 `cached → shared` 给出毫秒数。Each pair compares the existing cache with the opt-in strategy on the same backend.

| 输入 / Keys | Wasm | Wasm-GC | JS | Native |
|---|---:|---:|---:|---:|
| common | 115.53 → 27.75 | 75.51 → 17.60 | 190.72 → 41.03 | 137.76 → 38.79 |
| one-outlier | 112.00 → 27.21 | 71.16 → 14.54 | 196.48 → 39.20 | 130.29 → 32.68 |
| 50% | 66.29 → 73.20 | 42.82 → 42.83 | 106.95 → 104.67 | 35.85 → 36.68 |
| short | 26.43 → 21.51 | 14.38 → 11.33 | 28.02 → 23.51 | 13.68 → 12.11 |

混合度高时，即使退回完整键，仍需取样和核验。少量跨组比较也可能重复扫描原始字符串。全相等输入可走提前返回。建议用自己的清单复测，避免把以上倍数套到全部输入。
Sampling and membership checks have a cost. Cross-group comparisons can rescan full strings. Exact ties have a fast return. These are local observations on synthetic inputs, not universal speedups.

## 进程内存 / Process memory

在 Windows 上使用 PowerShell 7 和可用的 Native 编译环境运行 [measure.ps1](measure.ps1)。Windows only, from the root with a working native compiler.

```powershell
./verification/prefix_bench/measure.ps1
```

每个策略分别启动 3 个独立进程，按轮次变换执行顺序。对 100,000 条长前缀记录，`raw`、`cached`、`shared` 的进程峰值工作集中位数分别为 **42.14、131.24、65.69 MiB**。脚本约每 10 ms 读取一次 Windows 历史峰值，可能漏掉临近退出时的变化。结果包含运行时、输入、预期结果和输出，不等同于算法堆内存。原始字节数写入 `_build/prefix-memory/peaks.csv`。

The script samples the process peak working set every 10 ms in three fresh processes per strategy. This includes input, reference output, runtime and sort allocations. A peak just before process exit may be missed. The algorithm retains keys, per-row metadata and parsed runs. It still uses extra space linear in their total size.
