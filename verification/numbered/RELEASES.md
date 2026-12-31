# 直接升级会怎样？ / Upgrading the installed library

这是一次独立的安装对照。两个全新项目分别安装 [0.3.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.3.0) 和 [0.4.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.4.0)。两边调用相同的 `@nat.sorted(input)`。没有把仓库中的排序实现复制给旧版本。下载的 ZIP、安装清单和版本均在构建前检查。

Two new projects install published versions in separate empty registries. Both run the same MoonBit client with the default public `sorted` call. Only the [data generator](trials/corpus.mbt) is copied into the clients. The script checks the ZIP hashes, versions and module manifests before building.

## 自己复测 / Reproduce

需要完整的 GitHub 源码、MoonBit、Python 3.10+。在仓库根目录运行。第一条离线复核样本与当前代码。第二条从 Mooncakes 安装两个版本，需 Native 工具链，输出文件须是新路径。想跑所有后端可将 `native` 改成 `all`，并准备好 Node.js。

Use a source checkout, MoonBit and Python 3.10+. The first command checks the committed data offline. The second uses two fresh downloads and a Native compiler. Choose an unused output path. Use `--live all` with Node.js for all four targets.

```sh
python3 -B verification/numbered/releases.py --check
python3 -B verification/numbered/releases.py --live native --out new-results.csv
```

PowerShell 可将 `python3` 换为 `python`。Windows PowerShell users can use `python` in place of `python3`.

