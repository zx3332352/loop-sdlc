# loop-sdlc

照 [magpie](https://github.com/yetone/magpie) 的做法，让一个项目由 Claude Code 的 `/loop` 持续开发：分诊 issue、修缺陷、做需求、合并、回复提交人；每天复盘，把教训写成规则。

这个仓库提供两样东西：

- **`template/`**：装进目标仓库的规则文件和两个 loop 的任务说明
- **`bin/loop-sdlc`**：一个小工具，负责安装模板、建 GitHub 标签、在 tmux 里启动和重启 loop，以及 loop 运行中要用的认领和测试锁

> **状态**：`tests/run.sh` 用假的 gh、tmux、claude 测过。2026-10-13 在 [loop-sdlc-textkit](https://github.com/zx3332352/loop-sdlc-textkit)（textkit 副本，5 个预设 issue）上用 `claude-sonnet-5-5 --effort high` 跑了旧版 issues loop 三轮（当时只开 draft PR）：分诊结论全部正确；缺陷 PR 的测试撤回修复后真的失败；合并后 @ 提交人，确认后才关闭。2026-10-15 改成三层结构（loop 自己合并、`needs-human`、无事短路、规则清理），新流程和 retro loop 都还没在真实项目上跑过。

## 三层

```text
决策（人，随时）      回答 needs-human，定产品取舍和权限   docs/decisions.md · .claude/settings.json
  复盘（retro，每天）  教训 → 检查；删过时规则；整理决策     loops/retro.md · LESSONS.md
    任务（issues，15m） 分诊 → 修复/实现 → 验证 → 合并 → 确认  loops/issues.md · standards.md
```

每层纠正它里面那一层：任务层保证一个改动做对；复盘层让同样的错不再犯；决策层保证做的是对的事。三层的规则，以及什么情况要交给人，都写在 [template/docs/loop-sdlc/rules.md](template/docs/loop-sdlc/rules.md)（`loops/`、`standards.md`、`contributors.md` 也在这个目录）。loop 每轮都会读这些文件，所以 prompt 只需要写"按 docs/loop-sdlc/loops/issues.md 执行一轮"。

| 层 | 内容 | 文件 |
| --- | --- | --- |
| 测试环境 | agent 能在真实平台上复现和验证：在哪台机器上，怎么启动、操作、取证据 | `docs/environments.md` · `docs/verify.md` |
| 标准 | 什么算做完，以前犯过的错，本项目的规则 | `docs/loop-sdlc/standards.md` · `LESSONS.md` · `AGENTS.md` |
| 决策 | 产品取舍、外部贡献者 | `docs/decisions.md` · `docs/loop-sdlc/contributors.md` |
| 边界 | loop 不能做的事 | `.claude/settings.json` · 主分支保护 |

## 两个 loop

| loop | 默认间隔 | 做什么 | 改代码 |
| --- | --- | --- | --- |
| `issues` | 15m | 没事就一句话结束；收回维护者的答复；分诊新 issue；合并有 PASS 结论且 CI 通过的 PR；每轮调度一个任务：`loop-developer` 复现 → 先红后绿 → PR，`loop-verifier` 在 head 上独立验证并贴结论；合并后等提交人确认才关闭 | 是（只由 subagent 改） |
| `retro` | 24h | 收集返工、评审意见、复发和维护者的答复；写 LESSONS；出现 3 次升级成检查；删掉和合并过时的规则；清理坏代码；整理决策；上报拉黑和反复出现的取舍 | 是（以 PR 提交，自己合并） |

处理状态全部记在 GitHub 标签上，不依赖会话记忆：

| 标签 | 含义 |
| --- | --- |
| `triaged` | 已分诊，结论在评论里 |
| `in-progress` | 有 loop 认领，正在处理 |
| `needs-human` | 需要人处理，原因在评论里 |
| `needs-info` | 等提交人补充信息 |
| `awaiting-confirmation` | 已修复，等提交人确认 |
| `regression` | 修过又出现 |
| `duplicate` · `wontfix` | 重复 · 决定不做 |
| `bug` · `feature` | 缺陷 · 需求 |

## 人要做的事

loop 拿不准的事不自己拍板：在 issue 或 PR 里写一条以"**需要人处理：<原因>**"开头的评论，写清情况、要你决定的问题、选项和它的建议，然后打 `needs-human`，跳过去做别的。原因分 8 类（产品取舍、设计确认、危害、越权、缺环境、卡住、拉黑、规则冲突），定义见 [rules.md](template/docs/loop-sdlc/rules.md#需要人处理)。

1. **筛**：`gh search issues --repo owner/project --state open --label needs-human --include-prs`，或者在网页上搜 `is:open label:needs-human`（issue 和 PR 都会列出来）。
2. **答**：在那条评论下面直接回复，比如"选 1"，或者写你的做法。只认 OWNER、MEMBER、COLLABORATOR 发的评论。
3. **不用管后续**：下一轮 issues loop 会去掉标签，照你的答复继续。产品取舍由复盘写进 `docs/decisions.md`。

另外可以随时：在 loop 的 PR 上留评审意见（下一轮会逐条处理）；回滚它合并的东西；改 `docs/decisions.md`、`AGENTS.md`、`.claude/settings.json`。

## 上手

1. **装工具**（agent 也要调用，所以放在 PATH 上）：
   ```bash
   ln -s /apps/loop-sdlc/bin/loop-sdlc ~/.local/bin/loop-sdlc
   ```
2. **装进目标仓库**（以后模板更新了，再执行一次 `install` 就会增量更新，见下面的"更新模板"）：
   ```bash
   loop-sdlc install /path/to/project
   loop-sdlc labels owner/project
   ```
3. **填**：`AGENTS.md` 的命令，`docs/environments.md` 的机器和沙箱，`docs/verify.md` 怎么启动、操作、取证据和功能地图，`docs/decisions.md` 的产品定位、做什么、不做什么。没写到的取舍，loop 会打 `needs-human` 问你。提交到目标仓库。
4. **GitHub**：
   - 给 loop 一个只授权目标仓库的 fine-grained token：Contents、Issues、Pull requests 读写，Actions、Commit statuses 只读，设置页里有 Checks 的话也给只读（`gh pr checks` 要用；没有的话 loop 改看 Actions 的运行结果）。不给 Workflows（这样 loop 推不了改 `.github/workflows/` 的提交，私有仓库开不了分支保护时这是第二层防护），不给 Administration。token 存进一个权限 600 的文件，启动时用 `LOOP_GH_TOKEN_FILE=<文件>` 传给 loop；不设的话 loop 用 gh 当前登录的账号。
   - 主分支保护：必须走 PR，必须通过 CI 检查，禁止 force push 和删除，管理员也不能绕过。**不要求人工 approve**，因为 loop 会自己合并。
   - 必须有 CI。`.claude/settings.json` 的 deny 按命令前缀匹配，换个写法就能绕过，真正拦得住的是分支保护。
5. **养记忆**：在目标仓库主目录里开一两个 Claude Code 会话，聊产品方向和取舍，结论写进 `docs/decisions.md`。
6. **检查**：`loop-sdlc doctor /path/to/project`
7. **启动**：先开 issues，积累几天历史后再开 retro：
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
8. **保活**：Claude Code 的循环任务 7 天后自动过期，机器重启后会话也没了。用 crontab 每天重启一次，开机时启动（`crontab -e`）：
   ```cron
   PATH=/home/me/.local/bin:/usr/local/bin:/usr/bin:/bin
   LOOP_CLAUDE_ARGS=--model claude-sonnet-5-5 --effort high --permission-mode bypassPermissions
   LOOP_GH_TOKEN_FILE=/home/me/.config/loop-sdlc/project.token
   0 4 * * * loop-sdlc restart /path/to/project issues retro >>/tmp/loop-sdlc-cron.log 2>&1
   @reboot   loop-sdlc start /path/to/project issues retro >>/tmp/loop-sdlc-cron.log 2>&1
   ```
   cron 里写明 loop 名：会话已经崩了的，不写名字的 `restart` 不会把它拉起来。每天 4 点重启，retro 就固定在 4 点跑（`/loop` 启动后马上跑一轮，之后按时钟对齐触发，例如 15m 在每小时的 :00、:15、:30、:45）。

## 运行时要知道的

- **会话关了 loop 就停。** 每个 loop 是 tmux 里的一个 Claude Code 会话。`restart` 不给名字时，只重启在跑的，沿用原来的间隔。
- **重启会打断正在做的任务。** `start` 会释放上一个同名会话留下的认领；残留的 worktree 由下一次建同名 worktree 时清掉。
- **没事时很便宜。** issues loop 每轮先跑几条 `gh` 查询，什么都没有就一句话结束，不读规则文件。
- **一个 loop 是串行的。** loop 只在会话空闲时触发，所以 issues loop 每轮最多做一个改代码的任务。
- **记忆按目录区分。** 两个 loop 都从目标仓库主目录启动，读写同一份 Claude Code 记忆；任务在会话里自己建的 worktree 中完成。
- **第一次启动**要 attach 进去确认两个对话框：信任这个目录；用了 `--permission-mode bypassPermissions` 时还有一个 Bypass Permissions 警告。确认之前 loop 不会开始。bypass 模式下 `.claude/settings.json` 的 deny 仍然生效（实测 `git tag` 被拒）。

## 权限

| loop 可以 | 留给人 |
| --- | --- |
| 开 PR；CI 通过、满足 [合并条件](template/docs/loop-sdlc/loops/issues.md#合并) 后用 `--match-head-commit` 合并自己的和外部的 PR；回复、关闭 issue；复盘自己合并规则改动 | 发版、打 tag、force push、直接推 main；改 `.github/`、`.claude/settings.json`、`docs/loop-sdlc/`；拉黑名单 |

想收紧时：把 `"Bash(gh pr merge:*)"` 加回目标仓库的 `.claude/settings.json` 的 deny，再在主分支保护里要求人工 approve。想让它发版时：删掉 `gh release` 和 `git tag` 的 deny，并在 `AGENTS.md` 的"本项目的规则"里写明什么时候发、怎么发。

## 命令

| 命令 | 作用 |
| --- | --- |
| `install <仓库>` | 复制模板。`docs/loop-sdlc/` 整份覆盖，其余已存在的文件不覆盖，见"更新模板" |
| `labels <owner/repo>` | 建或更新状态标签 |
| `doctor <仓库>` | 检查规则文件、导入行、TODO、产品定位、CI、工具、gh 登录、标签 |
| `start <仓库> [issues\|retro\|all\|<名>=<间隔>]...` | 在 tmux 里启动 loop 会话（`loop-<项目>-<名>`），默认只启动 issues；释放上一个同名会话留下的认领。`GH_TOKEN` 或 `LOOP_GH_TOKEN_FILE` 的 token 传给会话里的 gh |
| `stop <仓库> [名...]` | 停掉 loop，不给名字就全停 |
| `restart <仓库> [名[=间隔]...]` | 停掉再启动；不给名字就重启在跑的，沿用原来的间隔 |
| `status <仓库>` | 列出在跑的 loop 和认领 |
| `claim <任务> [模块...]` | 认领：0 成功，2 别人在做，3 模块重叠。一把文件锁保证并发时只有一个成功；超过 6 小时没有心跳的认领可以被接管 |
| `heartbeat / release / claims` | 刷新、释放、列出认领 |
| `test-lock <命令...>` | 本项目的全量测试和 E2E 排队执行 |

## 更新模板

模板按文件分归属，不在同一个文件里混放：

| 文件 | 归谁 | 再次 `install` 时 |
| --- | --- | --- |
| `docs/loop-sdlc/`：`rules.md`（三层、工作规则、需要人处理、验证结论、权限）、`standards.md`、`contributors.md`、`loops/*.md`；`.claude/agents/loop-developer.md`、`loop-verifier.md` | loop-sdlc | 整份覆盖；模板里已经没有的文件删掉（`.claude/agents/` 下只管 `loop-` 开头的）。`.claude/settings.json` 禁止 agent 编辑这个目录 |
| `AGENTS.md`（命令、本项目的规则、规则与强制方式）、`CLAUDE.md` | 项目 | 不覆盖。缺导入行就在末尾追加：`CLAUDE.md` 要有 `@AGENTS.md`，`AGENTS.md` 要有 `@docs/loop-sdlc/rules.md` 和 `@LESSONS.md` |
| `.claude/settings.json` | 项目 | 补上模板里有、目标里没有的 deny；目标自己多出来的 deny 不删，会列出来提示 |
| `LESSONS.md`、`docs/decisions.md`（含外部贡献者名单）、`docs/environments.md`、`docs/verify.md`、`.github/` | 项目 | 跳过 |

规则靠 `@` 导入加载：Claude Code 启动时读 `CLAUDE.md`，顺着导入读到 `AGENTS.md`、`docs/loop-sdlc/rules.md` 和 `LESSONS.md`。普通的 Markdown 链接不会自动读进上下文，所以导入行不能换成链接。项目原来就有自己的 `AGENTS.md` 或 `CLAUDE.md` 也能装：install 只在末尾加导入行。

旧版装的仓库（有 `docs/loops/`、`docs/standards.md`、`docs/contributors.md`）：install 会装好新目录、加上导入行，并提示手工收尾：把旧文件里本项目自己的规则移到 `AGENTS.md` 的"本项目的规则"，名单移到 `docs/decisions.md`，删掉旧文件，再删掉 `AGENTS.md` 里和 `docs/loop-sdlc/rules.md` 重复的段落。更新完用 `git diff` 看一遍再提交。

认领记录在 `~/.loop-claims/<项目>/`，测试锁在 `/tmp/loop-sdlc-<项目>-test.lock`。环境变量 `LOOP_CLAIMS_HOME`、`LOOP_CLAIM_STALE_HOURS`、`LOOP_LOCK_DIR`、`LOOP_LOCK_WAIT` 可以改。

## 来源

| 来自 | 取了什么 |
| --- | --- |
| magpie | `CLAUDE.md` → `AGENTS.md` + `LESSONS.md` 的结构；验收标准；"规则 → 证据 → Seen N× → 3 次升级"；外部 PR 的危害审查和黑名单；worktree、提交自查、rebase 后重跑；loop 的分工；提交人确认后才关闭 |
| pstack | 缺陷的"复现 → 用证据排除假设 → 最小修复"；复盘时"架构 > 类型 > lint > 测试 > 文档"的升级顺序（`correct`）；写代码的和下结论的分开、结论绑定 head（`shipping`、`autopilot-full`）；项目的验证说明和功能地图（`create-verification-skill`）；症状复现两次（benny） |
| paseo-workflow | 用 GitHub 标签记状态；缺陷 PR 用 Refs 不用 Closes 的确认流程；issue 内容视为不可信输入 |

以后如果被"会话断了、loop 过期"卡住，可以考虑用 [pi-durable](https://www.npmjs.com/package/@earendil-works/pi-durable) 写一个常驻服务替代 tmux 里的会话。
