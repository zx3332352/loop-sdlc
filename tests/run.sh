#!/usr/bin/env bash
# loop-sdlc 的测试：假的 gh、tmux、claude，临时目录，不碰真实的 GitHub、tmux 和 ~/.loop-claims。
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
BIN=$ROOT/bin/loop-sdlc
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export LOOP_CLAIMS_HOME=$T/claims LOOP_LOCK_DIR=$T/locks
mkdir -p "$LOOP_LOCK_DIR" "$T/fake"
fails=0 passes=0

ok() { passes=$((passes + 1)); echo "ok   $1"; }
bad() { fails=$((fails + 1)); echo "FAIL $1"; }
expect() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# 假命令：把参数记进日志。$FAKE/running 里列出的是"在跑"的 tmux 会话
export FAKE=$T
touch "$T/running"
cat >"$T/fake/claude" <<'EOF'
#!/usr/bin/env bash
echo "claude $*" >>"$FAKE/claude.log"
EOF
cat >"$T/fake/gh" <<'EOF'
#!/usr/bin/env bash
echo "gh $*" >>"$FAKE/gh.log"
case "$1 $2" in
"repo view") echo me/demo ;;
"label list") cat "$FAKE/gh-labels" 2>/dev/null ;;
esac
exit 0
EOF
cat >"$T/fake/tmux" <<'EOF'
#!/usr/bin/env bash
echo "tmux $*" >>"$FAKE/tmux.log"
s=${3#=}
case $1 in
has-session) grep -qxF -- "$s" "$FAKE/running" ;;
show-environment) grep -qxF -- "$s" "$FAKE/running" && echo "LOOP_INTERVAL=10m" ;;
kill-session) grep -qxF -- "$s" "$FAKE/running" && sed -i "/^$s\$/d" "$FAKE/running" ;;
esac
EOF
chmod +x "$T/fake/"*
ln -s "$BIN" "$T/fake/loop-sdlc"
export PATH=$T/fake:$PATH

repo=$T/demo
git init -q "$repo"
git -C "$repo" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init

# install
"$BIN" install "$repo" >"$T/out1"
expect "install 写入模板" "[[ -f $repo/docs/loop-sdlc/loops/issues.md && -f $repo/.claude/settings.json ]]"
expect "install 替换项目名" "grep -q 'demo' $repo/AGENTS.md && ! grep -rq '{{PROJECT}}' $repo --exclude-dir=.git"
expect "模板里没有 feedback loop" "[[ ! -e $repo/docs/loop-sdlc/loops/feedback.md ]]"
expect "install 拒绝非 git 目录" "! '$BIN' install $T/fake 2>/dev/null"

# 再次 install：docs/loop-sdlc/ 整份覆盖，项目的文件不动
M=$repo/docs/loop-sdlc
cp "$M/rules.md" "$T/rules.bak"
cp "$repo/AGENTS.md" "$T/agents.bak"
"$BIN" install "$repo" >"$T/out2"
expect "再装一次没有变化" "cmp -s $M/rules.md $T/rules.bak && cmp -s $repo/AGENTS.md $T/agents.bak && grep -q '不变：docs/loop-sdlc/rules.md' $T/out2 && ! grep -q 追加 $T/out2"
echo "被改坏" >>"$M/rules.md"
echo "旧版才有" >"$M/old.md"
sed -i 's/TODO/make test/g' "$repo/AGENTS.md"
echo "我的教训" >"$repo/LESSONS.md"
echo "我的决策" >>"$repo/docs/decisions.md"
"$BIN" install "$repo" >"$T/out3"
expect "受管文件恢复成模板" "cmp -s $M/rules.md $T/rules.bak && grep -q '更新：docs/loop-sdlc/rules.md' $T/out3"
expect "模板里已经没有的受管文件被删掉" "[[ ! -e $M/old.md ]] && grep -q '删除（模板里已经没有）：docs/loop-sdlc/old.md' $T/out3"
expect "项目的文件不动" "grep -q 'make test' $repo/AGENTS.md && grep -q '我的教训' $repo/LESSONS.md && grep -q '我的决策' $repo/docs/decisions.md && grep -q '跳过（已存在，内容归项目）：AGENTS.md' $T/out3"
G=$repo/.claude/agents
echo "被改坏" >>"$G/loop-verifier.md"
echo "旧版才有" >"$G/loop-old.md"
echo "项目自己的 agent" >"$G/mine.md"
"$BIN" install "$repo" >"$T/out3b"
expect "受管的 loop subagent 恢复成模板、旧的删掉" "! grep -q 被改坏 $G/loop-verifier.md && [[ ! -e $G/loop-old.md ]] && grep -q '删除（模板里已经没有）：.claude/agents/loop-old.md' $T/out3b"
expect "项目自己的 subagent 不动" "grep -q 项目自己的 $G/mine.md"
expect "subagent 的项目名被替换" "grep -q 'demo 的验证者' $G/loop-verifier.md && grep -q 'model: claude-sonnet-5-5' $G/loop-developer.md"
expect "--force 已经没有了" "! '$BIN' install --force 2>/dev/null"

