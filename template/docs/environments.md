# 环境

agent 在这里列出的真实环境里复现和验证。`loop-sdlc doctor` 会检查这里还有没有 TODO。

## 机器

<!-- TODO：项目支持哪些平台就列哪些。只跑 Linux 的项目，留第一行即可 -->

| 平台 | 怎么进 | 代码放哪 | 怎么同步 | 怎么测 |
| --- | --- | --- | --- | --- |
| Linux（本机） | — | worktree | — | `loop-sdlc test-lock TODO` |
| macOS | `ssh TODO` | `TODO` | `git fetch && git checkout --detach <sha>` | `TODO` |
| Windows | `ssh TODO` | `TODO` | 同上 | `TODO` |
| Windows 里的 Linux（WSL2） | `ssh TODO wsl -d <发行版>` | `TODO` | 同上 | `TODO` |

规则：

- 提交人报告的是哪个平台、哪个界面（GUI、CLI、Web），就在那里复现。交叉编译能过不等于测过。
- 远程机器上也用临时 HOME，不碰那台机器上的真实配置。

## 沙箱

<!-- TODO：说明测试怎么隔离，例如 HOME=$(mktemp -d)、凭证副本放哪 -->

## 浏览器

需要时用 Playwright MCP。要登录的站点用 Xvfb 里有界面的 Chromium 加固定的 `--user-data-dir`，第一次登录由人完成。整台机器只开一个浏览器，用完关掉标签页。
