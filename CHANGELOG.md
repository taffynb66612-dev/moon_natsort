# Changelog / 更新记录

## Unreleased · 0.1.0

- 按需扫描数字和文本段，超长数字无需整数转换。Scan runs lazily and compare long numbers without parsing integers.
- 修复变长文本的字典序和等价键的稳定性。Use lexical text comparison and stable sorting for equal keys.
- 支持降序及 ASCII 大小写组合。Added descending order alongside ASCII case folding. Existing Options literals must supply descending or spread defaults.
- 新增 Wasm 和 native 按行排序工具。Read stdin and multiple UTF-8 files with -r, -i, --help and --.
- 补充跨后端边界、稳定性和排序性质测试。Added cross-target edge cases, stability and order-law checks.
