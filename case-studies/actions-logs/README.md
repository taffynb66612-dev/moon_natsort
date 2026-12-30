# GitHub Actions 步骤日志索引 / Step log index

在 GitHub Actions 中排查构建问题，常需要对照 Linux 和 Windows 上的同一步骤。下载日志 ZIP 后，即使步骤 2 比步骤 10 先执行，按文件名排序仍会让 `10_Verify generated .mbti interfaces.txt` 出现在 `2_Disable auto CRLF on Windows.txt` 前面。

The [MoonBit tool](../../cmd/logindex/main.mbt) lists original member names in job and step order. Pass `--step 10` to locate the same step across jobs. A skipped step has no log file in this example.

## 本地使用 / Use your own archive

从 GitHub Actions 运行页面下载日志归档，放到仓库根目录并命名为 `run.zip`。运行以下命令。工具直接读取目录信息，无须解压、联网或登录。用输出的完整路径在 ZIP 查看器中定位日志。

Download a run's log archive as `run.zip` in the repository root. Run either command there. Use the returned paths to find logs in your archive viewer.

```sh
moon run cmd/logindex -- run.zip
moon run cmd/logindex -- --step 10 run.zip
```

本项目[实际运行 #52706252682](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/52706252682) 的第二条命令输出如下。

```text
MoonBit Check & Test (ubuntu-latest) _ verify/10_Verify generated .mbti interfaces.txt
MoonBit Check & Test (windows-latest) _ verify/10_Verify generated .mbti interfaces.txt
```

## 离线复现 / Offline replay

在仓库根目录使用 MoonBit 和 Python 3.9 以上版本。Python 标准库只用于验证，无需安装额外软件包。

From the repository root, run the verifier with MoonBit and Python 3.9+.

```sh
python case-studies/actions-logs/verify.py
```

| 验证依据 / Evidence | 记录 / Observations |
| --- | --- |
| [运行提交 / Run commit](https://github.com/taffynb66612-dev/moon_natsort/commit/509cb0b484a28ea7b4769dd46166c535fda5a18f) | 2026-12-30, stable-check |
| [ZIP 文件名 / ZIP member names](members.txt) | 35 entries, preserving directory order |
| [Jobs API 步骤 / Job steps](steps.tsv) | 36 steps, 5 skipped, 31 executed |
| 步骤日志 / Step logs | 15 Ubuntu + 16 Windows |
| 已排除 / Excluded | 2 whole-job logs + 2 system logs |

该案例来自本项目自己的两项 CI 工作。仓库只保留公开的成员名和步骤元数据，不含原始日志。验证程序把成员名按字典序写入内容为空的 ZIP，再用工具恢复自然序。预期顺序独立取自 [Jobs API](https://api.github.com/repos/taffynb66612-dev/moon_natsort/actions/runs/52706252682/jobs) 的任务名和步骤编号。它还检查指定步骤、无匹配、坏参数和损坏的 ZIP。

The two inputs come from separate sources. [members.txt](members.txt) lists the original ZIP directory. [steps.tsv](steps.tsv) contains the job name, numeric step, conclusion and step name from the Jobs API. For this run, GitHub replaced slashes in names with underscores. The verifier rebuilds a metadata-only ZIP in lexical order and checks every returned path against the non-skipped API steps ordered numerically. It does not use the library to generate the expected result.

如果原归档仍可下载，使用下面的命令直接验证。本次案例的运行编号固定。其他运行归档可用上面的通用命令查看。
If the original archive is still available, verify it directly with this command. The fixture check is specific to this run.

```sh
python case-studies/actions-logs/verify.py --archive run.zip
```

### 实际归档复查 / Check a completed run

在已登录的 GitHub CLI 环境中，还可以直接核对本仓库成功的 `stable-check` 运行。验证脚本根据 Jobs API 的编号生成参考顺序，并下载临时 ZIP 对照全部步骤，结束时删除临时文件。这一步需要日志仍在 GitHub 的保留期内。
With an authenticated GitHub CLI, the verifier can compare this repository’s successful `stable-check` runs to the Jobs API. It downloads a temporary archive outside the checkout and removes it afterwards. Log retention limits apply.

```sh
python case-studies/actions-logs/verify.py --run-id 52711805851
```

| 真实运行 / Actual run | 匹配的步骤路径 / Exact matches | 字典序下位置不同的条目 / Positions changed by lexical order |
| --- | ---: | ---: |
| [52706252682](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/52706252682) | 31/31 | 31 |
| [52711051747](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/52711051747) | 31/31 | 31 |
| [52711805851](https://github.com/taffynb66612-dev/moon_natsort/actions/runs/52711805851) | 31/31 | 31 |

这三份归档来自本项目同一工作流的不同提交，步骤布局相同。表中最后一列比较每个位置的完整路径，未计算逆序对。其他项目或其他工作流的命名方式可能不同。
These runs share a workflow layout. The final column counts positions whose full paths differ, each at most once. Other workflows may use different naming conventions.

## 实现与边界 / Scope

- 工具使用 MoonBit 标准库 `archive/zip` 的实验性目录 API 和 `sorted_paths`。按需读取字节区间，保留原始路径。只索引形如 `JOB/NUMBER_LABEL.txt` 的常规步骤名称。步骤编号从 1 开始，不补零。不会将跨任务的编号误当成全局时间线。
- The experimental core ZIP directory reader is capped at 100,000 entries and 32 MiB of directory data. The tool never inflates payloads or checks their CRCs. The index groups by path, not by wall-clock time. It omits names with C0/C1 controls, line separators, colons, backslashes or empty and dot path components. Treat the results as labels, never as shell commands.
- 仅此示例使用 Wasm。Windows 上使用 Zig 编译的原生程序在核心库读取非对齐 ZIP 目录末尾记录时出现异常退出。排序库和主 CLI 的目标平台保持不变。
- This example targets Wasm. In local Windows tests with Zig and MoonBit rc3, the native ZIP reader stopped on end records at offsets 1, 2 and 3 but handled offsets 0 and 4. The replay includes these unaligned cases, unsafe member names and a damaged payload with a readable directory. Existing library and CLI targets are unchanged.
- 退出码 / Exit codes — `0` success, `1` no match or unreadable directory, `2` invalid arguments.
