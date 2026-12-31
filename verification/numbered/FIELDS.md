# 多个编号一起变化 / Multiple numbered fields

> [后续优化 / Follow-up](EXCEPTIONS.md) · 下面保留 [4d6b0d0](https://github.com/taffynb66612-dev/moon_natsort/commit/4d6b0d043f87112ffcfb3fe6d6663eb1b32d9385) 的原始慢例。本轮测量之后已增加少量例外合并。The measurements here predate the sparse exception optimization.

同一份素材清单中，目录、机位和帧号可能同时变化。旧的单字段优化遇到 `dir2/file10.txt`、`dir10/file2.txt` 这类清单会回退。这里保留单字段分支，再验证一组数字列，直接排原始行号。实现见 [multi_field.mbt](../../multi_field.mbt) 和 [numbered.mbt](../../numbered.mbt)。

Version 0.4.0 tries a single varying number first. The second path recognizes two to six complete numeric runs in at least 256 rows. Every literal must match exactly, with the same case and separators. Every run must contain 1–9 ASCII digits. An unsuccessful probe cannot change the caller's array. Basename comparisons always ignore these whole-path optimizations.

## 为什么等价 / Why the order is preserved

1. 每个字段先核对完整的数字边界，再记录整数值和位宽。即使配置了忽略大小写，快速分支也要求所有文本完全相同。全角数字、表情符号可以出现在固定文字里。
2. 普通比较按所有数值从左到右决定顺序。它们全相等时，才按从左到右第一个不同的前导零数量决胜。数值相等意味着有效位数相等，所以比较总位宽就足够。
3. 路径模式每段单独完成数值和补零比较。例如 `d02/x1` 按整行排在 `d2/x9` 前面，按路径排在它后面。目录名中的零先于下一段的文件编号决胜。
4. 对每一段从右向左，先稳定排位宽，再稳定排数值。降序只反转桶次序。所有排序都使用两个交替的行号缓冲区，原始字符串只在最终输出时取用。

For ordinary strings the key is the tuple of numeric values followed by the tuple of widths. Path mode concatenates one such key per component. Stable passes in reverse priority implement these tuples without comparing the common text again. Equal literals make both case options equivalent. An oversized or missing field falls back to the general comparator, which accepts numbers of arbitrary length.

For `n` rows, `k ≤ 6` fields and `L` total input units, successful validation and ordering cost `O(L + kn)`. Numeric columns use at most four byte passes. A dense column allocates at most `min(2n, 65536)` counters. The field path retains `2kn` integers for values and widths, `2n` positions, the result, and one active count buffer. Small and irregular inputs still have the usual comparison-sort bound. UTF-16 input is never split inside a surrogate pair.

## 公开文件名 / Public release filenames

[Linux 内核官方目录](https://www.kernel.org/pub/linux/kernel/v6.x/)中的 `linux-6.<minor>.<patch>.tar.xz` 是真实的多字段清单。快照保留 20 个系列的上界和逐行文件名摘要，覆盖 770 个文件名，其中 768 个在字典序与数值序中的位置不同。只读取公开目录里的链接，不下载或再分发压缩包、签名、代码。`--live` 会确认这些文件名仍然存在，允许以后出现新版本。

The [offline verifier](kernel.py) constructs integer ranks, scrambles the names into lexical order, checks the entire output on both CLI targets, then exercises `--check` and reverse deduplication. An optional GNU coreutils comparison covers this restricted filename shape only. General natural order differs from version sort, and neither promises semantic version precedence. These are public inputs for testing. No upstream adoption is implied.

```sh
python3 -B verification/numbered/kernel.py --target both
# Optional, with network access and GNU coreutils on PATH
python3 -B verification/numbered/kernel.py --target both --live --gnu
moon run verification/numbered --target wasm --release -- --fields --smoke
node scripts/build-web.mjs
node scripts/test-order-model.mjs
```

The independent [seeded oracle](../../scripts/test-order-model.mjs) uses ECMAScript regular expressions and BigInt. At the time of this measurement it checked the compiled engine on 313,200 pairs and 600 batches across text, path and basename modes, both directions, case options and deduplication. The inputs include malformed layouts, huge values and supplementary characters.

## 八组对照 / Eight controlled distributions

```sh
python3 -B verification/numbered/measure.py --fields --target all --out _build/fields
```

2026-12-31 · Windows x64 · Intel Core i7-14650HX · `moonc v1.0.0-rc3+59b6157b9` · Node.js 26.15.0 · Zig / Clang 19.1.7 · Release. [1,024 次计时原始数据 / Raw samples](fields.csv).

每组 10,000 行。按独立整数顺序生成预期结果，按固定置换打乱，`mixed-ordered` 保持有序。每种方法预热两次，交错执行八次，报告中位数（毫秒）。分母是同一轮优化后的默认排序，分子是 [ee36216](https://github.com/taffynb66612-dev/moon_natsort/commit/ee3621628c12f50531e842d56daa006f2053a2d7) 的默认比较排序。每次都检查完整输出和原始数组。

Timings cover library calls, including result allocation. Generation and verification are outside the timer. The old default is a stable comparison sort. The previous cached and shared-prefix alternatives are shown separately. The CLI also pays for startup and I/O. Never divide durations from different runs or use a wall-clock threshold in CI.

| Target | Case | Previous | Cached | Shared | Adaptive | Old / new |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| native | mixed | 76.141 | 51.557 | 43.769 | 0.942 | 80.81× |
| native | mixed-ordered | 7.787 | 26.341 | 18.063 | 1.100 | 7.08× |
| native | timeline | 141.290 | 94.214 | 82.375 | 1.878 | 75.22× |
| native | version | 83.789 | 41.153 | 38.761 | 0.891 | 94.08× |
| native | remote | 80.713 | 54.288 | 41.449 | 1.571 | 51.38× |
| native | padding | 71.131 | 34.501 | 29.295 | 0.712 | 99.85× |
| native | irregular | 48.590 | 31.743 | 32.137 | 48.727 | 1.00× |
| native | exception | 66.965 | 35.919 | 32.420 | 77.024 | 0.87× |
| wasm | mixed | 70.933 | 31.555 | 32.523 | 1.653 | 42.92× |
| wasm | exception | 82.105 | 40.987 | 39.349 | 83.972 | 0.98× |
| wasm-gc | mixed | 39.313 | 27.414 | 26.984 | 0.802 | 49.01× |
| wasm-gc | exception | 48.448 | 40.531 | 38.619 | 47.394 | 1.02× |
| js | mixed | 91.144 | 65.074 | 63.055 | 2.564 | 35.54× |
| js | exception | 79.168 | 52.552 | 44.137 | 79.129 | 1.00× |

`mixed` 同时改变目录和文件编号。`timeline` 是含中文和表情的五字段场记路径。`version` 有三段版本号。`remote` 跨越稀疏编号。`padding` 故意让补零决胜与下一个数字交错。`irregular` 在两种命名间切换。`exception` 在倒数第二行才出现异类记录。

For `mixed` on Native, the ratio against the fastest earlier alternative is about 46×. Already ordered input gains much less. On `exception`, almost the entire validation runs before the general sort starts. This sample was about 15% slower on Native than the prior default. The data and fallback remain part of the comparison suite.
