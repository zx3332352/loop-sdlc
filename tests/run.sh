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

# 假命令：把参数记进日志
for c in gh tmux claude; do
  printf '#!/usr/bin/env bash\necho "%s $*" >>"%s/%s.log"\n' "$c" "$T" "$c" >"$T/fake/$c"
  chmod +x "$T/fake/$c"
done
# tmux has-session 返回"不存在"
# shellcheck disable=SC2016 # 写进假命令的脚本，到运行时才展开
printf '#!/usr/bin/env bash\n[[ $1 == has-session ]] && exit 1\necho "tmux $*" >>"%s/tmux.log"\n' "$T" >"$T/fake/tmux"
export PATH=$T/fake:$PATH

repo=$T/demo
git init -q "$repo"
git -C "$repo" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init

# install
"$BIN" install "$repo" >"$T/out1"
expect "install 写入模板" "[[ -f $repo/docs/loops/issues.md && -f $repo/.claude/settings.json ]]"
expect "install 替换项目名" "grep -q 'demo' $repo/AGENTS.md && ! grep -rq '{{PROJECT}}' $repo --exclude-dir=.git"
echo "我的教训" >"$repo/LESSONS.md"
echo "我的 AGENTS" >"$repo/AGENTS.md"
"$BIN" install "$repo" >"$T/out2"
expect "再次 install 不覆盖已有文件" "grep -q '我的 AGENTS' $repo/AGENTS.md && grep -q '跳过' $T/out2"
"$BIN" install "$repo" --force >"$T/out3"
expect "--force 覆盖 AGENTS.md" "! grep -q '我的 AGENTS' $repo/AGENTS.md"
expect "--force 也不覆盖 LESSONS.md" "grep -q '我的教训' $repo/LESSONS.md"
expect "install 拒绝非 git 目录" "! '$BIN' install $T/fake 2>/dev/null"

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
expect "labels 建 9 个标签并带 --force" "[[ \$(grep -c -- '--force' $T/gh.log) == 9 ]] && grep -q 'label create awaiting-confirmation' $T/gh.log"

# start
cd "$T" || exit 1
"$BIN" start "$repo" >/dev/null
expect "start 默认只启动 issues" "[[ \$(grep -c new-session $T/tmux.log) == 1 ]] && grep -q 'loop-demo-issues .*claude /loop 15m 按 docs/loops/issues.md' $T/tmux.log"
: >"$T/tmux.log"
"$BIN" start "$repo" retro=12h feedback >/dev/null
expect "start 可以改间隔" "grep -q '/loop 12h 按 docs/loops/retro.md' $T/tmux.log && grep -q '/loop 30m 按 docs/loops/feedback.md' $T/tmux.log"
: >"$T/tmux.log"
LOOP_CLAUDE_ARGS="--model m1 --effort high" "$BIN" start "$repo" >/dev/null
expect "LOOP_CLAUDE_ARGS 传给 claude" "grep -q 'claude --model m1 --effort high /loop 15m' $T/tmux.log"
expect "start 拒绝不认识的 loop" "! '$BIN' start $repo nope 2>/dev/null"
rm "$repo/docs/loops/feedback.md"
expect "缺 loop 文件时 start 失败" "! '$BIN' start $repo feedback 2>/dev/null"

echo "通过 $passes，失败 $fails"
((fails == 0))
