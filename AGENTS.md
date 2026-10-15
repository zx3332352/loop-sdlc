# Notes for coding agents

本仓库是 loop-sdlc 本身：`template/` 是装进目标仓库的文件，`bin/loop-sdlc` 是工具。

- 改 `bin/loop-sdlc` 后跑 `tests/run.sh` 和 `~/.local/bin/shellcheck -x bin/loop-sdlc tests/run.sh`，都要干净。测试不碰真实的 GitHub、tmux、`~/.loop-claims`。
- 改了命令、标签、文件布局，同一个提交里更新 README 的对应表格，以及 `template/docs/loop-sdlc/`、`template/AGENTS.md` 里引用它的地方。
- `template/docs/loop-sdlc/` 归 loop-sdlc，install 时整份覆盖；`template/` 里其他文件归项目，只在不存在时写入。通用规则写进 `docs/loop-sdlc/`，要由项目填写或积累的内容放在它外面，不要在同一个文件里混放。
- `template/` 里的文字是给目标项目的 agent 读的：每句话都是它会照做的指令，写具体、可执行的话。项目名用 `{{PROJECT}}`，install 时替换。
- 一个事实只写一处，其他地方用链接。
