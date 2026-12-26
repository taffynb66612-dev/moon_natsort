# moon_natsort

**自然排序库：让 `file2` 排在 `file10` 前面。** 纯 MoonBit 实现，零第三方依赖，无 C FFI。

**Natural sort order for strings with embedded numbers**, written in pure MoonBit with zero third-party dependencies and no C FFI.

> 状态 / Status: ✅ 核心比较/排序库、`ignore_case` / `descending` 选项、命令行工具（支持标准输入与文件读取）、107 个单元测试（含稳定性与严格弱序公理验证）及跨平台 CI 已全部就绪。
> The core library, `ignore_case` / `descending` options, stdin/file CLI, 107 unit tests (including stability and strict-weak-ordering law checks), and cross-platform CI are complete.

参赛项目 / Hackathon entry: [MoonBit 线上开源黑客松 2026–2027](https://moonbitlang.github.io/Hackathon2026/)

---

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

本地开发时，在相邻的消费项目中将以下依赖并入 `moon.mod`。For local development, merge this dependency into the adjacent consumer's `moon.mod`.

```text
import {
  "taffynb66612-dev/moon_natsort@0.1.0",
}
```

在消费项目运行 `moon work init . ../moon_natsort`，已有工作区则用 `moon work use ../moon_natsort`。发布到 Mooncakes 后也可使用 `moon add taffynb66612-dev/moon_natsort`。
Run the workspace command above from the consumer, using `moon work use` for an existing workspace. The registry command applies only after publication.

在使用方的 `moon.pkg`（2026 新格式）中导入 / Import it in your `moon.pkg`:

```text
import {
  "taffynb66612-dev/moon_natsort" @natsort,
}
```

### 库代码用法示例 / Library Usage Examples

```moonbit
// 1. 基本自然排序（不修改原数组，稳定排序）
// Basic natural sorting (returns a new array, stable)
let files = ["file10.txt", "file2.txt", "file1.txt", "file02.txt"]
let ordered = @natsort.sorted(files)
// => ["file1.txt", "file2.txt", "file02.txt", "file10.txt"]

// 2. 忽略 ASCII 大小写 + 降序排列
// Case-insensitive descending sort
let opts = @natsort.Options::new(ignore_case=true, descending=true)
let desc_files = @natsort.sorted(["File2", "file10", "FILE1"], opts~)
// => ["file10", "File2", "FILE1"]

// 3. 原地排序 / In-place stable sort
let chapters = ["第10章", "第2章", "第1章"]
@natsort.sort_in_place(chapters)
// chapters => ["第1章", "第2章", "第10章"]

// 4. 按字段对自定义结构数组排序 / Sort records by a string key
struct Release {
  tag : String
  notes : String
}

let releases = [
  { tag: "v1.10.0", notes: "minor" },
  { tag: "v1.2.0", notes: "base" },
  { tag: "v1.2.10", notes: "patch" },
]
let sorted_releases = @natsort.sorted_by_key(releases, r => r.tag)
// tags => ["v1.2.0", "v1.2.10", "v1.10.0"]
```

---

## 命令行工具 / CLI Usage

`cmd/main` 提供零依赖的自然排序命令行工具（基于 `moonbitlang/core/async/fs`、`async/stdio` 与 `env`，支持 `wasm` 与 `native` 目标，自动兼容 Unix LF、Windows CRLF 及 UTF-8 BOM）。

`cmd/main` provides a zero-dependency CLI backed by MoonBit's core async stdio/fs packages (supports `wasm` and `native` targets, automatically handling Unix LF, Windows CRLF, and optional UTF-8 BOM).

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

Windows PowerShell:

```powershell
"file10.txt`nfile2.txt`nfile1.txt`n第10章`n第2章" | moon run cmd/main
"File2`nfile10`nFILE1`nfile02" | moon run cmd/main -- -ri
```

### 从文件读取 / Read from One or More Files

```bash
# 读取单个文件并升序自然排序 / Sort lines from one file
moon run cmd/main -- files.txt

# 合并读取多个文件并降序、忽略大小写排序 / Merge multiple files with -r -i
moon run cmd/main -- -r -i part1.txt part2.txt

# 混用标准输入（-）与文件 / Combine stdin ('-') and a file
printf "item2\nitem10\n" | moon run cmd/main -- - extra.txt

# 使用 `--` 处理以 `-` 开头的文件名 / Handle filenames starting with '-'
moon run cmd/main -- -i -- -leading-dash.txt
```

### 支持的参数 / CLI Options

| 参数 / Flag | 说明 / Description |
| --- | --- |
| `-r`, `--reverse` | 降序自然排序 / Reverse the sort order (descending) |
| `-i`, `--ignore-case` | 忽略 ASCII 大小写 / Compare ASCII letters case-insensitively |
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
| `pub fn compare(a : String, b : String, opts~ : Options = Options::default()) -> Int32` | 按自然顺序比较 `a` 和 `b`，严格返回 `-1`、`0` 或 `1`。开启 `descending` 时仅反转非零值，平局仍返回 `0`。Compares `a` and `b`, returning `-1`, `0`, or `1`; `descending` negates non-zero results while keeping ties `0`. |
| `pub fn sorted(items : Array[String], opts~ : Options = Options::default()) -> Array[String]` | 返回自然排序后的新数组，不修改原数组，稳定排序。Returns a newly allocated naturally sorted array (stable; does not mutate `items`). |
| `pub fn sort_in_place(items : Array[String], opts~ : Options = Options::default()) -> Unit` | 原地稳定自然排序。Sorts `items` in place in natural order (stable). |
| `pub fn[T] sorted_by_key(items : Array[T], key : (T) -> String, opts~ : Options = Options::default()) -> Array[T]` | 提取字符串键对任意类型数组做稳定自然排序并返回新数组。Sorts any array stably by a projected `String` key and returns a new array. |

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

## 与 `cli/sort -V` 及普通排序的区别 / Differences from `cli/sort -V`

| 对比维度 / Aspect | `moon_natsort` | `cli/sort -V` (GNU version sort) | 普通字典序 / Lexical sort |
| --- | --- | --- | --- |
| 形态 / Form | 可复用的纯 MoonBit 库 API + CLI | 命令行工具（非通用库 API） | 语言内置字符串比较 |
| 数字比较 / Numbers | 任意长度非负整数精确比较，前导零仅作决胜 | 面向 Debian 版本号规则（`filevercmp`） | 逐字符比较（`"10" < "2"`） |
| `~` 与扩展名特判 / Special syntax | 无特判，规则统一透明 | `~` 排在所有字符（含串尾）之前；对文件扩展名做特殊剥离 | 无特判 |
| 标点与字母次序 / Punctuation order | 标准码元字典序，满足严格弱序（反对称、传递） | 字母优先于非字母符号，部分边界受 locale 影响 | 标准码元顺序 |
| 跨平台与依赖 / Targets & deps | 零第三方依赖，支持 Wasm / Wasm-GC / JS / Native | 依赖外部 GNU coreutils / OS 环境 | 内置 |

---

## 架构 / Architecture

```text
moon_natsort/
├── .github/workflows/
│   ├── stable_check.yml  # Ubuntu / Windows CI
│   ├── macos_manual.yml  # macOS 手动验证
│   └── moonbit_checks.yml  # 共享检查步骤
├── moon.mod              # 模块元数据（2026 新格式，MIT）
├── moon.pkg              # 根库包配置（零第三方依赖）
├── natsort.mbt           # 零拷贝切分 → 逐段比较 → 排序 API
├── edge_test.mbt, options_test.mbt, order_test.mbt  # 40 个补充回归测试
├── natsort_test.mbt      # 54 个黑盒单元测试（边界、选项、表格驱动、稳定性与序公理）
├── pkg.generated.mbti    # 自动生成的根包公开接口
├── cmd/main/
│   ├── moon.pkg          # CLI 包配置（supported_targets = "native+wasm"）
│   ├── cli.mbt           # 参数解析、帮助文案、BOM 剥离与行读取辅助
│   ├── main.mbt          # 异步 CLI 入口（标准输入与多文件按行读取排序）
│   ├── cli_wbtest.mbt    # 13 个 CLI 参数与异步流白盒测试
│   └── pkg.generated.mbti
├── CHANGELOG.md          # 变更日志
├── COMMIT_PLAN.md        # 分步提交与 Issue 计划
└── LICENSE               # MIT
```

## 路线图 / Roadmap

- [x] 核心比较 `compare` 与 `sorted` / `sort_in_place` / `sorted_by_key`
- [x] `ignore_case` 与 `descending` 选项及 `Options::new` 构造器
- [x] 零拷贝 `StringView` 切分与 `lexical_compare` 真字典序修复
- [x] 命令行工具：从标准输入或文件按行读取并自然排序（支持 `-r`、`-i`、`-ri`、`--help`、`--`、`-`、CRLF/BOM）
- [x] 107 个确定性单元测试（边界、超长数字、中文/Unicode/Emoji、表格驱动、稳定性、自反/反对称/传递性）
- [x] 中英双语 README、API 参考、`CHANGELOG.md` 与 GitHub Actions CI
- [ ] 发布到 mooncakes.io

## 开发与验证 / Development & Verification

```bash
moon fmt
moon check --deny-warn --target all
moon test --target all
moon info
```

> 提示 / Note: 在 Windows 本地运行 `--target native` 需要 MSVC C++ 生成工具（如 Visual Studio Build Tools 的 `cl.exe` 与 Windows SDK）；未安装时可先运行 `moon test --target wasm,wasm-gc,js`，推送至 GitHub 后 `stable_check.yml` 会在 Ubuntu 和 Windows（MSVC）上执行完整的 `--target all` 验证。

macOS 单独手动运行。在 [macOS manual checks](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/macos_manual.yml) 选择 Run workflow，选定分支并确认。该任务与 Ubuntu 和 Windows 共用检查步骤。

Pushes to main and pull requests run on Ubuntu and Windows. For macOS, select Actions → macOS manual checks → Run workflow and choose a branch.

## 复现与维护 / Reproduction and maintenance

库测试共 94 项，Wasm 与 native 另有 13 项 CLI 测试。JS 和 Wasm-GC 只运行库测试。测试中的 256 条交错记录用于验证相等键不会被重新排列。旧版仅含 ignore_case 的字面量可迁移到 `Options::new(ignore_case=true)`。
All backends run 94 library tests. Wasm and native also run 13 CLI tests. The stability regression interleaves 256 records. Use `Options::new(ignore_case=true)` to migrate older single-field literals.

[Changes](CHANGELOG.md) · [CI](https://github.com/taffynb66612-dev/moon_natsort/actions/workflows/stable_check.yml)

## 来源说明 / Attribution

参考范围仅限含数字文本的自然排序概念。开发、测试及文档使用了 Codex 和 Antigravity 辅助，两条开发分支有重叠工作。
Conceptual reference only — [SethMMorton/natsort](https://github.com/SethMMorton/natsort) ([MIT](https://github.com/SethMMorton/natsort/blob/main/LICENSE)). Codex and Antigravity assisted with code, tests and documentation on overlapping branches.


原创实现，排序规则参考了“自然排序”这一通用概念（例如 Python 社区常用的 `natsort` 思路），未复制任何第三方代码。

Original implementation inspired by the general concept of natural sorting; no third-party code is copied.

## 许可证 / License

[MIT](LICENSE) © 2026 taffynb66612-dev
