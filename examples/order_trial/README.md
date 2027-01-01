# 让选中项跟着文件走 / Follow a file across a sort

[在线试用 / Try it](https://taffynb66612-dev.github.io/moon_natsort/trial.html) · [下载独立项目 / Standalone project](https://taffynb66612-dev.github.io/moon_natsort/moon_natsort-trial.zip) · [Mooncakes 0.7.0](https://mooncakes.io/docs/taffynb66612-dev/moon_natsort@0.7.0)

解压下载的 ZIP，进入含 `moon.mod` 的目录。已安装 MoonBit 的用户可直接运行下面三行。首次安装从 Mooncakes 获取库，不需要发布账号。

Unzip the download. With MoonBit installed, run these commands beside `moon.mod`. The first installation needs network access to Mooncakes. No publishing account is required.

```sh
moon update
moon test --target wasm
moon run . --target wasm
```

```text
1 <- 1  cam1-10.jpg
2 <- 2  cam1-11.jpg
3 <- 5  cam2-10.jpg
4 <- 6  cam2-11.jpg
5 <- 3  cam10-1.jpg
6 <- 4  cam10-2.jpg
```

左边是新行号，箭头右边是原行号。试着把 `main.mbt` 里的名字换成自己的样例，或者调用 `row_order(names, descending=true)`。列表切换顺序后，第 5 行的图片和它的标签一起到了第 3 行。同名的两项仍然有各自的身份。函数返回的数组下标从 0 开始，演示按 1 起算显示。

The first column is the new position. The second is the original row number. Replace the names in `main.mbt` or try `row_order(names, descending=true)`. Read both the image and its label using the same source ID. The returned indices are zero-based. The printed row numbers start at one.

- **图片 / Images**　ID 只在同一份输入快照中有效。重新扫描后应用自己的持久 ID。Use persistent application IDs across rescans.
- **页码 / Pages**　数字段不转成固定宽度整数。测试也覆盖前导零和多段数字的平局规则。Numeric runs compare exactly. Check the leading-zero and multi-field tie policy against your own requirements.
- **媒体 / Media**　先筛选，再全局排序，最后分页。按页分别排序会遗漏其他页的候选记录。Filter first, sort the complete result, then paginate. Keep existing defaults unless you intend to change them.

示例只处理字符串，不会读取图片或更名。试用是自愿的。欢迎反馈不适用的场景。请勿公开原始文件名或私有路径。

No images are opened or renamed. [Optional feedback](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=trial-feedback.md) is welcome, including mismatches and reasons not to adopt. Avoid sharing private names and paths.

在源码仓库里运行 `moon test examples/order_trial --target all`。独立项目由 `scripts/package-trial.py` 生成，入口模板为 `main.mbt.in`。

In a source checkout use `moon test examples/order_trial --target all`. The kit uses the same source and tests, with the entry point from `main.mbt.in`.
