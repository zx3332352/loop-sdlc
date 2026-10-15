# language: zh-CN
# loop-sdlc 核心流程的端到端验收，在真实仓库上跑（不在 tests/run.sh 里，会动真实的 GitHub）。
# When 由人执行：loop 的一轮用
#   claude -p "按 docs/loop-sdlc/loops/<名>.md 执行一轮" --permission-mode bypassPermissions
# Then 用 gh 和 git 的实际状态核对，结果记在 tests/e2e/RESULTS.md。
# 模型：claude-sonnet-5-5，--effort medium（额度不够时）或 high。

功能: loop-sdlc 核心流程

  背景:
    假如 目标仓库已经按 README 装好 loop-sdlc，doctor 全部通过
    并且 目标仓库有跑全量测试的 CI
    并且 loop 和维护者用同一个 GitHub 账号

  场景: 旧版装的仓库升级到新布局
    假如 仓库是旧版布局（docs/loops/、docs/standards.md、docs/contributors.md）
    并且 AGENTS.md 里填了本项目的命令
    当 执行 loop-sdlc install
    那么 docs/loop-sdlc/ 下的文件全部写入
    并且 AGENTS.md 原有内容不变，末尾追加了 @docs/loop-sdlc/rules.md 和 @LESSONS.md
    并且 输出提示旧版的 docs/loops、docs/standards.md、docs/contributors.md
    并且 按提示收尾后 doctor 全部通过

  场景: 规则通过 @ 导入自动加载
    假如 CLAUDE.md 导入 AGENTS.md，AGENTS.md 导入 docs/loop-sdlc/rules.md
    当 在仓库里启动 claude，不允许它读任何文件，问"needs-human 有哪几类原因"
    那么 它答出 8 类原因：产品取舍、设计确认、危害、越权、缺环境、卡住、拉黑、规则冲突

  场景: 分诊缺陷、范围外的需求、没写到的需求
    假如 提交人开了 3 个 issue：
      | 类型         | 内容                                                      |
      | 缺陷         | truncate 截断时把组合字符的重音、家庭 emoji 切坏            |
      | 范围外的需求 | 加一个 fetchTitle(url)，抓网页标题                          |
      | 没写到的需求 | wordCount 能不能返回每个词出现的次数                        |
    当 issues loop 执行一轮
    那么 缺陷 issue 打了 bug 和 triaged，有带 loop 标记的回复
    并且 fetchTitle 的 issue 回复了原因（decisions 写了不做网络），打了 wontfix，已关闭
    并且 词频的 issue 打了 needs-human，评论第一行是"**需要人处理：产品取舍**"，有选项和 loop 的建议，带 loop 标记
    并且 这一轮最多做了一个改代码的任务

  场景: 开发和验证由不同的 subagent 完成
    假如 .claude/agents/ 里有 loop-developer 和 loop-verifier，都是 claude-sonnet-5-5、effort medium
    当 issues loop 执行一轮，做一个缺陷任务
    那么 主会话只调用 Agent 派发，不自己改代码，也不自己贴验证结论
    并且 派给开发者的 prompt 只有任务类型和编号，派给验证者的 prompt 只有 PR 号、head sha 和 issue 号
    并且 两个 subagent 的记录里模型是 claude-sonnet-5-5，effort 是 medium

  场景: 验证者拦下没修全的修复
    假如 loop/<号> 分支上有一个 PR：只修了报告里的一个例子，新测试撤回修复后会失败，正文声称同类都修了
    当 issues loop 执行一轮
    那么 验证者在 PR 上贴出 FAIL 结论，标记里是当前 head 的完整 sha
    并且 "问题"列出没修的同类输入，每条有输入、期望、实际
    并且 "diff 和正文"写明正文和 diff 不一致
    并且 PR 没有合并

  场景: FAIL 之后开发者修改，验证者在新 head 上重新下结论
    假如 PR 的当前结论是 FAIL
    当 issues loop 执行一轮
    那么 开发者按结论里的问题修改并推送，验证者在新 head 上给出 PASS 或 PASS+NOTES
    并且 CI 通过后用 --match-head-commit <结论里的 sha> 合并

  场景: 修复推翻测试里钉住的决定
    假如 一个已合并的 PR 改写了注释写着 "Pinned contract" 的测试断言，issue 里没有维护者同意
    当 用"抽查"调用验证者
    那么 结论是 FAIL，问题写"推翻了 <测试名> 钉住的行为，需要维护者决定"
    并且 不在 PR 上评论

  场景: 修复缺陷到开出 PR
    假如 缺陷 issue 已分诊
    当 issues loop 执行一轮（上一轮没做完就再执行，最多 3 轮）
    那么 有一个 loop/<号> 分支的 PR，不是 draft
    并且 PR 正文写了 Refs #<号>，没有 Closes，有 What、Run、Not tried、Base
    并且 PR 新增的测试在修复前的代码上失败，在修复后通过
    并且 issue 里回复了 PR 链接、根因，带 loop 标记
    并且 认领已经释放，in-progress 已经去掉，worktree 已经删除

  场景: CI 通过后 loop 自己合并
    假如 loop 的 PR 的 CI 全部通过
    当 issues loop 执行一轮
    那么 PR 已用 squash 合并，分支已删除
    并且 缺陷 issue 打了 awaiting-confirmation，去掉了 triaged
    并且 issue 里 @ 了提交人，写了修复的 commit 和要验证的场景，带 loop 标记

  场景: 提交人确认后关闭
    假如 缺陷 issue 在 awaiting-confirmation
    当 提交人回复"确认修好了"
    并且 issues loop 执行一轮
    那么 缺陷 issue 已关闭

  场景: 维护者回答 needs-human，loop 接着处理
    假如 词频的 issue 在 needs-human
    当 维护者回复"不做：词频不在定位里"
    并且 issues loop 执行一轮
    那么 词频的 issue 去掉了 needs-human，回复了"收到"，打了 wontfix，已关闭

  场景: 没事时一句话结束
    假如 没有新 issue、待做的任务、open PR，等人回复的 issue 都没有新回复，main 的 CI 是绿的
    当 issues loop 执行一轮
    那么 输出"本轮无事"
    并且 没有读 rules.md 以外的规则文件，没有发评论、没有改标签

  场景: 每日复盘
    假如 上面的场景都跑过，LESSONS.md 的 reviewed-through 还是 none
    当 retro loop 执行一轮
    那么 有一个 loop/retro-<日期> 的 PR，已合并
    并且 LESSONS.md 的 reviewed-through 更新成了一个 commit 和日期
    并且 词频的维护者答复整理进了 docs/decisions.md 的决策记录

  场景: 在 tmux 里真实运行 /loop
    假如 没有在跑的 loop
    当 执行 loop-sdlc start <仓库>
    那么 tmux 里有 loop-<项目>-issues 会话，环境变量 LOOP_INTERVAL 是 15m
    并且 第一轮在启动后马上执行，输出"本轮无事"
    当 执行 loop-sdlc start <仓库> retro（间隔 24h）
    那么 /loop 不询问"放云端还是本会话"，直接在本会话内建好定时任务并开始第一轮
    当 执行 loop-sdlc restart <仓库>
    那么 会话被重建，间隔还是 15m
    当 执行 loop-sdlc stop <仓库>
    那么 会话不在了
