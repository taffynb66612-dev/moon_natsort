# 用交付核对检查自己的产物 / Checking our own deliveries

如果 `LICENSE` 漏打包，另一份文件重复两次，文件总数不会变化。若构建规则和预期名单由同一个函数产生，删错一条规则后，两边还可能同时少掉一个文件。因此这里单独维护用户应当拿到的文件名，修改交付范围时一起审阅名单。

An archive can have the right number of files and still lack its license. These reviewed inventories live separately from the packing code. Changes to a file's contents do not require an inventory update. Adding, renaming or dropping a delivered file does.

| 产物 / Distribution | 应交清单 / Expected | 检查时机 / Check |
| --- | --- | --- |
| Native CLI | [Windows](windows.txt) · [Linux](linux.txt) | 解压实跑之后、上传之前 / After smoke tests and before upload |
| Mooncakes | [源码与样例 / Package](mooncakes.txt) | 在独立项目安装本地 ZIP 之前 / Before installing the local ZIP |
| Offline ZIP | [四个页面与说明 / Tools and guide](offline.txt) | 对照页面内容和解压摘要后 / After checking archived bytes and checksums |
| Pages | [网页与资源 / Site](site.txt) | 页面构建后、部署之前 / Before deployment |

## 接入自己的 CI / GitHub Actions

在已有的构建任务里添加一个步骤。适用于 GitHub 托管的 Ubuntu 和 Windows，在前面准备好 MoonBit（含 `moonrun`）、Python 3.10+ 和 Bash。任务只需读取仓库的权限。使用 `actions/checkout` 时可设 `persist-credentials: false`。示例已固定到本仓库 CI 使用的完整提交号，可直接复制。输入相对于调用方的工作目录。

