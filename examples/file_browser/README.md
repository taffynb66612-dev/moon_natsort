# 排序后，选中的文件在哪里？ / Keeping a selection while sorting

文件列表中，`clip10.mp4` 会在 `clip2.mp4` 前面吗？切换名称排序方式，观察标有 `*` 的条目。该标记来自记录 ID，斜杠用来标出目录。只在内存中排序，不访问磁盘。

Compare a case-insensitive alphabetical list with two natural orders. The `*` follows the selected record by ID, even when its position changes. A trailing slash marks a folder. No filesystem access is needed.

```sh
moon run examples/file_browser --target js
moon test examples/file_browser --target all
```

```text
A-Z       ep10/  ep2/  clip1.mp4  clip10.mp4  *clip2.mp4
Natural   ep2/  ep10/  clip1.mp4  *clip2.mp4  clip10.mp4
Reverse   ep10/  ep2/  clip10.mp4  *clip2.mp4  clip1.mp4
```

## 集成规则 / Integration

1. 先分目录与文件，两种方向都把目录放在前面。Keep folders first in both directions.
2. 按原有习惯选择字母顺序或自然顺序。保留传入的原始名称。Use `@nat.compare` with `ignore_case=true` only in the optional natural mode. The comparison folds ASCII letters and compares ASCII digits by value.
3. 大小写平局后再按原样比较。降序只交换名称比较的两个参数。Use exact spelling as a secondary key on case ties. Swap the name arguments for descending order, so the folder rule is unchanged.
4. 保留同名记录的输入顺序，用记录 ID 维持选中项。Stable sorting preserves exact ties. Keep selection by identity, not by the visible row number.

[完整比较函数与数据 / Example](main.mbt) · [六项可运行测试 / Tests](order_wbtest.mbt)

## 在独立项目试用 / Try the published package

在空目录创建 `moon.mod`，内容为 `name = "trial/browser"`。复制本目录的 `moon.pkg`、`main.mbt`、`order_wbtest.mbt` 到同一目录，再运行以下命令。脚本只依赖 MoonBit 与已发布的库。

In an empty directory create `moon.mod` containing `name = "trial/browser"`. Copy `moon.pkg`, `main.mbt` and `order_wbtest.mbt` here, then run the commands below. The sample uses only public APIs from [Mooncakes 0.5.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.5.0).

```sh
moon add taffynb66612-dev/moon_natsort@0.5.0
moon test --target js
moon run . --target js
```

可以在 `sample()` 中换成自己的脱敏文件名，比较两种方式。欢迎[反馈](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=sorting-feedback.md)实际需要的顺序和遇到的障碍。不要上传客户文件、完整私有路径或密钥。

Try replacing `sample()` with anonymized names. [Feedback](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=sorting-feedback.md) on ordering, compatibility and integration cost is welcome. Please omit private paths and content.
