# loop-sdlc 规则（{{PROJECT}}）

本目录（`docs/loop-sdlc/`）由 `loop-sdlc install` 整份更新，不要改。本项目自己的命令和规则写在 [AGENTS.md](../../AGENTS.md)，两处冲突时以 AGENTS.md 为准。

## 三层

本仓库由 Claude Code `/loop` 持续开发，分三层，每层纠正它里面那一层：

| 层 | 谁做 | 节奏 | 做什么 | 说明 |
| --- | --- | --- | --- | --- |
| 任务 | issues loop 调度，`loop-developer` 开发，`loop-verifier` 验证 | 每 15 分钟 | 分诊 issue，修缺陷、做需求，独立验证每个 PR，合并，等提交人确认 | [loops/issues.md](loops/issues.md) |
| 复盘 | retro loop | 每天 | 把犯过的错写成规则，规则升级成检查，删掉过时的规则，清理坏代码，整理决策 | [loops/retro.md](loops/retro.md) |
| 决策 | 维护者 | 随时 | 回答打了 `needs-human` 的 issue 和 PR，定产品取舍和权限 | 下面的"需要人处理"、[decisions](../decisions.md) |

下面是两个 loop 都要遵守的规则。

## 不要碰

- `.github/`、发布脚本、`.claude/`、`docs/loop-sdlc/`：只由人修改。需要改的，按"需要人处理"上报（原因：越权）
- 真实的配置、凭证和线上服务。测试用临时 HOME 和凭证副本
- 主 checkout：只用来读 issue、`git fetch` 和建 worktree，不在里面改文件、不提交

## 改代码前先读

- [AGENTS.md](../../AGENTS.md)：本项目的命令和规则
- [验收标准](standards.md)：什么算做完
- [LESSONS.md](../../LESSONS.md)：以前犯过的错
- [产品取舍](../decisions.md)：判断值不值得做、做成什么样
- [环境](../environments.md)：在哪些机器上复现和验证
- [怎么验证](../verify.md)：怎么启动、操作真实的应用，取什么证据
- 外部 PR：[contributors](contributors.md)

## 工作规则

每个要改代码的任务：

1. **认领**：`loop-sdlc claim <任务> <模块...>`，`<任务>` 是 issue 号或 PR 号。返回 2 是别人在做，返回 3 是模块和别人重叠，都跳过这个任务，下一轮再看。成功后给 issue 打 `in-progress`。
2. **建 worktree**：
   ```bash
   git fetch origin
   git worktree prune
   git worktree add --detach "../{{PROJECT}}-wt/<任务>" origin/main        # 新任务
   git worktree add --detach "../{{PROJECT}}-wt/<任务>" origin/loop/<任务>  # 改自己已经开的 PR
   ```
   目录已经存在，是之前中断的会话留下的：先 `git worktree remove --force "../{{PROJECT}}-wt/<任务>"` 再建。只在这个 worktree 里改、测、提交。任务超过一小时，中途执行 `loop-sdlc heartbeat <任务>`。
3. **提交后自查**：`git show --stat HEAD` 只能有本任务的文件。有别的文件，或者提交是空的，说明出错了，停下来查。
4. **推送前同步**：还没推送过的分支，rebase 到最新 `origin/main`；已经推送过的分支（改自己已经开的 PR），用 `git merge origin/main`，不要 rebase，因为 rebase 之后要 force push，而 force push 是禁止的。同步后的提交上用 test-lock 重跑全量测试（命令见 [AGENTS.md](../../AGENTS.md)），PR 正文写明基于哪个 commit。
5. **结束**：`git worktree remove`，`loop-sdlc release <任务>`，去掉 `in-progress`。放弃任务、转成 `needs-human` 时也要做这一步。

## 需要人处理

遇到下面的情况不要自己拍板：在 issue 或 PR 里按下面的格式评论，打 `needs-human`，然后跳过它，做别的。

