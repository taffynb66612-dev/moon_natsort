# 持续提交计划 / Commit & Issue Plan

目标：在公开仓库里留下**连续、可追踪**的开发记录（commits + Issues），避免最后一次性上传。
每完成一步：让 Codex / Antigravity / MoonBit365 只做这一步 → 本地跑 `moon check --deny-warn && moon test` → 提交并推送 → 在对应 Issue 里留言进度。

建议提交信息格式：`feat: ...` / `test: ...` / `docs: ...` / `fix: ...`

## 开始前（一次性）

1. 在 GitHub 新建**公开**仓库 `moon_natsort`（不要勾选自动生成 README/LICENSE，避免冲突）。
2. 解压本起步包，进入目录后执行：

```bash
git init -b main
git add .
git commit -m "chore: bootstrap moon_natsort starter (library skeleton, tests, MIT license)"
git remote add origin https://github.com/taffynb66612-dev/moon_natsort.git
git push -u origin main
```

3. 在仓库 Issues 里按下面的「Issue」逐个创建（可以一次建好，边做边关）。

## 分步计划

| 步骤 | Issue | 要做的事 | 提交信息示例 | 完成标准 |
| --- | --- | --- | --- | --- |
| 1 | #1 明确排序规则 | 在 README 补充规则细节与 10 个示例对照表；记录与 `cli/sort -V` 的区别 | `docs: document natural ordering rules and examples` | README 规则清楚 |
| 2 | #2 边界情况 | 处理/确认：纯数字、空串、数字开头 vs 字母开头、Unicode 文本（中文）混排 | `fix: handle edge cases in chunk comparison` + `test: add edge-case tests` | 新增 ≥ 8 个测试 |
| 3 | #3 选项扩展 | 增加 `descending`（逆序）选项；决定前导零策略是否可配置 | `feat: add descending option` | 选项有测试 |
| 4 | #4 命令行工具 | 把 `cmd/main` 改成 CLI：从标准输入或文件按行读取，输出自然排序结果，支持 `-r` / `-i`，`--help` | `feat: add natsort CLI reading stdin or files` | `moon run cmd/main -- --help` 可用，附示例 |
| 5 | #5 测试扩充到 50+ | 补齐表格驱动测试、稳定性测试、反对称/传递性测试 | `test: expand suite to 50+ deterministic cases` | `moon test --target all` 全绿，测试数 ≥ 50 |
| 6 | #6 示例与文档 | README 增加 CLI 示例、API 说明、在其他项目中使用的例子；可选加英文段落 | `docs: add CLI examples and API reference` | README 可照着跑通 |
| 7 | #7 CI | 确认 `.github/workflows/stable_check.yml` 在 push 后通过 | `ci: verify workflow passes on all targets` | Actions 绿色 |
| 8 | #8 验收整理 | 运行 `moon fmt && moon info`，检查 `.mbti`，整理 CHANGELOG，准备验收演示说明 | `chore: prepare acceptance checklist and changelog` | 代码、README、测试、演示说明齐全 |

## 给 AI 编程工具的提示词模板

> 这是 MoonBit 项目 moon_natsort（自然排序库）。请只完成 COMMIT_PLAN.md 中的第 N 步：<步骤内容>。
> 要求：保持纯 MoonBit、零第三方依赖；使用当前的 `moon.mod` / `moon.pkg` 格式；改完运行 `moon fmt && moon check --deny-warn && moon test --target all` 并确保全部通过；不要改动与本步骤无关的文件。完成后用中文解释你改了什么、为什么这样设计。

## 注意

- 每天或每完成一小步就提交一次，保持提交分散在整个赛期内。
- 可以用 AI 写代码，但要能自己解释排序规则和实现思路（验收要求「AI 可解释」）。
- 赛事发放的 MoonBit365 Token 只能用于本参赛项目。