Add this step after your build, with MoonBit, Python 3.10+ and Bash available. Use `permissions: contents: read` for a read-only checkout. The example [pins a full commit SHA](https://docs.github.com/en/actions/reference/security/secure-use), also used by this repository to check the packaged sources. This [composite action](../../action.yml) runs its own CLI from the action checkout. Both input paths belong to the caller.

```yaml
- name: Verify names before upload
  id: inventory
  uses: taffynb66612-dev/moon_natsort@a380702c997e9355f8a859385910ad49da32ee4a
  with:
    expected: ci/files.txt
    source: dist/release.zip
```

如果产物是目录，只需将 `source` 换成 `dist`。`expected` 是独立审阅的 UTF-8 文件，每行一个相对路径，使用 `/`。不要把清单放进待检查目录。工作流会显示这两个参数的路径，请避免在参数里放敏感信息。步骤不打印清单行、原始异常或归档成员名，不上传清单，不需要密钥或登录。查找具体差异时在本机运行下方命令。

For a directory use `source: dist` and keep the expected list outside it. GitHub may show the two input paths. The action logs and step summary contain aggregate counts only. It does not upload inventories or extract archives. Reproduce locally for detailed findings. This checks names and copy counts only. Use trusted inputs with bounded archive metadata. Keep your separate integrity and content checks.

| 下游可读 / Numeric output | 意义 / Meaning |
| --- | --- |
| `expected` · `actual` | 应交行数和实收文件条目数，含重复项 / Inventory rows and received entries |
| `matched` · `missing` | 匹配和漏交行数 / Matched and missing rows |
| `extra_copies` · `unexpected` | 名单内的多余份数、名单外的条目数 / Surplus copies and unlisted entries |

例如 `${{ steps.inventory.outputs.matched }}` 是已匹配的数量。出现差异则该步骤失败，普通上传步骤随之跳过。无法读取或输入有误时没有统计结果。路径不接受空段、`.`、`..`、反斜杠、换行或驱动器前缀。目录遍历拒绝符号链接、重解析点和特殊文件，ZIP 中也会检查显式的类型位。无法据此判断文件内容是否正确。

A mismatch fails the step, preventing a normal subsequent upload. Unreadable or invalid input produces no counts. Both empty lists fail too. See the [actual CI consumer](../../.github/workflows/moonbit_checks.yml) and the [outside-checkout tests](action_check.py), including an equal-size substitution and paths resembling workflow commands.

## ZIP 中的符号链接 / Links in a source archive

从 GitHub 下载源码时，`README.md` 可能是一个符号链接。默认策略 `reject` 遇到链接即失败。只需要核对清单里的**名称**时，可在上面 Action 的 `with` 下显式设置 `zip-links: names`。这只接受有 Unix 类型标记、名称合法且不是目录标记的 ZIP 链接条目，计入一次原始路径。重复出现依然算多余副本。工具不打开该条目，不解析目标，也不访问目标。不能用这个选项判断链接是否有效、文件内容是否正确或归档是否适合解压。

The optional `names` policy counts a marked Unix ZIP symlink once under its own path. It does not open the entry or follow the target. Ordinary files and links at the same path compare equal under this explicit policy. Other special files and malformed names still fail. Filesystem inputs keep the strict no-links rule. The option is only valid for ZIPs. Use separate verification for content, archive integrity and link destinations.

```sh
python3 -B scripts/verify-delivery.py --zip-links names expected.txt source.zip
```

### 三个公开源码包 / Three public exports

| 源码快照 / Snapshot | Git 条目 / Blobs | 默认 / Default | 只核对名称 / Name-only |
| --- | ---: | --- | --- |
| [floating · 3cd0b8a](https://github.com/Luna-Flow/floating/tree/3cd0b8afbcaa3b0ac12cca36f1aa905521a33a56) | 608 | 608 匹配 / matched | 无需开启 / unnecessary |
| [moonasgi · d3a133a](https://github.com/Lfan-ke/moonasgi/tree/d3a133a082deea644780c0a9c90229a53b4fc897) | 148 | 148 匹配 / matched | 无需开启 / unnecessary |
| [MoonFrame · 0b27762](https://github.com/ihb2032/MoonFrame/tree/0b27762732cddf073aed5094bf8430be695536ae) | 349 | 拒绝 `README.md` 链接，退出 2 / link rejected | 349 匹配 / matched |

先从 Git 树取出文件名，按 Unicode 码点排序，每行追加 LF，核对 UTF-8 编码的 [SHA-256 和链接名单](source_exports.json)。随后加上 GitHub 源码包的顶级目录，用独立的 ZIP 接口检查原始条目。两边都指向同一固定提交。原始清单与压缩包保存在本地新目录，仓库不附带第三方源码。这三次是作者用公开材料做的兼容性试验，不能据此认定三个项目使用了本工具。

First fetch the pinned Git trees and GitHub source ZIPs to a fresh directory. The second command replays them offline. [The dedicated workflow](../../.github/workflows/source_exports.yml) also exercises the option in a composite action. These comparisons were run by this project. The rejection reflects the default policy. The link is a valid Git entry. No downstream adoption or endorsement is implied.

```sh
python3 -B verification/delivery/source_exports.py --fetch _build/exports
python3 -B verification/delivery/source_exports.py --check _build/exports
```

## 复现 / Run locally

在源码仓库根目录运行。使用 Python 3.10+ 标准库、MoonBit 和 Node.js 22+。Windows 下可将 `python3` 换为 `python`。前四条检查站点和离线包，接着生成本地源码包并在临时项目里检查，不会发布。最后一条在临时目录中模拟故障。

Use the repository root, Python 3.10+, MoonBit and Node.js 22+. On Windows use `python` for `python3`. The package check installs a local archive into a temporary consumer without publishing it. The last command exercises the failure cases.

```sh
node scripts/build-web.mjs
node scripts/test-offline.mjs
python3 -B scripts/verify-delivery.py verification/delivery/offline.txt _build/site/moon_natsort-offline.zip
python3 -B scripts/verify-delivery.py verification/delivery/site.txt _build/site
python3 -B verification/release.py
python3 -B verification/delivery/check.py
python3 -B verification/delivery/action_check.py
```

要验证另一个项目的 ZIP，在仓库根目录调用下面的脚本。第一个参数是独立维护的 UTF-8 应交清单，每行一个相对路径。第二个参数可以是 ZIP 或目录。若已有两份文本清单，直接用第二条命令。

To check another project, supply a UTF-8 file containing one intended relative path per line, followed by a ZIP or directory. If you already have two text lists, use the second command directly.

```sh
python3 -B scripts/verify-delivery.py expected.txt release.zip
moon run cmd/main --target wasm --release -- --against expected.txt --strict received.txt
```

脚本只列出 ZIP 中的文件，不解压，也不运行归档中的代码。ZIP 按归档顺序计行，目录按相对路径排序，目录标记不计入文件数。文件名大小写和补零都保留。应交名单中的每个路径只能出现一次，实收名单保留重复项。目录树中遇到符号链接时停止。核对文件名不能验证内容，原有字节对照、摘要、示例执行和安装检查仍然执行。

The adapter passes one name per line to the Wasm CLI, using the original ZIP file order or a sorted directory walk. It does not extract or run code from the archive. Explicit directory markers are ignored. Paths use `/` and retain case, zeros and spaces. A reviewed contract must use unique names. Received duplicates survive, including repeated ZIP entries. The directory walk rejects symbolic links. The independent content checks, hashes and smoke tests are still needed.

- `0` · 文件名和份数全部符合，交付非空。All listed files match and the delivery is nonempty.
- `1` · 差异或空交付。JSON 保留两边的原行号。Findings or empty delivery, with a full JSON report.
- `2` · 无法读取、名单有误，或文件名不能表示为单行相对路径。Input or encoding error, invalid contract or unsupported path.

## 故障复现 / Equal counts, failed delivery

[回归脚本](check.py) 创建只含三个空文件的临时 ZIP。以下替换故意保留相同文件总数。测试断言退出码为 `1`，精确核对应交第 1 行和实收第 3 行，同时验证把原清单打乱后可以正常通过。

The test builds a small temporary ZIP. It expects a missing license at expected line 1 and an excess copy at received line 3. A reordered but otherwise intact ZIP passes.

| 行号 / Line | 应交 / Expected | 实收 / Received |
| ---: | --- | --- |
| 1 | `LICENSE` | `片头/shot10.txt` |
| 2 | `片头/shot2.txt` | `片头/shot2.txt` |
| 3 | `片头/shot10.txt` | `片头/shot2.txt` |

这是项目自身 CI 中的实际使用。表中的故障是测试注入的，不代表发布包出现过这次事故。This is first-party use in our CI. The fault is deliberately injected in a test only.
