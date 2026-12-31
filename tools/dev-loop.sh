#!/bin/bash
# tools/dev-loop.sh — D-128 队列消费循环：PI 完成一任务退出后自动派发下一个。
#
# 设计（D-128）：
#   - 循环在 agent 外部：pi 一任务一次调用（--no-session fresh 上下文）；
#   - "完成"唯一判据 = 队列文件该行 done 列被置 1（PI 在任务书里被要求这样做）；
#   - 守护：pgrep 检测 pi 在跑则等待（绝不双驱动）；HALT 文件 = 手动闸刀；
#   - 停机条件：同一任务连续 MAX_FAILS 次未标记完成 → 停机 + 通知。
#
# 环境变量：DEV_LOOP_REPO / DEV_LOOP_MAX_FAILS（默认 3）
# 启动方式：launchd（com.ctlang.dev-loop，KeepAlive）——见 tools/com.ctlang.dev-loop.plist
# 手动闸刀：touch .temp/dev-loop-HALTED && launchctl kickstart -k gui/$(id -u)/com.ctlang.dev-loop

set -u
REPO="${DEV_LOOP_REPO:-/Users/samxx/dsh-ws/ct-lang}"
QUEUE="$REPO/docs/planning/dev-queue.tsv"
PROMPT="$REPO/tools/dev-prompt.md"
LOG="$REPO/.temp/dev-loop.log"
HALT="$REPO/.temp/dev-loop-HALTED"
PIDFILE="$REPO/.temp/dev-loop.pi.pid"
LOCK="$REPO/.temp/dev-loop.lock"
IDLE="$REPO/.temp/dev-loop-IDLE"   # 队列空待命信号（对齐 HALT 只读语义，状态翻转时通知一次）
MAX_FAILS="${DEV_LOOP_MAX_FAILS:-3}"
PI_BIN="${PI_BIN:-$HOME/.local/bin/pi}"   # pi 不在 launchd 登录 PATH，用全路径
SLEEP_IDLE=60      # 队列空（等计划线补录；D-131 600→60，补录响应 ≤1min）
SLEEP_BUSY=120     # pi 在跑
SLEEP_FAIL=90      # 任务未完成

mkdir -p "$REPO/.temp"
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

is_pi_busy() {
    # 只认 "dev-loop 自己派出的 pi"（dispatch 时把它的 pid 写进 PIDFILE）。
    # 用户交互式 pi 会话不算 busy：手工会话的排他由 dev-queue 的 deps/done 列把关
    # （INFLIGHT 行 done=0 时后继不派发）；用一个全局 pgrep 判 pi 会让常驻交互会话
    # 永远挡住循环（2026-12-30 修，D-130）。另一 dev-loop 实例的互斥由 LOCK 文件做。
    if [ -f "$PIDFILE" ]; then
        p=$(cat "$PIDFILE" 2>/dev/null || true)
        if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then return 0; fi
    fi
    return 1
}

next_task() {
    awk -F'\t' '
        $1 ~ /^#/ || NF < 6 {next}
        $6 == "1" { done[$1] = 1; next }
        {
            dep = $5
            ok = 1
            if (dep != "-" && dep != "" && !(dep in done)) ok = 0
            if (ok && !seen) { print $1; seen = 1 }
        }' "$QUEUE" 2>/dev/null
}

row_done() {
    awk -F'\t' -v t="$1" '$1 == t && $6 == "1" { found = 1 } END { exit !found }' "$QUEUE"
}

# 单实例：锁文件里的 pid 存活且不是自己 → 已有实例在跑，退出（不扫 cmdline，避免误报）
if [ -f "$LOCK" ]; then
    lp=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$lp" ] && [ "$lp" != "$$" ] && kill -0 "$lp" 2>/dev/null; then
        log "另一个 dev-loop 实例在跑（pid $lp）→ 退出"
        exit 0
    fi
fi
echo $$ > "$LOCK"
trap 'rm -f "$LOCK"' EXIT

log "dev-loop start (pid $$, max_fails=$MAX_FAILS)"
fail_count=0
cur_task=""
while true; do
    if [ -f "$HALT" ]; then
        log "HALT 文件在位 → 退出（删除该文件 + 重载 launchd 可恢复）"
        exit 0
    fi
    if is_pi_busy; then
        log "pi 在跑（手工会话或上一任务）→ 等待"
        sleep "$SLEEP_BUSY"
        continue
    fi
    t=$(next_task)
    if [ -z "$t" ]; then
        if [ ! -f "$IDLE" ]; then
            touch "$IDLE"
            log "队列空 → 进入待命（.temp/dev-loop-IDLE 在位，等计划线补录；D-128 队列不空窗）"
            osascript -e 'display notification "dev-loop 队列已空，等待计划线补录（详见 dev-queue.tsv）" with title "ct-lang dev-loop"' >/dev/null 2>&1
        fi
        sleep "$SLEEP_IDLE"
        continue
    fi
    if [ -f "$IDLE" ]; then
        rm -f "$IDLE"
        log "队列补录 → 恢复派发"
    fi
    if [ "$t" != "$cur_task" ]; then fail_count=0; cur_task="$t"; fi
    think=$(awk -F'\t' -v t="$t" '$1==t{print $7}' "$QUEUE")
    think="${DEV_LOOP_THINK:-${think:-low}}"   # 队列第7列指定推理档位，默认 low
    log "派发任务: $t (fail_count=$fail_count, thinking=$think)"
    dirty=$(git -C "$REPO" status --porcelain 2>/dev/null | head -3)
    if [ -n "$dirty" ]; then
        log "⚠ 工作树不洁（他席未提交改动在位，任务须只提交自身文件）：$dirty"
    fi
    {
        echo "=== dev-loop 派发任务 ID: $t ==="
        cat "$PROMPT"
        echo ""
        echo "本次任务行: $(grep -F "$t" "$QUEUE" | head -1)"
        echo "完成后把 $QUEUE 中该行 done 列改为 1 并随台账一起 commit+push，然后退出。"
    } > "$REPO/.temp/dev-loop-task.prompt"
    "$PI_BIN" -p --no-session --append-system-prompt "file:$PROMPT" \
       --thinking "$think" \
       -n "dev-loop:$t" \
       "@$REPO/.temp/dev-loop-task.prompt" \
       "请按任务书执行本次队列任务（任务 ID 见任务书首行）并完成收尾动作。" \
       >> "$LOG" 2>&1 &
    echo $! > "$PIDFILE"
    wait $!
    rc=$?
    rm -f "$PIDFILE"
    if row_done "$t"; then
        log "任务 $t 完成 ✓ (pi rc=$rc)"
        fail_count=0; cur_task=""
    else
        fail_count=$((fail_count + 1))
        log "任务 $t 未标记 done (pi rc=$rc) fail=$fail_count/$MAX_FAILS"
        if [ "$fail_count" -ge "$MAX_FAILS" ]; then
            log "连续失败达上限 → 停机（touch HALT）+ 通知 USER"
            touch "$HALT"
            osascript -e 'display notification "dev-loop 连续失败停机，请查看 .temp/dev-loop.log 与 dev-queue.tsv" with title "ct-lang dev-loop"' >/dev/null 2>&1
            exit 1
        fi
        sleep "$SLEEP_FAIL"
    fi
done
