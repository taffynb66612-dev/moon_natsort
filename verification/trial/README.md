# 排序接入试验 / Ordering trials

[图片标注](https://taffynb66612-dev.github.io/moon_natsort/trial.html?case=images) · [漫画页码](https://taffynb66612-dev.github.io/moon_natsort/trial.html?case=pages) · [媒体分页](https://taffynb66612-dev.github.io/moon_natsort/trial.html?case=media) · [English](https://taffynb66612-dev.github.io/moon_natsort/trial.html?lang=en) · [0.7.0 试用项目 / Starter](https://taffynb66612-dev.github.io/moon_natsort/moon_natsort-trial.zip)

**选一行，看看它去了哪里。** 试用页左栏是用自拟文件名、固定版本的上游代码片段得到的顺序。右栏实时运行从本仓库编译出的 MoonBit 代码。粘贴自己的清单时，左栏就是输入顺序。原行号只在同一次输入中有效。网页不会自动发送任何清单或试用记录。

Pick a row. The left side starts from a recorded order produced by an isolated upstream routine on synthetic filenames. The right side runs the checkout's compiled MoonBit code. With your own list the left side retains your input order. A source row ID is meaningful within one snapshot only. No telemetry or filenames are sent.

三个案例均由本项目独立复现。没有把代码装进对方产品，未运行完整应用，也不表示维护者已试用、认可或采用。

Independent experiments only. No full application, upstream integration, endorsement or adoption is claimed.

## 一分钟复核 / A one-minute review

| 时间 | 试一次 | 可以检查什么 |
| --- | --- | --- |
| 0–15 秒 | 点「图片标注」，选中 `cam2-10.jpg` 后切换升降序 | 升序从 5 到 3，降序到 4，原行号都是 5。A selection follows the original record, even across a reversal. |
| 15–30 秒 | 点「超长页码」，查看后四个编号 | 32 位上限及其后的三个数可以区分。Four names that had tied now sort by their exact numeric values. |
| 30–45 秒 | 点「媒体分页」，看 `set2-img10.png` 的 P3 → P1 | 先排完整的筛选结果，再取两条。Sort before slicing. Reordering only the first page cannot bring in this row. |
| 45–60 秒 | 试排自己的清单，粘贴 `img10`、`img2`、`img2` 各一行 | 两条同名记录依然能分别追踪，降序时也保持先后。The two identical names keep their respective IDs. |

## 在本机复查原顺序 / Replay the observations

[复查脚本](replay.py)需要 Python 3.10+、MoonBit 和 Native 编译环境。先阅读源码和固定版本。使用 `--fetch` 才会下载固定的四份上游源码文件，编译前检查整个文件的 SHA-256。脚本仅在临时目录中编译用到的声明，不运行上游安装程序、完整应用或目录操作工具。图片案例在临时目录中创建空文件并列举文件名。无需用户图片、凭证、网络服务或实际压缩书籍。

Read the [script](replay.py) and pinned sources before running. It needs Python 3.10+, MoonBit, and a Native compiler. The default all-case run also exercises JS, Wasm and Wasm GC for the reader and pagination snippets. Use `--case images`, `--case pages` or `--case media` to limit the run. The script downloads source only on explicit request, checks whole-file hashes, extracts the listed declarations, and compiles small harnesses in temporary directories.

```sh
python -B verification/trial/replay.py --fetch
```

可选用 `--sources PATH` 代替 `--fetch`。在 PATH 下按 `OWNER/REPO/源文件` 放置固定版本原文件，保持 LF 换行。默认使用当前仓库的库代码。要核对原始 0.7.0，可附加 `--archive PATH_TO_ZIP` 传入从 Mooncakes 取得的模块原包，脚本会核对固定摘要。下载的试用项目 ZIP 是调用方，不能作为库原包。

For offline replay replace `--fetch` with `--sources PATH` pointing to local `OWNER/REPO/...` trees at the revisions below with original LF endings. The library defaults to this checkout. To replay against the exact 0.7.0 release, add `--archive PATH_TO_ZIP` with the unmodified Mooncakes library archive. The downloadable starter is a separate consumer.

The source-file hashes, ranges and input creation order are in [replay.py](replay.py). The observed order and initial selection are in [trial-cases.json](../../web/trial-cases.json). The independent Python check ranks the numeric parts as integers for these ASCII-only inputs. It is deliberately limited to these fixtures. The offline site test [checks the actual compiled worker](../../scripts/test-trial.mjs) without downloading upstream sources.

### 1. 图片标注 / Following an image

[riantr/moonbit-labeler · 62414af · MIT](https://github.com/riantr/moonbit-labeler/blob/62414af48904e36de325b21630b68a8ba448e61f/extensions/labeler/labeler.mbt#L718-L733) · [前端调用 / UI call](https://github.com/riantr/moonbit-labeler/blob/62414af48904e36de325b21630b68a8ba448e61f/frontend/src/main.js#L2076-L2107)

取实际 `op_list_images` 和相关类型、辅助函数。6 个等长图片名、2 个无关文件，按原操作列举后，保留相同图片集合。对记录的名字排序时，一并移动关联的原始 ID。建议只提供可选视图，保留现有扩展名过滤、路径和按名称的默认顺序。真实目录刷新后要使用应用自己的持久标识。

We exercised the Proton operation with six equal-length image names and two non-image files on Windows Native. The files were empty because enumeration does not decode them. The harness also checks the name-to-path pairing. It does not test drawing, annotation writes or the UI. Preserve the existing filtering and default order. Use application IDs across rescans.

### 2. 漫画阅读 / Exact numeric page IDs

[UNKN0WNi/moonread · e9fe3ce · Apache-2.0](https://github.com/UNKN0WNi/moonread/blob/e9fe3ce71124bd972b30226099b927aa40fefe70/src/util/util.mbt#L589-L658) · [稳定排序 / Ordering](https://github.com/UNKN0WNi/moonread/blob/e9fe3ce71124bd972b30226099b927aa40fefe70/src/container/container.mbt#L339-L356) · [调用点 / Use](https://github.com/UNKN0WNi/moonread/blob/e9fe3ce71124bd972b30226099b927aa40fefe70/src/comic/comic.mbt#L100-L115)

上游已经提供自然排序。在这个版本中，`p2147483648.jpg` 和 `p2147483649.jpg` 被判为相等。插入排序保持输入次序。对超长页码可先比较有效数字个数，再逐位比较。两套规则在多数字段上也有差异。原比较器先比较首段的前导零，故 `p02-b1.jpg` 在 `p2-b10.jpg` 后面。这里优先比较后面的有效数字，顺序相反。

MoonRead already has natural order. Its bounded accumulator can equate distinct long numbers. The two comparators also disagree about when leading zeros decide a multi-part tie. Preserve the host policy or use the library as a test oracle for single numeric runs. A global replacement would change some results.

### 3. 媒体列表 / Pagination

[furukawa1020/MoonPress · c0461bc · Apache-2.0](https://github.com/furukawa1020/MoonPress/blob/c0461bca605dbc1912be1bc0a66a0d30c30727f9/rest_media.mbt#L148-L167) · [查询参数 / Parameters](https://github.com/furukawa1020/MoonPress/blob/c0461bca605dbc1912be1bc0a66a0d30c30727f9/rest_media.mbt#L67-L71)

抽取原生媒体端点的比较闭包，使用仅包含名字和字节数的记录。六个 ASCII 名称等长，按名称升序，对结果每两项切一页。`set2-img10.png` 从第 5 条到第 2 条。这里保留「先排序、后分页」的原有次序，只改变候选比较规则。

We ran the exact rows.sort_by block with equal-length ASCII names on minimal in-memory rows, then sliced the result into pairs ourselves. No server, authentication, WordPress compatibility endpoint or site data was involved. `orderby=natural` would be a proposal for the MoonPress-specific endpoint, not a supported parameter today. The upstream project [pins an older Linux compiler](https://github.com/furukawa1020/MoonPress/blob/c0461bca605dbc1912be1bc0a66a0d30c30727f9/scripts/toolchain.lock). Compatibility of the public package with that pin is unverified. No toolchain migration is proposed.

## 判断是否适合 / Decide whether to use it

[小项目及测试](../../examples/order_trial)直接调用 `sorted_by_key`。试用自己的输入时，检查过滤后的记录数、重名项的相对顺序、当前选中项，以及分页是否漏项。目录段语义另见[路径排序](https://taffynb66612-dev.github.io/moon_natsort/?sample=assets)。如果已有程序需要区域化排序或特殊版本号规则，可以保留原顺序。

The [starter and tests](../../examples/order_trial) exercise `sorted_by_key`. Check membership after filtering, equal-key stability, selected IDs and page boundaries. Locale collation and application-specific version rules can require a different policy. [Optional public feedback](https://github.com/taffynb66612-dev/moon_natsort/issues/new?template=trial-feedback.md) can use invented names. No need to publish personal files.
