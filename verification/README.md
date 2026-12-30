# 自然排序交叉验证 / Cross-checking natural order

同一批输入由四个实现独立排序。**16 组，每个实现 1,085 行，9 组完全一致，7 组存在已记录的规则差异。** 每组都核对行数和每行内容。仅比较默认升序，未启用路径、大小写折叠或小数模式。

Four implementations sorted the same UTF-8 lists in ascending order. Of 16 cases (1,085 rows per implementation), nine agreed and seven exposed differences in ordering rules. Each output is checked line by line. Directory separators are ordinary characters in this comparison.

## 实测条件 / Baseline

2026-12-30 · Windows · MoonBit `moonc v1.0.0-rc3+59b6157b9` · Python 3.14.7

| 结果列 / Column | 调用方式 / Invocation |
| --- | --- |
| moon_natsort | This checkout's `cmd/main`, Wasm release, stdin without flags |
| Python | [natsort 8.4.0](https://pypi.org/project/natsort/8.4.0/) · `natsorted(rows)`, no optional extras |
| GNU | [GNU coreutils](https://www.gnu.org/software/coreutils/manual/html_node/Version-sort-overview.html) 9.0 · `LC_ALL=C sort -V` (Git for Windows) |
| LIQ | [LIQWQ0318/natsort 0.1.0](https://mooncakes.io/docs/LIQWQ0318/natsort@0.1.0) · [public API](https://github.com/LIQWQ0318/natsort/blob/809a1178e1ab9f49e800406f3d81429293ddfd20/src/pkg.generated.mbti) · Wasm release, default `sort` |

## 复跑 / Reproduce

**离线回归 / Offline replay** — 在仓库根目录使用 MoonBit 和 Python 3.9+。只执行本项目 CLI，不安装外部软件包。矩阵中的外部结果来自上面的实测，重放时不会重新运行外部实现。

From the repository root, build and check just our CLI against the recorded ordering matrix. This mode needs only MoonBit and stock Python 3.9+.

```sh
python3 verification/crosscheck.py
```

**四方实测 / Live run** — 在仓库外创建独立 Python 环境。首次运行需要联网获取验证工具，MoonBit 消费项目会自动建在临时目录中。对照使用的包不会加入本库的依赖。

Run all four implementations from a clean virtual environment. Initial downloads need network access. The script creates a temporary MoonBit module with an exact reference version. Other GNU releases print their version and a notice, then face the same assertions.

```sh
# POSIX, with GNU sort on PATH
python3 -m venv /tmp/moon-natsort-check
/tmp/moon-natsort-check/bin/python -m pip install natsort==8.4.0
/tmp/moon-natsort-check/bin/python verification/crosscheck.py --live
```

```powershell
# PowerShell, with GNU sort from Git for Windows
$venv = Join-Path $env:TEMP 'moon-natsort-check'
python -m venv $venv
$py = Join-Path $venv 'Scripts\python.exe'
& $py -m pip install natsort==8.4.0
& $py verification/crosscheck.py --live --gnu-sort 'C:\Program Files\Git\usr\bin\sort.exe'
```

可用 `--gnu-sort gsort` 选择其他命令名。任一实现偏离记录时脚本会报出首个不同的位置并以非零状态退出，不会自动改写基准。

Use `--gnu-sort gsort` if needed. A mismatch fails the run at the first differing row. No reference is overwritten.

## 结果 / Results

共同顺序覆盖图片、版本、目录、中文章节、日志、零、超长整数、多段编号和 1,024 条混合路径。最后一组按两层整数序号独立生成期望顺序，再用固定置换打乱输入。

The nine shared cases cover photos, version labels, paths, chapters, logs, zero, long integers, mixed digit runs and a 1,024-row catalog. Catalog ranks come directly from nested numeric loops over 32 episodes and 32 shots.

下表的数字代表输入行号，从 1 开始。比如 `4213` 表示第 4、2、1、3 行依次输出。完整输入和断言在 [crosscheck.py](crosscheck.py)。

Digits denote one-based input positions. For example, `4213` means rows 4, 2, 1, 3 in that order.

| Case | 输入顺序 / Input | moon_natsort | Python | GNU | LIQ |
| --- | --- | --- | --- | --- | --- |
| padding | `a02 a2 a002 a1` | 4213 | 4123 | 4312 | 4312 |
| suffix | `s1z s01a s1b s01c` | 2341 | 2341 | 2341 | 2431 |
| tilde | `v1 v1~rc2 v1~rc10 v2` | 1234 | 1234 | 2314 | 1234 |
| leading-dot | `a2 .b1 !a .a10` | 3421 | 3421 | 4213 | 3421 |
| digit-band | `2 ! a 10 -` | 25143 | 14253 | 14325 | 25143 |
| non-ascii | `item２ item10 item3` | 321 | 132 | 321 | 321 |
| utf16 | `x<U+E000> x😀 x中` | 321 | 312 | 312 | 312 |

- 前导零只在其余部分相同时决胜，所以这里 `s01a` 排在 `s1b` 前，`a2` 排在 `a02` 前。We defer padding until all other comparisons tie.
- 我们把 `~` 和开头的点当作普通字符。GNU 版本排序对两者有特殊规则。Our comparator treats tilde and leading dots literally.
- 我们只把 ASCII 数字作为数字段，并保持数字相对标点和字母的位置。Only ASCII digits form numeric runs, in their usual band between punctuation such as `!` and letters.
- 文本按 UTF-16 码元比较。最后一组中表情符号的高代理码元小于 U+E000。Text follows UTF-16 order, so the emoji's first code unit precedes U+E000.

这些样本记录语义边界，不代表所有输入的兼容比例或运行速度。This targeted sample measures ordering behavior only.