- [脚本 / Driver](releases.py) · [384 条库内计时 / Library CSV](releases.csv) · [96 条命令行计时 / CLI CSV](releases-cli.csv) · [输入来源 / Catalogs](catalogs.json)
- [0.4.0 源码 / Release source](https://github.com/taffynb66612-dev/moon_natsort/commit/61d51ad9fab94428597e6ca50ba2b655b55a94d4) · [发布检查 / Release checks](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/52928061609)

## 怎么读 / Reading the results

这次 Windows Native 实测中，Cosmos 帧目录从 654.062 ms 降至 1.989 ms，Sintel 从 286.807 ms 降至 1.028 ms，1 万条双字段名称从 54.990 ms 降至 0.526 ms。这三组中，新版本在八个配对轮次中都更快。它们有一个共同点，整批文件名可以用固定的文字和少数几列数字表示。

逐轮看，Native 的 Cosmos 和 Sintel 分别有 8/8 轮超过 200 倍。双字段清单的中位耗时之比是 104.49 倍，逐轮之比则在 55.44 到 166.64 倍之间，只有 3/8 轮超过 100 倍。中位数不能保证每一轮的表现。

On Native, all eight paired ratios exceeded 200x for each frame catalog. The regular two-field case had a ratio of medians of 104.49x, while the individual ratios ranged from 55.44x to 166.64x. Only three of its eight pairs exceeded 100x.

例外过多时不能套用这些结果。1 万行中有 400 个例外时，Native 中位数从 55.259 ms 升至 56.521 ms。两种命名各占一半时，Wasm-GC 由 11.054 ms 升至 12.719 ms。固定格式检测和回退都有成本。对自己的输入，建议先[运行本地分析](../profile/README.md)再决定是否缓存键。

On this Windows Native run, the ratio exceeded 100x for the two shuffled frame catalogs and the regular directory/file sample. The new version won all eight paired rounds in each. With 400 sidecars it lost on median time despite winning five rounds. The evenly split formats regressed on Wasm-GC. Timing just the library does not predict end-to-end CLI throughput.

- `cosmos` 和 `sintel` 是已核验的公开目录中的路径，打乱后再排。每行的完整目录名也参与比较。没有读取图像。`mixed` 是 100 个目录，每个目录有 100 个按数字编号的文件。
- `exception` 在置乱清单的倒数第二行安排了一个 `z-end`。`excess` 把 400 个文件名换为 `.noteN.md`，超过优化的例外预算。`irregular` 一半是 `aN/frame1`，一半是 `dN/raw`。
- `cosmos` and `sintel` are shuffled public frame paths, including the directory names. `mixed` has 100 numbered files in each of 100 numbered folders. `exception` has an irregular penultimate row. `excess` substitutes 400 sidecars. `irregular` splits the input evenly between two naming schemes.

表中单位为毫秒。每个版本独立取八次正式计时的中位数，用未舍入的中位数相除。末列是配对的八轮中 0.4.0 更快的轮数。不同机器、后端或输入不能直接套用表中的比例。

Durations are medians of eight measurements in milliseconds. The ratio uses unrounded medians. Faster rounds count strictly lower durations for 0.4.0 in the eight paired rounds. These observations apply to this machine and these inputs.

| Target | Case | Rows | 0.3.0 ms | 0.4.0 ms | Old / new | Faster rounds |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| native | cosmos | 18192 | 654.062 | 1.989 | 328.77x | 8/8 |
| native | sintel | 21312 | 286.807 | 1.028 | 279.12x | 8/8 |
| native | mixed | 10000 | 54.990 | 0.526 | 104.49x | 8/8 |
| native | exception | 10000 | 54.337 | 4.618 | 11.77x | 8/8 |
| native | excess | 10000 | 55.259 | 56.521 | 0.98x | 5/8 |
| native | irregular | 10000 | 38.789 | 37.067 | 1.05x | 6/8 |
| wasm | cosmos | 18192 | 612.635 | 4.158 | 147.32x | 8/8 |
| wasm | sintel | 21312 | 308.792 | 1.782 | 173.26x | 8/8 |
| wasm | mixed | 10000 | 44.775 | 1.806 | 24.79x | 8/8 |
| wasm | exception | 10000 | 51.838 | 3.473 | 14.92x | 8/8 |
| wasm | excess | 10000 | 49.266 | 54.914 | 0.90x | 3/8 |
| wasm | irregular | 10000 | 35.601 | 32.468 | 1.10x | 5/8 |
| wasm-gc | cosmos | 18192 | 226.794 | 1.991 | 113.89x | 8/8 |
| wasm-gc | sintel | 21312 | 104.994 | 1.129 | 93.02x | 8/8 |
| wasm-gc | mixed | 10000 | 17.206 | 0.659 | 26.12x | 8/8 |
| wasm-gc | exception | 10000 | 16.477 | 1.729 | 9.53x | 8/8 |
| wasm-gc | excess | 10000 | 16.378 | 17.781 | 0.92x | 2/8 |
| wasm-gc | irregular | 10000 | 11.054 | 12.719 | 0.87x | 1/8 |
| js | cosmos | 18192 | 596.673 | 8.362 | 71.36x | 8/8 |
| js | sintel | 21312 | 277.250 | 5.106 | 54.30x | 8/8 |
| js | mixed | 10000 | 39.973 | 2.398 | 16.67x | 8/8 |
| js | exception | 10000 | 37.566 | 5.854 | 6.42x | 8/8 |
| js | excess | 10000 | 37.116 | 36.980 | 1.00x | 4/8 |
| js | irregular | 10000 | 20.754 | 19.584 | 1.06x | 6/8 |

## 终端里跑一次 / Whole CLI processes

终端用户还要等程序启动、读入清单、写出全部结果。在同一台 Windows 电脑上，从两个已核验的发布包分别编译 Native Release CLI，通过标准输入交给它们相同的六组置乱清单。Cosmos 的完整调用中位数从 638.203 ms 降至 60.680 ms。这个 10.52 倍和表中库内计时的 328.77 倍回答不同问题。

Each call starts a new Native process, writes the complete shuffled input to stdin and captures stdout and stderr. The timer includes process launch, pipe I/O and exit. Each of the six cases has two warm-up pairs and eight alternating measured pairs. The driver checks the exit status, empty stderr and complete ordered output after every call, accepting CRLF or LF endings. Both CLIs are built from the verified archives.

```sh
python3 -B verification/numbered/releases.py --live cli --out new-cli.csv
```

[96 条端到端计时 / All CLI measurements](releases-cli.csv)。每组先运行两对预热，再交替先后顺序测量八对，每次核对退出码、错误输出和完整结果。库内排序和完整 CLI 的时间分别来自两次独立实验，不能相减来估算 I/O 时间。

| Target | Case | Rows | 0.3.0 ms | 0.4.0 ms | Old / new | Faster rounds |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| cli | cosmos | 18192 | 638.203 | 60.680 | 10.52x | 8/8 |
| cli | sintel | 21312 | 309.550 | 47.601 | 6.50x | 8/8 |
| cli | mixed | 10000 | 81.438 | 34.191 | 2.38x | 8/8 |
| cli | exception | 10000 | 86.790 | 39.618 | 2.19x | 8/8 |
| cli | excess | 10000 | 88.740 | 88.290 | 1.01x | 4/8 |
| cli | irregular | 10000 | 68.004 | 65.651 | 1.04x | 5/8 |

## 库内计时与核验方法 / Library timing and verification

2026-12-31 · Windows x64 · Intel Core i7-14650HX · MoonBit `v1.0.0-rc3+59b6157b9` · Release · Native 经本地 Zig 0.14.1 / Clang 19.1.7 编译 · Node.js 26.15.0。两个版本共用本机的 Zig 编译设置，包括为运行时启用宽字符命令行参数的兼容配置。Windows CI 另用 MSVC 检查正确性。

1. 每个后端在计时前从两个项目导出全部 79,504 行输入和对应的 79,504 行预期结果。用 Python 逐字节核对文件名、置乱位置和按整数生成的预期顺序。两份公开目录另核对 [SHA-256](catalogs.json)。
2. 每轮交替决定先运行哪个版本，每个版本各有四轮先运行。每轮每个版本启动一个新进程，固定顺序测试六组输入。每组预热两次，再计时一次。
3. 计时从调用 `sorted` 前开始，返回新数组后停止，包含分配结果。每次都逐行确认结果正确、原数组保持不变。进程启动、编译、构造输入、核对答案和文件读写都在计时区间外。
4. CI 在本地临时项目运行当前源码的 Wasm 版本，逐项核对输入和输出，再核对两份 CSV 的摘要，复算所有归档中位数和轮次。不依赖注册表联网，不按耗时决定通过。旧版本和新版本的重新下载及独立计时需要显式运行 `--live`。

The client exports every shuffled row and reference rank for comparison with an independent Python generator. Each of eight rounds launches one process per version, alternating which goes first. Each process tests the six cases in fixed order. Each case has two warm-ups and one timed call. Every call must return the full expected order and leave the input unchanged. Allocation is included. Generation, verification, process startup and I/O are excluded.

CI checks a local Wasm client, input and output bytes, recorded trial order, CSV checksums and both tables, without network access or timing thresholds. Both releases used the same Zig configuration for Native, including a Windows runtime compatibility shim for wide command-line arguments. Hosted Windows correctness checks use MSVC. [The browser experiment](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html) compares four strategies in one build and has its own measurement series.

| 文件 / File | SHA-256 |
| --- | --- |
| `releases.csv` (LF) | `620f8da36ab5886ddd88f0e830f507485dc7f3fc167258639e18dfdbf4bd0e72` |
| `releases-cli.csv` (LF) | `bc9bdc498d193dda12ce151fc655844930f814cd4b9738a3d498897980c13c13` |
| 0.3.0 ZIP | `ac0799d40dd647f2b6e9094cc4e38a291ad2ba1edb99232cc09946250b5a91a0` |
| 0.4.0 ZIP | `6f88078d594dbe686646b6aa97ffc7dc405eec1813f91fa04f975637a58ce6eb` |

公开文件名仅用作数据集。以上记录不表明素材项目采用了本库。These filenames are public test inputs. No affiliation or adoption is implied.
