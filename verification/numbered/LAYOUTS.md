# 多种编号格式 / Mixed numbered layouts

> 这份记录对应 [582b7ba](https://github.com/taffynb66612-dev/moon_natsort/commit/582b7ba3ad31a017089342a41914193fa4b58ba2)。其中五种均匀格式的慢例已单独复测，见[按编号分组](PARTITION.md)。Historical results for the four-layout sorter. See the [subsequent comparison](PARTITION.md) for five or more file types.

在一个全新项目中安装 [Mooncakes 0.4.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.4.0)，另一个通过 `moon work` 使用本次源码。两个项目都只调用 `@nat.sorted(input)`，使用同一个数据生成器。下表是 **已发布版本中位耗时 ÷ 本次源码中位耗时**，小于 1 表示此次测量更慢。

Both consumers call the default `sorted` API. One uses the verified registry ZIP. The other resolves the checkout through a workspace. The table compares medians, including slower cases. Each row combines four **separate** target measurements in the order shown.

| 10,000 条 / 10,000 rows | Native / Wasm / Wasm-GC / JS | 源码更快的轮次 / Faster pairs |
| --- | --- | ---: |
| 两种目录各半 / Two directories (`irregular`) | 40.49× / 18.79× / 9.28× / 9.60× | 32/32 |
| 400 个说明文件 / 400 notes (`excess`) | 29.11× / 16.63× / 15.03× / 6.98× | 32/32 |
| 交错的图像与元数据 / Image + metadata (`pairs`) | 40.75× / 18.98× / 16.91× / 8.81× | 32/32 |
| 已排好的相同文件 / Already ordered (`pairs-ordered`) | 8.52× / 2.59× / 2.49× / 0.97× | 28/32 |
| 四种交错后缀 / Four extensions (`quartet`) | 34.05× / 16.41× / 15.35× / 9.55× | 32/32 |
| 倒数第二行出现第五种 / Late fifth layout (`fifth`) | 5.05× / 3.45× / 4.20× / 2.92× | 32/32 |
| 五种各占两成 / Five balanced layouts (`diverse`) | 0.98× / 0.97× / 0.95× / 1.01× | 8/32 |

混排中的两种目录各占一半。说明文件占 4%，超过了旧版单一格式处理的 64 行上限。`fifth` 是在四种交错后缀中加入一条新的命名格式。`diverse` 中每种格式都有 2,000 行，超出归并条件。所有计时都在下方，包括未变快的对照组。

The two directory layouts split the input evenly. The 400 notes exceed the old 64-row limit. A single fifth layout can be reinserted, while five balanced groups trigger general comparison. The full results below include neutral and slower runs.

在这台机器上，两种目录、400 个说明文件、图像加元数据、四种后缀和单个第五种格式五组置乱清单共 160 对测量，源码每对都更快。这里的倍率只适用于给定数据与环境。已排好的图片清单在 JS 上从 2.575 ms 到 2.653 ms。五种格式各占两成时，32 对测量只有 8 对更快。原有单格式路径也会有波动，例如 Wasm-GC 的 Sintel 从 1.037 ms 到 1.671 ms。不能从单次实验推断所有输入都能提速。

All 160 pairs on the five shuffled mixed-layout workloads above favored this checkout. The ordered pairs on JS measured 2.575 vs 2.653 ms, and only 8 of 32 balanced five-layout pairs improved. Some single-layout controls were slower too, including Sintel on Wasm-GC at 1.037 vs 1.671 ms. This experiment on one machine cannot establish a speedup for every input.

## 算法 / Algorithm

1. 保留整批编号和少数例外策略。当两者均不适用、且至少有 512 行时才尝试分组。
2. 按数字段之间的文字分组，逐行验证并保留原始行号。字母大小写或斜杠写法不同会分到不同组。最多 4 组，每组 1–6 个完整的 ASCII 数字段，每段 1–9 位。第二次出现的格式优先占用名额。每组复用 [稳定列排序](../../multi_field.mbt)。每段的补零优先级沿用原有规则。
3. 若仅末尾文字不同，如 `f2.exr` 和 `f2.json`，把最多四种后缀的顺序作为额外一列。它在数值之后、补零之前决定次序。忽略大小写时等价后缀共用一个序号。路径模式要求后缀不跨路径边界。
4. 单编号清单可直接检查数值、后缀序号、位宽这三个整数是否已有序。需要归并时，先检查是否已排好或严格逆序。仅严格逆序才允许整列反转，避免颠倒同序行。其余已验证组按首行排好次序。若前一组末行严格排在下一组首行之前，直接拼接。否则按完整比较器归并，比较结果相等时原行号升序，即使是逆序模式也如此。最多两层归并，额外索引空间与行数成正比。
5. 多出的行用原始行号和完整比较器二分插回，最多 64 行且不超过总数的 1/64。候选分组也受同一上限约束。若前面出现的小组已占满名额，后面的大组可能超限。无法验证时保留原输入，按通用比较器排序。仅文件名模式始终使用独立路径。

After the homogeneous and sparse paths decline, [series.mbt](../../series.mbt) can partition 512+ rows into 2–4 exact layouts of 1–6 numeric fields, each 1–9 digits. Repeated layouts get priority over singletons. At most 64 exceptional rows and no more than 1/64 of the input are reinserted with binary search. Early, infrequent layouts can still consume slots and cause a fallback. Stable per-layout permutations respect the existing padding priorities. When the only varying text is a final suffix, the algorithm can rank it as a column between numeric values and padding. Equal suffixes have the same rank. Path mode excludes suffixes crossing a component boundary. Otherwise at most two pairwise merge levels compare full names or paths, breaking ties by ascending input position even for descending order. Comparing the endpoints with that same total order permits concatenation of disjoint runs. Auxiliary index storage is linear. Failure leaves the input untouched. Basename mode stays separate.

## 复现 / Reproduce

```sh
python3 -B verification/numbered/releases.py --check
python3 -B verification/numbered/releases.py --live all --checkout --out my-comparison.csv
moon test series_wbtest.mbt --target all
```

第一条离线复核记录、校验每条输入及预期顺序，并在 Wasm 上执行当前代码。第二条会从 Mooncakes 重新下载 0.4.0，需要网络、Node.js 和 Native 编译器。输出路径须未被占用。Windows 可将 `python3` 换成 `python`。只测一个后端时，把 `all` 换成 `wasm` 等目标。

The first command replays the archived tables offline and runs a local Wasm consumer. The second needs network access, Node.js, a Native compiler and an unused output path. It measures the currently checked-out source. CI checks data and correctness without timing thresholds.

## 数据与方法 / Protocol

2027-01-01 (UTC+8) · Windows x64 · Intel Core i7-14650HX · MoonBit `v1.0.0-rc3+59b6157b9` · Release · Zig 0.14.1 / Clang 19.1.7 · Node.js 26.15.0. Both clients use the same Windows compiler settings. GitHub CI checks Native independently with MSVC and Linux.

- [计时原表 / Raw CSV](layouts.csv) · 704 samples · SHA-256 `7d2bc75e312400e88bee79b25cb65342c62bcc7938913e67a7069002c4d6ea61`
- Mooncakes 0.4.0 ZIP · SHA-256 `6f88078d594dbe686646b6aa97ffc7dc405eec1813f91fa04f975637a58ce6eb`
- `series.mbt` · `8fef4825f9d941962bf57d10c7d2c047711a1613cc9ab7b778fc6f88b7ed3de3`
- `exceptions.mbt` · `df31f355f0baa4512596193193a8aaaecad85140e4896d79ce31c2fdcd6c0b56`
- `multi_field.mbt` · `eb3789546f09cd292832b5bc6798b98934047f37b41bd340f4064c7227c6c162`
- `verification/numbered/trials/corpus.mbt` · `41212d5f93a2e01e70dee73769a83490d29ac79e659989290418db652c89844e`

同一后端共测八轮，每轮两个新进程，先后次序交替。每个进程按固定顺序跑十一组清单。每组预热两次，再测一次。仅计排序调用及分配结果数组，不计生成、启动、文件读写和核对。每次都检查全量输出和输入未被修改。两个客户端在各后端分别导出 129,504 行输入和同样数量的答案，交给独立 Python 构造器逐字节核对。

The [driver](releases.py) checks 129,504 input rows and their expected ranks per client and backend against Python, including the [public catalogs](catalogs.json). Each backend has eight alternating pairs of new processes. Each process runs all eleven cases in the same order, with two warm-ups and one measurement per case. Only sorting and allocation are timed. Every call must return all rows correctly and leave the input unchanged. These are library timings on one host. They do not predict end-to-end CLI speed.

## 完整结果 / All observations summarized

| Target | Case | Rows | 0.4.0 ms | checkout ms | Old / new | Faster rounds |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| native | cosmos | 18192 | 2.111 | 2.296 | 0.92x | 1/8 |
| native | sintel | 21312 | 1.263 | 1.152 | 1.10x | 5/8 |
| native | mixed | 10000 | 0.545 | 0.572 | 0.95x | 3/8 |
| native | exception | 10000 | 4.385 | 4.382 | 1.00x | 4/8 |
| native | excess | 10000 | 42.941 | 1.475 | 29.11x | 8/8 |
| native | irregular | 10000 | 28.520 | 0.704 | 40.49x | 8/8 |
| native | pairs | 10000 | 32.422 | 0.796 | 40.75x | 8/8 |
| native | pairs-ordered | 10000 | 5.596 | 0.657 | 8.52x | 8/8 |
| native | quartet | 10000 | 33.159 | 0.974 | 34.05x | 8/8 |
| native | fifth | 10000 | 32.967 | 6.530 | 5.05x | 8/8 |
| native | diverse | 10000 | 33.390 | 34.058 | 0.98x | 2/8 |
| wasm | cosmos | 18192 | 2.297 | 2.738 | 0.84x | 4/8 |
| wasm | sintel | 21312 | 1.295 | 1.347 | 0.96x | 2/8 |
| wasm | mixed | 10000 | 1.389 | 1.118 | 1.24x | 5/8 |
| wasm | exception | 10000 | 2.909 | 2.850 | 1.02x | 5/8 |
| wasm | excess | 10000 | 35.430 | 2.130 | 16.63x | 8/8 |
| wasm | irregular | 10000 | 24.684 | 1.314 | 18.79x | 8/8 |
| wasm | pairs | 10000 | 28.594 | 1.507 | 18.98x | 8/8 |
| wasm | pairs-ordered | 10000 | 2.978 | 1.152 | 2.59x | 8/8 |
| wasm | quartet | 10000 | 28.612 | 1.744 | 16.41x | 8/8 |
| wasm | fifth | 10000 | 28.703 | 8.322 | 3.45x | 8/8 |
| wasm | diverse | 10000 | 28.712 | 29.457 | 0.97x | 0/8 |
| wasm-gc | cosmos | 18192 | 1.959 | 2.115 | 0.93x | 1/8 |
| wasm-gc | sintel | 21312 | 1.037 | 1.671 | 0.62x | 1/8 |
| wasm-gc | mixed | 10000 | 0.660 | 0.699 | 0.94x | 3/8 |
| wasm-gc | exception | 10000 | 1.814 | 1.585 | 1.15x | 6/8 |
| wasm-gc | excess | 10000 | 21.217 | 1.412 | 15.03x | 8/8 |
| wasm-gc | irregular | 10000 | 12.800 | 1.380 | 9.28x | 8/8 |
| wasm-gc | pairs | 10000 | 15.346 | 0.908 | 16.91x | 8/8 |
| wasm-gc | pairs-ordered | 10000 | 1.961 | 0.787 | 2.49x | 8/8 |
| wasm-gc | quartet | 10000 | 14.156 | 0.922 | 15.35x | 8/8 |
| wasm-gc | fifth | 10000 | 15.219 | 3.623 | 4.20x | 8/8 |
| wasm-gc | diverse | 10000 | 15.319 | 16.121 | 0.95x | 2/8 |
| js | cosmos | 18192 | 8.193 | 8.228 | 1.00x | 5/8 |
| js | sintel | 21312 | 6.216 | 6.310 | 0.98x | 3/8 |
| js | mixed | 10000 | 2.526 | 2.956 | 0.85x | 4/8 |
| js | exception | 10000 | 5.530 | 4.457 | 1.24x | 5/8 |
| js | excess | 10000 | 39.991 | 5.729 | 6.98x | 8/8 |
| js | irregular | 10000 | 21.119 | 2.200 | 9.60x | 8/8 |
| js | pairs | 10000 | 28.309 | 3.215 | 8.81x | 8/8 |
| js | pairs-ordered | 10000 | 2.575 | 2.653 | 0.97x | 4/8 |
| js | quartet | 10000 | 27.173 | 2.845 | 9.55x | 8/8 |
| js | fifth | 10000 | 27.728 | 9.508 | 2.92x | 8/8 |
| js | diverse | 10000 | 27.575 | 27.175 | 1.01x | 4/8 |
