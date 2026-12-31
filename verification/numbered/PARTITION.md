# 同一镜头的多种附件 / Many files per shot

一个镜头可能有图像、元数据、缩略图、日志和 XML 工程文件，或者 20 种语言的字幕。[上一组实测](LAYOUTS.md)里，四种附件能用列排序，五种均匀后缀却要重新比较整张清单。下面直接对照 [改动前的主分支](https://github.com/taffynb66612-dev/moon_natsort/tree/bda6041a1116888acd7686f5383ff52a6dc4c10b) 与新增的[分组实现](../../partition.mbt)。

A fixed layout budget helped four file types but missed five equally common extensions. This experiment holds both the filenames and the toolchain constant and changes the library revision. The baseline here is the Git parent, **not** the published 0.4.0 package.

## 实测 / Results

各组均为 10,000 行。表中为旧版中位耗时除以新版，超过 1 表示更快。四个后端独立计算。末列为 32 对测量中新版耗时更短的次数。

Each ratio divides the parent median by the new median. A result below one means the new run was slower. The last column counts individual wins in eight alternating pairs on each of the four targets.

| 清单 / Workload | Native | Wasm | Wasm-GC | JS | Faster |
| --- | ---: | ---: | ---: | ---: | ---: |
| 两种附件 / Two extensions (`pairs`) | 1.03× | 1.12× | 1.07× | 0.94× | 22/32 |
| 四种附件 / Four extensions (`quartet`) | 0.95× | 1.05× | 1.00× | 1.08× | 23/32 |
| 五种均匀后缀 / Five extensions (`diverse`) | 13.50× | 11.30× | 9.73× | 6.74× | 32/32 |
| 已排好 / Already sorted (`diverse-ordered`) | 3.71× | 2.33× | 2.13× | 1.09× | 31/32 |
| 只调换相邻两行 / Near-sorted (`diverse-near`) | 3.64× | 2.13× | 1.94× | 2.01× | 32/32 |
| 统一六位补零 / Six-digit IDs (`diverse-padded`) | 14.62× | 16.35× | 9.35× | 13.17× | 32/32 |
| 20 种字幕语言 / 20 languages (`captions`) | 5.14× | 6.10× | 5.20× | 4.25× | 32/32 |
| 长目录和子文件 / Nested paths (`directory`) | 24.34× | 27.39× | 23.69× | 23.71× | 32/32 |
| 每个编号唯一、稀疏 / Sparse unique IDs (`distinct`) | 44.92× | 25.53× | 41.56× | 19.10× | 32/32 |
| 只有两个主编号 / Two IDs (`two-ids`) | 1.81× | 1.85× | 2.22× | 2.04× | 32/32 |
| 五种不同前缀 / Unrelated prefixes (`foreign`) | 1.01× | 1.07× | 1.21× | 1.04× | 27/32 |
| 末尾混入说明 / Late rejection (`late-text`) | 0.99× | 1.06× | 1.29× | 1.02× | 22/32 |

在这台电脑上，五种均匀后缀、统一补零、20 种语言及长目录这四组共 128 对，分组版每对都更快。五种后缀的 Native 中位耗时从 33.333 降到 2.469 毫秒。改动也有边界。只有两个主编号时，组内仍需排序 5,000 行。大部分前缀不同时，新分支不适用。Native 倒数第二行才发现例外时从 32.877 增至 33.355 毫秒。

The five-extension, fixed-padding, caption and nested-directory cases all improved in each of their 128 pairs on this host. Earlier fast paths did not consistently speed up. For example, the four-extension Native control measured 0.932 vs 0.978 ms. A missed prefix can cost another scan, and two very large groups still require substantial sorting within each group. These results do not predict end-to-end CLI times.

[点击试排一万行字幕 / Try the 10,000-caption sample](https://taffynb66612-dev.github.io/moon_natsort/?sample=captions) · 500 个镜头，每个镜头有 20 种语言的模拟字幕文件名。网页、离线版和下方命令共用 MoonBit 数据生成器。No subtitle content is included.

```sh
moon run verification/numbered -- --dump captions | moon run cmd/main -- -
```

## 为什么能保序 / Why the order is preserved

1. 至少 1,024 行且此前的快捷方式都未成功时，比较首行和四个样本，从它们最早的数字差异退到**整个**数字段的起点。例如 `f19` 和 `f100` 的起点在 `1` 之前。逐行验证起点之前的内容完全一致，随后确有一个完整的 1–9 位 ASCII 数字段。读到第十位先退出，再由通用比较器处理整批数据。样本只影响是否尝试。
2. 数字段之前的目录、文字和补零都完全相同。不同数值的先后一定由该字段决定。复用[稳定计数或基数排序](../../numbered.mbt)排列行号。稀疏编号最多做四次单字节分配，不按最大编号开辟空间。
3. 同一数值且宽度相同，原始数字串也相同，比较可以直接从其后的首字符开始。只要组内有一条宽度不同，这组就从数字段的起点比较，保留前导零规则。因此普通顺序里 `clip02/f1` 先于 `clip2/f9`，路径模式下顺序相反。两个阶段都稳定，逆序也保留相等项的原顺序。
4. 额外空间与行数成正比。忽略扫描字符的成本，分配阶段随行数线性增长。大小为 k 的组内最多做 O(k log k) 级别的比较。仅文件名模式不走这一分支。没有共同编号、编号不变或采样位置不合适时仍可正常排序。

The sample proposes one cut at the start of an entire ASCII digit run. Every prefix and every primary number is validated before the result is built. A stable integer permutation fixes the order across groups without comparing their tails. Within each group, equal width and value imply identical original digits, so comparison can resume just after them. A width difference keeps the full digit run in that group, including every deferred padding decision and directory boundary. The remaining text can have any number of layouts, longer numbers and further directories. The worst case still includes a full comparison sort. No caller-owned array is changed on rejection.

## 复测 / Reproduce

在完整 Git 克隆中使用 MoonBit、Python 3.10+。第二条会通过 `git archive` 读取上述固定提交，需有该历史。全后端测量还需要 Node.js 和本机 C 编译器。把 `all` 换成 `wasm` 可单独验证。Windows 下可用 `python`。输出文件必须不存在。

```sh
python3 -B verification/numbered/releases.py --check
python3 -B verification/numbered/releases.py --live all --partition --out my-partition.csv
moon test partition_wbtest.mbt --target all
```

CI 离线复核原表、轮次、摘要与下方结果，在 Wasm 上重建和核对每份输入与预期输出。实际速度不作为 CI 门槛。独立 [BigInt 模型](../../scripts/test-order-model.mjs)还覆盖了大小写、双向排序、路径、仅文件名、去重、1,023 / 1,024 / 1,025 行与超长尾部数字。

Two fresh consumers use the same [data generator](trials/corpus.mbt) and the default `sorted` interface. Both export every input and expected answer for an independent [Python check](releases.py). Each backend runs eight pairs of processes in alternating order. Each process visits 12 workloads in the table order, warms up twice per workload, then measures one sort including the output array. Input generation, checks and process startup are outside that timer. Every call must preserve its input and match the reference. The two workloads with two and four extensions are existing fast paths. The last two deliberately mismatch the prefix, one only on the penultimate row. Timings describe this machine, not a bound or a CI target.

2027-01-01 (UTC+8) · Windows x64 · Intel Core i7-14650HX · MoonBit `v1.0.0-rc3+59b6157b9` · Release · Zig 0.14.1 / Clang 19.1.7 · Node.js 26.15.0

- [原表 / 768 trials](partition.csv) · SHA-256 `667e6f95239a48c67da72b3281764e1d7fcba0f9875100ae8fb4c62b3f1874e0`
- `partition.mbt` · SHA-256 `ded9834941d7a68c5470d4f5cdac091832f44b7ee6c2650af63056cab83262cc`
- `exceptions.mbt` · SHA-256 `4a6f76ba7cf2d6fb7fcdf82aa3cec40388a2263f1e59109c02afa9816c794f49`
- `path.mbt` · SHA-256 `f1a35b39844688f3827ed0344d903b542f268c48b5150e89c36d3ae7bfe0a0f3`
- `verification/numbered/trials/corpus.mbt` · SHA-256 `88d13dfd82b9da2624762d182ae65ea6f4cfe2ce58cd2849fcd47f77f7f4318e`

## 完整数据摘要 / All medians

| Target | Case | Rows | bda6041 ms | checkout ms | Old / new | Faster rounds |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| native | pairs | 10000 | 0.846 | 0.818 | 1.03x | 7/8 |
| native | quartet | 10000 | 0.932 | 0.978 | 0.95x | 3/8 |
| native | diverse | 10000 | 33.333 | 2.469 | 13.50x | 8/8 |
| native | diverse-ordered | 10000 | 5.768 | 1.556 | 3.71x | 8/8 |
| native | diverse-near | 10000 | 5.759 | 1.581 | 3.64x | 8/8 |
| native | diverse-padded | 10000 | 35.200 | 2.407 | 14.62x | 8/8 |
| native | captions | 10000 | 34.246 | 6.664 | 5.14x | 8/8 |
| native | directory | 10000 | 156.839 | 6.444 | 24.34x | 8/8 |
| native | distinct | 10000 | 35.762 | 0.796 | 44.92x | 8/8 |
| native | two-ids | 10000 | 58.666 | 32.323 | 1.81x | 8/8 |
| native | foreign | 10000 | 28.083 | 27.920 | 1.01x | 5/8 |
| native | late-text | 10000 | 32.877 | 33.355 | 0.99x | 2/8 |
| wasm | pairs | 10000 | 2.008 | 1.786 | 1.12x | 6/8 |
| wasm | quartet | 10000 | 1.821 | 1.742 | 1.05x | 8/8 |
| wasm | diverse | 10000 | 29.302 | 2.592 | 11.30x | 8/8 |
| wasm | diverse-ordered | 10000 | 3.541 | 1.521 | 2.33x | 8/8 |
| wasm | diverse-near | 10000 | 3.287 | 1.543 | 2.13x | 8/8 |
| wasm | diverse-padded | 10000 | 31.475 | 1.925 | 16.35x | 8/8 |
| wasm | captions | 10000 | 29.708 | 4.870 | 6.10x | 8/8 |
| wasm | directory | 10000 | 141.499 | 5.166 | 27.39x | 8/8 |
| wasm | distinct | 10000 | 30.160 | 1.181 | 25.53x | 8/8 |
| wasm | two-ids | 10000 | 45.578 | 24.677 | 1.85x | 8/8 |
| wasm | foreign | 10000 | 24.384 | 22.798 | 1.07x | 8/8 |
| wasm | late-text | 10000 | 29.226 | 27.671 | 1.06x | 7/8 |
| wasm-gc | pairs | 10000 | 1.250 | 1.170 | 1.07x | 6/8 |
| wasm-gc | quartet | 10000 | 0.948 | 0.944 | 1.00x | 6/8 |
| wasm-gc | diverse | 10000 | 15.421 | 1.584 | 9.73x | 8/8 |
| wasm-gc | diverse-ordered | 10000 | 1.568 | 0.736 | 2.13x | 8/8 |
| wasm-gc | diverse-near | 10000 | 2.076 | 1.067 | 1.94x | 8/8 |
| wasm-gc | diverse-padded | 10000 | 18.768 | 2.007 | 9.35x | 8/8 |
| wasm-gc | captions | 10000 | 18.473 | 3.549 | 5.20x | 8/8 |
| wasm-gc | directory | 10000 | 85.180 | 3.596 | 23.69x | 8/8 |
| wasm-gc | distinct | 10000 | 19.622 | 0.472 | 41.56x | 8/8 |
| wasm-gc | two-ids | 10000 | 32.490 | 14.643 | 2.22x | 8/8 |
| wasm-gc | foreign | 10000 | 15.806 | 13.099 | 1.21x | 8/8 |
| wasm-gc | late-text | 10000 | 17.738 | 13.798 | 1.29x | 8/8 |
| js | pairs | 10000 | 4.223 | 4.486 | 0.94x | 3/8 |
| js | quartet | 10000 | 3.344 | 3.086 | 1.08x | 6/8 |
| js | diverse | 10000 | 28.795 | 4.273 | 6.74x | 8/8 |
| js | diverse-ordered | 10000 | 2.945 | 2.708 | 1.09x | 7/8 |
| js | diverse-near | 10000 | 3.158 | 1.570 | 2.01x | 8/8 |
| js | diverse-padded | 10000 | 39.935 | 3.032 | 13.17x | 8/8 |
| js | captions | 10000 | 37.343 | 8.785 | 4.25x | 8/8 |
| js | directory | 10000 | 175.300 | 7.395 | 23.71x | 8/8 |
| js | distinct | 10000 | 38.560 | 2.019 | 19.10x | 8/8 |
| js | two-ids | 10000 | 60.544 | 29.636 | 2.04x | 8/8 |
| js | foreign | 10000 | 28.592 | 27.599 | 1.04x | 6/8 |
| js | late-text | 10000 | 30.786 | 30.292 | 1.02x | 5/8 |
