# 一个编号如何落在正确的位置 / Proving a slot

取 4 个编号 7、8、9、10，每个编号 5 个附件。取余得到行号 3、0、1、2。要让 7 排第一，从第 15 个槽（从零计）切开，交换左右两块。编号 8 的第 2 列从位置 2 变成 7。这里能否越界、是否会混淆两个编号、降序是否仍然成立，都能交给机器检查。

Let `h` be the number of rows and `k` the number of distinct, already ranked tails. The first ID in the requested direction fixes a cut. After rotation, the slot is exactly `distance_from_first × k + column` in either direction. Holes are allowed. See the [algorithm and its admission checks](../scale/README.md) and [production source](../../grid.mbt).

## 复现 / Replay

使用带 `moonc-prove` 和两套证明前导库的 MoonBit 工具链（验证版本 `moonc 1.0.0-rc3+59b6157b9`）、Python 3 和 [Z3 4.15.3](https://github.com/Z3Prover/z3/releases/tag/z3-4.15.3)。把解压后的 `bin` 加入 PATH。在仓库根目录执行，Windows 可用 `python` 替换 `python3`。

```sh
moon version --all
z3 -version
python3 -B verification/placement/verify.py
```

The [Linux CI step](../../.github/workflows/moonbit_checks.yml) pins and verifies the solver archive. The script runs offline, uses temporary packages and needs no registry login. It invokes the MoonBit compiler's two proof stages separately with relative output paths, including under Windows user directories containing Chinese characters. It parses the generated WhyML and JSON reports. [MoonBit verification reference](https://docs.moonbitlang.com/en/stable/language/verification.html).

## 验证边界 / Scope

| 检查 / Check | 能说明什么 / Result |
| --- | --- |
| [生产函数 / Contracts](contracts.mbt.in) | `verify.py` 从 `grid.mbt` 提取 `grid_row` 和 `rotated_slot` 的签名与函数体，只添加可见性和契约。两套模型都使用同一实现。The harness also checks the call-site formulas for drift. |
| [数学整数 / Order](order.mbt.in) | 编号差小于行数时至多跨过一次余数边界。两种方向都得到准确位置，行列次序严格单调。三次区间翻转的下标变换等于旋转。Checks rank, strict order and the three-reversal identity over mathematical integers. |
| [有界整数 / Bounds](machine.mbt.in) | 从 `4096 ≤ n ≤ 2147483647`、`5 ≤ k ≤ 32`、`n % k == 0`、合法列号和 1–9 位非负编号出发，检查乘法、加法、减法和取余的安全性。另检查右向填回副本时单步读写位置和剩余空间不变量。Checks machine arithmetic, including one step of the backfill given its invariant. |
| [反例 / Negative control](witness.mbt.in) | 仅在临时目录把 `height − 1 − row` 改为 `height − row`。对高度的整数倍编号，另一个正向证明表明错误版本在降序下恰好返回高度。Wasm 运行时还会复现 128 行、32 列、编号 0 的错误下标 4096，正确值为 4064。 |

[副本循环](../../grid.mbt)同样从实际代码提取，两套模型都使用 `link_copies` 的循环体。数学模型额外接收一份只读的旋转后槽号，空位为 −1。这份数组只用来陈述规格，不进入正式程序。对每个槽，表头既属于该槽又不早于任何已处理副本。每个前驱若存在，必须是同一槽的更早副本，且不能早于其他候选前驱。因此它正好是最近的那一份。另一个 Wasm 反例把前驱写成 −1，即使表头一样、下标都合法，中间的连接仍会丢失。

The mathematical model checks that every head names the latest record for its cell and every link selects the immediately preceding record for that cell. The machine model checks the same executable loop for safe indexing and strictly decreasing links, plus the offset mapping and a single backward expansion step. The machine link model needs no reference array. The reverse list is read newest first and written from right to left.

[新后缀合并](merge.mbt.in)有三项检查。第一项直接提取二分循环，将比较表达式抽象成 `mid < boundary`，假设已排序前缀存在一个分界点。对每个合法分界点检查返回值和下标。第二项把移动对象抽象为整数标签，独立快照只用于证明，实际读写语句和遍历方向直接取自生产代码。检查整个右移区间与原值逐一对应，未读前缀和已完成后缀保持原值。第三项检查插入点与下一轮的剩余空间。故意把移动方向改反时，Wasm 实测会把 `[1, 2, 3, -1]` 变成 `[1, 1, 1, 1]`。

The binary search assumes a monotone comparator boundary. The shift proof uses integer tags and a logical snapshot to model data movement. It proves preservation of each moved value even when source and destination overlap. The model does not prove comparator monotonicity, alias classification or the complete outer merge.

[早期重复项的计数与写入](counts.mbt.in)用一份独立的前缀和作为规格。提取实际的 `cell_starts` 循环，证明起始位置与规格逐项相等，扫描范围之外的值保持原样。另提取 `next_position`，验证一次写入的下标等于起点加已放入的份数，只有对应游标前进一位。故意让游标停在原处，会把两条记录放到同一位置。

For a given set of nonnegative counts with bounded prefix sums, both models check each offset, the untouched range and the returned end. A separate contract checks a single cursor advance when a record is due. These claims assume correct widths and membership. The independent enumeration checks the combined routine.

[补齐同一编号的空位](vacancies.mbt.in)使用整数标签代替文件名，0 表示原来的空字符串。验证器从正式实现读取两个循环。查找必须返回区间内第一个空位，整行已满则恰好返回右端点。撤回操作假设只有日志中的位置改变过，且原来都为空。检查完成后，数组的每个位置都必须和试填前一致。可执行反例把搜索起点向右错移一格，让同序的第一份附件错过更靠前的空位。

The vacancy search and rollback use the production loops with integer occupancy tags. The rollback theorem assumes a valid log of originally vacant slots and compares every output position to a snapshot. The proof does not establish the caller’s log invariant. The tests cover logging, stable ordering within the repaired block and fallback after a late rejection.

[九位编号](digits.mbt.in)从 `partition.mbt` 提取实际累加循环。模型输入从 `start` 到末尾恰好是 ASCII 数字段。它将 UTF-16 单元表示为 48–57 的整数，只检查返回值中的数值部分。每步给出已读位数对应的上界，第十位必须在乘法前退出。把限制改为十位后，输入 `1000000000` 会越过编号上界。程序另外测试前缀、结束位置、非 ASCII 字符和超长数字的回退。

The digit model checks a nonempty run of known ASCII digits. It proves the nine-digit admission bound and safety of the accumulation, including rejection of every longer run. It assumes the run boundaries. Production tests cover where the run starts and ends and when the general comparison is needed.

两组正向验证分别有 20 和 18 个函数目标，后者含一个专门证明错误上界的对照。任何未完成的正向目标都会使脚本失败。错误版本必须无法通过原契约。求解超时本身不能证明错，独立的越界定理和运行时反例都必须通过。

The proof assumes the admitted bounds and a valid column rank. It does not verify string parsing, sampling, the surrounding scatter and expansion loops, end-to-end duplicate stability or the whole library. The text checks on call sites detect changes but do not prove semantics. The negative control must fail the original contract. An inconclusive solver result alone cannot establish a bug. A separate positive theorem and a compiled witness establish the violation.

## 从数学到真实输入 / Checking the implementation

[MoonBit 白盒测试](../../grid_wbtest.mbt)用不同标签穷举 15,625 种小规模分配与切分组合，检查小表副本顺序。再遍历所有能发生切换的时机与切分点，额外核对 25,600 种带标签输出。另外两轮各有 38,880 种五行组合。一轮用整数分组核对含新后缀的合并，一轮用独立身份标签核对每个槽的写入顺序。局部修复再穷举 2,048 种组合，核对两种方向下的同序拼写。独立的 [BigInt 模型](../../scripts/test-order-model.mjs) 用正则切段，比对实际编译出来的网页引擎。覆盖 3,497,520 次两两比较和 3,192 次整表输出，共 11,155,320 行次，包含重复模式和不同选项下的同一输入。

The six deterministic seeds exercise 0 and 999,999,999, leading zeros, Unicode, long tails, slash variants, stable ties and both sides of the small-table transition, high repetition, unseen spellings, interleaved aliases, recurring replacements in 5-, 12- and 32-column groups and late rejections. Projection cases include displaced UTF-16 units, a dictionary without a separating position and different lengths. The counts refer to executions across modes. Run from the repository root with Node.js.

```sh
moon test --target all
node scripts/build-web.mjs
node scripts/test-order-model.mjs
```
