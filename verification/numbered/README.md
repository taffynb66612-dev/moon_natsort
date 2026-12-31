# 单一编号变化的清单 / Numbered batches

**[按编号分组 / Partition by a shared number](PARTITION.md)** · 复查五种格式的慢例。Includes 20 subtitle languages, deep paths and fallback controls.

**[混合编号格式 / Mixed layouts](LAYOUTS.md)** · 源码与已发布 0.4.0 的对照。Includes overlapping runs, ordered inputs and a late rejection.

**[直接对比安装的 0.3.0 和 0.4.0 / Compare the two published versions](RELEASES.md)**

在两个干净项目中保持 `sorted` 调用不变，分别从 Mooncakes 安装，核对四后端的 384 条库内计时和 96 条完整命令行计时。This installation test uses the public packages and separates library calls from process timings. The historical strategy measurements below use a separate benchmark.

同时改变目录、版本号或文件编号的清单，见[多字段排序与反例](FIELDS.md)。其中少量文件不规则时，见[例外合并与回退对照](EXCEPTIONS.md)。以下保留首次单编号测量，方便区分前后两次优化。

For changing directories and filenames, see the [multi-field follow-up](FIELDS.md) and [sparse exception handling](EXCEPTIONS.md). The historical results below correspond to the [first numbered implementation](https://github.com/taffynb66612-dev/moon_natsort/commit/b86b8cb).

在一个镜头目录中，成千上万个文件名常常只有帧号不同。比较排序会反复扫描同一段文字。这里把问题拆成两个步骤。首先证明每一行都只在一个完整数字段上有差异，然后按整数和宽度稳定排序。这一步无法确认时，再检查是否符合多字段条件。

`sorted`, `sort_in_place`, `sorted_paths`, `sort_paths_in_place`, the sorting CLI and the browser share this [MoonBit implementation](../../numbered.mbt). The existing `compare`, `NaturalKey` and generic projection APIs are unchanged. The library APIs ship in [Mooncakes 0.4.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.4.0). The raw trials and verification tools are in this repository.

**[打开可离线运行的对照页 / Run on your device](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html)**

进入页面时的历史记录来自 `observations.csv` 和 `exceptions.csv`。本机结果由同一个 [MoonBit 计时模块](trials/trials.mbt) 生成，每组测量包含 32 个正式样本。命令行生成器和网页端的独立参考会分别生成数据。SHA-256 按 UTF-8、每行末尾一个 LF 计算。终端会运行所选样本所在的整组输入。

The page checks the input and reference digests calculated independently at build time. Both the browser and terminal run the same trial code. Each exported CSV records the source, build, target, dataset, size, trial, position, method, elapsed milliseconds and input digest. For a browser run the build identifier is the compiled engine digest. For a recorded group it is the source commit. CLI process timings remain separate.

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

首次测量中的 `mixed` 同时改变目录和编号。`late` 只在倒数第二行出现例外，迫使验证几乎扫完整批后回退。两者看不到稳定加速，缓存键有时更快。原序的两份目录也比置乱版加速低。长路径上的倍率不能外推到任意文本。

In the original single-field measurement, mixed folders and late exceptions could cost extra. Use the cached or shared-prefix APIs when they fit. The default gets its largest gains on shuffled, single-field numbering. Already ordered and irregular inputs have different costs.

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

## Sequence audit

### 交付前在本机核对 / Before delivery

```sh
moon run cmd/main -- --audit --expect 1..8 examples/frames.txt
moon run cmd/main -- --audit --expect 1..8 --strict examples/frames.txt
```

第二条命令应返回 1。清单故意保留了一个缺口和一对重号。下面将一组完整文件名接到同一个命令，返回 0。

The second command intentionally exits 1. This complete input exits 0 even though its rows are unsorted.

```sh
printf '%s\n' shot03/f003.exr shot03/f001.exr shot03/f002.exr |
  moon run cmd/main -- --audit --expect 1..3 --strict
```

在真实任务里，先把同一次交付、同一范围的文件名写成 UTF-8 清单，每行一个。指定的范围会应用到出现过的每组文件。不同镜头的首尾编号不同时请分开核对。普通排序只要一个文件名即可，缺帧判断需要知道这次交付的范围。

Use one UTF-8 path per line, from a delivery with a common expected range. Check shots with different bounds separately. Each group needs at least one path to be discoverable. No check reads image contents, verifies checksums of the frames or discovers entirely absent groups.

```sh
# POSIX shell. Read a list, write one JSON report, preserve the exit code.
moon run cmd/main --target wasm -- --audit --strict --expect 1..120 names.txt > report.json
```

```powershell
# From the repository root, with PowerShell 7. List only .exr filenames.
$files = Get-ChildItem -LiteralPath .\frames -File -Filter '*.exr'
[IO.File]::WriteAllLines((Join-Path $PWD 'names.txt'), [string[]]@($files.FullName), [Text.UTF8Encoding]::new($false))
moon run cmd/main --target wasm -- --audit --strict --expect 1..120 names.txt
$LASTEXITCODE
```

Windows 上优先用 Wasm 或 MSVC。某些 MinGW 构建的 MoonBit 运行时按旧的 ANSI 方式读取命令行参数，可能无法打开中文清单路径。此时改用 `--target wasm` 即可。清单内容按 UTF-8 读取，不需要把片名改成英文。

Use Wasm or MSVC on Windows. Some MinGW builds of the runtime can misread non-ASCII file arguments through their ANSI argument handling. Wasm also accepts Unicode list filenames. This is separate from decoding the UTF-8 content of each line.

### 字段与边界 / Report contract

| Field | Meaning |
| --- | --- |
| `rows` / `skipped_lines` | Total input lines and one-based positions without a recognized number, including blank lines. File boundaries do not reset the counter. |
| `clean` | True for at least one group, no skipped lines, no gaps, no duplicate IDs and no outside records. |
| `expected` | Optional inclusive `first` and `last`. Omitted without `--expect`. String values retain numeric precision. |
| `groups` | Listed in order of first appearance. Each key is the exact pair of `prefix` and `suffix`. |
| `entries` / `distinct` | All matching rows and number of unique IDs, including out-of-range rows. |
| `first` / `last` | Observed endpoints after dropping padding. |
| `missing` | Disjoint inclusive ranges in increasing order. A single missing frame has equal endpoints. |
| `duplicates` | Each repeated ID with all original line numbers, including its first occurrence. Increasing numeric ID order. |
| `outside_lines` | One-based input positions outside the requested interval, ordered by line. |

组键保留目录、大小写、斜杠和后缀原文。`ep2/a02.mp4` 与 `ep2/a2.mp4` 指向同一编号，`ep3/a2.mp4` 属于另一组。`take2_v3.exr` 会检查最后的版本号 3。若编号不是最后一个数字段，请先提取实际要核对的列。`--audit` 不接受排序或去重参数，以免丢失行号。

The last complete ASCII digit run in the filename stem is selected. In `take2_v3.exr` this means version 3. If another field matters, extract it first. A leading sign is part of the prefix. Numbers in the parent directories never supply a missing filename ID. Both slashes delimit the filename, but their spelling is preserved for grouping.

对每一组只排序存在的不同编号，逐对检查边界。编号从头到尾用十进制字符串保存，区间大小不影响循环次数。输入和报告会驻留内存。预期范围很宽且分组很多时，报告本身也可能较大。

The library retains an input index per occurrence, sorts distinct IDs per group and compares adjacent endpoints. Space scales with the input and report, independent of the number of values inside a hole. No gap is expanded. JSON contains filenames, so review it before sharing.

### Independent verification

```sh
python3 -B verification/numbered/audit.py --target both
```

[The independent check](audit.py) uses Python integers and a regular expression. It compares complete JSON reports and exit codes. Both public lists above are intact in the clean case. A second copy of each list has five filenames deliberately removed (first, three in the middle, last), one copied and one non-numbered entry inserted before shuffling. These defects are simulated. Additional cases include a 1,025-digit endpoint, a Unicode input filename, BOM, CRLF boundaries, multi-file input, unreadable files and invalid options.

[Core implementation](../../sequence.mbt) · [Black-box tests](../../sequence_test.mbt) · [CLI tests](../../cmd/main/audit_wbtest.mbt)

## Delivery manifests

用一份应交清单作为依据，能检查序列模式看不到的整组缺失。示例中的两份清单各有五行。实收的素材少了 `ep2`，却多了一份 `ep1/clip2.exr` 和一个 `notes.txt`。从仓库根目录运行以下两条命令，第一条输出三类差异，第二条把同一份清单与自身核对，严格模式返回 0。

```sh
moon run cmd/main -- --against examples/expected-delivery.txt examples/received.txt
moon run cmd/main -- --strict --against examples/expected-delivery.txt examples/expected-delivery.txt
python3 -B verification/numbered/manifests.py --target both
```

[The library](../../manifest.mbt) counts expected occurrences under exact spelling or the selected path and ASCII rules. It matches actual rows in order, then consumes remaining deficits from the end of the expected list. The earliest occurrence on each side is always matched first. Only findings are naturally sorted. With expected constant-time hash lookups, matching scales with input size. Ordering `d` findings takes O(d log d) comparisons, with string cost depending on the names. Lists and JSON reports are held in memory. A clean result requires at least one valid pair and no blank or unpaired rows. Reported paths can be sensitive.

[The independent model](manifests.py) uses a queue of original line numbers per name and separately tokenizes UTF-16 text and decimal runs. The test checks every JSON field and exit status on Wasm and Native. It shuffles the two [verified catalogs](catalogs.json) together, then withholds the entire 18,192-row Cosmos directory from a copy, keeping the 21,312 Sintel paths intact. This omission is simulated. The check verifies every missing name and source line. No media or user files are downloaded.

[API tests](../../manifest_test.mbt) · [Flag handling](../../cmd/main/manifest_wbtest.mbt) · [Two-list example](../../examples/expected-delivery.txt)
