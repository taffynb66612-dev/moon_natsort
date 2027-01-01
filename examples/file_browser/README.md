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
Whole     deep2.rs  deep10.rs  *deep.rs
Stem      *deep.rs  deep2.rs  deep10.rs
```

## 集成规则 / Integration

1. 先分目录与文件，两种方向都把目录放在前面。Keep folders first in both directions.
2. 按原有习惯选择字母顺序、完整名称自然顺序或主文件名优先。保留传入的原始名称。Both natural modes call `@nat.compare` with `ignore_case=true`, folding ASCII letters and comparing ASCII digits by value.
3. 大小写平局后再按原样比较。降序只交换名称比较的两个参数。Use exact spelling as a secondary key on case ties. Swap the name arguments for descending order, so the folder rule is unchanged.
4. 保留同名记录的输入顺序，用记录 ID 维持选中项。Stable sorting preserves exact ties. Keep selection by identity, not by the visible row number.

[名称比较 / Keys](names.mbt) · [列表排序 / Display](listing.mbt) · [数据 / Data](main.mbt) · [11 项测试 / Tests](order_wbtest.mbt)

### 为什么会有两种自然顺序？ / Why two natural orders?

完整名称模式把 `deep2.rs` 开头的 `deep` 与 `deep.rs` 比较，前者更短，先出现。若希望没有编号的原件在前，给 `display` 传 `StemFirst`。它先比主文件名，再比最后一个扩展名。目录始终按完整名称比较，`.gitignore`、`file.` 等不拆分，`.env.test` 拆成 `.env` 和 `test`。

For whole names, the text run `deep` sorts before `deep.rs`. With `StemFirst`, `deep.rs` comes before `deep2.rs` because the stems are compared first. Only split at the final dot if it has text on both sides. Compare extensions naturally too. This is an example policy for a single folder and leaves library defaults unchanged.

[用 1,072 个真实目录视图重放三种规则 / Replay all three policies on 1,072 folder views](../../verification/browser)

## 在独立项目试用 / Try the published package

在空目录创建 `moon.mod`，内容为 `name = "trial/browser"`。复制本目录的 `moon.pkg`、`main.mbt`、`names.mbt`、`listing.mbt`、`order_wbtest.mbt` 到同一目录，再运行以下命令。脚本只依赖 MoonBit 与已发布的库。

In an empty directory create `moon.mod` containing `name = "trial/browser"`. Copy `moon.pkg`, `main.mbt`, `names.mbt`, `listing.mbt` and `order_wbtest.mbt` here, then run the commands below. The sample uses only public APIs from [Mooncakes 0.6.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.6.0).

```sh
moon add taffynb66612-dev/moon_natsort@0.6.0
moon test --target js
moon run . --target js
```

可以在 `sample()` 中换成自己的脱敏文件名，比较三种方式。欢迎[反馈](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=sorting-feedback.md)实际需要的顺序和遇到的障碍。不要上传客户文件、完整私有路径或密钥。

Try replacing `sample()` with anonymized names. [Feedback](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=sorting-feedback.md) on ordering, compatibility and integration cost is welcome. Please omit private paths and content.
