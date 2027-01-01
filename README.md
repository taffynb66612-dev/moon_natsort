# moon_natsort

**让 `file2` 排在 `file10` 前面，也能找出一组素材中缺少的编号。** 核心库和命令行由纯 MoonBit 实现，零第三方依赖，无 C FFI。

**Natural sort and sequence checks for numbered files.** The library and CLI use pure MoonBit, with no third-party dependencies or C FFI.

**[两份清单各 37,572 行，少了哪个目录？](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?sample=rust)** 点两边的首处差异，回看第 1,760 和 36,796 行，再点「修复演示副本」。本例使用 Rust 编译器的公开文件名，漏交和多交由我们在副本中模拟。[清单来源与独立复核](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/rust_ui)

**[Try the equal-size delivery challenge](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?lang=en&sample=rust).** Trace 777 missing paths and 777 surplus copies to the original lines. Repair only the extra copies and verify the result. Public Rust filenames, simulated differences. No upstream adoption implied.

**[排序后，选中的还是它吗？](https://taffynb66612-dev.github.io/moon_natsort/trial.html?case=images)** 点图片名追踪原行号，试试超过 32 位的页码，再看一张图如何从第 3 页移到第 1 页。[试用项目 ZIP](https://taffynb66612-dev.github.io/moon_natsort/moon_natsort-trial.zip) · [复现与边界](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/trial)

**[Trace a row through a sort](https://taffynb66612-dev.github.io/moon_natsort/trial.html?case=images&lang=en)** with a photo list, long page IDs or a paginated gallery. These are isolated experiments. Try your own list locally, or [run the seven starter tests](https://github.com/taffynb66612-dev/moon_natsort/tree/main/examples/order_trial).

**[下载五合一离线包 / Download all five tools](https://taffynb66612-dev.github.io/moon_natsort/moon_natsort-offline.zip)** · [SHA-256](https://taffynb66612-dev.github.io/moon_natsort/moon_natsort-offline.zip.sha256) · 完整解压后双击 `index.html`。无需安装工具链或启动服务器。Unzip the folder and open `index.html` in a modern browser. All five browser tools work offline.

| 在线演示 / Live tools | 试试看 / Try this |
| --- | --- |
| [排序接入试验](https://taffynb66612-dev.github.io/moon_natsort/trial.html) · [Integration lab](https://taffynb66612-dev.github.io/moon_natsort/trial.html?lang=en) | 追踪同名记录，切换升降序。Follow original IDs across reordering and page boundaries. |
| [自然排序](https://taffynb66612-dev.github.io/moon_natsort/) · [Sort lab](https://taffynb66612-dev.github.io/moon_natsort/?lang=en) | 从「路径分段」切换到「仅文件名」，看 `clip2` 的位置变化。Try the [media paths](https://taffynb66612-dev.github.io/moon_natsort/?lang=en&sample=assets) in both modes. |
| [帧序列检查](https://taffynb66612-dev.github.io/moon_natsort/sequence.html) · [Frame check](https://taffynb66612-dev.github.io/moon_natsort/sequence.html?lang=en) | 缺少 3–4 帧，点「第 4 行」定位重号。Follow the duplicate back to **Line 4**. |
| [交付清单核对](https://taffynb66612-dev.github.io/moon_natsort/delivery.html) · [Delivery check](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?lang=en) | 两边各 5 行，为什么会少一整集？点「缺交」查看原行。Find the missing episode, then try [39,504 paths](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?lang=en&sample=catalogs). |
| [性能对照](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html) · [Benchmark](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en) | 点击「在本机运行」，再试试「混合命名」。Run locally, then try [mixed names](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&sample=irregular). |

**[百万行重复文件，改快了吗？](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies&revision=index)** · 75% 重复的合成清单在[第四轮](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=many-copies&revision=repair)两套 Windows 环境里变慢。第五轮与 0.6.0 重新配对，三套环境的 18 对均更快。下方同机实验直接对照三版。也可查看[变慢的双编号样本](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?native=two-fields&revision=index&rows=100000)，下载原始计时。

**[One million names, 75% duplicates](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=many-copies&revision=index)** · Study 5 beat 0.6.0 in all 18 pairs on this synthetic workload. Explore the [2% extension change](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=mixed-tails&revision=index), the [slower case](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=two-fields&revision=index&rows=100000) or the [independent 0.5.0 comparison](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?lang=en&native=many-copies&revision=index-050). [Methods, 5,832 paired observations and a separate three-build trial](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/scale).

[试排 10,000 行字幕文件名](https://taffynb66612-dev.github.io/moon_natsort/?sample=captions) · 500 个镜头，每个镜头 20 种语言。切换「字典序」和「自然排序」，比较 `shot2.zh.srt` 和 `shot10.en.srt`。 [Try 10K caption names](https://taffynb66612-dev.github.io/moon_natsort/?sample=captions&lang=en) or reproduce the same input in the checkout.

```sh
moon run verification/numbered -- --dump captions | moon run cmd/main -- -
```

五个页面都在本机运行，清单不上传。接入试验最多 5,000 行、512 KiB。排序页可粘贴或拖入 UTF-8 文本，最多 10,000 行、1 MiB。帧序列检查与交付核对每份清单支持 50,000 行、6 MiB，选择文件夹只读文件名。报告含路径，分享前请检查。两个检查页和性能页可点「下载离线版」，双击 HTML 打开。

Processing stays in your browser. The integration lab accepts 5,000 lines and 512 KiB. The sort lab accepts UTF-8 text up to 10,000 lines and 1 MiB. Both checkers accept 50,000 lines and 6 MiB per list, reading names only when you select a folder. Review paths before sharing a report. **Save offline** makes a standalone HTML copy of either checker or the benchmark.

也可以打开 [Sintel 的 21,312 条记录](https://taffynb66612-dev.github.io/moon_natsort/sequence.html?sample=sintel)，模拟缺帧和重号，然后关闭开关恢复原清单。[Cosmos sample](https://taffynb66612-dev.github.io/moon_natsort/sequence.html?sample=cosmos&lang=en) · The public filenames are intact. The switch introduces simulated defects only in the demo copy. [输入来源与复核 / Data sources](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/numbered).

**[Mooncakes 0.7.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.7.0)** · 给成套附件排序时，反复出现的新后缀可以按编号局部重排。重复文件较多时，后缀索引先筛选候选项，再核对完整后缀。保留 0.6.0 的公开接口、稳定顺序和 CLI 用法，包括 `inspect_delivery` 和 `--folders`。

**Version 0.7.0** sorts recurring extension changes within the affected IDs when possible. A suffix index narrows the search and every match is verified in full. The 0.6.0 public API, stable ordering and CLI behavior are unchanged, including `inspect_delivery` and `--folders`.

[比较规则与实现 / Library API](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.7.0) · [Windows / Linux CLI](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/stable_check.yml?query=event%3Apush+branch%3Amain) · [实测与慢例 / Measurements and limits](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/numbered) · [更新记录 / Changes](https://github.com/taffynb66612-dev/moon_natsort/blob/main/CHANGELOG.md)

参赛项目 / Hackathon entry · [MoonBit 线上开源黑客松 2026–2027](https://moonbitlang.github.io/Hackathon2026/)

## 安装 / Installation

在要使用本库的 MoonBit 项目根目录运行以下命令。
Run this in the root of the MoonBit project that will use the library.

```sh
moon add taffynb66612-dev/moon_natsort
```

如需指定本次版本，可改用以下命令。To select this release explicitly, use the following command instead.

```sh
moon add taffynb66612-dev/moon_natsort@0.7.0
```

已有项目使用旧版时，可在项目根目录升级。To upgrade an existing dependency, run this in the consuming project.

```sh
moon add --upgrade taffynb66612-dev/moon_natsort@0.7.0
```

在调用方的 `moon.pkg` 中加入以下导入声明。下方示例使用别名 `@natsort`。
Add this import to the consuming package's `moon.pkg`. The examples use the alias `@natsort`.

```text
import {
  "taffynb66612-dev/moon_natsort" @natsort,
}
```

用下面的最小示例确认安装。将代码保存到调用方包中的 `sort_wbtest.mbt`，执行 `moon test`。
Save this as `sort_wbtest.mbt` in the importing package and run `moon test`.

```moonbit
///|
test "sort an asset list" {
  let names = ["clip10.mp4", "clip02.mp4", "clip2.mp4"]
  assert_eq(@natsort.sorted(names), ["clip2.mp4", "clip02.mp4", "clip10.mp4"])
}
```

`moon add` 添加库依赖。想用命令行可下载下面的试用包。以 `moon run` 或 `bash` 开头的演示命令在[源码仓库](https://github.com/taffynb66612-dev/moon_natsort)根目录执行。

`moon add` installs a library dependency. For the CLI, download a native build below or run the `moon run` and `bash` examples from a clone of this repository.

### 用本项目核对自己的发布包 / Checking our own deliveries

每次构建时，CI 会用本项目的 `--against --strict` 对照独立维护的[交付清单](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/delivery)，检查 Windows 与 Linux 命令行 ZIP、Mooncakes 源码包和 Pages 站点。即使总数相等，少一份许可证、多一份副本也会让检查失败。

Our CI checks real distribution file lists before upload. The [walkthrough](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/delivery) includes a same-size substitution test and a command for checking another project's ZIP. The existing byte comparisons, digests and smoke tests still check file contents.

想检查自己的包，可以在构建后[添加一个 GitHub Actions 步骤](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/delivery)。输入一个独立的文件清单和 ZIP 或目录，失败时阻止后续上传，摘要只列数量。The reusable action accepts a ZIP or directory and reports counts without printing member names. It requires MoonBit and Python on the runner.

### 原生命令行试用包 / Native CLI archives

不装 MoonBit 也能试用。登录 GitHub，打开 [main 的 stable-check](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/stable_check.yml?query=event%3Apush+branch%3Amain)，选择与目标提交对应的成功运行。在 **Artifacts** 下载对应的 ZIP，核对运行摘要中的 SHA-256 后解压。在解压目录打开终端，先试下面的命令。

Sign in to GitHub, open a successful **stable-check** push for the desired commit and download the ZIP for your platform from **Artifacts**. Compare its SHA-256 with the job summary before extracting. Run the examples from the extracted directory. No MoonBit installation is needed.

```powershell
Get-FileHash .\moon_natsort-windows-x64.zip -Algorithm SHA256
# 解压后 / After extraction
.\natsort.exe --path-aware examples\assets.txt
.\natsort.exe --audit --expect 1..8 examples\frames.txt
.\natsort.exe --against examples\expected-delivery.txt examples\received.txt
```

```sh
sha256sum moon_natsort-linux-x64.zip
# 解压后 / After extraction
sha256sum -c SHA256SUMS
./natsort --path-aware examples/assets.txt
./natsort --audit --expect 1..8 examples/frames.txt
./natsort --against examples/expected-delivery.txt examples/received.txt
```

首行应为 `ep2/clip2.mp4`。第二条示例命令会找到缺号 3–4 和重号 2。第三条需要含清单核对功能的构建，匹配 3 行并指出缺失的 `ep2` 目录。`START.txt` 说明用法，`BUILD.txt` 指向精确提交。试用包未签名，工作流设置保留 30 天。Windows 需要兼容的 MSVC 运行库，Linux 需要兼容 Ubuntu 构建机的 glibc。其他平台或下载过期时，可从源码运行。

Expect `ep2/clip2.mp4` first, then gaps 3–4 and duplicate 2 in the audit. Builds with `--against` report three matches and the missing `ep2` directory. See `START.txt` and `BUILD.txt` for usage and source revision. These unsigned CI snapshots request 30 days of retention. Use a compatible MSVC runtime on Windows or Ubuntu-compatible glibc on Linux. For other platforms or expired artifacts, use the source commands below.

## 一键演示 / Quick demo

安装 MoonBit 后，在仓库根目录用 Bash 或 Git Bash 运行以下命令。脚本逐一对照 `examples/expected/`，再用 `--check` 检查结果。全程离线，不需要真实的媒体文件。
Run this from the repo root with MoonBit and Bash. The script compares four outputs to checked-in fixtures and checks their ordering. It reads lists of names without opening the media.

```bash
bash examples/demo.sh
```

以下为脚本的实际输出。The same four commands also work individually in PowerShell.

```text
== assets --path-aware ==
ep2/clip2.mp4
ep2\clip10.mp4
ep2/still3.png
ep2/still10.png
ep02/clip1.mp4
ep10/clip2.mp4

== assets --basename ==
ep02/clip1.mp4
ep10/clip2.mp4
ep2/clip2.mp4
ep2\clip10.mp4
ep2/still3.png
ep2/still10.png

== versions ==
v1.2.3
v1.2.10
v1.10.0
v2.0.0

== logs -iu ==
part_1.log
Part_2.log
part_02.log
part_12.log

All four examples passed.
```

不用 Bash 也可以逐条运行 / Run individually from any shell

```sh
moon run cmd/main -- --path-aware examples/assets.txt
moon run cmd/main -- --basename examples/assets.txt
moon run cmd/main -- examples/versions.txt
moon run cmd/main -- -iu examples/logs.txt
```

同名的 `clip2.mp4` 来自两个目录。按文件名排序时，原始输入中先出现的 `ep10/clip2.mp4` 仍然在前。加上 `-u`，这两条中只保留它。
In basename mode the two copies of `clip2.mp4` tie. Stable sorting keeps `ep10/clip2.mp4` first because it occurs earlier in the input. With `-u`, only that copy survives.

## 文件列表 / File browser

让 `clip2.mp4` 排在 `clip10.mp4` 之前。想让 `deep.rs` 也排在 `deep2.rs` 前面时，选择示例中的 `StemFirst`，先比主文件名再比扩展名。切换升降序时目录始终在前，星号跟随原来选中的文件。运行[11 项测试或在独立项目试用](https://github.com/taffynb66612-dev/moon_natsort/tree/main/examples/file_browser)。

Choose alphabetical, whole-name natural or stem-first order. Folders stay first and the same record stays selected. [Replay 1,072 real directory views](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/browser) to see how the policies differ. [Run it in another project](https://github.com/taffynb66612-dev/moon_natsort/tree/main/examples/file_browser).

```sh
moon run examples/file_browser --target js
```

## 真实案例 / Find a step in GitHub Actions logs

排查 CI 时，按文件名排序会让步骤 10 出现在步骤 2 之前。我们将 `sorted_paths` 接入本项目的[日志索引工具](https://github.com/taffynb66612-dev/moon_natsort/tree/main/case-studies/actions-logs)。它直接读取 ZIP 的目录，按任务和步骤号列出原始路径，无须解压日志。
The [indexer](https://github.com/taffynb66612-dev/moon_natsort/tree/main/cmd/logindex) lists step logs by job and step number using only the ZIP directory. It keeps the original paths. For example, find step 10 on both runners.

在源码仓库根目录运行。第一条使用仓库自带的文件名与公开步骤信息离线复现，第二条需要自己下载的 GitHub Actions 日志归档。
Run from the repository root. The first command needs no ZIP or login. For the second, download a GitHub Actions log archive as `run.zip`.

```sh
python3 case-studies/actions-logs/verify.py
moon run cmd/logindex --target wasm -- --step 10 run.zip
```

[实际运行 #52706252682](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/52706252682) 有 35 个文件。排除 4 个汇总与系统文件后，31 个步骤日志与 GitHub Jobs API 编号顺序逐项一致。以下为步骤 10 的结果。
All 31 step paths matched the independent Jobs API ordering after excluding four summaries and system files. The step 10 query returns these two paths.

```text
MoonBit Check & Test (ubuntu-latest) _ verify/10_Verify generated .mbti interfaces.txt
MoonBit Check & Test (windows-latest) _ verify/10_Verify generated .mbti interfaces.txt
```

## 编号文件与清单 / Numbered files and manifests

在源码仓库运行下方命令，用 4 个 MoonBit 文档快照名和 1,326 个 Go 回归文件名核对 CLI 与[清单示例](https://github.com/taffynb66612-dev/moon_natsort/blob/main/examples/manifest/main.mbt)。示例对 TSV 第二列做自然排序，编号和备注随整行移动。期望顺序由整数编号独立生成。两个仓库仅为公开文件名来源。

From a checkout, replay 1,330 public filenames against numeric IDs. The example sorts whole TSV records by column two, preserving other fields and stable ties. [Sources, live verification and a runnable TSV example](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/public_files).

```sh
python3 verification/public_files/check.py --profile
```

加上 `--profile` 可比较 1,326 个 Go 文件名的三种排序耗时。也可以[测自己的清单](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/profile)。工具在本机核对每一条记录，只输出行数和毫秒数。短键和已有序输入有时用直接排序更快。

Use `--profile` to time three strategies on the Go filenames. The [local profiler](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/profile) also accepts your own list and reports only the row count and timings. Direct sorting can win on short or ordered keys.

[反馈排序问题 / Report a sorting issue](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=sorting-feedback.md) · 请只提交脱敏后的最小示例。Share only a small anonymized example.

## 为什么需要它 / Why

普通字符串排序按字符逐个比较，所以 `"file10"` 会排在 `"file2"` 前面，文件列表、章节号、版本号、日志编号看起来就“乱序”了。自然排序把连续 ASCII 数字当作一个数值来比较：

Ordinary string sorting compares character by character, so `"file10"` comes before `"file2"`. Natural sorting compares runs of ASCII digits by their numeric value:

| 普通排序 / Lexical | 自然排序 / Natural |
| --- | --- |
| `file02.txt` | `file1.txt` |
| `file1.txt` | `file2.txt` |
| `file10.txt` | `file02.txt` |
| `file2.txt` | `file10.txt` |

## 本地引用 / Local development

要直接使用相邻目录中的源码，可跳过 `moon add`，将以下依赖并入使用方的 `moon.mod`。
To use a local checkout, skip `moon add` and merge this dependency into the adjacent consumer's `moon.mod`.

```text
import {
  "taffynb66612-dev/moon_natsort@0.7.0",
}
```

在使用方项目中运行 `moon work init . ../moon_natsort`，已有工作区则用 `moon work use ../moon_natsort`。`moon.pkg` 的导入方式与上方安装步骤相同。
Run `moon work init . ../moon_natsort` from the consumer, or `moon work use ../moon_natsort` in an existing workspace. Use the same `moon.pkg` import as above.

## 库代码用法示例 / Library Usage Examples

在消费方的可执行包中保存为 `main.mbt`，执行 `moon run .`。Save as `main.mbt` in an executable consumer package and run `moon run .`.

```moonbit
///|
fn main {
  let files = ["file10.txt", "file2.txt", "file1.txt", "file02.txt"]
  for file in @natsort.sorted(files) {
    println(file)
  }
  let opts = @natsort.Options::new(ignore_case=true, descending=true)
  let rows = [(1, "v2"), (2, "V10")]
  let releases = @natsort.sorted_by_key(rows, row => row.1, opts~)
  println(releases[0].1) // V10
  let chapters = ["第10章", "第2章", "第1章"]
  @natsort.sort_in_place(chapters)
  println(chapters[1]) // 第2章
  let paths = ["ep10/clip2.mp4", "ep2/clip10.mp4"]
  println(@natsort.sorted_paths(paths)[0]) // ep2/clip10.mp4
  println(@natsort.sorted_paths(paths, basename=true)[0]) // ep10/clip2.mp4
}
```

---

## 命令行工具 / CLI Usage

`cmd/main` 提供零依赖的自然排序命令行工具（基于 `moonbitlang/core/async/fs`、`async/stdio` 与 `env`，支持 `wasm` 与 `native` 目标，支持混合 LF、CRLF、单独的 CR 和每个输入开头的 UTF-8 BOM）。

`cmd/main` provides a zero-dependency CLI backed by MoonBit's core async stdio/fs packages (supports `wasm` and `native` targets, accepting mixed LF, CRLF and standalone CR with an optional UTF-8 BOM per input).

连续的换行保留空行。末尾的分隔符不额外产生一行。自 0.3.0 起，单独的 CR 也会被视为换行。
Consecutive delimiters preserve blank lines. A final terminator adds no extra line. Standalone CR is recognized as a line break since 0.3.0.

### 查看帮助 / Show Help

```bash
moon run cmd/main -- --help
```

### 从标准输入读取 / Read from Standard Input

Linux / macOS (bash / zsh):

```bash
printf "file10.txt\nfile2.txt\nfile1.txt\n第10章\n第2章\n" | moon run cmd/main
# file1.txt
# file2.txt
# file10.txt
# 第2章
# 第10章

printf "File2\nfile10\nFILE1\nfile02\n" | moon run cmd/main -- -r -i
# file10
# file02
# File2
# FILE1
```

#### Windows PowerShell 5.1 / PowerShell 7

Windows PowerShell 5.1 默认用 ASCII 向外部程序传递管道文本，中文可能变成 `?`。请复制整个代码块运行。示例临时使用 UTF-8，结束时恢复控制台编码。
Windows PowerShell 5.1 sends piped text to external commands as ASCII by default. Run the whole block to preserve Chinese characters. It uses UTF-8 locally and restores the console encoding on exit.

```powershell
& {
    $original = [Console]::OutputEncoding
    try {
        $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
        [Console]::OutputEncoding = $OutputEncoding
        "file10.txt`nfile2.txt`nfile1.txt`n第10章`n第2章" | moon run cmd/main
        "File2`nfile10`nFILE1`nfile02" | moon run cmd/main -- -ri
    } finally {
        [Console]::OutputEncoding = $original
    }
}
```

第一组输出的最后两行应为 `第2章`、`第10章`。The first command should end with `第2章` followed by `第10章`.

### 检查和去重 / Check and deduplicate

```sh
moon run cmd/main -- -c examples/versions.txt
# natsort: line 2: out of order
moon run cmd/main -- -icu examples/expected/logs.txt
```

第一条命令故意演示乱序，第二行是 `v1.2.10`，在 `v1.10.0` 后面。诊断写入 stderr，返回 1。第二条成功，返回 0 且没有输出。参数错误返回 2，读取失败返回 1。
The first command intentionally exits 1 and writes the diagnostic to stderr. The second exits 0 silently. Usage errors exit 2 and read failures exit 1.

- `-c` 逐行检查原输入，只保留上一行。多个文件及标准输入连续编号，从 1 开始。Check streams in input order, counting lines from 1 across files and stdin. Stop at the first error.
- `-u` 排序后只保留每组最早出现的原文。普通排序需将所有行放入内存。Stable deduplication uses the selected comparator. With `-iu`, `Part_2.log` and `part_2.log` tie, while `part_02.log` stays distinct. Sorting buffers the input.
- `-cu` 检查严格有序，重复也报错。可与 `-r`、`-i` 和任一路径模式组合。Check strict order with no equal neighbors. Reverse order, case folding and the selected path mode also apply.

### 路径边界 / Path rules

`--path-aware` 与 `--basename` 互斥。两种斜杠等价，原样输出。保留开头、连续和结尾的空段，`dir/` 的文件名为空。不解析 `.` 或 `..`，不访问文件系统。
The path modes are mutually exclusive. Both slash styles delimit components and original spelling is preserved. Leading, repeated and trailing separators create empty components. A trailing separator gives an empty basename. Dot components are literal.

逐段模式先在每段内完成自然比较，包括前导零决胜。公共段相等时，段数少者在前。默认模式仍按整行比较。
Path mode resolves padding within each component, so `ep2/z` precedes `ep02/a`. With equal shared components, shorter paths come first. Plain mode compares whole lines and places `ep02/a` first.

### 帧序列核对 / Sequence audit

在仓库根目录运行。`--audit` 读取清单并输出一份 JSON。示例清单故意少了第 3、4 帧，第 2 帧则用两种文件名出现了两次。第 3、4 **行**是重复来源，**帧号**是 2。

Run from a checkout. The sample intentionally omits frames 3 and 4. Input lines 3 and 4 both refer to frame 2. The report keeps both line numbers.

```sh
moon run cmd/main -- --audit --expect 1..8 examples/frames.txt
```

```json
{
  "clean": false,
  "rows": 7,
  "expected": {"first": "1", "last": "8"},
  "groups": [{
    "prefix": "shot02/frame", "suffix": ".exr",
    "entries": 7, "distinct": 6, "first": "1", "last": "8",
    "missing": [{"first": "3", "last": "4"}],
    "duplicates": [{"number": "2", "lines": [3, 4]}],
    "outside_lines": []
  }],
  "skipped_lines": []
}
```

- 默认只查实有最小、最大值之间的缺口。传入 `--expect 1..120` 可以检查首尾，也会列出范围外的行。范围逐组应用，工具无法推断完全没有出现过的镜头或目录。
- 只读清单中的名字，无法验证每帧内容。编号取文件名主体最右侧的一段 ASCII 数字。忽略目录中的数字和以字母开头的末尾扩展名，例如 `clip02.mp4` 的编号是 `2`，`movie.mp4` 无编号，`shot.008` 的编号是 `8`。编号的前后文本必须逐字相同才归为一组。
- 报告模式成功生成 JSON 就返回 `0`。加 `--strict`，缺号、重复、范围外、未识别或空清单均返回 `1`。参数或审计输入错误返回 `2`，不会写出残缺的报告。请勿组合排序参数。

The rightmost ASCII number in the filename stem is the ID. One final extension matching `[A-Za-z][A-Za-z0-9]*` after a non-leading dot is ignored. Grouping preserves every other character, including case and separators. Without `--expect`, the report covers observed endpoints only. An explicit inclusive range applies to each observed group. A missing group or a corrupt image cannot be inferred from filenames. Use `--strict` for CI. Exit `0` means the report was generated, `1` indicates findings in strict mode and `2` is an argument or audit input error.

[完整规则、脚本与独立对照 / Rules, delivery script and cross-checks](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/numbered#sequence-audit)

### 交付清单核对 / Manifest comparison

**自 0.5.0 起可用。** 安装库后可直接调用 `compare_manifests`。下方命令在仓库根目录运行，也可以用对应版本的 CLI 执行 `--against`。

[打开交付核对](https://taffynb66612-dev.github.io/moon_natsort/delivery.html) · [跨平台路径](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?sample=paths) · [模拟漏交 18,192 个文件](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?sample=catalogs)

在浏览器中选「公开目录」，点击「查看补齐后的结果」就能从 18,192 条模拟缺交切换到全部匹配。下载两份清单和 JSON 后，可用页面给出的命令在本地复核。

[Try the public catalogs](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?lang=en&sample=catalogs). Use **Show complete delivery** to restore the 18,192 intentionally omitted paths. Save both lists and the JSON report, then compare with the generated CLI command.

两份清单各有 5 行，真的交齐了吗？实际清单里整个 `ep2` 都没了，单看已有帧号无法发现。用应交清单作依据，能同时核对字幕、封面等没有编号的附件。只读取文本清单，不打开媒体文件，也不验证文件内容。

**Available since 0.5.0.** Use `compare_manifests` in a project or `--against` in the CLI. Both lists have five rows, but only three files match. The entire `ep2` folder is missing. Use a reference list to cover unseen groups and unnumbered attachments. Only the names are checked. The CLI never opens the listed media.

```sh
moon run cmd/main -- --against examples/expected-delivery.txt examples/received.txt
```

```json
{
  "clean": false,
  "expected_rows": 5, "actual_rows": 5, "matched": 3,
  "missing": [{"line": 3, "name": "ep2/clip1.exr"}, {"line": 4, "name": "ep2/clip2.exr"}],
  "extra_copies": [{"line": 3, "name": "ep1/clip2.exr"}],
  "unexpected": [{"line": 5, "name": "notes.txt"}],
  "blank_expected_lines": [], "blank_actual_lines": [],
  "path_aware": false, "ignore_case": false, "descending": false
}
```

- `missing` 指向应交清单。`extra_copies` 是实收清单中超出约定份数的副本。`unexpected` 是从未要求的名称。行号从 1 起，多个实收文件连续编号，省略实收文件时读标准输入。
- 默认精确匹配且保留空格，按出现顺序逐份配对。`-i` 只忽略 ASCII 大小写，`--path-aware` 视正反斜杠为同一分隔符。补零、重复分隔符和目录层级仍有意义。`-r` 只改变差异显示顺序。
- 默认成功输出报告时返回 0。加 `--strict` 后，未配对、空行或空清单都会返回 1，仍输出完整 JSON。参数或读入错误返回 2。以短横线开头的应交文件名用 `--against=-list.txt`。不能与 `--audit`、`--expect`、`--basename`、`-c` 或 `-u` 混用。

Pair occurrences in input order. Missing rows refer to the expected file. Surplus copies of requested names and never-requested names refer to the actual lists, numbered continuously from 1. Omit actual files to read stdin. Exact spelling matters, including spaces and padding. Opt into ASCII folding with `-i` or separator equivalence with `--path-aware`. Reverse only changes report order. A generated report exits 0 by default. With `--strict`, any difference, blank row or empty list exits 1. Invalid options or unreadable inputs exit 2 without a partial report.

[独立对照 / Independent checks](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/manifests.py) · 39,504 条公开文件名，模拟整组缺失。Replay the intact catalogs and a copy with a whole directory removed using `python3 -B verification/numbered/manifests.py --target both`.

### 定位整组缺交 / Missing folders

**自 0.6.0 起可用。** 在仓库根目录运行以下命令。`report` 保留原来的逐行结果，`missing_folders` 新增一组 `ep2/`，最早出现在应交清单第 3 行，缺 2 行、2 个不同文件名。去掉 `--folders` 即恢复原有 JSON 结构。`--strict` 的退出码只取决于逐行结果。

```sh
moon run cmd/main --target wasm -- --against examples/expected-delivery.txt --folders examples/received.txt
```

只对相对文件路径给出提示。以 `/` 分段，使用 `--path-aware` 时也识别 `\`。在实交清单里完全没出现、且应交至少两个不同文件名的目录中，只报告最短的那一层。同名副本保留行数，忽略大小写与补零规则和逐行核对一致。实交多出一个 `ep2/notes.txt` 就足以排除 `ep2/` 整组缺交，但两条漏交记录仍保留。程序不检查硬盘，无法据此判断文件是否被删除。

**Available since 0.6.0.** Use `--folders` with `--against` to wrap the original `report` alongside `missing_folders`. The sample returns `ep2/` with two missing names starting on expected line 3. Each group is the shortest absent relative directory with at least two distinct missing names. Even an unlisted entry below it rules out that group. Slash always separates levels, backslash only in path mode. Absolute or drive-prefixed names, empty components, `.` and `..` stay in the row report only. Strict exit codes are unchanged. Use `report.clean` for the verdict even if the group list is empty.

**验证公开清单 / Replay public names.** 在仓库根目录离线复核 `tests/ui` 清单。核对每条差异所在行、目录摘要和 `--strict` 退出码的变化。The replay uses the bundled path list and the actual CLI. Add `--live` to compare the list to GitHub's pinned directory tree.

```sh
python3 -B verification/rust_ui/replay.py --target both
```

### 支持的参数 / CLI Options

| 参数 / Flag | 说明 / Description |
| --- | --- |
| `-r`, `--reverse` | 降序自然排序 / Reverse the sort order (descending) |
| `-i`, `--ignore-case` | 忽略 ASCII 大小写 / Compare ASCII letters case-insensitively |
| `--path-aware` | 逐段排序 / Compare paths component by component |
| `--basename` | 只按最后一段排序 / Compare only the last component |
| `-c`, `--check` | 检查原始顺序 / Check input order without sorting |
| `-u`, `--unique` | 每组保留第一条 / Keep the first equivalent line |
| `--audit` | 输出缺号、重号、未识别行的 JSON / Audit numbered filenames |
| `--expect FIRST..LAST` | 审计时为每一组指定含首尾的范围 / Apply an inclusive audit range to each group |
| `--against FILE` | 按应交清单逐份核对 / Reconcile deliveries against a reference list |
| `--folders` | 清单核对时附加目录提示（0.6.0 起） / Group absent folders with `--against` (since 0.6.0) |
| `--strict` | 帧序列或清单核对有问题时返回 1 / Exit 1 on audit or manifest findings |
| `-ri` / `-ir` | 组合短参数 / Combined short flags |
| `-h`, `--help` | 打印帮助信息并退出 / Show help text and exit |
| `--` | 停止解析选项，后续均视为文件路径 / Treat all remaining arguments as file paths |
| `-` | 显式从标准输入读取 / Explicitly read lines from standard input |

---

## 完整 API 参考 / Full API Reference

根库包 `taffynb66612-dev/moon_natsort` 支持全部 MoonBit 后端（`wasm`、`wasm-gc`、`js`、`native`）。

The root library package `taffynb66612-dev/moon_natsort` targets all MoonBit backends (`wasm`, `wasm-gc`, `js`, `native`).

### 类型与构造 / Types & Constructors

```moonbit
#derive(Eq, Debug)
pub(all) struct Options {
  ignore_case : Bool
  descending : Bool
}

pub fn Options::default() -> Options
pub fn Options::new(
  ignore_case~ : Bool = false,
  descending~ : Bool = false,
) -> Options
```

- `Options::default()`：返回 `{ ignore_case: false, descending: false }`（区分大小写、升序）。
- `Options::new(ignore_case~, descending~)`：按需覆盖选项字段，未传字段默认 `false`。

### 函数 / Functions

| 签名 / Signature | 说明 / Description |
| --- | --- |
| `pub fn compare(a : String, b : String, opts~ : Options = Options::default()) -> Int32` | 按自然顺序比较 `a` 和 `b`，严格返回 `-1`、`0` 或 `1`。开启 `descending` 时仅反转非零值，平局仍返回 `0`。Returns `-1`, `0` or `1`. Descending order keeps ties at `0`. |
| `compare_path(a : String, b : String, basename? : Bool, opts? : Options) -> Int32` | 逐段比较，basename 默认为 false / Natural path comparison, optionally basename only |
| `sorted_paths(items : Array[String], basename? : Bool, opts? : Options) -> Array[String]` | 稳定排序副本 / Stable path-sorted copy |
| `sort_paths_in_place(items : Array[String], basename? : Bool, opts? : Options) -> Unit` | 按路径规则稳定地修改原数组 / Stable path sort in place |
| `pub fn sorted(items : Array[String], opts~ : Options = Options::default()) -> Array[String]` | 返回自然排序后的新数组，不修改原数组，稳定排序。Returns a stable, naturally sorted copy and preserves `items`. |
| `pub fn sort_in_place(items : Array[String], opts~ : Options = Options::default()) -> Unit` | 原地稳定自然排序。Sorts `items` in place in natural order (stable). |
| `pub fn[T] sorted_by_key(items : Array[T], key : (T) -> String, opts~ : Options = Options::default()) -> Array[T]` | 提取字符串键对任意类型数组做稳定自然排序并返回新数组。Sorts any array stably by a projected `String` key and returns a new array. |
| `sorted_by_cached_key(items : Array[T], key : (T) -> String, opts? : Options) -> Array[T]` | 每项取键一次，预解析后稳定排序 / Extract each key once and return a stable copy |
| `sorted_by_key_with_shared_prefix(items : Array[T], key : (T) -> String, opts? : Options) -> Array[T]` | 每项取键一次，复用相同的完整分段 / Reuse common runs when sorting whole keys |
| `SequenceRange::parse(text : String) -> SequenceRange?` | 解析形如 `1..8` 的闭区间，错误时返回 `None` / Parse inclusive decimal bounds |
| `inspect_sequences(names : Array[String], expected? : SequenceRange) -> SequenceReport` | 逐组报告缺号、重号、范围外及未识别行 / Audit each group and keep original line numbers |
| `inspect_delivery(expected : Array[String], actual : Array[String], path_aware? : Bool, opts? : Options) -> DeliveryReview` | 同时保留逐行证据和目录摘要（0.6.0 起） / Original report plus an array of `MissingFolder` (since 0.6.0) |
| `compare_manifests(expected : Array[String], actual : Array[String], path_aware? : Bool, opts? : Options) -> ManifestReport` | 按清单核对所有副本和原行号 / Match occurrences and report differences with source lines |
| `NaturalKey::new(source : String) -> NaturalKey` | 为整串比较预解析数字和文本段 / Prepare a whole-string key for reuse |
| `NaturalKey::compare(self, other, opts~) -> Int32` | 与 `compare` 的选项和返回值相同 / Same options and result as `compare` |

### 重复取键的成本 / When to cache keys

安装 0.7.0 后，按上文导入 `@natsort`，将以下示例保存为调用方包中的 `cache_wbtest.mbt`，运行 `moon test`。
After installing 0.7.0, import `@natsort` as above. Save this as `cache_wbtest.mbt` in your package and run `moon test`.

```moonbit
///|
test "cached natural order" {
  let rows = ["1\tclip10.mp4", "2\tclip2.mp4"]
  let mut calls = 0
  let ordered = @natsort.sorted_by_cached_key(rows, row => {
    calls += 1
    row.split("\t").nth(1).unwrap().to_owned()
  })
  assert_eq(calls, 2)
  assert_eq(ordered, ["2\tclip2.mp4", "1\tclip10.mp4"])
  let a = @natsort.NaturalKey::new("file2")
  let b = @natsort.NaturalKey::new("file10")
  assert_eq(a.compare(b), -1)
  assert_eq(a.compare(b, opts=@natsort.Options::new(descending=true)), 1)
}
```

示例假定每行均有第二列。字段提取开销高时，可用缓存将取键次数固定为记录数。相等的短键可直接比较，优先用 `sorted_by_key`。预解析键保留原字符串，按整串比较，路径分段请继续使用 `sorted_paths`。
The example assumes every row has a second column. Cache costly projections to call them once per record. Direct sorting is cheaper for identical short keys. A prepared key retains its source and compares a whole string. Use `sorted_paths` for path components.

### 库内核对 / Sequence API

将下例保存为 `sequence_wbtest.mbt`，运行 `moon test`。编号和区间端点使用十进制字符串，原始行号从 1 开始。省略范围时，`expected` 为 `None`，输出的 JSON 会省略这个字段。

Save as `sequence_wbtest.mbt` and run `moon test`. IDs and bounds are decimal strings. Line numbers start at one. An absent `expected` is omitted from JSON.

| 结果类型 / Result | 如何读取 / Fields |
| --- | --- |
| `SequenceReport` | `rows` 是总行数。`groups` 按首次出现排列。`skipped_lines` 记录无编号行。至少有一组且无问题时 `clean` 为真。Groups follow first appearance. A clean report has at least one group and no findings. |
| `SequenceGroup` | `prefix` 和 `suffix` 确定一组。`entries` 统计行数，`distinct` 统计不同编号数。`first`、`last` 为实有范围，`outside_lines` 是超出约定范围的行。Counts include out-of-range entries. Endpoints reflect observed IDs. |
| `SequenceRange` | `missing` 中的每个区间用 `first`、`last` 表示，含两端，单个缺号的两个端点相同。A gap stores both inclusive endpoints, even for one missing number. |
| `RepeatedNumber` | `duplicates` 中的 `number` 是去掉多余前导零后的编号，`lines` 保留每个原始行号。Each duplicate lists every occurrence, including the first. |

```moonbit
test "check a delivery" {
  let files = ["a/img01.png", "a/img3.png", "a/img03.png"]
  let expected = @natsort.SequenceRange::parse("1..4").unwrap()
  let report = @natsort.inspect_sequences(files, expected~)
  assert_false(report.clean)
  assert_eq(report.groups[0].missing.map(g => g.first), ["2", "4"])
  assert_eq(report.groups[0].duplicates[0].lines, [2, 3])
}
```

### 两份清单的库接口 / Manifest API

安装 0.7.0 后，把下面的示例保存为调用方的 `manifest_wbtest.mbt`，运行 `moon test`。返回的 `ManifestReport` 与上方 CLI 报告字段一致。`ManifestRow` 保留原始名称和从 1 开始的行号。只有差异项需要排序。

Save this test as `manifest_wbtest.mbt` in the importing package and run `moon test`. Each `ManifestRow` in the report retains its one-based `line` and original `name`. Only the findings need sorting.

```moonbit
///|
test "match complete paths, including unnumbered attachments" {
  let report = @natsort.compare_manifests(
    ["ep2/clip1.exr", "片头.srt"],
    ["EP2\\clip1.exr", "片头.srt", "片头.srt"],
    path_aware=true,
    opts=@natsort.Options::new(ignore_case=true),
  )
  assert_eq(report.matched, 2)
  assert_eq(report.extra_copies[0].line, 3)
  assert_false(report.clean)

  let expected = ["ep1/clip1.exr", "ep2/clip1.exr", "片头.srt"]
  let actual = ["片头.srt", "ep1/clip1.exr", "notes.txt"]
  let check = @natsort.compare_manifests(expected, actual)
  assert_eq(check.missing[0].name, "ep2/clip1.exr")
  assert_eq(check.missing[0].line, 2)
  assert_eq(check.unexpected[0].line, 3)
  actual[2] = "ep2/clip1.exr"
  assert_true(@natsort.compare_manifests(expected, actual).clean)
}
```

### 目录摘要接口 / Folder API

在 0.7.0 中，把下例保存为 `folders_wbtest.mbt`，运行 `moon test`。`inspect_delivery` 按字典序排好缺交行，每份实交文件只需找到它在这份索引中的相邻项。向两侧各扫描一次，就能算出每行在实收清单里出现过的最长前缀。前缀以外的第一个目录分隔符标出缺失范围。即使目录嵌套一万层，索引条目仍按缺交行计数。[原理和验证](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/FOLDERS.md)包含 65,536 种短清单组合，下例在[独立调用方](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/release.py)中运行。

Save the example in `folders_wbtest.mbt` and run `moon test` with 0.7.0. `inspect_delivery` records the longest covered prefix for each eligible missing name. Two sweeps over adjacent prefixes share evidence across each interval. Index size depends on the number of missing rows, independently of path depth. Each hint preserves the first expected spelling and line number. The `compare_manifests` API is unchanged.

```moonbit
///|
test "show one missing folder and keep the row evidence" {
  let expected = ["ep1/a", "ep2/b", "ep2/a", "ep2/a"]
  let actual = ["ep1/a"]
  let review = @natsort.inspect_delivery(expected, actual)
  assert_eq(review.report, @natsort.compare_manifests(expected, actual))
  assert_eq(review.missing_folders.length(), 1)
  let first = review.missing_folders[0]
  assert_eq(first.path, "ep2/")
  assert_eq(first.missing_rows, 3)
  assert_eq(first.distinct_names, 2)
  assert_eq(first.first_line, 2)
}
```

### 批量编号 / Numbered batches

`sorted`、`sort_in_place`、`sorted_paths` 和 `sort_paths_in_place` 会检查整批输入。至少 64 行、只有一个完整的 1–9 位 ASCII 数字段发生变化时，按编号范围选择稳定计数排序或基数排序。目录和文件编号同时变化时，至少 256 行、每行 2–6 个完整的 1–9 位数字段、其余文字完全相同的清单也能加速。普通模式最后才比较补零，路径模式每段单独比较。其余输入保持精确比较，超过 9 位的数字同样能排。仅文件名模式始终单独比较。下例可保存为 `batch_wbtest.mbt`，用 `moon test` 运行。

The four string and path sort functions can use stable counting or radix sort when only one complete 1–9 digit field varies across at least 64 rows. A second path accepts at least 256 rows with 2–6 such numeric runs and identical intervening text. Exact comparison handles longer numbers, other patterns and basename mode. The CLI and playground use the same code. Save the example as `batch_wbtest.mbt` and run `moon test`.

混入少量 `.DS_Store`、说明文件或不同扩展名时，至少 512 行的清单仍有机会加速。最多分离 64 行例外，且不超过总行数的 1/64。例外行参与完整比较，同序时优先保留原始行号较小的记录。大批不规则输入可能更适合缓存键。

For at least 512 rows, up to 64 exceptions and at most 1/64 of the list can be handled separately. The full comparator and original indices determine where these rows belong. See [匹配条件与慢例 / Eligibility and fallback costs](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/EXCEPTIONS.md).

**多种编号格式 / Mixed layouts** · 以上方法不适用时，至少 512 行的清单还可按 2–4 种格式分组，例如 `clip2.exr`、`clip2.json`、`clip10.exr`。每组匹配 1–6 个 1–9 位的数字段。已排好的编号清单可直接复制。仅扩展名不同时可把后缀作为一列排序。归并时按完整规则比较，平局按输入行号。少量例外仍可插回，无法验证时保留通用比较。

The sorter can rank suffixes as a column, or sort two to four validated layouts separately and merge by the original comparator and input position. Each layout has 1–6 numeric fields of at most nine digits. [历史实测与反例 / Installed 0.4.0 vs 582b7ba](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/LAYOUTS.md).

**按编号分组 / Grouping by number** · 如果每个编号对应很多种文件，例如同一镜头配 20 种语言的字幕，还可按第一个变化的数字段分组。至少 1,024 行时尝试，要求每行该位置前的文字完全相同，编号为 1–9 位 ASCII 数字。先按编号稳定排列，再比较同编号的其余部分。某组的编号宽度不一致时保留完整数字段，保证前导零与目录规则不变。

For 1,024 or more rows, an identical prefix followed by a varying 1–9 digit field can split the work into smaller stable sorts. Files in a group can have arbitrary suffixes, including long numbers and subdirectories. A mismatch or an unsuitable sample falls back to normal comparison. [五种附件、字幕与极端输入 / Timings and limits](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/PARTITION.md).

**成套附件 / Attachment sets** · 从 4,096 行起，如果各编号通常配有同一组 5–32 种附件，库会检查编号范围、补零和后缀规则。相同编号和后缀的文件可以有多份。少量副本用小表记录，较早出现的大量重复项可按位置计数，较晚出现时用前驱链恢复输入顺序。[算法与百万行对照](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/scale)。

For regular attachment sets, a name can be placed by its ID and extension. Ties preserve the input spelling and order. Extra copies can use up to `2n` additional 32-bit indices for `n` rows. If a single position distinguishes the sampled suffixes, version 0.7.0 uses it to find a candidate, then checks the entire suffix. Collisions keep the exact lookup path.

**0.7.0 的局部重排 / Local reordering** · 假设每个镜头交五个文件，偶尔把 `.png` 换成 `.raw`。确认新后缀与原有后缀不等价后，可以记住这种拼写。遇到多次替换而每组仍能补齐时，只需重排受影响的组。若某个镜头多交、另一个少交，先撤回试填。剩余的例外不超过总行数的 1/64 时仍可尝试稳定合并，超出限制则回到通用排序。

Version 0.7.0 remembers recurring spellings after ruling out aliases of sampled suffixes. When replacements fit their own IDs, only changed groups need a stable sort. Uneven groups use a bounded merge or fall back to general sorting. In a clone, run `python3 -B verification/scale/run.py --smoke` to check all 13 workloads. Use `--baseline 0.6.0` for [paired Native runs](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/scale).

**[同机三版对照 / Three builds on one machine](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/scale/three-way/results.md)** · `python3 -B verification/scale/three_way.py` 离线核对 252 次测量，含 75% 重复和稀疏编号。Compare 0.6.0, study 4 and the indexed build directly on the same seven synthetic workloads.

**[副本顺序复核 / Uneven duplicates](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/scale/uneven.py)** · 在源码根目录运行 `python3 -B verification/scale/uneven.py --target both --rows 1000000`。每组 1、2、5 或 8 份副本，检查同序文件保留原拼写，降序去重后保留最先出现的 25 万条。On Wasm and Native, check every output line against integer ranks, including ties under case folding and mixed slashes.

[定位验证 / Placement proof](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/placement) · MoonBit 与 Z3 检查升降序位置、下标安全、副本前驱、二分插入、重叠搬移、写入偏移、首个空位与撤回操作，还检查九位编号的长度限制与算术安全，附六个可执行反例。 [首轮三套环境 / First 504 runs](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/scale/samples/comparison.md) · In the first iteration a million captions sorted 6.94–8.26× faster. A 65th extra copy on the last row used to trigger a restart and cost 24–31% more time. The [next 648 runs](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/scale/spill/comparison.md) confirmed the 65-copy improvement and revealed a late-extension slowdown. Both control cases remain in the current protocol.

[多字段实测与 Linux 文件名验证 / Multi-field timings and Linux filename replay](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/FIELDS.md) · `python3 -B verification/numbered/kernel.py`

```moonbit
test "batch of frames" {
  let paths = Array::makei(100, i => "take2/frame\{100-i}.exr")
  @natsort.sort_paths_in_place(paths)
  assert_eq(paths[0], "take2/frame1.exr")
  assert_eq(paths[99], "take2/frame100.exr")
  let shots = Array::makei(300, i => "ep\{i%3}/take\{99-i/3}.exr")
  let ordered = @natsort.sorted_paths(shots)
  assert_eq(ordered[0], "ep0/take0.exr")
  assert_eq(ordered[299], "ep2/take99.exr")
}
```

[实测、适用范围与复现方式 / Timings and limits](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/numbered) · `python3 verification/numbered/check.py`

### 成套附件示例 / Attachment example

把下面的示例保存为 `attachments_wbtest.mbt`，执行 `moon test`。每十个镜头有一个用 `.zip` 替换 `.png`。按文件名排序后，`shot10.zip` 应在 `shot10.xml` 之后、`shot11.exr` 之前。预期顺序直接按编号生成，升序和降序都逐行核对。

Save this as `attachments_wbtest.mbt` and run `moon test`. Each of 1,000 shots has five files. Every tenth shot replaces its PNG with a ZIP, changing 2% of the rows. Generate the expected order by number, shuffle all 5,000 paths and verify both directions.

```moonbit
///|
test "replacement attachments keep their numeric group" {
  let regular = ["exr", "json", "png", "txt", "xml"]
  let changed = ["exr", "json", "txt", "xml", "zip"]
  let expected = Array::makei(5000, i => {
    let shot = i / 5 + 1
    let kinds = if shot % 10 == 0 { changed } else { regular }
    "scene/shot\{shot}.\{kinds[i % 5]}"
  })
  let input = Array::makei(5000, i => expected[(997 * i + 1034) % 5000])
  assert_eq(@natsort.sorted_paths(input), expected)
  @natsort.sort_paths_in_place(input, opts=@natsort.Options::new(descending=true))
  for i in 0..<5000 {
    assert_eq(input[i], expected[4999 - i])
  }
}
```

### 长公共前缀 / Shared prefixes

将下例放入调用方的 `prefix_wbtest.mbt` 并运行 `moon test`。分隔符仍按普通文本处理。需要逐层排目录时用 `sorted_paths`。
Save this as `prefix_wbtest.mbt` in your package and run `moon test`. Separators are ordinary text here. Use `sorted_paths` for component-wise order.

```moonbit
///|
test "shared keys with an exception" {
  let batch = ["ep2/f100", "ep2/f19", "ep2/f11", "ep2/f15", "other"]
  let result = @natsort.sorted_by_key_with_shared_prefix(batch, s => s)
  assert_eq(result, ["ep2/f11", "ep2/f15", "ep2/f19", "ep2/f100", "other"])
}
```

直接删除 `f19` 和 `f100` 共有的 `f1` 会把比较变成 `9` 和 `00`，导致顺序颠倒。本方法只略过完整、相同的分段，并在跨组时比较原串。短键和分散的键可能没有收益。
Dropping `f1` would reverse the order of `f19` and `f100`. The algorithm skips only identical, complete runs. Pairs across groups use the full strings. Short or diverse keys can be slower. [Design, timings and working set](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/prefix_bench).


---

## 排序规则 / Ordering Rules

`moon_natsort` 对任意两个字符串 `a` 和 `b` 定义了一个**确定性、满足严格弱序**的自然排序规则：

`moon_natsort` defines a deterministic **strict weak ordering** via the negative result of the comparator for any two strings `a` and `b`:

1. **交替切分段 / Chunk splitting**：将字符串按 ASCII 数字（`0`–`9`）与非数字字符切分为零拷贝的交替片段（`StringView` chunks）。按需扫描，空字符串没有片段，升序时排在任意非空字符串之前。非 ASCII 数字（如全角 `０`–`９`、中文数字 `一二三`）属于文本段；UTF-16 代理对（如 Emoji `🚀`）绝不会被拆断。
2. **逐段比较 / Pairwise chunk comparison**：从左到右依次比较对应位置的片段：
   - **数字段 vs 数字段**：去掉前导 `'0'`（至少保留一位，例如 `"000"` → `"0"`，`"007"` → `"7"`）后，先比较有效位数长度，长度相同再按逐字符字典序比较。不转换为固定位宽整数，因此任意超长数字（远超 64/128 位）均可精确比较，永不溢出。
   - **文本段 vs 文本段**：默认使用 `StringView::lexical_compare`（真正的 UTF-16 码元逐字符字典序，而非 MoonBit 默认 `String::compare` 的短字典序）；开启 `ignore_case` 时使用 `StringView::compare_ignore_ascii_case`（仅折叠 `A`–`Z` → `a`–`z`，不影响非 ASCII 字符）。
   - **数字段 vs 文本段**：由于 ASCII `'0'`–`'9'`（48–57）严格位于 `'/'`（47）与 `':'`（58）之间，所有以 `< '0'` 符号（如空格、`!`、`-`、`.`）开头的文本段排在数字段前，所有以 `> '9'` 字符（如字母、下划线、中文、Emoji）开头的文本段排在数字段后。
3. **段数前缀规则 / Fewer chunks first**：若公共前缀的所有片段在主序上均相等，片段数更少的字符串排在前面（例如 `"a"` < `"a0"`，`"v1.2"` < `"v1.2.0"`）。
4. **前导零决胜 / Leading-zero tie-breaker**：若主序和段数都相同，取首个前导零数量不同的数字段，前导零更少的排在前面（例如 `"1"` < `"01"` < `"001"`，`"0"` < `"00"`）。前导零**绝不影响数值大小**，仅在数值完全相等时用于打破平局。
5. **降序与稳定性 / Descending & stability**：开启 `descending: true` 时，`compare` 对非零结果取反，平局（`0`）保持不变；因此排序函数在升序与降序下均保证**稳定排序**，保留平局元素的原始相对顺序。
6. **关于负号与小数点 / Signs and decimals**：`"-"` 和 `"."` 均视为普通非数字分隔符，而非有符号数或浮点数语法。例如 `"v1.2"` 与 `"v1.10"` 会自然得到 `1.2 < 1.10`（而不是按浮点 `1.10 < 1.2`），`"-2"` 与 `"-10"` 会拆成 `["-", 2]` 与 `["-", 10]` 而得到 `"-2" < "-10"`。

## 10 组对比示例 / 10 Comparison Examples

| # | `a` | `b` | 普通字典序 / Lexical | 自然排序 / Natural | 判定依据 / Reason |
| --- | --- | --- | --- | --- | --- |
| 1 | `"file2.txt"` | `"file10.txt"` | `b < a` | **`a < b`** | 数字段按数值比较：`2 < 10` |
| 2 | `"v1.2.10"` | `"v1.10.0"` | `b < a` | **`a < b`** | 第二组数字段 `2 < 10` 决定顺序 |
| 3 | `"a1"` | `"a01"` | `b < a` | **`a < b`** | 数值同为 `1`，前导零少者优先（0 个 < 1 个） |
| 4 | `"a01"` | `"a2"` | `a < b` | **`a < b`** | 前导零不改变数值，`1 < 2` |
| 5 | `"a"` | `"a0"` | `a < b` | **`a < b`** | 公共段 `"a"` 相等，段数少者优先（1 段 < 2 段） |
| 6 | `"2"` | `"10"` | `b < a` | **`a < b`** | 纯数字串直接按数值 `2 < 10` |
| 7 | `"v99999999999999999999"` | `"v100000000000000000000"` | `b < a` | **`a < b`** | 超过 64 位的超长数字按有效位数（20 位 < 21 位）精确比较 |
| 8 | `"10a"` | `"a1"` | `a < b` | **`a < b`** | 数字段 `'1'`（49）排在字母 `'a'`（97）之前 |
| 9 | `"第2章"` | `"第10章"` | `b < a` | **`a < b`** | Unicode 文本段 `"第"` 相等，嵌入 ASCII 数字 `2 < 10` |
| 10 | `"file2.txt"` | `"file-2.txt"` | `b < a` | **`a < b`** | 首段文本 `"file"` 是 `"file-"` 的真前缀（`"file" < "file-"`） |

## 自然排序与版本排序 / Natural and version ordering

| 工具 / Tool | 规则与用途 / Ordering and use | 实现 / Implementation |
| --- | --- | --- |
| `moon_natsort` | ASCII 整数段精确比较，前导零最后决胜，支持路径和文件名模式 / Arbitrary-length integers, deferred padding ties and path modes | 纯 MoonBit 库及 CLI，无第三方依赖 / Pure MoonBit library and CLI |
| [`moonx cli/sort -V`](https://github.com/moonbit-community/cmd/tree/main/commands/sort) | MoonX 的版本排序模式 / Version sorting in MoonX | [MoonBit 实现的 cli/core/filevercmp](https://github.com/moonbit-community/cmd/blob/main/core/filevercmp/compare.mbt)，无需另装 GNU sort / No external GNU sort required |
| [GNU `sort -V`](https://www.gnu.org/software/coreutils/manual/html_node/Version-sort-overview.html) | 文件版本排序，含波浪号和扩展名规则 / Version rules for tildes and file extensions | 独立的 GNU Coreutils 命令 / GNU Coreutils executable |
| 网页字典序 / Lexical | 整行逐码元比较，`file10` 在 `file2` 前 / Whole-line code-unit comparison | MoonBit 字符串比较 / MoonBit string comparison |

例如，本库将 `v1` 排在 `v1~rc1` 之前，GNU 版本排序则把含 `~` 的预发布版本排在前面。
For example, this library orders `v1` before `v1~rc1`. GNU version sort puts the tilde suffix first.

### 与三个独立实现交叉验证 / External cross-check

[完整矩阵与复跑说明](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification)记录了本库、Python natsort 8.4.0、GNU sort -V 9.0 和 LIQWQ0318/natsort 0.1.0 的输出。每方 16 组、1,085 行。9 组顺序完全一致，7 组展示了前导零、波浪号、标点和 Unicode 等规则差异。例如输入 `a02 a2 a002 a1`，本库按 `a1 a2 a02 a002` 排列。

The [comparison matrix](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification) distinguishes nine shared orders from seven intentional boundary cases. In the repository root, run `python3 verification/crosscheck.py` to replay the recorded expectations against this CLI. Instructions for running all four tools live are in the report. The external packages are isolated from the library.

---

## 代码导航 / Source guide

- [自然比较 / Comparison](https://github.com/taffynb66612-dev/moon_natsort/blob/main/natsort.mbt) · [路径比较 / Paths](https://github.com/taffynb66612-dev/moon_natsort/blob/main/path.mbt)
- [单段编号 / Numbered](https://github.com/taffynb66612-dev/moon_natsort/blob/main/numbered.mbt) · [多字段 / Columns](https://github.com/taffynb66612-dev/moon_natsort/blob/main/multi_field.mbt) · [例外 / Exceptions](https://github.com/taffynb66612-dev/moon_natsort/blob/main/exceptions.mbt) · [序列核对 / Sequences](https://github.com/taffynb66612-dev/moon_natsort/blob/main/sequence.mbt)
- [混合格式 / Mixed layouts](https://github.com/taffynb66612-dev/moon_natsort/blob/main/series.mbt) · [按编号分组 / Grouping](https://github.com/taffynb66612-dev/moon_natsort/blob/main/partition.mbt) · [交付核对 / Delivery checks](https://github.com/taffynb66612-dev/moon_natsort/blob/main/manifest.mbt)
- [解析 / Parsing](https://github.com/taffynb66612-dev/moon_natsort/blob/main/cmd/main/cli.mbt) · [检查与去重 / Check and unique](https://github.com/taffynb66612-dev/moon_natsort/blob/main/cmd/main/order.mbt) · [输入输出 / I/O](https://github.com/taffynb66612-dev/moon_natsort/blob/main/cmd/main/main.mbt)
- [示例 / Fixtures](https://github.com/taffynb66612-dev/moon_natsort/tree/main/examples/) · [规模测试 / Scale test](https://github.com/taffynb66612-dev/moon_natsort/blob/main/scale_test.mbt)
- [浏览器接口 / Browser API](https://github.com/taffynb66612-dev/moon_natsort/tree/main/cmd/web) · [界面 / Web UI](https://github.com/taffynb66612-dev/moon_natsort/tree/main/web)

## 开发与验证 / Development & Verification

```bash
moon fmt
moon check --deny-warn --target all
moon build --target all --debug
moon test --target all
moon info
```

> 提示 / Note: 在 Windows 本地运行 `--target native` 需要 MSVC C++ 生成工具（如 Visual Studio Build Tools 的 `cl.exe` 与 Windows SDK）；未安装时可先运行 `moon test --target wasm,wasm-gc,js`，推送至 GitHub 后 `stable_check.yml` 会在 Ubuntu 和 Windows（MSVC）上执行完整的 `--target all` 验证。

macOS 单独手动运行。在 [macOS manual checks](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/macos_manual.yml) 选择 Run workflow，选定分支并确认。该任务与 Ubuntu 和 Windows 共用检查步骤。

Pushes to main and pull requests run on Ubuntu and Windows. For macOS, select Actions → macOS manual checks → Run workflow and choose a branch.

### 在本地运行网页 / Run the playground locally

在源码仓库根目录使用 MoonBit、Node.js 22+ 和 Python 3.10+。构建脚本把 MoonBit 编译为 JavaScript，从仓库里的文本样例生成预设，输出到 `_build/site`。

From a checkout, use MoonBit, Node.js 22+ and Python 3.10+. The build compiles MoonBit to JavaScript and bundles the text samples into `_build/site`.

```sh
node scripts/build-web.mjs
node scripts/test-web-engine.mjs _build/site/engine.mjs
python -m http.server 8080 --bind 127.0.0.1 --directory _build/site
```

打开 [127.0.0.1:8080](http://127.0.0.1:8080/)。[网页工作流](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/pages.yml)在 PR 中构建并验证样例，仅从 `main` 发布到 GitHub Pages。

Visit [127.0.0.1:8080](http://127.0.0.1:8080/). The Pages workflow builds and tests pull requests and deploys only from `main`.

## 复现与性能 / Verification and performance

Mooncakes 0.7.0 包含核心库和 CLI 源码、331 项测试（库 282 项、CLI 49 项）及文本样例。下表统计完整仓库，另含日志索引、网页接口、基准协议和文件列表的测试。

The Mooncakes 0.7.0 archive includes the library and CLI sources, 331 tests (282 library and 49 CLI) and text fixtures. The repository also tests its log index, web adapter, trial protocol and file browser.

在源码仓库运行以下命令，可用独立项目分别验证打包产物或从 Mooncakes 安装的版本。
From a checkout, run either [consumer check](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/release.py) to test the archive or install this version from Mooncakes.

```sh
python3 verification/release.py
python3 verification/release.py --registry
```

在对应的发布提交上，`--registry --verify-tree` 还会逐文件比较下载的 ZIP、安装目录和仓库。可从 [Mooncakes 安装复测](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/mooncakes_install.yml) 查看 Linux 和 Windows 的独立运行记录。每次创建空项目和空缓存，无需发布凭据。

On the matching release commit, add `--verify-tree` to `--registry` to compare the ZIP, installed files and checkout. The manual [Mooncakes install workflow](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/mooncakes_install.yml) tests clean projects on Linux and Windows without publishing credentials.

| Target | Library | CLI | Log index | Web adapter | Trial protocol | File browser | Row IDs | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Wasm | 282 | 49 | 5 | 11 | 3 | 11 | 7 | 368 |
| Native | 282 | 49 | — | — | 3 | 11 | 7 | 352 |
| Wasm-GC | 282 | — | — | — | 3 | 11 | 7 | 303 |
| JS | 282 | — | — | 11 | 3 | 11 | 7 | 314 |

仓库共 368 个不同测试，四后端合计执行 1,337 次。排序库支持全部四个后端，主命令行支持 Wasm 和 Native，独立日志索引示例使用 Wasm。
The repository has 368 distinct tests and 1,337 executions. All four targets run the library tests. The sorting CLI runs on Wasm and Native. The separate log index example targets Wasm.

```sh
moon test scale_test.mbt --target wasm
moon bench --target wasm
```

`scale_test.mbt` 生成视频、图片、日志和中文章节名各 2,500 条。步长 7,919 与 10,000 互质，保证打乱后每一项恰好出现一次。每个后端都检查完整的 10,000 个位置，并确认输入未被修改。基准单独计时，包含复制和稳定排序，排除生成数据的时间。CI 不设置耗时门槛。
The scale test compares every output against a reference generated directly from numeric rank. Its input is a fixed permutation of four filename families. The separate benchmark times the public sorted-copy API on the same input each iteration. Timing varies by machine and is never a CI pass criterion.

### 在本机核对性能 / Benchmark on your device

一开始显示明确标注的历史数据。点「在本机运行」后，网页会在独立线程验证清单与预期答案的 SHA-256，轮换四种方法，各预热 2 次，测量 8 次。每次停表后逐行核对输出与原始输入。选择「原始 CSV」可导出选中结果的 32 条计时、执行顺序和输入摘要，另可下载原清单。停止后不会保留半次测量。

The page starts on labeled historical results. **Run locally** uses the same [MoonBit trial code](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/numbered/trials) as the terminal. A worker verifies both digests, times four methods in balanced order and checks every output. **Raw CSV** contains the 32 measured samples. Compare medians within a run, never across devices.

| 10,000 行或公开目录 / Selected Native measurements | 旧默认 / Previous | 自适应 / Adaptive | 相对旧默认 / Ratio |
| --- | ---: | ---: | ---: |
| [Cosmos · 18,192 条打乱路径 / shuffled](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?sample=cosmos) | 572.57 ms | 2.77 ms | 206.84× |
| Cosmos · 完整命令行 / CLI with startup and I/O | 648.32 ms | 69.83 ms | 9.28× |
| [目录和文件编号 / Folders](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?sample=mixed) | 89.05 ms | 1.02 ms | 87.15× |
| [混入一行 / One outlier](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?sample=exception) | 87.92 ms | 3.12 ms | 28.19× |
| [混合命名 / Mixed names](https://taffynb66612-dev.github.io/moon_natsort/benchmark.html?sample=irregular) | 57.44 ms | 57.46 ms | 1.00× |

历史测量均在 Windows x64、i7-14650HX 上进行。前两行来自 [b86b8cb](https://github.com/taffynb66612-dev/moon_natsort/tree/main/verification/numbered) 的实验，其余来自 [1e4d760](https://github.com/taffynb66612-dev/moon_natsort/blob/main/verification/numbered/EXCEPTIONS.md)。旧默认复现 ee36216 的稳定比较排序。Cosmos 相对先前最快的共享前缀方法（43.69 ms）约为 15.78 倍。混合命名时缓存键更快。倍率由未舍入的中位数计算，不能推及所有输入。

These historical samples used Windows x64 and Native. The previous default replays the comparison sort from ee36216. Against the fastest prior opt-in method, the shuffled Cosmos library speedup was 15.78×. Cached keys won on mixed names. The browser runs JS, and CLI measurements include I/O. Ratios use unrounded medians.

```sh
python3 -B verification/numbered/samples.py --check
moon run verification/numbered --target wasm --release -- --exceptions
```

### 整套工具离线使用 / Offline toolkit

在已部署的排序页点「下载离线包」，或用上方的 ZIP 链接。先完整解压，再打开 `index.html`。下载包内的工具链接均指向同目录文件。单独下载的 HTML 仍可独立运行，切换到其他工具会打开在线站点。使用支持 JavaScript 和 Web Worker 的现代浏览器。

Extract the whole ZIP and open `index.html` with JavaScript and Web Workers enabled. Links between tools stay within the extracted folder. A standalone HTML download can still run independently and links to the public site for the other tools.

下载 ZIP 和同目录的校验文件后，可在下载目录中执行以下任一方式。校验值用于检查下载是否完整。解压后的 `SHA256SUMS` 另列出每个文件的摘要。

To check the download, save both the ZIP and its `.sha256` file in the same directory. The archive also contains `SHA256SUMS` for the extracted files.

```powershell
$want = (Get-Content -Raw .\moon_natsort-offline.zip.sha256).Split(' ')[0]
(Get-FileHash .\moon_natsort-offline.zip -Algorithm SHA256).Hash -eq $want
```

```sh
sha256sum -c moon_natsort-offline.zip.sha256
```

### 验证在线与离线页面 / Verify the browser tools

在仓库根目录使用 MoonBit、Node.js 22+ 和 Python 3.10+ 运行。打包脚本只使用 Python 标准库。检查脚本会取出离线页内嵌的真实引擎，在独立线程中运行，并逐项对照命令行的 JSON 报告。
From the root with MoonBit, Node.js 22+ and Python 3.10+, build and test the actual Pages output. These checks compare complete reports with the CLI, verify sorting against an independent BigInt model and validate the embedded benchmark worker.

```sh
node scripts/build-web.mjs
node scripts/test-web-engine.mjs _build/site/engine.mjs
node scripts/test-sequence.mjs
node scripts/test-delivery.mjs
node scripts/test-order-model.mjs
node scripts/test-benchmark.mjs
node scripts/test-offline.mjs
```

离线整包 / Toolkit · `_build/site/moon_natsort-offline.zip`

单页下载 / Standalone pages · `_build/site/sequence.html` · `_build/site/delivery.html` · `_build/site/benchmark.html`

### 排序键性能对照 / Key benchmarks

```sh
moon bench keyed_bench_test.mbt --target wasm --release --no-parallelize
moon bench keyed_bench_test.mbt --target js --release --no-parallelize
```

2026-12-30 · Windows x64 · Intel Core i7-14650HX · `moonc v1.0.0-rc3+59b6157b9` · Node.js 26.15.0。每格为五批次的平均耗时 ± 标准差，单位毫秒。
Each cell shows the mean and standard deviation across five batches in milliseconds. Timings are local observations.

| 数据 / Data | Wasm direct | Wasm cached | JS direct | JS cached |
| --- | ---: | ---: | ---: | ---: |
| 10,000 短键 / short | 41.34 ± 4.07 | 14.84 ± 3.92 | 29.71 ± 4.92 | 18.22 ± 1.29 |
| 10,000 长公共前缀 / shared prefix | 242.30 ± 24.51 | 79.84 ± 16.58 | 361.15 ± 14.01 | 141.24 ± 14.62 |
| 10,000 TSV | 439.67 ± 24.78 | 64.23 ± 3.46 | 407.91 ± 36.76 | 175.58 ± 35.27 |
| 100,000 TSV | 4,470 ± 399 | 759.69 ± 5.44 | 6,560 ± 1,720 | 3,230 ± 791 |
| 10,000 相同短键 / identical | 0.186 ± 0.019 | 6.74 ± 0.24 | 0.192 ± 0.007 | 6.79 ± 0.38 |

[基准源码 / Benchmark](https://github.com/taffynb66612-dev/moon_natsort/blob/main/keyed_bench_test.mbt) 在计时前核对两组结果。两者输入相同，均包含提取键、排序和创建结果，缓存版每轮还要构建缓存。TSV 从第二列提取含多段数字的路径，按整串比较。10 万行上 Wasm 约为原来的 5.9 倍速，JS 约 2.0 倍。全部相等时直接比较能立即返回，缓存却仍要为每项分段。缓存另需保存记录、键文本和各段视图，额外空间随其总量线性增长。未测量峰值内存。

Both strategies check the full output against numeric rank before timing. Each timed call includes projection, sorting and output allocation, including preparation for the cached strategy. Data generation is excluded. TSV keys use column two as a whole string. Equal strings allow an immediate return in direct mode. Cached sorting still builds every key and retains records, strings and run views, using linear extra space in their total size. Peak memory was not measured. See [correctness tests](https://github.com/taffynb66612-dev/moon_natsort/blob/main/cached_key_test.mbt).

[Changes](https://github.com/taffynb66612-dev/moon_natsort/blob/main/CHANGELOG.md) · [CI](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/stable_check.yml)

## 来源说明 / Attribution

参考范围仅限含数字文本的自然排序概念。开发、测试及文档使用了 Codex 和 Antigravity 辅助，两条开发分支有重叠工作。
Conceptual reference only — [SethMMorton/natsort](https://github.com/SethMMorton/natsort) ([MIT](https://github.com/SethMMorton/natsort/blob/main/LICENSE)). Codex and Antigravity assisted with code, tests and documentation on overlapping branches.


原创实现，排序规则参考了“自然排序”这一通用概念（例如 Python 社区常用的 `natsort` 思路），未复制任何第三方代码。

This original implementation follows the general idea of natural sorting. The MoonBit code was written for this library.

## 许可证 / License

[MIT](https://github.com/taffynb66612-dev/moon_natsort/blob/main/LICENSE) © 2026 taffynb66612-dev