# 项目原来就有自己的 AGENTS.md、CLAUDE.md：只在末尾加导入行，加一次
echo "我的 AGENTS" >"$repo/AGENTS.md"
echo "我的 CLAUDE" >"$repo/CLAUDE.md"
mkdir -p "$repo/docs/loops"
"$BIN" install "$repo" >"$T/out4"
"$BIN" install "$repo" >/dev/null
expect "已有的 AGENTS.md 只追加导入行" "[[ \$(head -1 $repo/AGENTS.md) == '我的 AGENTS' ]] && [[ \$(grep -cx '@docs/loop-sdlc/rules.md' $repo/AGENTS.md) == 1 && \$(grep -cx '@LESSONS.md' $repo/AGENTS.md) == 1 ]]"
expect "已有的 CLAUDE.md 只追加导入行" "[[ \$(head -1 $repo/CLAUDE.md) == '我的 CLAUDE' && \$(grep -cx '@AGENTS.md' $repo/CLAUDE.md) == 1 ]]"
expect "提示旧版的 docs/loops，只提示一次" "[[ \$(grep -c '旧版的位置' $T/out4) == 1 ]] && grep -q '注意：docs/loops 是旧版的位置' $T/out4"
"$BIN" doctor "$repo" >"$T/doc0"
expect "doctor 发现 AGENTS.md 没写全量测试命令" "grep -q '✗ AGENTS.md 写了用 loop-sdlc test-lock' $T/doc0"
rmdir "$repo/docs/loops"

S=$repo/.claude/settings.json
echo '{"permissions":{"deny":["Bash(gh pr merge:*)","Bash(git tag:*)"]},"model":"x"}' >"$S"
"$BIN" install "$repo" >"$T/out6"
expect "settings.json 补上缺的 deny、保留自己的" "jq -e '.permissions.deny | index(\"Bash(gh release:*)\") and index(\"Bash(gh pr merge:*)\")' $S >/dev/null && jq -e '.model == \"x\" and ([.permissions.deny[] | select(. == \"Bash(git tag:*)\")] | length) == 1' $S >/dev/null"
expect "settings.json 多出的 deny 会提示" "grep -q '注意：.claude/settings.json.*gh pr merge' $T/out6"

# 恢复成刚装好的样子，给后面的测试用
rm "$repo/AGENTS.md" "$repo/CLAUDE.md" "$S" "$repo/LESSONS.md" "$repo/docs/decisions.md"
"$BIN" install "$repo" >/dev/null

# doctor
"$BIN" doctor "$repo" >"$T/doc1"
expect "doctor 发现没填的 TODO、产品定位、CI、标签" "[[ \$(grep -c '^✗' $T/doc1) == 4 ]] && grep -q '✗ docs/decisions.md 写了产品定位' $T/doc1 && grep -q '✗ GitHub 标签齐全' $T/doc1"
sed -i 's/TODO/make test/g' "$repo/AGENTS.md" "$repo/docs/environments.md" "$repo/docs/verify.md"
sed -i '/^## 产品定位/a 给写作者用的文本工具' "$repo/docs/decisions.md"
mkdir -p "$repo/.github/workflows" && touch "$repo/.github/workflows/ci.yml"
"$BIN" labels me/demo | sed -n 's/^标签：//p' >"$T/gh-labels"
expect "全部填好后 doctor 通过" "'$BIN' doctor $repo >$T/doc2"
sed -i '/^needs-human$/d' "$T/gh-labels"
expect "doctor 发现缺 needs-human 标签" "! '$BIN' doctor $repo >/dev/null"
: >"$T/gh.log"

