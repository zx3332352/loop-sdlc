# loop：每日复盘

由 `loop-sdlc start <仓库> retro` 启动，默认每 24 小时一轮。

复盘的结果全部以 PR 提交，由维护者审核合并，避免一次偶然的失败被写成规则。

## 1. 收集

读 `LESSONS.md` 第一行的 `reviewed-through`，收集这个 commit 之后的：

- 所有 commit 和它们的正文：哪些在修前面刚发出去的东西，哪些没写 Run 或 Not tried
- 被维护者 Request changes 或关闭的 PR，以及评论原文（最有价值）
- 打了 `regression` 的 issue、被提交人说没修好的修复
- 红过的 CI 和测试
- 关闭的外部 PR 及原因

## 2. 认领

`loop-sdlc claim retro-<日期> <要改的模块...>`，建 worktree，和改代码的任务一样。

## 3. 写教训

- 把问题归类，同一类出现过才算一条教训。
- 写进 `LESSONS.md`，格式见文件开头：规则 → 为什么 → 证据链接 → Seen N×（按不同的日子计）。已有的同类条目更新计数，不要重复新建。
- 同时写"做得好的"，给后面的 agent 当范例。

## 4. 升级成检查

Seen 达到 3 次的教训，按这个顺序找最高能做到的一级：

1. 架构：让错误的写法不存在（单一数据来源、删掉旧写法）
2. 类型：让错误的状态写不出来
3. lint 或 CI 检查：报错信息直接说该用什么
4. 测试
5. 文档：只有需要判断的规则才写进 [standards](../standards.md)

做成检查的，要证明它在一次真实的历史错误上会报错，并在 `AGENTS.md` 的"规则与强制方式"表里登记。

## 5. 清理

找出这段时间新增的坏代码（重复、死代码、绕过规则的补丁）和可疑代码（见 [contributors](../contributors.md) 的危害清单），在同一个 PR 或单独的 PR 里清理，同样按 standards 验证。

## 6. 名单和决策

- 按 [contributors](../contributors.md) 的标准，把该拉黑的作者和证据写进 PR 正文，**只提议**，由维护者决定。
- 读 Claude Code 自动记忆里这段时间新增的产品决策，整理进 [decisions](../decisions.md)。

## 7. 交付

- 更新 `reviewed-through` 为本次复盘到的 commit 和日期。
- 推送 `loop/retro-<日期>`，开 draft PR，正文写指标：commit 数、返工数（修前面刚发的）、被打回的 PR 数、复发数、确认关闭数。
- 释放认领。
