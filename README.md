# moon_natsort

**自然排序库：让 `file2` 排在 `file10` 前面。** 纯 MoonBit 实现，零第三方依赖。

**Natural sort order for strings with embedded numbers**, written in pure MoonBit with no third-party dependencies.

[MoonBit 线上开源黑客松 / Hackathon](https://moonbitlang.github.io/Hackathon2026/) · [Changelog](CHANGELOG.md) · [MIT](LICENSE)

## 命令行 / CLI

在仓库根目录运行。需要带有 core/async 的新版 MoonBit。Run from the repository root with a recent MoonBit SDK including core/async.

```sh
moon run cmd/main -- --help
printf 'file10\nfile2\nfile02\n' | moon run cmd/main
# file2
# file02
# file10

printf 'A2\na10\na2\n' > names.txt
moon run cmd/main --target native -- -ri names.txt
# a10
# A2
# a2

printf 'a3\n' | moon run cmd/main -- -i names.txt -
moon run cmd/main -- -- ./names.txt
```

PowerShell 下可用 / PowerShell equivalent

```powershell
'file10','file2','file02' | moon run cmd/main
```

| 参数 / Argument | 行为 / Behavior |
| --- | --- |
| `-r` | 降序，保留相等项的输入顺序 / Descending, stable on ties |
| `-i` | 忽略 ASCII 大小写，可合写 `-ri` / Fold ASCII case, combinable with -r |
| `-h`, `--help` | 打印帮助并退出 / Print help and exit |
| `--` | 停止解析选项，用于以短横线开头的文件名 / End options for dash-prefixed paths |
| `-` | 在此处读取标准输入，省略文件时默认读取 / Read stdin here, also the default without paths |

所有 UTF-8 输入在内存合并后统一排序。保留空行和重复行，接受 LF、CRLF 及末尾无换行的文件。读取失败返回 1，未知选项返回 2，错误写入 stderr。
UTF-8 inputs are combined in memory and sorted once. Blank lines and duplicates survive. LF, CRLF and unterminated final lines are accepted. Each output line ends in LF. Read errors exit 1 and unknown flags exit 2 with diagnostics on stderr.

文件及管道支持默认 Wasm 和 native。JS、Wasm-GC 可用库和 CLI 帮助。File and pipe I/O target Wasm (default) and native. The library and CLI help also support JS and Wasm-GC.

## 引用 / Import

本地开发时，在相邻的消费项目中将以下依赖并入 `moon.mod`。For local development, merge this dependency into the adjacent consumer's `moon.mod`.

```text
import {
  "taffynb66612-dev/moon_natsort@0.1.0",
}
```

在消费项目运行 `moon work init . ../moon_natsort`，已有工作区则用 `moon work use ../moon_natsort`。发布到 Mooncakes 后也可使用 `moon add taffynb66612-dev/moon_natsort`。
Run the workspace command above from the consumer, using `moon work use` for an existing workspace. The registry command applies only after publication.

在消费方 `moon.pkg` 导入 / Import in the consumer's `moon.pkg`

```text
import {
  "taffynb66612-dev/moon_natsort" @natsort,
}
pkgtype(kind: "executable")
```

```moonbit
///|
fn main {
  let files = ["File10", "file2", "file02"]
  let opts = @natsort.Options::{ ignore_case: true, descending: false }
  for name in @natsort.sorted(files, opts~) { println(name) }
  println(@natsort.compare("a2", "a10") < 0)
  @natsort.sort_in_place(files, opts={ ..opts, descending: true })
  println(files[0])
  let rows = [(1, "v10"), (2, "v2")]
  println(@natsort.sorted_by_key(rows, row => row.1)[0].0)
}
```

依次输出 / Output in order — `file2`, `file02`, `File10`, `true`, `File10`, `2`.

## API

| 签名 / Signature | 说明 / Behavior |
| --- | --- |
| `Options::default() -> Options` | `ignore_case : Bool` 和 `descending : Bool` 均为 false / Both flags default to false |
| `compare(a : String, b : String, opts? : Options) -> Int32` | 负、零、正分别表示在前、等价、在后 / Negative, zero, positive mean before, tied, after |
| `sorted(items : Array[String], opts? : Options) -> Array[String]` | 稳定排序副本 / Stable sorted copy |
| `sort_in_place(items : Array[String], opts? : Options) -> Unit` | 原地稳定排序 / Stable in-place sort |
| `sorted_by_key[T](items : Array[T], key : (T) -> String, opts? : Options) -> Array[T]` | 按字符串键稳定排序副本 / Stable copy ordered by a string key |

省略 `opts` 保持升序。旧版单字段字面量请改用 `{ ..@natsort.Options::default(), ignore_case: true }`。
Omitting `opts` keeps ascending order. For older one-field literals, spread the defaults as above. Descending swaps operands, including padding decisions, while preserving ties.

## 排序规则 / Ordering rules

1. 从左向右切分连续 ASCII 数字和其余文本。空串没有段，升序最先。Only ASCII `0–9` form numbers. Empty strings come first.
2. 逐段比较。数字与文本相遇时按原文比较首字符，标点也参与排序。Compare runs left to right. Mixed runs use text order.
3. 两个数字段先跳过前导零（全零保留一个零），再比有效位数，最后逐位比。无需转换成整数。Compare significant lengths then digits, without integer overflow.
4. 文本按 UTF-16 码元字典序比较。`ignore_case` 只折叠 ASCII 大小写。Text uses UTF-16 lexical order with optional ASCII case folding, without locale or Unicode normalization.
5. 公共段相等时，先结束的排前。段数也一致时，回看第一处零填充差异，零少的优先。Shorter sequences win before the first differing zero count breaks ties.
6. 比较结果相等时保留输入顺序。Equal keys retain input order.

每行左侧为普通字典序，右侧为自然升序。Each pair shows lexical vs natural order.

| Lexical | Natural | 原因 / Reason |
| --- | --- | --- |
| `file10 < file2` | `file2 < file10` | 数值 / value |
| `10 < 9` | `9 < 10` | 位数 / length |
| `00 < 000` | `00 < 000` | 全零 / zeros |
| `a01 < a1` | `a1 < a01` | 填充 / padding |
| `a01z < a1b` | `a1b < a01z` | 后缀优先 / suffix |
| `v1.10 < v1.2` | `v1.2 < v1.10` | 多段 / multiple runs |
| `a < a0` | `a < a0` | 前缀 / prefix |
| `2a < a2` | `2a < a2` | 混合 / mixed |
| `第12章 < 第3章` | `第3章 < 第12章` | 中文 / Chinese |
| `-10 < -2` | `-2 < -10` | 符号属于文本 / literal sign |

### 与 cli/sort -V 的区别 / Scope

`cli/sort -V` 面向命令行版本排序。本库提供可嵌入的比较器和记录键排序，点号、正负号和扩展名均按普通文本处理，不保证与版本排序工具逐项一致。
Use this library for reusable comparisons and record keys. Dots, signs and extensions are literal text. No SemVer precedence or exact compatibility with version-sort tools is implied.

## 开发 / Development

```sh
moon fmt && moon info
moon check --deny-warn && moon test --target all
```

四后端测试需要 Node.js 和系统编译器。测试覆盖 4096 位数字、256 条交错记录，以及四种选项下的反对称性和传递性。
Install Node.js and a native compiler for all four targets. Tests cover 4096-digit runs, 256 interleaved records and order laws under all four option combinations.

## 来源说明 / Attribution

原创实现，排序规则参考了“自然排序”这一通用概念（例如 Python 社区常用的 `natsort` 思路），未复制任何第三方代码。
Original implementation inspired by the general idea of natural sorting; no third-party code is copied.

## 许可证 / License

[MIT](LICENSE) © 2026 taffynb66612-dev
