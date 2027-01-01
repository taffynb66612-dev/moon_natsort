# 同一批文件，三种顺序 / Replaying a file browser

[试用文件列表示例](../../examples/file_browser) · [输入与许可证](../rust_ui) · [结果及顺序指纹](expected.json)

文件管理器通常只排当前目录的直接子项。这里从固定版本 Rust `tests/ui` 的 37,572 条公开文件路径还原 1,072 个非空目录视图，含根目录。加上 1,071 个子目录条目，共有 38,643 个位置，905 个视图至少有两个条目。没有读取文件内容。

For each view, reverse the input order, then sort folders first in both directions. Test case-insensitive alphabetical order, natural order of whole names and natural order of (stem, extension) pairs. Break case ties by exact spelling. The two natural modes treat directories identically.

| 升序对比 / Ascending comparison | 位置变化的目录 / Views changed | 位置变化的条目 / Rows moved |
| --- | ---: | ---: |
| 完整名称 vs 字母序 / Whole vs alphabetical | 160 | 5,335 |
| 主文件名 vs 字母序 / Stem vs alphabetical | 480 | 12,802 |
| 主文件名 vs 完整名称 / Stem vs whole | 479 | 9,353 |

在 [abi/extern](https://github.com/rust-lang/rust/tree/60bd449fba2f480ef5cb27cf3acc80dbcadc2b11/tests/ui/abi/extern) 中，两种自然顺序都能把 `extern-pass-TwoU8s.rs` 放到 `extern-pass-TwoU16s.rs` 前面。完整名称模式会把 `extern-call-deep2.rs` 放在 `extern-call-deep.rs` 前面，因为前者的第一段文本在 `deep` 处结束，后者还带有 `.rs`。希望先显示无编号的原件时，主文件名模式更合适。若扩展名只是编号的一部分，请用完整名称。

A change is a different entry at a position relative to another mode. It does not tell us which rule a user prefers. For example, a person might prefer an unnumbered source file before its variants. Moving the last extension into a separate key does that for `deep.rs` and `deep2.rs`, but it also changes the relative positions of many other files.

## 离线重放 / Local check

在仓库根目录运行。使用 MoonBit、Python 3.10+ 和 Node.js 22，默认不下载外部源码或依赖。

```sh
python -B verification/browser/replay.py
```

The default run compiles the current library and the [example listing](../../examples/file_browser/listing.mbt) into a temporary JS client. A separate [regular expression and BigInt model](../../scripts/order-model.mjs) checks every output position across 6,432 lists (231,858 positions). Only then does the script compare the counts and SHA-256 fingerprints of all lists with the recorded values. Each fingerprint covers one mode, both directions, and the parent path, direction and typed child names in each result.

## 本地接入实验 / Optional external comparator

另一个命令需要联网。它在空缓存的临时工作区内安装 Mooncakes 版本，将原始 [Tuzi 比较器](https://github.com/kokic/tuzi/blob/d2fcd6c9d4e35f9e8f12cdaedf2740f1235e3643/app/browser/presentation/entry_sort.mbt) 和[本例名称规则](../../examples/file_browser/names.mbt)编译在一起，运行相同的对照。它不修改任何上游仓库。默认固定最初复测的 0.5.0，可用 `--release X.Y.Z` 选择其他已发布版本。

```sh
python -B verification/browser/replay.py --live --release 0.5.0
python -B verification/browser/replay.py --live --release 0.6.0
python -B verification/browser/replay.py --live --release 0.7.0
```

The opt-in command fetches the two necessary packages of [kokic/tuzi at d2fcd6c](https://github.com/kokic/tuzi/tree/d2fcd6c9d4e35f9e8f12cdaedf2740f1235e3643) ([AGPL-3.0](https://github.com/kokic/tuzi/blob/d2fcd6c9d4e35f9e8f12cdaedf2740f1235e3643/LICENSE)) and checks a pinned fingerprint of 31 files before compiling. For each sorted relative path it hashes the UTF-8 path, a zero byte and the raw SHA-256 digest of the file. Only the temporary client resolves Tuzi's dependencies. Neither the upstream sources nor the linked program are shipped here.

The [adapter](live.mbt.in) uses real `Entry` records and delegates to `SortMode.compare_entries` when disabled, for different kinds, and for all size and time modes. [Tests](live_wbtest.mbt.in) also track a selected record, long digits and stable ties. The six full corpus runs cover the two name directions in three policies. The experiment does not launch Tuzi's UI.

这是库作者在本地做的兼容性测试。没有将上游项目列为用户，没有测试真实界面交互，也没有把顺序变化换算成使用满意度。This is an author-run compatibility experiment. It provides no evidence of upstream adoption or endorsement.
