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
| file1.txt | file1.txt |
| file10.txt | file2.txt |
| file2.txt | file02.txt |
| file02.txt | file10.txt |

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

let ci : @natsort.Options = { ignore_case: true }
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

`moon_natsort` 对任意两个字符串 `a` 和 `b` 定义了一个**确定性、满足严格弱序公理（自反、反对称、传递）**的自然排序规则：

`moon_natsort` defines a deterministic **strict weak ordering** (reflexive, antisymmetric, and transitive) for any two strings `a` and `b`:

1. **交替切分段 / Chunk splitting**：将字符串按 ASCII 数字（`0`–`9`）与非数字字符切分为交替的片段（chunks）。空字符串切分结果为空列表 `[]`，排在任意非空字符串之前。非 ASCII 数字（如全角 `０`–`９`、中文数字 `一二三`）属于文本段。
2. **逐段比较 / Pairwise chunk comparison**：从左到右依次比较对应位置的片段：
   - **数字段 vs 数字段**：去掉前导 `'0'`（至少保留一位，例如 `"000"` → `"0"`，`"007"` → `"7"`）后，先比较有效位数长度，长度相同再按字符比较。不转换为固定位宽整数，因此任意超长数字（远超 64 位）均可精确比较，永不溢出。
   - **文本段 vs 文本段**：默认按 MoonBit 字符串顺序（UTF-16 码元字典序）比较；开启 `ignore_case` 时按 ASCII 大小写不敏感顺序比较（仅折叠 `A`–`Z` → `a`–`z`，不影响非 ASCII 字符）。
   - **数字段 vs 文本段**：按文本顺序比较首字符；由于 ASCII `'0'`–`'9'`（48–57）严格位于 `'/'`（47）与 `':'`（58）之间，所有以 `< '0'` 符号（如空格、`!`、`-`、`.`）开头的文本段排在数字段前，所有以 `> '9'` 字符（如字母、下划线、中文）开头的文本段排在数字段后。
3. **段数前缀规则 / Fewer chunks first**：若公共前缀的所有片段在主序上均相等，片段数更少的字符串排在前面（例如 `"a"` < `"a0"`，`"v1.2"` < `"v1.2.0"`）。
4. **前导零决胜 / Leading-zero tie-breaker**：若主序和段数都相同，取首个前导零数量不同的数字段，前导零更少的排在前面（例如 `"1"` < `"01"` < `"001"`，`"0"` < `"00"`）。前导零**绝不影响数值大小**，仅在数值完全相等时用于打破平局。
5. **平局与稳定性 / Ties & stability**：若上述规则仍相等（例如开启 `ignore_case` 时的 `"File1"` 与 `"file1"`），`compare` 返回 `0`，排序函数保证**稳定排序**，保留原始相对顺序。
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
| 标点与字母次序 / Punctuation order | 标准码元顺序，满足严格弱序（反对称、传递） | 字母优先于非字母符号，部分边界受 locale 影响 | 标准码元顺序 |
| 跨平台与依赖 / Targets & deps | 零第三方依赖，支持 Wasm / Wasm-GC / JS / Native | 依赖外部 GNU coreutils / OS 环境 | 内置 |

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