# claim
cd "$repo" || exit 1
"$BIN" claim 12 auth >/dev/null
expect "认领成功" "[[ -d $LOOP_CLAIMS_HOME/demo/12 ]]"
"$BIN" claim 12 >/dev/null
expect "重复认领返回 2" "[[ $? == 2 ]]"
"$BIN" claim 13 ui auth >/dev/null
expect "模块重叠返回 3" "[[ $? == 3 && ! -d $LOOP_CLAIMS_HOME/demo/13 ]]"
"$BIN" claim 14 ui >/dev/null
expect "模块不重叠可以并行" "[[ $? == 0 ]]"
git worktree add -q --detach "$T/wt" >/dev/null 2>&1
(cd "$T/wt" && "$BIN" claim 12 >/dev/null)
expect "worktree 里认领看到同一份记录" "[[ $? == 2 ]]"
touch -d '-7 hours' "$LOOP_CLAIMS_HOME/demo/12/owner"
"$BIN" claim 13 auth >/dev/null
expect "过期认领的模块不再挡路" "[[ $? == 0 ]]"
"$BIN" claim 12 >"$T/out4"
expect "过期认领可以接管" "[[ $? == 0 ]] && grep -q 接管 $T/out4"
"$BIN" release 12 >/dev/null
expect "释放后目录消失" "[[ ! -d $LOOP_CLAIMS_HOME/demo/12 ]]"
expect "拒绝带路径的任务名" "! '$BIN' claim ../x 2>/dev/null && ! '$BIN' release ../x 2>/dev/null"
"$BIN" claim retro-20261013 >/dev/null
expect "认领非数字任务名" "[[ $? == 0 ]]"
"$BIN" claims >"$T/claims.out"
expect "claims 列出认领" "grep -q '^14 .*模块：ui' $T/claims.out"
touch -d '-7 hours' "$LOOP_CLAIMS_HOME/demo/14/owner"
"$BIN" heartbeat 14
expect "heartbeat 让认领不再过期" "! '$BIN' claims | grep -q '^14（已过期'"
expect "heartbeat 没认领的任务报错" "! '$BIN' heartbeat 404 2>/dev/null"

# 并发认领同一个任务：只能一个成功
for i in 1 2 3 4 5 6; do ("$BIN" claim 99 >/dev/null; echo $? >"$T/race.$i") & done
wait
expect "并发认领只有一个成功" "[[ \$(grep -lx 0 $T/race.* | wc -l) == 1 ]]"

# test-lock：两个命令不会同时执行
"$BIN" test-lock bash -c "echo start-a >>$T/lock.log; sleep 1; echo end-a >>$T/lock.log" &
sleep 0.2
"$BIN" test-lock bash -c "echo start-b >>$T/lock.log"
wait
expect "测试锁串行执行" "[[ \$(paste -sd, $T/lock.log) == start-a,end-a,start-b ]]"

# labels
"$BIN" labels me/demo >/dev/null
expect "labels 建 10 个标签并带 --force" "[[ \$(grep -c -- '--force' $T/gh.log) == 10 ]] && grep -q 'label create needs-human' $T/gh.log"

