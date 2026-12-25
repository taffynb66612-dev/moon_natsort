# moon_natsort

**自然排序库：让 `file2` 排在 `file10` 前面。** 纯 MoonBit 实现，零第三方依赖。

**Natural sort order for strings with embedded numbers**, written in pure MoonBit with no third-party dependencies.

> 状态 / Status: 🚧 起步阶段（starter）。核心比较与排序 API 已可用并通过测试；命令行工具、更多选项与完整测试集按 [COMMIT_PLAN.md](COMMIT_PLAN.md) 持续开发。
> The core compare/sort API works and is tested. The CLI, extra options and the full test suite are being built step by step (see COMMIT_PLAN.md).

参赛项目 / Hackathon entry: [MoonBit 线上开源黑客松 2026–2027](https://moonbitlang.github.io/Hackathon2026/)

## 为什么需要它 / Why

普通字符串排序按字符逐个比较，所以 `"file10"` 会排在 `"file2"` 前面，文件列表、章节号、版本号、日志编号看起来就“乱序”了。自然排序把连续数字当作一个数值来比较：

Ordinary string sorting compares character by character, so `"file10"` comes before `"file2"`. Natural sorting compares runs of digits by their numeric value:

| 普通排序 / Lexical | 自然排序 / Natural |
| --- | --- |
| file02.txt | file1.txt |
| file1.txt | file2.txt |
| file10.txt | file02.txt |
| file2.txt | file10.txt |

在 mooncakes.io 上检索（2026-12-25，共 4,786 个模块）没有找到专门的自然排序库；`cli/sort -V` 提供的是命令行版本号排序，不是可复用的库 API。

## 安装 / Install

```bash
moon add taffynb66612-dev/moon_natsort
```

在使用方的 `moon.pkg` 中导入 / Import it in your `moon.pkg`:

```text
import {
  "taffynb66612-dev/moon_natsort" @natsort,
}
```

## 用法 / Usage

```moonbit
let files = ["file10.txt", "file2.txt", "file1.txt", "file02.txt"]
let ordered = @natsort.sorted(files)
// => ["file1.txt", "file2.txt", "file02.txt", "file10.txt"]

let ci : @natsort.Options = { ..@natsort.Options::default(), ignore_case: true }
let ignore_case = @natsort.compare("File2", "file10", opts=ci) < 0
// => true
```

运行自带示例 / Run the bundled demo:

```bash
moon run cmd/main
# img3.png
# img12.png
# file1.txt
# file2.txt
# file10.txt
```

## API

| 函数 / Function | 说明 / Description |
| --- | --- |
| `compare(a, b, opts?) -> Int` | 自然顺序比较，返回负数 / 0 / 正数。Compare in natural order. |
| `sorted(items, opts?) -> Array[String]` | 返回排序后的新数组，不修改原数组，稳定排序。Sorted copy, stable. |
| `sort_in_place(items, opts?)` | 原地稳定排序。Stable in-place sort. |
| `sorted_by_key(items, key, opts?)` | 按字符串键对任意类型数组排序。Sort any array by a string key. |
| `Options::{ ignore_case }` | 是否忽略 ASCII 大小写。Ignore ASCII case. |

## 排序规则 / Ordering rules

1. 从左向右切分连续 ASCII 数字和其余文本。空串没有段，升序最先。Only ASCII `0–9` form numbers. Empty strings come first.
2. 逐段比较。数字与文本相遇时按原文比较首字符，标点也参与排序。Compare runs left to right. Mixed runs use text order.
3. 两个数字段先跳过前导零（全零保留一个零），再比有效位数，最后逐位比。无需转换成整数。Compare significant lengths then digits, without integer overflow.
4. 文本按 MoonBit 字符串顺序比较。`ignore_case` 只折叠 ASCII 大小写。Text uses string order with optional ASCII case folding, without locale or Unicode normalization.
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

## 架构 / Architecture

```text
moon_natsort/
├── moon.mod              # 模块元数据（MIT）
├── moon.pkg              # 根库包
├── natsort.mbt           # 切分 → 逐段比较 → 排序 API
├── natsort_test.mbt      # 黑盒单元测试
├── cmd/main/             # 示例 / 未来的命令行工具
├── COMMIT_PLAN.md        # 分步提交与 Issue 计划
└── LICENSE               # MIT
```

## 路线图 / Roadmap

- [x] 核心比较 `compare` 与 `sorted` / `sort_in_place` / `sorted_by_key`
- [x] `ignore_case` 选项
- [ ] 更多选项：逆序、前导零策略
- [ ] 命令行工具：从标准输入或文件读取，按行自然排序（支持 `-r`、`-i`）
- [ ] 50+ 确定性单元测试（边界、超长数字、Unicode 文本、稳定性、反对称性）
- [ ] 发布到 mooncakes.io

## 开发 / Development

```bash
moon check --deny-warn
moon test --target all
moon fmt
moon info
```

## 来源说明 / Attribution

原创实现，排序规则参考了“自然排序”这一通用概念（例如 Python 社区常用的 `natsort` 思路），未复制任何第三方代码。
Original implementation inspired by the general idea of natural sorting; no third-party code is copied.

## 许可证 / License

[MIT](LICENSE) © 2026 taffynb66612-dev
