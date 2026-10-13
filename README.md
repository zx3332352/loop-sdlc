# loop-sdlc

照 [magpie](https://github.com/yetone/magpie) 的做法，让一个项目由 Claude Code 的 `/loop` 持续开发：盯 issue 和 PR、修缺陷、做需求、回复提交人、每天复盘把教训写成规则。

这个仓库提供两样东西：

- **`template/`**：装进目标仓库的规则文件和三个 loop 的任务说明
- **`bin/loop-sdlc`**：一个小工具，负责安装模板、建 GitHub 标签、在 tmux 里启动 loop，以及 loop 运行中要用的认领和测试锁

> **状态**：`tests/run.sh` 用假的 gh、tmux、claude 测过。2026-10-13 在 [loop-sdlc-textkit](https://github.com/zx3332352/loop-sdlc-textkit)（textkit 副本，5 个预设 issue）上用 `claude-sonnet-5-5 --effort high` 实际跑了 issues loop 三轮：分诊结论全部正确（缺陷、重复、需求、信息不足、中转站广告）；缺陷 PR 的测试撤回修复后真的失败；合并后 @ 提交人，提交人确认后才关闭；只开 draft PR。feedback 和 retro 两个 loop 还没在真实项目上跑过。

## 四个部分

```text
测试环境   agent 能在真实平台上复现和验证        docs/environments.md
标准       做事的规矩 + 产品取舍                AGENTS.md · docs/standards.md · LESSONS.md
                                               docs/decisions.md · docs/contributors.md
三个 loop  issue/PR · 外部反馈 · 每日复盘        docs/loops/{issues,feedback,retro}.md
放权       先只开 draft PR，复盘数据好了再放开    .claude/settings.json
```

magpie 的 loop prompt 只有几句话，起作用的是环境和标准。loop 每轮都会读这些文件，所以 prompt 只需要写"按 docs/loops/issues.md 执行一轮"。

## 三个 loop

| loop | 默认间隔 | 做什么 | 改代码 |
| --- | --- | --- | --- |
| `issues` | 15m | 分诊新 issue（缺陷、需求、重复、已修复、复发、广告）；每轮做一个任务：认领 → worktree → 真实环境复现 → 先红后绿 → draft PR；评审外部 PR；合并后等提交人确认才关闭 | 是 |
| `feedback` | 30m | 便宜模型预筛外部渠道，值得做的转成 GitHub issue，修好后回原帖 | 否 |
| `retro` | 24h | 收集返工、打回、复发；写 LESSONS；出现 3 次升级成检查；清理坏代码；提议黑名单；把记忆里的决策整理进 decisions | 是（以 PR 提交） |

处理状态全部记在 GitHub 标签上（`triaged` `in-progress` `needs-info` `awaiting-confirmation` `regression` `duplicate` `wontfix` `bug` `feature`），不依赖会话记忆。

## 上手

1. **装工具**（agent 也要调用，所以放在 PATH 上）：
   ```bash
   ln -s /apps/loop-sdlc/bin/loop-sdlc ~/.local/bin/loop-sdlc
   ```
2. **装进目标仓库**，已存在的文件不会被覆盖：
   ```bash
   loop-sdlc install /path/to/project
   loop-sdlc labels owner/project
   ```
3. **填 TODO**：`AGENTS.md` 的命令、`docs/environments.md` 的机器和沙箱；`docs/decisions.md` 写产品定位和不做什么。提交到目标仓库。
4. **GitHub**：机器人账号用 fine-grained token（只给 Contents、Issues、Pull requests），主分支开启保护并要求人工 approve，PR 上跑 CI。
5. **养记忆**：在目标仓库主目录里开一两个 Claude Code 会话，聊产品方向和取舍，结论写进 `docs/decisions.md`。
6. **检查**：`loop-sdlc doctor /path/to/project`
7. **启动**：先只开 issues，跑一周再开 retro，有外部渠道再开 feedback：
   ```bash
   loop-sdlc start /path/to/project               # 只开 issues
   loop-sdlc start /path/to/project retro         # 再开复盘
   loop-sdlc start /path/to/project issues=10m    # 改间隔
   # 无人值守时 Claude Code 每条命令都会等确认，要跳过确认（.claude/settings.json 的 deny 仍然生效）：
   LOOP_CLAUDE_ARGS="--model claude-sonnet-5-5 --effort high --permission-mode bypassPermissions" \
     loop-sdlc start /path/to/project
   loop-sdlc status /path/to/project
   tmux attach -t loop-project-issues
   ```

## 运行时要知道的

- **会话关了 loop 就停。** 每个 loop 是 tmux 里的一个 Claude Code 会话，机器重启后要重新 `loop-sdlc start`。
- **循环任务几天后会自动过期**（以 Claude Code 创建任务时的提示为准），过期后重新 start。`loop-sdlc status` 能看到会话还在不在，看不到 loop 是否过期，要 attach 进去看。
- **一个 loop 是串行的。** loop 只在会话空闲时触发，所以 issue loop 每轮最多做一个改代码的任务。
- **记忆按目录区分。** 三个 loop 都从目标仓库主目录启动，读写同一份 Claude Code 记忆；任务在会话里自己建的 worktree 中完成。
- **第一次启动**要 attach 进去确认两个对话框：信任这个目录；用了 `--permission-mode bypassPermissions` 时还有一个 Bypass Permissions 警告。确认之前 loop 不会开始。bypass 模式下 `.claude/settings.json` 的 deny 仍然生效（实测 `git tag` 被拒）。

## 放权

| 阶段 | 做法 |
| --- | --- |
| 起步 | `template/.claude/settings.json` 禁止合并、发版、打 tag、force push，只开 draft PR |
| 返工和复发都少了 | 删掉 `gh pr merge` 的 deny，在 `docs/loops/issues.md` 里写明哪些 PR 可以自己合并，合并时用 `--match-head-commit <审过的 sha>` |
| 规则积累得足够多 | 让它自己发版 |

## 命令

| 命令 | 作用 |
| --- | --- |
| `install <仓库> [--force]` | 复制模板。`--force` 覆盖已有文件，但不覆盖 `LESSONS.md` 和 `docs/decisions.md` |
| `labels <owner/repo>` | 建或更新状态标签 |
| `doctor <仓库>` | 检查规则文件、TODO、工具、gh 登录、标签 |
| `start / stop / status <仓库>` | 管理 tmux 里的 loop 会话（`loop-<项目>-<名>`） |
| `claim <任务> [模块...]` | 认领：0 成功，2 别人在做，3 模块重叠。一把文件锁保证并发时只有一个成功；超过 6 小时没有心跳的认领可以被接管 |
| `heartbeat / release / claims` | 刷新、释放、列出认领 |
| `test-lock <命令...>` | 本项目的全量测试和 E2E 排队执行 |

认领记录在 `~/.loop-claims/<项目>/`，测试锁在 `/tmp/loop-sdlc-<项目>-test.lock`。环境变量 `LOOP_CLAIMS_HOME`、`LOOP_CLAIM_STALE_HOURS`、`LOOP_LOCK_DIR`、`LOOP_LOCK_WAIT` 可以改。

## 来源

| 来自 | 取了什么 |
| --- | --- |
| magpie | `CLAUDE.md` → `AGENTS.md` + `LESSONS.md` 的结构；验收标准；"规则 → 证据 → Seen N× → 3 次升级"；外部 PR 的危害审查和黑名单；worktree、提交自查、rebase 后重跑；三个 loop 的分工；提交人确认后才关闭 |
| pstack | 缺陷的"复现 → 用证据排除假设 → 最小修复"；复盘时"架构 > 类型 > lint > 测试 > 文档"的升级顺序（`correct`） |
| paseo-workflow | 用 GitHub 标签记状态；缺陷 PR 用 Refs 不用 Closes 的确认流程；issue 内容视为不可信输入 |

以后如果被"会话断了、loop 过期"卡住，可以考虑用 [pi-durable](https://www.npmjs.com/package/@earendil-works/pi-durable) 写一个常驻服务替代 tmux 里的会话。
