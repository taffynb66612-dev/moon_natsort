# 少量例外文件 / Sparse exceptions

[上一轮的倒数第二行反例](FIELDS.md)暴露了一个问题。10,000 个规则编号的文件里，只要多一个 `z-end`，原方案就会在扫描之后再从头比较排序。真实目录中还会混入 `.DS_Store`、说明文件、不同格式的帧。本轮保留这个反例，用完全相同的生成规则重新比较。

## 实现 / How it works

[exceptions.mbt](../../exceptions.mbt) runs only after the strict single-field and multi-field paths decline a batch. No filesystem metadata or user-supplied patterns are needed.

1. 至少 512 行才探测。取九个固定位置，最多尝试三种布局，至少六个样本吻合才继续。取样只决定是否值得尝试，不能代替逐行验证。
2. 每个名字都要满足完整数字边界、位宽及固定文字规则才进入规整组。其他行保留原始行号。例外超过 `min(64, floor(n / 64))` 就直接用通用比较器。
3. 规整部分按[数值列和位宽](FIELDS.md)稳定排序。例外按完整自然顺序排序，二分定位到有序行号中，再顺序写出。只有排序结果需要拷贝字符串引用。全程不修改输入。
4. 若忽略大小写，`File2` 和 `file2` 可能分属两组却同序。路径中的斜杠方向也能造成这种情况。组内和跨组都在比较结果相同时按**原始行号递增**决胜，降序不反转平局。去重仍保留输入中最早的一条。

Consider a strict total order on rows given by the configured comparator followed by the original index. The regular rows already satisfy that order because column passes are stable. The exception sort uses the same order, so the insertion points in the regular sequence cannot decrease. Lower-bound searches only inspect the remaining suffix. Each input row appears once, and the final order is identical to a stable sort of the original input.

For `k` exceptions, the merge does `O(k log n)` full comparisons and `O(n)` writes. Sorting the small partition additionally costs `O(k log k)` comparisons. A comparison can still scan long names. Classification and validation scan the input a bounded number of times. The number of columns is bounded by six. Auxiliary memory is linear. Unsuccessful sampling or excessive mismatches give up this optimization and may add overhead. Basename mode always uses its own comparator.

## 复核 / Reproduce

```sh
moon test exceptions_wbtest.mbt --target all
moon run verification/numbered --target wasm --release -- --exceptions --smoke
python3 -B verification/numbered/measure.py --target all --exceptions --out _build/exceptions
python3 -B verification/numbered/samples.py --series exceptions --target native
node scripts/build-web.mjs
node scripts/test-order-model.mjs
```

`samples.py` 只用 Python 标准库重新算出三个批次共 4,160 个计时样本的中位数及倍率，检查缺项、重复项和无效数值。`--check` 仅校验，不设置耗时门槛。独立正则与 BigInt 模型另外校验 362,352 对比较、696 份完整清单，覆盖大小写、两种斜杠、降序、去重和超长编号。

## 本轮数据 / Observations

2026-12-31 · Windows x64 · Intel Core i7-14650HX · `moonc v1.0.0-rc3+59b6157b9` · Node.js 26.15.0 · Zig / Clang 19.1.7 · Release. [1,152 次计时原始数据 / Raw trials](exceptions.csv).

每组 10,000 行，按独立整数规则构造答案。四种策略各预热两次，再交错测八次。表中是库调用中位数，单位为毫秒，含分配结果。每轮在计时外逐项核对输出和输入不变性。倍率只取同一组、同一轮实验的旧默认中位数除以新默认中位数。

| Target | Case | Previous | Cached | Shared | Adaptive | Old / new |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| native | first | 62.989 | 33.122 | 26.193 | 2.044 | 30.82× |
| native | center | 62.425 | 29.850 | 19.189 | 1.886 | 33.11× |
| native | late | 62.086 | 26.706 | 22.439 | 2.199 | 28.23× |
| native | exception | 87.923 | 43.441 | 38.018 | 3.119 | 28.19× |
| native | sidecars | 88.353 | 44.311 | 37.546 | 2.487 | 35.53× |
| native | embedded | 89.147 | 42.776 | 34.949 | 2.924 | 30.48× |
| native | excess | 85.645 | 39.816 | 37.760 | 84.790 | 1.01× |
| native | mixed | 89.055 | 42.264 | 34.219 | 1.022 | 87.15× |
| native | irregular | 57.441 | 30.061 | 32.348 | 57.459 | 1.00× |
| wasm | exception | 65.737 | 29.338 | 24.375 | 5.503 | 11.95× |
| wasm | excess | 63.989 | 27.249 | 25.505 | 65.830 | 0.97× |
| wasm-gc | exception | 39.434 | 22.141 | 22.005 | 2.287 | 17.24× |
| wasm-gc | excess | 40.384 | 31.794 | 30.638 | 42.823 | 0.94× |
| js | exception | 101.968 | 63.404 | 69.179 | 10.016 | 10.18× |
| js | excess | 79.859 | 44.454 | 45.699 | 81.355 | 0.98× |

- `first`、`center`、`late` 在首行、中间或倒数第二行加入一条不同名字的记录。
- `exception` 复用[首次多字段实现](https://github.com/taffynb66612-dev/moon_natsort/commit/4d6b0d043f87112ffcfb3fe6d6663eb1b32d9385)的 `dir{m}/file{n}.txt` 反例。`sidecars` 混入 40 个说明文件，`embedded` 在不同编号中换掉 40 个扩展名。
- `mixed` 全部合规。`excess` 含 400 个例外，`irregular` 混用两套命名。后两组看不到稳定收益。

The old default column replays the stable comparator from [ee36216](https://github.com/taffynb66612-dev/moon_natsort/commit/ee3621628c12f50531e842d56daa006f2053a2d7). On the Native penultimate exception, the result was 28.19× against that default and about 12.19× against the fastest previous alternative. The all-irregular case is about even, and the over-budget case can cost more. These synthetic distributions are regression probes. Results depend on the backend, workload and machine load. The timings do not include CLI startup or I/O.