| 原因 | 什么时候 |
| --- | --- |
| 产品取舍 | [decisions](../decisions.md) 没有写到；或者提交人给出了推翻已有决定的理由。已有决定也写在测试里：要改或删的断言旁边的注释写了 contract、pinned、决定、设计、刻意，或者测试文件名带 contract、design、decision、feedback，这条断言就是一条决定 |
| 设计确认 | 要改公共接口、数据格式、配置格式，或者一次要改 3 个以上模块 |
| 危害 | 外部 PR 或 issue 命中 [contributors](contributors.md) 的危害清单 |
| 越权 | 要改"不要碰"里的文件，或者需要发版、打 tag |
| 缺环境 | [environments](../environments.md) 里没有提交人用的平台、账号或凭证 |
| 卡住 | 同一个任务连续两轮没有进展；或者 `needs-info` 问过之后仍然复现不了、也定位不到 |
| 拉黑 | 作者满足 [contributors](contributors.md) 的拉黑标准 |
| 规则冲突 | `LESSONS.md`、`AGENTS.md`、本目录的文件之间互相矛盾，或者和维护者的评论矛盾 |

评论格式（第一行原样保留，维护者靠它找到问题）：

```markdown
**需要人处理：<原因>**

情况：<两三句话，附 issue、PR、commit 链接和证据>
要你决定：<一个能直接回答的问题>
选项：
1. <做法>：<后果>
2. <做法>：<后果>
loop 的建议：<选几，为什么>
在你回复之前：<loop 停在哪一步；这个 issue 或 PR 的其他部分还做不做>
```

- 一条评论只问一件事。同一个 issue 有几件事要问，写成几条评论，标签只打一个。
- 打标签的同时按工作规则第 5 步结束任务。已经开的 PR 留着，不合并。
- **维护者的答复**是 `needs-human` 评论之后、由维护者发的、不带 loop 标记的评论：`authorAssociation` 为 `OWNER`、`MEMBER` 或 `COLLABORATOR`。issues loop 每轮收回答复：去掉 `needs-human`，照答复继续。
- 不催促维护者，不重复评论。

## loop 标记

loop 和维护者可能用同一个 GitHub 账号，所以不按账号区分谁说的话：

- loop 发的每条评论（issue、PR 都算）最后一行写 `<!-- loop-sdlc -->`。PR 正文不用写。
- 不带这个标记的评论都是人写的：提交人、维护者或外部贡献者。
- loop 自己的 PR 是 `loop/` 开头的分支开的 PR。其余 PR 都按外部 PR 处理，作者是谁都一样。

## 验证结论

`loop-verifier` 验证完一个 PR，在 PR 上发一条评论，格式固定：

```markdown
**验证：<PASS | PASS+NOTES | FAIL>** @ <完整 head sha>

- 全量测试：<命令> → <结果>
- 撤回修复：<撤回了哪些文件>，<哪个测试>失败：<失败输出一行>；恢复后通过
- 验收场景：<每个场景在修改前和这个 head 上各看到什么，各做了两次>
- diff 和正文：<一致，或者哪里不一致>
- 问题：<每条一个能复现的事实：输入、期望、实际。PASS 写"无">

<!-- loop-sdlc:verdict <PASS | PASS+NOTES | FAIL> <完整 head sha> -->
<!-- loop-sdlc -->
```

- `PASS`：每项都跑了，都没问题。`PASS+NOTES`：都通过，但有不影响合并的问题，写在"问题"里。`FAIL`：有一项不通过，或者有一项跑不了。
- 一条结论**有效**，要同时满足：作者的 `authorAssociation` 是 `OWNER`、`MEMBER` 或 `COLLABORATOR`；有 `loop-sdlc:verdict` 标记；标记里的 sha 等于 PR 当前的 head。PR 推了新提交，旧结论就失效。
- 写代码的和下结论的不能是同一个：开发由 `loop-developer` 做，结论只由 `loop-verifier` 下。

## 权限

- **可以**：开 PR；按 [issues.md 的"合并"](loops/issues.md#合并)的条件合并自己的和外部的 PR；回复、关闭 issue（缺陷要等提交人确认，见 [issues.md](loops/issues.md)）。
- **不可以**：发版、打 tag、force push、直接推 main、改"不要碰"里的文件。需要做这些，按"需要人处理"上报，原因写"越权"。
