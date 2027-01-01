# 行数相同，整组未见 / Same size, missing folder

[在浏览器里实测](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?sample=rust) · [Try in English](https://taffynb66612-dev.github.io/moon_natsort/delivery.html?lang=en&sample=rust) · [原始目录 / Source tree](https://github.com/rust-lang/rust/tree/60bd449fba2f480ef5cb27cf3acc80dbcadc2b11/tests/ui)

**这些是公开路径。差异由我们在本地演示副本里模拟。** 上游清单未被修改。这个示例不表示 Rust 项目存在缺失、使用了本库或为本库背书。

**The input names are real. Only the local demo copy is damaged.** The upstream inventory is intact. This exercise does not imply that Rust uses or endorses this project.

## 自己查一遍 / Try it

1. 两边都有 **37,572** 行。对照配对数 **36,795**，点击“应交首处差异”回到第 **1,760** 行的 `async-await/argument-patterns.rs`。
2. 目录摘要只列一组 `async-await/`。777 个不同名称都未收到。点击实收侧的首处差异定位第 **36,796** 行，多出的副本从这里开始。
3. 点“修复演示副本”。保留原来的 36,795 行，用逐行报告里的缺失文件名替换多余的 777 份副本。重新核对应为 **37,572** 份齐全。点“撤销替换”或“重新模拟”再试一次。
4. 自己导入的内容只在本机处理。导出原始 JSON 可获得 `compare_manifests` 格式。目录区域的导出按钮则会同时保存 `report` 与 `missing_folders`。报告可能含私人路径，分享前请检查。

Open the sample or select **Rust · 37,572** in the [offline suite](https://taffynb66612-dev.github.io/moon_natsort/moon_natsort-offline.zip). Jump to the first highlighted row on either side. The colored tracks mark bins containing findings in input order. **Repair demo copy** replaces only the 777 surplus occurrences using the computed missing names. The other 36,795 rows stay at their original indices. The new order differs from the reference, but all copies now match. **Undo replace** restores the damaged example. The repair action never applies to your own files. The demo uses the browser's built-in gzip decoder.

## 输入与许可 / Provenance

- 固定版本 [rust-lang/rust 60bd449f](https://github.com/rust-lang/rust/commit/60bd449fba2f480ef5cb27cf3acc80dbcadc2b11) 的 `tests/ui`，仅收录 Git 树中的文件相对路径。共 37,572 个互异名称，未打包 Rust 源码、文件内容或测试结果。
- [source.json](source.json) 固定提交、仓库根、`tests` 与 `ui` 各级的对象标识。`paths.txt.gz` 解压后是按字典序排列的 UTF-8 清单，LF 换行，末尾一个 LF。长度 1,639,539 字节，SHA-256 为 `9ef29cfdba7516c8d69e7d7a5dbf23621107f6dd6eacde0d8f8256e39296e89c`。
- Copyright (c) The Rust Project Contributors. We include the upstream [MIT license](LICENSE-MIT) and [copyright notice](COPYRIGHT) for the path fixture, also bundled with the delivery page and offline suite. The MoonBit package does not ship this sample.

## 可复现验证 / Reproduce

在仓库根目录执行，要求安装 MoonBit、Python 3.10+，Native 还需要可用的编译器。第一条命令完全离线。第二条只请求 GitHub 提交和目录元数据，检查四级标识以及全部名称，不上传本机清单。

```sh
python3 -B verification/rust_ui/replay.py --target both
python3 -B verification/rust_ui/replay.py --target wasm --live
```

The browser filters out `async-await/` and appends copies of the first 777 remaining paths. The [independent replay](replay.py) reconstructs the edit by line range instead of by prefix. It checks every missing and duplicate name with its source line, the directory group and strict exits **1 → 0** on Wasm and Native. The [worker tests](../../scripts/test-delivery.mjs) check the actual embedded JS against the Wasm CLI, verify the unmodified rows and retest under folded, descending path order. No single elapsed-time threshold is used.

文件名核对无法发现同名内容损坏，不能替代校验值。了解[最短缺失目录算法及其限制](../numbered/FOLDERS.md)。真实任务的结果或困难可以[选择公开反馈](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=delivery-feedback.md)，请用虚构路径复现问题。
