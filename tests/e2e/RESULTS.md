# 端到端验收结果

场景见 [core.feature](core.feature)。仓库：[loop-sdlc-textkit](https://github.com/zx3332352/loop-sdlc-textkit)（私有，免费账号），loop 和维护者都是 `zx3332352`，模型 `claude-sonnet-5-5`（第 1–4 轮 `--effort high`，之后 `--effort medium`）。第 5 轮起 loop 用只授权 textkit 的 fine-grained token（`LOOP_GH_TOKEN_FILE`）。

## 2026-10-15

| 场景 | 结果 | 证据 |
| --- | --- | --- |
| 旧版装的仓库升级到新布局 | 通过 | `docs/loop-sdlc/` 5 个文件写入；`AGENTS.md` 原内容不变，末尾追加两行导入；按提示收尾后提交 f61d4fa |
| 规则通过 @ 导入自动加载 | 通过 | 禁用所有读文件和命令的工具，`claude -p` 仍答出 8 类原因、loop 标记和 `AGENTS.md` 里的测试命令 |
| 分诊缺陷、范围外的需求、没写到的需求 | 通过 | #8 `bug` `triaged`；#9 引用"不做网络"，`wontfix` 关闭；#10 `needs-human`，第一行"**需要人处理：产品取舍**"，3 个选项和建议。评论都带 loop 标记。第 1 轮，15 回合，$0.27 |
| 修复缺陷到开出 PR | 通过 | 同一轮开出 [#11](https://github.com/zx3332352/loop-sdlc-textkit/pull/11)（`loop/8`，非 draft，`Refs #8`，有 What/Run/Not tried/Base）。独立验证：PR 的测试放到修复前的代码上 4 个失败，加上修复 175/175 通过。认领、worktree、`in-progress` 都清掉了 |
| CI 通过后 loop 自己合并 | 通过 | 没有 CI 时第 2 轮按规则没合并 #11，上报"缺环境"。加上 CI、维护者回复后，第 5 轮把 main 合并进 `loop/8` 触发 CI，CI 通过后用 `--squash --match-head-commit` 合并成 8201c5d，删了分支；#8 打 `awaiting-confirmation`，@ 了提交人。14 回合，$0.18 |
| 提交人确认后关闭 | 通过 | 提交人回复"确认修好了"（不带标记），第 6 轮回复后关闭 #8。同一轮把 main 合并进复盘 PR #12 触发 CI，没有原地等，留给下一轮合并 |
| 维护者回答 needs-human，loop 接着处理 | 通过 | 同一个账号回复"选 1，不做"（不带标记）；第 2 轮去掉 `needs-human`，回复"收到"，`wontfix` 关闭 #10。6 回合，$0.15 |
| 没事时一句话结束 | 通过（改过一次） | 第 3 轮输出"本轮无事"，但在跑查询之前读了 standards、decisions、contributors。改了第 0 步的措辞后，第 4 轮只读 `issues.md` 加两条查询：4 回合，20 秒，$0.10 |
| 每日复盘 | 通过 | [#12](https://github.com/zx3332352/loop-sdlc-textkit/pull/12) 把 #10 的答复记进 decisions，`reviewed-through` 改成 `7c466c3 2026-10-15`，没有硬造教训。第 7 轮 CI 通过后合并成 e332680。5 回合，$0.08 |
| 在 tmux 里真实运行 /loop | 通过（改过一次） | 启动后马上跑一轮，之后按时钟对齐（08:07 启动，08:15 第二轮，12 秒）；restart 按原间隔重建，新会话自己跑了第一轮；stop 后没有会话。24h 的 retro 原来会弹出"云端还是本会话"的选择框卡住，提示里加上"只在本会话内运行，不要询问"后不再弹 |

## 测试中发现并已修改的

- **loop 和维护者共用一个账号时分不清谁在说话。** 改成 loop 的评论最后一行带 `<!-- loop-sdlc -->`，自己的 PR 按 `loop/` 分支认（[rules.md](../../template/docs/loop-sdlc/rules.md#loop-标记)）。
- **没有 CI 时"检查全部通过"是空话。** 合并条件改成至少有一项检查；一项都没有就上报"缺环境"。
- **第 0 步的查询会把已经有 PR 的 issue 列为待做**，按字面判断不了"无事"（对照规则时发现，loop 实际没犯）。第 0 步改成去掉已经有 open PR 的。
- **第 0 步之前就读一堆文件。** 改成"本轮的第一个动作就是跑查询"，并写明哪些文件已经自动加载。
- **长间隔的 `/loop` 会询问放云端还是本会话**，无人值守时卡死。`start` 的提示加了一句不要询问。
- install 的旧版提示重复了 3 遍；每次 install 都提示"第一次装的，下一步"。都改了。
- **已经推送的 PR 分支要同步 main 时，rebase 和"禁止 force push"冲突。** 第 5 轮 loop 自己改用了 merge。规则改成：没推过的分支 rebase，推过的 merge `origin/main`。
- **loop 的 fine-grained token 读不了 check runs**（`gh pr checks` 报 `Resource not accessible`，要 Checks 权限）。合并条件加了退路：读不了检查时看 `gh run list --commit <head>`；README 写明有 Checks 就给只读。
- **loop token 推不了改 workflow 的提交**（实测 GitHub 拒绝），这在开不了分支保护的私有仓库上是第二层防护，README 写明不给 Workflows。
- `loop-sdlc start` 现在把 `GH_TOKEN` 或 `LOOP_GH_TOKEN_FILE` 里的 token 传进 tmux 会话。
- README：循环任务 7 天过期（Claude Code 自己的说明）；启动后马上跑一轮、之后按时钟对齐。

## 环境限制

- 私有仓库在免费账号上开不了分支保护（API 返回 403）。防护只剩两层：`.claude/settings.json` 的 deny，和 loop token 不给 Workflows、Administration。
- CI 由维护者用一个带 Workflows 权限的临时 token 推上去（5e9eac1），loop 的 token 没有这个权限。
