# 找到整组未见的目录 / Finding absent folders

两份交付清单都有五行。应交的 `ep2/clip1.exr` 和 `ep2/clip2.exr` 都没出现，多出一个 `ep1/clip2.exr` 的副本和清单外的 `notes.txt`。逐行报告能指出四处差异，目录提示把两条漏交归到 `ep2/`，可回到应交清单的第 3 行。

```sh
moon run cmd/main --target wasm -- --against examples/expected-delivery.txt --folders examples/received.txt
```

```json
[{"path":"ep2/","missing_rows":2,"distinct_names":2,"first_line":3}]
```

Above is only `missing_folders`. The command also returns `report` with the unchanged [row-level findings](../../manifest.mbt). An extra `ep2/notes.txt` on the received side would suppress the directory hint, while both missing rows would remain. The tool reasons only about the two lists, never about physical deletion, content or paths on disk.

## 哪些行可以归组 / Semantics

- 使用与配对相同的规范化。`-i` 只折叠 ASCII 大小写，`--path-aware` 才把反斜杠视同正斜杠，补零和空格始终有意义。显示第一次出现的原始拼写和行号。`-r` 只影响排序。
- 只用相对文件名生成目录提示。跳过以斜杠、反斜杠或盘符开头的名称，以及含空段、`.` 或 `..` 的路径。实交里的意外文件，甚至以 `ep2/` 开头的格式异常行，也会排除该前缀。不会擅自解析相对路径。
- 目录下至少缺两个不同的有效名称才显示。同一名称的副本计入行数。各组互不重叠，空结果仍须查看 `report.clean`。

The summary covers valid relative filenames only. It treats ambiguity conservatively. Any literal received prefix, even on a malformed entry, can disprove absence. Two identical copies count as two rows but one distinct name. Singleton omissions and malformed names still have line-level evidence. There is no synthetic “everything missing” group at the root.

## 为什么只看相邻项就够了 / Why two sweeps work

[实现](../../folders.mbt)对缺交行另建字典序索引，原始报告仍按自然序显示。MoonBit 的 `String::compare` 先比较长度，不保证相同前缀相邻，因此这里显式调用 `lexical_compare`。设 `L(a,b)` 为两个规范化行首部相同的 UTF-16 码元数。

1. 每条实交行在缺交索引里二分查找。命中时记完整长度，未命中时只更新左右邻居，保存见过的最大 `L`。
2. 同一前缀的所有字符串在字典序中是连续区间。从左到右扫描，把上一行的覆盖长度截到相邻两行的 `L`，再和原值取大。反向再做一遍。
3. 对每个缺交行，已覆盖长度以外的第一个斜杠，恰好结束最短的未见目录。向后合并共享此前缀的行，按不同文件名计数，最后对可显示的目录做自然排序。

For sorted strings `x ≤ y ≤ z`, all values sharing a prefix form a contiguous interval, so `L(x,z) = min(L(x,y), L(y,z))`. An incoming string to the left of a query can therefore contribute its exact overlap through the adjacent entry nearest its insertion point. Repeated minima along the interval give the same overlap as a direct comparison. The maximum over all incoming strings commutes with capping by a fixed edge length. One sweep collects all evidence from the left. The reverse sweep adds evidence from the right. Reusing the first sweep cannot overstate a prefix, since every transfer preserves a prefix witnessed by at least one input. Equal keys have full-length edges, so one exact hit covers the entire run.

The first slash beyond that maximum ends the shortest absent directory. Every string in this directory shares the same witnessed ancestors and no string under the directory was received. The entire interval may be consumed at once. Only slash boundaries are used to slice the original text. Case folding and slash conversion preserve offsets, including next to surrogate pairs.

## 开销和复核 / Cost and checks

设 `m` 为可归组的漏交行数、`a` 为实收行数、`g` 为输出目录数。除了既有逐行核对和字符串处理，排序和二分需要 `O(m log m + a log(m+1))` 次字典序比较，双向扫描为 `O(m)`，结果排序为 `O(g log g)` 次自然比较。单次比较仍取决于字符串长度。除规范化后的键与返回结果外，额外索引空间为 `O(m)`。无需按路径深度递归，也不为每级目录保存字符串。缺交不足两行时直接返回。

This trades binary searches for a bound on index size independent of directory depth. The extra index holds only missing rows, adjacent overlap lengths and covered lengths. A normalized received key is transient. There is no second sorted copy of the received list. Natural ordering is used for the final hints only.

```sh
moon test folders_wbtest.mbt --target all
moon test folders_test.mbt --target all
python3 -B verification/numbered/folders.py --target both
```

[白盒穷举](../../folders_wbtest.mbt)在八个短字符串的所有 256 × 256 组子集间，逐项比较覆盖长度与直接枚举的结果。[黑盒测试](../../folders_test.mbt)覆盖一万层目录和原始行号。[独立 Python 对照](folders.py)逐条扫描实交前缀，核对 Wasm 与 Native 的八种选项组合、完整 JSON 和退出码。穷举只覆盖有限输入，不能替代上述推理。

## 测试能识别什么错误 / Fault injection

```sh
python3 -B verification/numbered/folder_mutations.py
```

[复核程序](folder_mutations.py)先在临时副本中运行目录测试，再每次只改动一条算法规则。下表记录原始 14 项 Wasm 测试的结果。源码恢复后 14 项全部重新通过。每次在独立的原始内容上做替换，程序不会写入工作树。

| 故意引入的错误 / Injected fault | 触发失败的测试 / Tests that failed |
| --- | ---: |
| 漏掉从右向左的扫描 / Omit the reverse sweep | 7 |
| 漏掉从左向右的扫描 / Omit the forward sweep | 3 |
| 不用相邻公共前缀约束传播长度 / Ignore the edge cap | 2 |
| 把分隔符前的同名片段算进目录 / Include the boundary | 1 |
| 使用默认长度优先顺序 / Use shortlex order | 3 |
| 把同名副本算成不同名称 / Count copies as distinct | 1 |
| 把原始首行写成末行 / Take the latest line | 9 |

CI checks the clean code, all seven single changes and the restored code. Each variant must compile, run the full selection and trigger an assertion. A build failure or timeout fails this check. The table reports the original results, not fixed failure-count thresholds. These are targeted regression checks, not a guarantee against every possible defect.