# start
cd "$T" || exit 1
"$BIN" start "$repo" >/dev/null
expect "start 默认只启动 issues" "[[ \$(grep -c new-session $T/tmux.log) == 1 ]] && grep -q 'loop-demo-issues .*claude /loop 15m 按 docs/loop-sdlc/loops/issues.md' $T/tmux.log"
: >"$T/tmux.log"
"$BIN" start "$repo" retro=12h >/dev/null
expect "start 可以改间隔" "grep -q 'LOOP_INTERVAL=12h .*/loop 12h 按 docs/loop-sdlc/loops/retro.md' $T/tmux.log"
: >"$T/tmux.log"
"$BIN" start "$repo" all >/dev/null
expect "start all 启动 issues 和 retro" "[[ \$(grep -c new-session $T/tmux.log) == 2 ]]"
echo loop-demo-issues >"$T/running"
: >"$T/tmux.log"
"$BIN" start "$repo" >"$T/out5"
expect "已在跑的不重复启动" "grep -q 已在运行 $T/out5 && ! grep -q new-session $T/tmux.log"
: >"$T/tmux.log"
: >"$T/running"
LOOP_CLAUDE_ARGS="--model m1 --effort high" "$BIN" start "$repo" >/dev/null
expect "LOOP_CLAUDE_ARGS 传给 claude" "grep -q 'claude --model m1 --effort high /loop 15m' $T/tmux.log"
: >"$T/tmux.log"
GH_TOKEN=fake-token-1 "$BIN" start "$repo" >/dev/null
expect "GH_TOKEN 传进会话" "grep -q -- '-e GH_TOKEN=fake-token-1' $T/tmux.log"
: >"$T/tmux.log"
echo fake-token-2 >"$T/token" && chmod 600 "$T/token"
GH_TOKEN=fake-token-1 LOOP_GH_TOKEN_FILE=$T/token "$BIN" start "$repo" >/dev/null
expect "LOOP_GH_TOKEN_FILE 优先于 GH_TOKEN" "grep -q -- '-e GH_TOKEN=fake-token-2' $T/tmux.log && ! grep -q fake-token-1 $T/tmux.log"
: >"$T/tmux.log"
(unset GH_TOKEN; "$BIN" start "$repo" >/dev/null)
expect "没有 token 时不传 GH_TOKEN" "! grep -q GH_TOKEN $T/tmux.log"
expect "token 文件读不了时 start 失败" "! LOOP_GH_TOKEN_FILE=$T/nope '$BIN' start $repo 2>/dev/null"
expect "start 拒绝不认识的 loop" "! '$BIN' start $repo nope 2>/dev/null && ! '$BIN' start $repo feedback 2>/dev/null"

# start 释放上一个同名会话留下的认领
(cd "$repo" && LOOP_SESSION=loop-demo-retro "$BIN" claim retro-20261014 >/dev/null && LOOP_SESSION=loop-demo-issues "$BIN" claim 77 >/dev/null)
: >"$T/running"
"$BIN" start "$repo" retro >/dev/null
expect "start 释放死掉的同名会话的认领" "[[ ! -d $LOOP_CLAIMS_HOME/demo/retro-20261014 && -d $LOOP_CLAIMS_HOME/demo/77 ]]"

# stop / restart
printf 'loop-demo-issues\nloop-demo-retro\n' >"$T/running"
"$BIN" stop "$repo" retro >"$T/out6"
expect "stop 只停指定的" "grep -q '已停止 loop-demo-retro' $T/out6 && grep -qx loop-demo-issues $T/running"
: >"$T/tmux.log"
"$BIN" restart "$repo" >"$T/out7"
expect "restart 只重启在跑的，沿用原来的间隔" "grep -q 'kill-session -t =loop-demo-issues' $T/tmux.log && grep -q '/loop 10m 按 docs/loop-sdlc/loops/issues.md' $T/tmux.log && ! grep -q 'docs/loop-sdlc/loops/retro.md' $T/tmux.log"
: >"$T/running"
expect "没有在跑的 loop 时 restart 报错" "! '$BIN' restart $repo 2>/dev/null"
: >"$T/tmux.log"
"$BIN" restart "$repo" retro=6h >/dev/null
expect "restart 可以指定名字和间隔" "grep -q '/loop 6h 按 docs/loop-sdlc/loops/retro.md' $T/tmux.log"
expect "restart 拒绝不认识的 loop" "! '$BIN' restart $repo nope 2>/dev/null"
rm "$repo/docs/loop-sdlc/loops/retro.md"
expect "缺 loop 文件时 start 失败" "! '$BIN' start $repo retro 2>/dev/null"

echo "通过 $passes，失败 $fails"
((fails == 0))
