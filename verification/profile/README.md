# 该选哪种排序方法？ / Choosing a sort strategy

这个小工具从标准输入读一份 UTF-8 清单，每行一个文件名。它在本机核对三种整串排序的结果，只输出行数和耗时。可以先试随附数据，再换自己的清单。无需把真实文件名贴到 Issue。

This program reads one UTF-8 key per line from stdin and measures whole-string natural order locally. It prints only the row count and durations. It does not open the named files, upload inputs or save a report. There is no path normalization.

## 跑自己的清单 / Try your own list

在仓库根目录执行。将 `examples/assets.txt` 换成自己的文件名清单。至少两行。小样例适合检查命令，更可靠的计时需要有代表性的数据。

Run from the repository root. Substitute a representative list with at least two lines. The small sample demonstrates usage only.

**PowerShell 7**

```powershell
Get-Content -LiteralPath examples/assets.txt -Encoding utf8 | moon run verification/profile --target wasm --release
```

**Bash**

```sh
moon run verification/profile --target wasm --release < examples/assets.txt
```

换成 `--target native` 可测试本机编译版本。添加 `-- --raw` 查看 12 轮原始数据。默认每列显示 12 轮的中位数，单位为毫秒。空行作为空键保留，首行 UTF-8 BOM 会去除。所有记录和临时排序键存放在内存中。

Use `--target native` with a supported compiler. Add `-- --raw` to see the twelve observations per strategy. By default each column shows the median in milliseconds. Empty lines count as empty keys. A leading UTF-8 BOM is removed. The input and temporary sort keys must fit in memory.

| 列 / Column | 比较方法 / Method |
|---|---|
| `rows` | 输入行数 / Number of input records |
| `direct_ms` | `sorted_by_key` 直接比较原串 / Compare the original strings |
| `cached_ms` | `sorted_by_cached_key` 每行预解析一次 / Parse each key once |
| `shared_ms` | `sorted_by_key_with_shared_prefix` 仅跳过经核实的完整相同段 / Skip verified common runs |

含准备排序键、稳定排序和分配结果的开销。读入、首次生成对照顺序、计时后的逐行检查和打印结果不计入时间。三轮预热后，六种执行顺序各测两遍。对照使用原始比较器，额外核对原行号，防止重复键错位。若出现差异，退出码为 1 且不输出计时表。非法参数或少于两行时返回 2。

The timer covers key preparation, stable sorting and result allocation. It excludes reading, reference construction, validation and reporting. Three warm-up rounds precede two cycles of all six execution orders. Each output including original row indices must equal the direct result. Mismatches exit with 1 before printing timings. Invalid arguments or fewer than two rows exit with 2.

## 公开文件名实测 / Public filename measurements

```sh
python3 verification/public_files/check.py --target both --profile
```

Windows 可改用 `python`。这条命令先按整数编号独立核对已记录的[公开文件名](../public_files)，再对 1,326 个 Go 回归用例的路径按字典序输入计时。固定路径开头为 `test/fixedbugs/issue`。在 `issue10047.go` 和 `issue22904.go` 之间，首次不同的位置正好是数字段的开始。旧版会错过此前的完整文本段。新版在两个样本均已换段时才允许在此切开，并继续逐行核实。

The command checks filenames against independent numeric ranks and profiles all 1,326 Go paths in lexical input order. The public names are test data. No project endorsement or adoption is implied. The first differing digit can be a safe cut when it starts a new run in both keys. Every row is still checked individually.

下表为 2026-12-30 在 Windows x64、i7-14650HX、MoonBit `v1.0.0-rc3+59b6157b9`、Native 经 Zig 编译的本地观察。每种后端、输入顺序和修订分别使用 4 个进程，每个进程预热后测 12 轮，交替运行新旧版本。每格取 48 次排序的中位数，单位为毫秒。旧版指将同一计时工具复制到 [cafb293](https://github.com/taffynb66612-dev/moon_natsort/tree/cafb293cab5808bd901cc29069038e3ae58f04de) 后测得的前缀方法。另三列用当前源码。在按编号升序排列的数组上取下标 `(7919 * i + 37) % 1326` 得到固定打乱输入。

Medians in milliseconds from four separate processes per revision, each with twelve measured rounds. Runs alternated between revisions. The previous column uses the same profiler with the earlier shared-prefix implementation. The other columns use this checkout. The permutation uses the zero-based index above on numeric order.

| 后端 / Target | 输入 / Input | 直接 / Direct | 缓存 / Cached | 旧前缀 / Previous | 新前缀 / Shared |
|---|---|---:|---:|---:|---:|
| Wasm | 字典序 / Lexical | 7.55 | 2.16 | 2.25 | 2.04 |
| Wasm | 打乱 / Permuted | 10.94 | 4.80 | 3.46 | 3.23 |
| Wasm | 已有序 / Ordered | 0.93 | 1.30 | 1.59 | 1.43 |
| Native | 字典序 / Lexical | 4.55 | 2.27 | 2.25 | 1.69 |
| Native | 打乱 / Permuted | 5.07 | 2.48 | 2.60 | 1.83 |
| Native | 已有序 / Ordered | 0.71 | 1.62 | 1.78 | 1.37 |

Native 的字典序输入上，前缀方法中位耗时比旧实现少约四分之一。已有序时两个后端的直接排序都更快。Wasm 各进程的耗时波动较大，单次运行或小差距不适合用来断言优劣。CI 不以速度快慢作为通过条件。测量多层目录、提取字段及额外内存的开销，请看[另一组基准](../prefix_bench)。

On this Native run the new shared method took about a quarter less time on lexical input. Direct comparison won on already ordered data on both targets. Wasm timings varied considerably between processes. Repeat on your own workload before drawing conclusions. CI checks the results and report structure without enforcing speed thresholds.
