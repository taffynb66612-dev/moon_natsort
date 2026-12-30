# 按编号核对公开文件名 / Sorting public filenames

这里使用两个公开仓库的文件名检验排序行为。两个项目没有参与本次测试，这些记录只说明数据来源。Only filenames were used. The projects below are data sources, with no claim of endorsement or adoption.

## 一键复查 / Replay

在本仓库根目录运行。需要 Python 3.9+、MoonBit 和对应的编译环境。默认使用已记录的编号和 Wasm，不读取网络。`--live` 额外访问 GitHub 公开树，遇到限流或不完整的树会报错。

Run from the repository root with Python 3.9+ and MoonBit. Offline mode uses the numeric fixtures. Live mode additionally compares them with two pinned GitHub trees. For Native use a supported compiler.

```sh
python3 verification/public_files/check.py
python3 verification/public_files/check.py --profile
python3 verification/public_files/check.py --target both --live
```

Windows 上若命令名为 `python`，用它代替 `python3`。Use `python` on Windows if needed.

加上 `--profile` 后，脚本还会在相同的 1,326 个 Go 文件名上[测试三种整串排序方法](../profile)。计时结果不影响测试通过与否。The optional profiler verifies complete results on the Go paths in lexical order. CI checks the output format and never imposes timing thresholds.

## 数据与预期 / Inputs and oracle

| 来源 / Source | 按文件名筛选 / Filename pattern | 路径数 / Paths | 字典序首个逆序行 / First inversion |
|---|---|---:|---:|
| [MoonBit 文档快照](https://github.com/moonbitlang/moonbit-docs/tree/3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965/next/sources/language/src/data/__snapshot__) | `enum_[0-9]+` | 4 | 2 |
| [Go 编译回归用例](https://github.com/golang/go/tree/7e6bb52768a80e5a21fb3d2f7ec7d33cd06131a5/test/fixedbugs) | `issue[0-9]+\.go` | 1,326 | 58 |

[检查脚本](check.py)只取上表目录内直接匹配的文件。仓库只保留 [MoonBit 编号](moonbit-docs.txt) 和 [Go 编号](go.txt)，没有复制外部源代码。前者按字典序为 `enum_11, enum_3, enum_6, enum_9`，按编号为 `enum_3, enum_6, enum_9, enum_11`。后者第 57、58 行的编号依次是 `12944`、`1304`，数值顺序在此处首次倒置。

只要前后缀固定且编号唯一，按整数值排序即可独立确定完整顺序。脚本先核对数量、唯一性和规范化输出的 SHA-256，随后对每组输入执行以下步骤。

1. 将路径按字典序送进 `cmd/main --path-aware --check`，核对首次乱序的行号、错误流和退出码 1。
2. 将实际排序的全部字节与整数顺序逐项比对，再检查正确输入会静默返回 0。
3. 为每个文件名添加独立的编号和备注，送进 [清单示例](../../examples/manifest/main.mbt)。通过新接口按第二列比较，逐行验证所有列，防止错配、漏行或重复。

The verifier reconstructs exact paths from numeric identifiers. Each selected directory has a constant prefix and suffix and unique numeric IDs. Sorting those IDs as Python integers gives an independent expected order. We check full CLI output, the first invalid line, exit codes and the full TSV records. Additional cases cover stable ties, extra columns, non-ASCII names, CRLF, no final newline and malformed rows. Timings are outside the scope of this test.

## 自己试一份清单 / Try a manifest

输入为无表头 UTF-8 文本。前两列是非空标识符和文件路径，列之间使用制表符，后续列原样保留。第二列按完整字符串自然排序，同名键保持原输入次序。示例会将所有行加载到内存。适合普通 TSV，不支持字段内嵌制表符、引号转义或跨行字段。

The example reads a headerless UTF-8 TSV from stdin. Use non-empty IDs and paths in the first two columns. It collects the entire input, sorts by the whole second field, preserves tied records and other fields, and writes LF-terminated lines. It does not parse quoted or multiline fields. Invalid records return 2 without partial output.

**Bash**

```bash
printf 'C\tep2/f10\tblue\nA\tep2/f2\tfirst\nB\tep2/f2\tsecond\nE\tep2/f1\tyellow\nD\tep2/f02\tgreen\n' | moon run examples/manifest --target wasm
```

**PowerShell**

```powershell
"C`tep2/f10`tblue", "A`tep2/f2`tfirst", "B`tep2/f2`tsecond", "E`tep2/f1`tyellow", "D`tep2/f02`tgreen" | moon run examples/manifest --target wasm
```

**输出 / Output**

```text
E	ep2/f1	yellow
A	ep2/f2	first
B	ep2/f2	second
D	ep2/f02	green
C	ep2/f10	blue
```

若结果与你的预期不同，可在[排序反馈](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=sorting-feedback.md)中提供最小脱敏样例。Please remove sensitive information before sharing examples.
