# Notes for coding agents（{{PROJECT}}）

本仓库由三个 Claude Code `/loop` 持续开发：issue/PR、外部反馈、每日复盘。每个 loop 的任务说明在 `docs/loops/`。下面是所有 loop 都要遵守的规则。

## 命令

<!-- 把下面的占位符换成真实命令再启动 loop，loop-sdlc doctor 会检查有没有漏填。 -->
- 安装依赖：`TODO`
- 全量测试：`loop-sdlc test-lock TODO`（全量测试和 E2E 一律包在 test-lock 里，一次只跑一个）
- 单个测试：`TODO`
- lint / 格式 / 类型检查：`TODO`

## 不要碰

- `.github/`、发布脚本、`.claude/settings.json`、`docs/loops/`：只由人修改
- 真实的配置、凭证和线上服务。测试用临时 HOME 和凭证副本
- 主 checkout：只用来读 issue、`git fetch` 和建 worktree，不在里面改文件、不提交

## 改代码前先读

- [验收标准](docs/standards.md)：什么算做完
- [LESSONS.md](LESSONS.md)：以前犯过的错
- [产品取舍](docs/decisions.md)：判断值不值得做、做成什么样
- [环境](docs/environments.md)：在哪些机器上复现和验证
- 外部 PR：[contributors](docs/contributors.md)

## 工作规则

每个要改代码的任务：

1. **认领**：`loop-sdlc claim <issue号> <模块...>`。返回 2 是别人在做，返回 3 是模块和别人重叠，都跳过这个任务，下一轮再看。成功后给 issue 打 `in-progress`。
2. **建 worktree**：
   ```bash
   git fetch origin
   git worktree add --detach "../{{PROJECT}}-wt/<issue号>" origin/main
   ```
   只在这个 worktree 里改、测、提交。任务超过一小时，中途执行 `loop-sdlc heartbeat <issue号>`。
3. **提交后自查**：`git show --stat HEAD` 只能有本任务的文件。有别的文件，或者提交是空的，说明出错了，停下来查。
4. **推送前同步**：rebase 到最新 `origin/main`，在 rebase 后的提交上用 test-lock 重跑全量测试，PR 正文写明基于哪个 commit。
5. **结束**：`git worktree remove`，`loop-sdlc release <issue号>`，去掉 `in-progress`。放弃任务时也要释放。

## 权限（第一期）

- 只开 **draft PR**。不合并 PR，不打 tag，不发版，不 force push。`.claude/settings.json` 里已经禁止了这些命令。
- 回复 issue、关闭重复或不做的 issue 可以，但缺陷 issue 要等提交人确认后才关闭（见 [docs/loops/issues.md](docs/loops/issues.md)）。

## 规则与强制方式

复盘把能做成检查的规则做成检查，并记在这里。

| 规则 | 由什么强制 |
| --- | --- |
| 不合并、不发版 | `.claude/settings.json` 的 deny |
| 同一任务不会被两个 loop 同时做 | `loop-sdlc claim` |
| 全量测试一次只跑一个 | `loop-sdlc test-lock` |
| 修复带一个不修就失败的测试 | 仅文档（[standards](docs/standards.md) 第 1 条） |
