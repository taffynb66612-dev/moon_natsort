# 单一编号变化的清单 / Numbered batches

在一个镜头目录中，成千上万个文件名常常只有帧号不同。比较排序会反复扫描同一段文字。这里把问题拆成两个步骤。首先证明每一行都只在一个完整数字段上有差异，然后按整数和宽度稳定排序。任意一项不符合条件，整批使用常规比较器。

`sorted`, `sort_in_place`, `sorted_paths`, `sort_paths_in_place`, the sorting CLI and the browser share this [MoonBit implementation](../../numbered.mbt). The existing `compare`, `NaturalKey` and generic projection APIs are unchanged. Available from a checkout after [ee36216](https://github.com/taffynb66612-dev/moon_natsort/commit/ee3621628c12f50531e842d56daa006f2053a2d7).

## 先核对结果 / Reproduce

在仓库根目录执行。前三条命令只需 MoonBit 和 Python 3。后两条还需要 JavaScript 和 Native 开发环境。最后一条需要包含上述提交的 Git 历史。`--live` 是可选的，只有它会读取 Xiph 目录网页。

Run from the repository root. For the complete matrix install Node.js and a C toolchain for MoonBit Native. The CLI comparison needs Git history including the baseline commit. Only the optional live check contacts Xiph.

```sh
moon run verification/numbered --target wasm --release -- --smoke
python3 verification/numbered/check.py
python3 verification/numbered/check.py --live
python3 verification/numbered/measure.py --target all --catalogs --large --out _build/samples
python3 verification/numbered/cli.py --target both --out _build/samples/cli.csv
```

- [check.py](check.py) 按下表重建路径并核对 SHA-256，比较 MoonBit 实际生成的完整输入，检查正序、降序去重和有序性。`--live` 另从 HTML 目录提取匹配的链接，按规范路径逐项核对。只读文件名，不下载帧。
- CI replays both indexes offline and checks every output on Wasm and Native. [main.mbt](main.mbt) compares all four strategies with independently constructed numeric ranks. CI gates correctness only.
- [measure.py](measure.py) 默认运行 Wasm、[Go 的 1,326 个编号文件](../public_files)和八种万行输入。`--catalogs` 加两份公开清单的原序和置乱版。`--large` 加两种十万行输入。

## 清单来源 / Sources

| HTML index, verified 2026-12-31 | Matching names | Numeric range | Source credit |
| --- | ---: | --- | --- |
| [Cosmos Laundromat](https://media.xiph.org/cosmoslaundromat/Cosmos_Laundromat_1-2k24p-HDR_P3PQ-exr/) | 18,192 | `00000…18191.exr` | Blender Foundation · gooseberry.blender.org · [CC BY-SA 4.0](https://media.xiph.org/cosmoslaundromat/Cosmos_Laundromat_1-2k24p-HDR_P3PQ-exr/README.txt) |
| [Sintel](https://media.xiph.org/sintel/sintel-4k-tiff16/) | 21,312 | `00000001…00021312.tif` | © copyright Blender Foundation · durian.blender.org · [CC BY 3.0](https://media.xiph.org/sintel/sintel-4k-tiff16/README.txt) |

Counts refer to matching file links. The project stores templates and digests of UTF-8 relative paths, one LF per path. The ordered case preserves numeric order. The scrambled case selects index `(7919 × i + 37) mod n`, a permutation for each fixed size. These are public test inputs. No media or endorsement is included.

## 观测值 / Measurements

2026-12-31 · Windows x64 · Intel Core i7-14650HX · `moonc v1.0.0-rc3+59b6157b9` · Node.js 26.15.0 · Native via Zig / Clang 19.1.7. Release mode. [全部样本 / All samples](observations.csv).

**库调用 / Library calls** · 毫秒中位数。每种方法预热两次，四种执行顺序轮换八轮，每次都核对完整结果和输入不变性。计入分配、提取键和排序，排除生成、校验及 I/O。倍数用未舍入的旧默认耗时除以新默认耗时。

`previous` copies the input and stable-sorts with `compare`, as in ee36216. `cached` and `shared` use the existing opt-in APIs with identity keys. `adaptive` calls the new `sorted`. Two warm-ups precede eight measured calls per strategy, with balanced positions. Each cell is a median in ms. The last column compares the two defaults. The faster opt-in strategy is shown separately.

| Target | Case | Rows | Previous | Cached | Shared | Adaptive | Old / new |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| js | cosmos | 18192 | 614.374 | 283.942 | 45.759 | 8.758 | 70.15× |
| js | late | 10000 | 25.998 | 12.617 | 10.289 | 27.219 | 0.96× |
| js | sintel | 21312 | 257.893 | 125.514 | 54.229 | 4.267 | 60.43× |
| native | cosmos | 18192 | 572.573 | 235.393 | 43.689 | 2.768 | 206.84× |
| native | cosmos-ordered | 18192 | 53.122 | 89.397 | 23.696 | 2.582 | 20.57× |
| native | deep | 10000 | 223.855 | 58.989 | 13.353 | 0.976 | 229.43× |
| native | deep | 100000 | 2677.246 | 1325.249 | 356.051 | 17.625 | 151.90× |
| native | go | 1326 | 2.471 | 1.340 | 0.972 | 0.085 | 29.22× |
| native | late | 10000 | 33.242 | 11.062 | 8.678 | 32.407 | 1.03× |
| native | mixed | 10000 | 46.596 | 19.314 | 16.841 | 46.277 | 1.01× |
| native | sintel | 21312 | 256.245 | 102.793 | 37.298 | 1.443 | 177.57× |
| native | sintel-ordered | 21312 | 18.158 | 36.566 | 23.724 | 1.643 | 11.05× |
| wasm | cosmos | 18192 | 764.050 | 310.196 | 56.205 | 9.157 | 83.44× |
| wasm | sintel | 21312 | 338.232 | 120.228 | 57.841 | 2.797 | 120.92× |
| wasm-gc | cosmos | 18192 | 235.569 | 99.176 | 15.616 | 2.160 | 109.05× |
| wasm-gc | sintel | 21312 | 104.754 | 42.818 | 16.292 | 0.943 | 111.08× |

`mixed` 同时改变目录和编号。`late` 只在倒数第二行出现例外，迫使验证几乎扫完整批后回退。两者看不到稳定加速，缓存键有时更快。原序的两份目录也比置乱版加速低。长路径上的倍率不能外推到任意文本。

For mixed folders or a late exception, validation can be pure overhead. Use the cached or shared-prefix APIs when they fit. The default gets its largest gains on shuffled, single-field numbering. Already ordered and irregular inputs have different costs.

**完整进程 / End to end** · [cli.py](cli.py) 将 ee36216 归档到临时目录，分别构建两版 CLI。各预热两次，交替执行八轮，测量启动、管道输入、排序和输出回收，全量逐字节比对。构建、生成输入和核对不计时。

Each cell includes process startup, stdin, sorting and stdout capture for the shuffled catalog. Both binaries are built locally. The timer excludes building, preparing paths and comparing bytes. File system and terminal display speeds can differ.

| Target | Case | Rows | Previous CLI | New CLI | Old / new |
| --- | --- | ---: | ---: | ---: | ---: |
| native | cosmos | 18192 | 648.319 | 69.833 | 9.28× |
| native | sintel | 21312 | 364.469 | 64.187 | 5.68× |
| wasm | cosmos | 18192 | 999.993 | 206.838 | 4.83× |
| wasm | sintel | 21312 | 423.674 | 144.013 | 2.94× |

## 为什么顺序不变 / Correctness and space

1. 找到第一条不同记录，向左退到数字段起点。`frame19` 与 `frame100` 的首个差异前有相同的 `1`，它也属于编号。探测三处仅用于快速拒绝，所有行都必须有完全相同的前缀、后缀和 1–9 位 ASCII 数字。少于 64 行时不探测。全相同直接复制。
2. 其余分段完全相同，因此数值相同时只需按宽度比较补零。前后缀完全相同也保证了路径分隔位置的相对顺序。`--basename` 可能忽略目录编号，始终调用原比较器。
3. 已有序直接复制。无需补零决胜且最大值与最小值之差小于 `2n` 时使用计数排序。否则先按宽度分桶（如有必要），再按低字节到高字节执行至多四轮稳定基数排序。降序只改变桶顺序，桶内仍按原顺序写入。
4. 验证阶段不改原数组。长度超限、混合目录或任意一行不合规都可安全回退。数字段超出九位时沿用原来的字符串比较，不损失精度。

For an accepted batch of `n` names with `L` total code units, verification and sorting cost `O(L + n)` and `O(n)` auxiliary space. Dense counting allocates at most `2n` buckets. Sparse sorting keeps three length-`n` integer arrays, a fixed byte histogram and at most ten width buckets. Peak memory was not measured. A failed probe adds at most a linear scan and one temporary array before normal sorting.

[Public behavior tests](../../numbered_test.mbt) · [Probe and stability tests](../../numbered_wbtest.mbt) · [CLI checks](../../cmd/main/order_wbtest.mbt)
