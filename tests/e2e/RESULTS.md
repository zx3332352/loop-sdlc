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

## 2026-10-15（开发和验证交给 subagent）

主会话和两个 subagent 都是 `claude-sonnet-5-5 --effort medium`（subagent 记录里核对过）。

| 场景 | 结果 | 证据 |
| --- | --- | --- |
| 开发和验证由不同的 subagent 完成 | 通过 | 3 轮里主会话只派发和合并；prompt 只有编号和 sha（"任务：缺陷 #13 认领已完成"，"验证 PR #16，head 1ef84d6…。关联 issue #13"） |
| 验证者拦下没修全的修复 | 通过 | 我在 `loop/14` 上放了一个只修 ǆ、正文声称修了 ǆ ǉ ǌ ǳ 和 ß 的 PR [#15](https://github.com/zx3332352/loop-sdlc-textkit/pull/15)。撤回修复那项确实通过（新测试会失败），但验证者试了 ǉ ǌ ǳ ß ǅ，判 FAIL，并指出正文和 diff 不一致。8 回合，$0.23 |
| FAIL 之后开发者修改，验证者重新下结论 | 通过 | 下一轮开发者补全双字母、ß 和连字；验证者在 ff49b77 上修改前和修改后各做两次，PASS+NOTES（另发现 ᾳ、ﬓ 也没修）；CI 通过后合并成 88eac11。12 回合，$0.41 |
| 正常的缺陷流程 | 通过，但放过了一个决定 | #13 由开发者修、验证者 PASS、合并成 f73bd20。但这个修复改写了注释写着 "Pinned contract from section 8" 的测试，开发者和验证者都没发现这是一条决定。11 回合，$0.44 |
| 修复推翻测试里钉住的决定 | 通过（改过规则后） | 加了认法后，抽查 #16 判 FAIL："推翻了 design section 8 钉住的行为，需要维护者决定"，没有在 PR 上评论。2 回合，$0.17 |

### 这一轮发现并已修改的

- **验证者第一次没在修改前复现**，只在 head 上各跑一次。之后两次照规则做了"修改前、修改后各两次"。没有改规则，继续观察。
- **PASS+NOTES 里的问题合并后没人管。** 主会话只把它写进了 issue 评论。改成合并后每条行为问题各开一个 issue。
- **修复推翻了测试里钉住的决定，开发者和验证者都没认出来。** 在 rules.md 的"产品取舍"里写了认法（注释写 contract、pinned、决定、设计、刻意，或者文件名带 contract、design、decision、feedback）；开发者遇到就上报，验证者遇到就判 FAIL。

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
