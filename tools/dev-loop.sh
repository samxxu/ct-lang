#!/bin/bash
# tools/dev-loop.sh — D-128 队列消费循环：PI 完成一任务退出后自动派发下一个。
#
# 设计（D-128）：
#   - 循环在 agent 外部：pi 一任务一次调用（--no-session fresh 上下文）；
#   - "完成"唯一判据 = 队列文件该行 done 列被置 1（PI 在任务书里被要求这样做）；
#   - 守护：pgrep 检测 pi 在跑则等待（绝不双驱动）；HALT 文件 = 手动闸刀；
#   - 停机条件：全队就绪任务均不可推进（失败达上限或全部待裁决）→ 停机 + 通知。
#
# 席位模型（D-135 / MULTIWS-ROTATE）：
#   - 单席（默认 / DEV_LOOP_DOMAIN 未设或 main）= 跨域轮转：
#       调度序 ①multi（主干战役/共享面）优先 → ②W1→W7 首个就绪域片；
#       任务完成后自动按调度序换域派发，不停机；队列空才 IDLE。
#   - 多席固定域（DEV_LOOP_DOMAIN=W1..W7）= 只派发本域片任务（可选配置）。
#   - 跨机席位切分（D-137）：main 模式可设 DEV_LOOP_SKIP_DOMAINS（逗号/空格分隔，
#       如 W1 或 W1,W4）跳过已分配给其他席位的域；默认空 = 从 seat-map.tsv
#       自动推导（所有非 main 席行占用的域），固定域模式（W1..W7）忽略该变量。
#   - 席位域分配仓库化（D-137 裁定七）：DEV_LOOP_SEAT=<席位 id> 读
#       docs/planning/seat-map.tsv 得 domain；未知席位不派发任何域（防抢他席任务），
#       无表回退全域（main）。DEV_LOOP_DOMAIN / DEV_LOOP_SKIP_DOMAINS 仍是
#       最高优先级 override（向后兼容）。
#   - 身份动态注入：任务书按任务行 domain 注入角色头；pi 环境带
#       DEV_LOOP_TASK_ID / DEV_LOOP_TASK_DOMAIN，ws-scope 据此从任务行取域。
#   - 派发前 gitsync（DEVLOOP-GITSYNC）：每轮取派发权前先 git fetch +
#       pull --rebase --autostash，三守卫（pi 在途 / rebase 进行中 / 工作树
#       不洁）命中即跳过、不碰 WIP；云端 gitsync timer 降为兜底。
#   - 失败/待裁决让位：未 done 的任务先让位给其他就绪任务轮转；单任务
#       连续失败达 MAX_FAILS 或卡面登记「待裁决:」后跳过，全队不可推进才停机。
#
# 环境变量：DEV_LOOP_REPO / DEV_LOOP_MAX_FAILS（默认 3）/ DEV_LOOP_DOMAIN /
#           DEV_LOOP_SEAT（席位 id → seat-map.tsv 解析 domain）/
#           DEV_LOOP_SKIP_DOMAINS（默认空=按表推导；main 模式跳过他席域，D-137）/
#           DEV_LOOP_ONESHOT（默认 0；1 = Debian systemd PathChanged 事件驱动的单趟模式，
#           取尽就绪队列即退出，D-131/DEVLOOP-DEBIAN12 A5；Mac 期不设）
# 启动方式：macOS launchd（com.ctlang.dev-loop，KeepAlive）——
#           tools/com.ctlang.dev-loop.plist；Debian 12 systemd（com.ctlang.dev-loop.service
#           + com.ctlang.dev-loop.path，A5 单趟 + PathChanged 事件触发）
# 手动闸刀：touch .temp/dev-loop-HALTED（循环见文件即退，状态写 .temp/dev-loop-<域>-STATUS.txt）

set -u
REPO="${DEV_LOOP_REPO:-/Users/samxx/dsh-ws/ct-lang}"
SEAT_MAP="$REPO/docs/planning/seat-map.tsv"   # D-137 裁定七: 席位域分配唯一权威

seat_table_domain() {
    # $1 = seat id -> prints assigned domain (empty if seat unknown/table missing).
    [ -f "$SEAT_MAP" ] || return 0
    awk -F'\t' -v s="$1" '
        /^[[:space:]]*#/ || NF < 2 { next }
        {
            id = $1; gsub(/\r/, "", id)
            if (id == s) { d = $2; gsub(/[ \r]/, "", d); print d; exit }
        }
    ' "$SEAT_MAP" 2>/dev/null
}

derived_skip_domains() {
    # Domains occupied by non-main seats -> main seat skips them automatically.
    [ -f "$SEAT_MAP" ] || { printf ''; return 0; }
    awk -F'\t' '
        /^[[:space:]]*#/ || NF < 2 { next }
        {
            d = $2; gsub(/[ \r]/, "", d)
            if (d != "" && d != "main" && !(d in seen)) {
                seen[d] = 1
                out = out (out == "" ? "" : ",") d
            }
        }
        END { printf "%s", out }
    ' "$SEAT_MAP" 2>/dev/null
}

resolve_scheduler() {
    # Priority: DEV_LOOP_DOMAIN > DEV_LOOP_SEAT(table) > default main rotation.
    # DEV_LOOP_SKIP_DOMAINS overrides the table-derived main skip list.
    local env_domain="${DEV_LOOP_DOMAIN:-}"
    local env_skip="${DEV_LOOP_SKIP_DOMAINS:-}"
    local seat="${DEV_LOOP_SEAT:-}"
    local sd safe
    SEAT_NOTE=""
    if [ -n "$env_domain" ] && [ "$env_domain" != "main" ]; then
        MODE="$env_domain"; DOMAIN="$env_domain"
    elif [ -n "$seat" ] && [ -z "$env_domain" ]; then
        if [ -f "$SEAT_MAP" ]; then
            sd=$(seat_table_domain "$seat")
            if [ -z "$sd" ]; then
                # 未知席位: 不派发任何域（绝不回退全域去抢他席任务）
                safe=$(printf '%s' "$seat" | tr -c 'A-Za-z0-9_.-' '_')
                MODE="seat:$seat"; DOMAIN="seat-$safe"
                SEAT_NOTE="未知席位 '$seat'（不在 seat-map.tsv）→ 不派发任何域（防抢他席任务）"
            elif [ "$sd" = "main" ]; then
                MODE="main"; DOMAIN="main"
            else
                MODE="$sd"; DOMAIN="$sd"
            fi
        else
            # 无表回退全域（向后兼容）
            MODE="main"; DOMAIN="main"
            SEAT_NOTE="seat-map.tsv 缺失 → 席位 '$seat' 回退全域（main）"
        fi
    else
        MODE="main"; DOMAIN="main"
    fi
    if [ "$MODE" = "main" ] && [ -z "$env_skip" ]; then
        SKIP_DOMAINS=$(derived_skip_domains)
    else
        SKIP_DOMAINS="$env_skip"
    fi
}

resolve_scheduler
MODE="$MODE"   # main/未设 = 单席跨域轮转；W1..W7 = 固定域
QUEUE="$REPO/docs/planning/dev-queue.tsv"
WSMAP="$REPO/docs/planning/workspace-map.tsv"
PROMPT="$REPO/tools/dev-prompt.md"
LOG="$REPO/.temp/dev-loop.log"
HALT="$REPO/.temp/dev-loop-HALTED"
PIDFILE="$REPO/.temp/dev-loop-$DOMAIN.pi.pid"
# MULTIWS-1 A3（D-130 按域改造）：锁/pid/待命信号/任务书全部按域独立，
# 各工作区 dev-loop 实例互不干扰；HALT 仍是全局闸刀。
LOCK="$REPO/.temp/dev-loop-$DOMAIN.lock"
IDLE="$REPO/.temp/dev-loop-$DOMAIN-IDLE"   # 本域队列空待命信号（状态翻转时通知一次）
STATE_FILE="$REPO/.temp/dev-loop-$DOMAIN-state.tsv"  # 每任务失败计数/待裁决状态
STATUS_FILE="$REPO/.temp/dev-loop-$DOMAIN-STATUS.txt" # 通知面（无桌面环境）：一行状态+时间
ONESHOT="${DEV_LOOP_ONESHOT:-0}"   # A5: 1=取尽就绪队列即退出（systemd PathChanged 再启）
MAX_FAILS="${DEV_LOOP_MAX_FAILS:-3}"
PI_BIN="${PI_BIN:-$HOME/.local/bin/pi}"   # pi 不在 launchd 登录 PATH，用全路径
SLEEP_IDLE=60      # 队列空（等计划线补录；D-131 600→60，补录响应 ≤1min）
SLEEP_BUSY=120     # pi 在跑
SLEEP_FAIL=90      # 任务未完成（让位前稍候）

mkdir -p "$REPO/.temp"
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }
# notify = 写日志 + 一行状态文件（macOS osascript 在 Debian 无桌面环境不可用；A2）
notify() {
    local line
    line="$(date '+%F %T') $*"
    echo "$line" >> "$LOG"
    printf '%s\n' "$line" > "$STATUS_FILE" 2>/dev/null || true
}

[ -n "${SEAT_NOTE:-}" ] && log "$SEAT_NOTE"

# A2 selftest guard: alert surface must not depend on macOS osascript.
SELF="${BASH_SOURCE[0]}"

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

git_sync() {
    # DEVLOOP-GITSYNC: pull remote queue updates before dispatch.
    # Skips (never touches WIP) when: pi in flight, rebase in progress,
    # or the worktree is dirty. Network/pull failure falls back to local queue.
    git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
    if is_pi_busy; then
        log "gitsync skip: pi 在途"
        return 0
    fi
    local gd
    gd=$(git -C "$REPO" rev-parse --absolute-git-dir 2>/dev/null) || return 0
    if [ -d "$gd/rebase-merge" ] || [ -d "$gd/rebase-apply" ]; then
        log "gitsync skip: rebase 进行中"
        return 0
    fi
    if [ -n "$(git -C "$REPO" status --porcelain 2>/dev/null)" ]; then
        log "gitsync skip: 工作树不洁"
        return 0
    fi
    if ! git -C "$REPO" fetch --quiet 2>/dev/null; then
        log "gitsync: fetch 失败（回退本地队列）"
        return 0
    fi
    if ! git -C "$REPO" pull --rebase --autostash --quiet 2>/dev/null; then
        log "gitsync: pull --rebase 失败（回退本地队列）"
    fi
    return 0
}

row_field() {
    # $1 = task id, $2 = column number
    awk -F'\t' -v t="$1" -v c="$2" '$1 == t { print $c; exit }' "$QUEUE" 2>/dev/null
}

row_domain() {
    local d
    d=$(row_field "$1" 8)
    [ -n "$d" ] || d="multi"
    printf '%s' "$d"
}

ordered_ready() {
    # $1 = mode: main/"" = rotation all; W1..W7/multi = only that domain.
    # Emits ready task ids in scheduling order: multi first, then W1..W7,
    # queue order within the same priority.
    local skip="${SKIP_DOMAINS:-}"
    awk -F'\t' -v d="$1" -v skip="$skip" '
        BEGIN {
            ns = split(skip, sp, /[ ,]+/)
            for (k = 1; k <= ns; k++) if (sp[k] != "") skipd[sp[k]] = 1
        }
        $1 ~ /^#/ || NF < 6 {next}
        $6 == "1" { done[$1] = 1; next }
        { rows[++n] = $0 }
        END {
            for (i = 1; i <= n; i++) {
                split(rows[i], f, "\t")
                id = f[1]; dep = f[5]; dom = f[8]
                if (dep != "-" && dep != "" && !(dep in done)) continue
                if (d != "" && d != "main" && dom != d) continue
                # D-137: main 模式跳过他席域；固定域模式不受影响
                if (d == "" || d == "main") {
                    key = (dom == "" ? "multi" : dom)
                    if (key in skipd) continue
                }
                if (dom == "multi" || dom == "") pri = 0
                else if (dom ~ /^W[1-7]$/) pri = substr(dom, 2) + 0
                else pri = 8
                printf "%d\t%d\t%s\n", pri, i, id
            }
        }' "$QUEUE" 2>/dev/null \
      | LC_ALL=C sort -t "$(printf '\t')" -k1,1n -k2,2n | cut -f3
}

task_is_pending() {
    # A card records a pending-decision block as a line starting with 待裁决:
    # (optionally under a heading). Such tasks are yielded by the rotation.
    local card
    card=$(row_field "$1" 2)
    [ -n "$card" ] && [ -f "$card" ] || return 1
    grep -Eq '^[[:space:]]*(##[[:space:]]*)?待裁决[:：]' "$card"
}

state_count() {
    [ -f "$STATE_FILE" ] || { printf '0'; return 0; }
    local c
    c=$(awk -F'\t' -v t="$1" '$1 == t { print $2; exit }' "$STATE_FILE" 2>/dev/null)
    printf '%s' "${c:-0}"
}

state_status() {
    [ -f "$STATE_FILE" ] || { printf ''; return 0; }
    awk -F'\t' -v t="$1" '$1 == t { print $3; exit }' "$STATE_FILE" 2>/dev/null
}

state_set() {
    local t="$1" c="$2" st="$3" tmp="$STATE_FILE.tmp.$$"
    {
        [ -f "$STATE_FILE" ] && awk -F'\t' -v t="$t" '$1 != t' "$STATE_FILE"
        printf '%s\t%s\t%s\n' "$t" "$c" "$st"
    } > "$tmp"
    mv "$tmp" "$STATE_FILE"
}

SKIP_ROUND=""   # in-memory yielding round: tasks that failed since last rotation reset
select_next() {
    # Picks the next dispatchable task under MODE, skipping failed-in-round,
    # blocked (MAX_FAILS) and pending-decision tasks. Empty = all ready blocked.
    local ids t c st pick=""
    ids=$(ordered_ready "$MODE")
    [ -n "$ids" ] || return 0
    while IFS= read -r t; do
        [ -n "$t" ] || continue
        task_is_pending "$t" && continue
        st=$(state_status "$t"); [ "$st" = "blocked" ] && continue
        c=$(state_count "$t"); c=${c:-0}; [ "$c" -ge "$MAX_FAILS" ] && continue
        case " $SKIP_ROUND " in *" $t "*) continue ;; esac
        pick="$t"; break
    done <<< "$ids"
    if [ -z "$pick" ]; then
        # One full yielding round done: retry not-yet-blocked failed tasks.
        while IFS= read -r t; do
            [ -n "$t" ] || continue
            task_is_pending "$t" && continue
            st=$(state_status "$t"); [ "$st" = "blocked" ] && continue
            c=$(state_count "$t"); c=${c:-0}; [ "$c" -ge "$MAX_FAILS" ] && continue
            pick="$t"; break
        done <<< "$ids"
        [ -n "$pick" ] && SKIP_ROUND=""
    fi
    printf '%s' "$pick"
}

role_header() {
    # D-135 identity injection: task row domain is the authoritative seat identity.
    local d="$1" mods
    if [ "$d" = "multi" ] || [ -z "$d" ]; then
        printf '【角色头·D-135】本次你是 multi 席（跨域战役/共享面）：按卡面域片范围执行；共享区（tools/docs/test/issues 等）可改；ws-scope 判定域=任务行 domain=multi。'
        return 0
    fi
    mods=$(awk -F'\t' -v d="$d" '$1 == d { print $2 }' "$WSMAP" 2>/dev/null)
    [ -n "$mods" ] || mods="（未知域，见 workspace-map.tsv）"
    printf '【角色头·D-135】本次你是 %s 席：限改 workspace-map.tsv 对应模块（%s）+ 共享区；ws-scope 判定域=任务行 domain=%s（tools/check.sh ws-scope）。' "$d" "$mods" "$d"
}

row_done() {
    awk -F'\t' -v t="$1" '$1 == t && $6 == "1" { found = 1 } END { exit !found }' "$QUEUE"
}

run_selftest() {
    local T rc=0 got want
    T=$(mktemp -d "${TMPDIR:-/tmp}/dev-loop-selftest.XXXXXX") || return 1
    printf 'W1\tlex grammar ast\nW2\tsymbols semantics\nW3\ttir lir\nW7\tlib/core\n' > "$T/map.tsv"
    : > "$T/cardA"; : > "$T/cardB"; : > "$T/cardC"; : > "$T/cardD"; : > "$T/cardE"
    {
        printf '# queue header\n'
        printf 'F\t%s\tkind\t-\t-\t1\tlow\tW1\n' "$T/cardA"
        printf 'A\t%s\tkind\t-\t-\t0\tlow\tW2\n' "$T/cardA"
        printf 'B\t%s\tkind\t-\t-\t0\tlow\tmulti\n' "$T/cardB"
        printf 'C\t%s\tkind\t-\t-\t0\tlow\tW1\n' "$T/cardC"
        printf 'D\t%s\tkind\t-\t-\t0\tlow\tW3\n' "$T/cardD"
        printf 'E\t%s\tkind\t-\tA\t0\tlow\tW4\n' "$T/cardE"
    } > "$T/q.tsv"
    QUEUE="$T/q.tsv"; WSMAP="$T/map.tsv"; STATE_FILE="$T/state.tsv"; MAX_FAILS=3
    MODE=main; SKIP_ROUND=""; SKIP_DOMAINS=""   # fixture must not inherit a seat env

    got=$(ordered_ready main | tr '\n' ' ' | sed 's/ $//')
    want="B C A D"
    [ "$got" = "$want" ] || { echo "FAIL order: got [$got] want [$want]"; rc=1; }

    # D-137: SKIP_DOMAINS only filters main rotation (default empty = no skip)
    SKIP_DOMAINS="W1"
    got=$(ordered_ready main | tr '\n' ' ' | sed 's/ $//')
    want="B A D"
    [ "$got" = "$want" ] || { echo "FAIL skip W1: got [$got] want [$want]"; rc=1; }
    SKIP_DOMAINS="W1, W2"
    got=$(ordered_ready main | tr '\n' ' ' | sed 's/ $//')
    want="B D"
    [ "$got" = "$want" ] || { echo "FAIL skip W1,W2: got [$got] want [$want]"; rc=1; }
    # fixed-domain mode ignores SKIP_DOMAINS (cloud W1 seat keeps its work)
    SKIP_DOMAINS="W1"
    got=$(ordered_ready W1 | tr '\n' ' ' | sed 's/ $//')
    want="C"
    [ "$got" = "$want" ] || { echo "FAIL fixed W1 skip ignored: got [$got] want [$want]"; rc=1; }
    SKIP_DOMAINS=""

    got=$(ordered_ready W1 | tr '\n' ' ' | sed 's/ $//')
    want="C"
    [ "$got" = "$want" ] || { echo "FAIL fixed W1: got [$got] want [$want]"; rc=1; }

    got=$(role_header W3)
    case "$got" in *W3*"tir lir"*) ;; *) echo "FAIL role W3: $got"; rc=1 ;; esac
    got=$(role_header multi)
    case "$got" in *multi*) ;; *) echo "FAIL role multi: $got"; rc=1 ;; esac

    # yield: tasks failed in this round are skipped while others are ready
    SKIP_ROUND="B C"
    got=$(select_next)
    [ "$got" = "A" ] || { echo "FAIL yield order: got [$got] want [A]"; rc=1; }

    state_set B 1 failed
    SKIP_ROUND="B"
    got=$(select_next)
    [ "$got" = "C" ] || { echo "FAIL yield B->C: got [$got] want [C]"; rc=1; }

    # pending-decision marker on card makes the task yield even when not skipped
    printf '## 待裁决: 等用户裁定\n' > "$T/cardB"
    SKIP_ROUND=""
    got=$(select_next)
    [ "$got" = "C" ] || { echo "FAIL pending skip B: got [$got] want [C]"; rc=1; }
    rm -f "$T/cardB"; : > "$T/cardB"

    # all ready tasks blocked (MAX_FAILS) -> empty selection, queue not empty
    state_set A 3 blocked
    state_set B 3 blocked
    state_set C 3 blocked
    state_set D 3 blocked
    got=$(select_next)
    [ -z "$got" ] || { echo "FAIL all blocked: got [$got] want []"; rc=1; }
    [ -n "$(ordered_ready main)" ] || { echo "FAIL ready list empty"; rc=1; }

    # D-137 裁定七: seat-map 仓库化（席位→域解析 / main 自动推导跳过域 / 换防 /
    # 未知席位不抢他席 / 无表回退全域 / DEV_LOOP_DOMAIN+SKIP 最高优先级 override）
    printf '# header\nmacmini\tmain\tlocal\naliyun-sh\tW1\tcloud\n' > "$T/seat-map.tsv"
    SEAT_MAP="$T/seat-map.tsv"
    DEV_LOOP_DOMAIN=""; DEV_LOOP_SKIP_DOMAINS=""; DEV_LOOP_SEAT=""
    resolve_scheduler
    [ "$MODE" = "main" ] || { echo "FAIL seat default mode: $MODE"; rc=1; }
    [ "$SKIP_DOMAINS" = "W1" ] \
        || { echo "FAIL seat derived skip: got [$SKIP_DOMAINS] want [W1]"; rc=1; }
    got=$(ordered_ready "$MODE" | tr '\n' ' ' | sed 's/ $//')
    want="B A D"
    [ "$got" = "$want" ] \
        || { echo "FAIL seat main derived skip order: got [$got] want [$want]"; rc=1; }

    DEV_LOOP_SEAT="aliyun-sh"; DEV_LOOP_DOMAIN=""; DEV_LOOP_SKIP_DOMAINS=""
    resolve_scheduler
    got=$(ordered_ready "$MODE" | tr '\n' ' ' | sed 's/ $//')
    want="C"
    [ "$got" = "$want" ] \
        || { echo "FAIL seat aliyun-sh W1: got [$got] want [$want]"; rc=1; }

    # 换防: 改表一行 → 席位下趟跟随新域，无需改环境变量
    printf '# header\nmacmini\tmain\tlocal\naliyun-sh\tW2\tcloud\n' > "$T/seat-map.tsv"
    resolve_scheduler
    got=$(ordered_ready "$MODE" | tr '\n' ' ' | sed 's/ $//')
    want="A"
    [ "$got" = "$want" ] \
        || { echo "FAIL seat swap W1->W2: got [$got] want [$want]"; rc=1; }

    # 未知席位: 不派发任何域（防止误抢他席任务）
    DEV_LOOP_SEAT="ghost"; resolve_scheduler
    got=$(ordered_ready "$MODE" | tr '\n' ' ' | sed 's/ $//')
    [ -z "$got" ] || { echo "FAIL unknown seat dispatch: got [$got] want []"; rc=1; }

    # 无表回退全域（main 不跳过任何域）
    SEAT_MAP="$T/no-such-seat-map.tsv"
    DEV_LOOP_SEAT="aliyun-sh"; DEV_LOOP_DOMAIN=""; DEV_LOOP_SKIP_DOMAINS=""
    resolve_scheduler
    [ "$MODE" = "main" ] && [ "$SKIP_DOMAINS" = "" ] \
        || { echo "FAIL no-table fallback: mode=$MODE skip=[$SKIP_DOMAINS]"; rc=1; }
    got=$(ordered_ready "$MODE" | tr '\n' ' ' | sed 's/ $//')
    want="B C A D"
    [ "$got" = "$want" ] \
        || { echo "FAIL no-table fallback order: got [$got] want [$want]"; rc=1; }

    # DEV_LOOP_DOMAIN / DEV_LOOP_SKIP_DOMAINS 仍是最高优先级 override
    SEAT_MAP="$T/seat-map.tsv"
    DEV_LOOP_SEAT="aliyun-sh"; DEV_LOOP_DOMAIN="W3"
    resolve_scheduler
    [ "$MODE" = "W3" ] || { echo "FAIL domain override: mode=$MODE"; rc=1; }
    DEV_LOOP_DOMAIN="main"; DEV_LOOP_SKIP_DOMAINS="W2"
    resolve_scheduler
    [ "$MODE" = "main" ] && [ "$SKIP_DOMAINS" = "W2" ] \
        || { echo "FAIL skip override: mode=$MODE skip=[$SKIP_DOMAINS]"; rc=1; }
    DEV_LOOP_DOMAIN=""; DEV_LOOP_SKIP_DOMAINS=""; DEV_LOOP_SEAT=""
    MODE=main; SKIP_DOMAINS=""; SKIP_ROUND=""

    # A2: no macOS-only osascript dependency left in the loop body.
    if grep -qE 'osascript[[:space:]]+-e' "$SELF"; then
        echo "FAIL A2: osascript notification still referenced in dev-loop.sh"; rc=1
    fi

    # A5: oneshot exits immediately on a drained queue and writes status file.
    mkdir -p "$T/repo/docs/planning"
    head -1 "$T/q.tsv" > "$T/repo/docs/planning/dev-queue.tsv"
    printf 'W1\tlex grammar ast\n' > "$T/repo/docs/planning/workspace-map.tsv"
    DEV_LOOP_REPO="$T/repo" DEV_LOOP_ONESHOT=1 DEV_LOOP_DOMAIN=selftest \
      timeout 5 bash "$SELF" >/dev/null 2>&1
    orc=$?
    [ "$orc" -eq 0 ] || { echo "FAIL A5 oneshot exit rc=$orc (want 0)"; rc=1; }
    [ -f "$T/repo/.temp/dev-loop-selftest-STATUS.txt" ] \
      || { echo "FAIL A2 status file missing"; rc=1; }

    # A2: HALT writes status + exits 0 in oneshot mode (no desktop notification).
    : > "$T/repo/.temp/dev-loop-HALTED"
    DEV_LOOP_REPO="$T/repo" DEV_LOOP_ONESHOT=1 DEV_LOOP_DOMAIN=selftest \
      timeout 5 bash "$SELF" >/dev/null 2>&1
    hrc=$?
    [ "$hrc" -eq 0 ] || { echo "FAIL A2 HALT exit rc=$hrc (want 0)"; rc=1; }
    grep -q 'HALT' "$T/repo/.temp/dev-loop-selftest-STATUS.txt" 2>/dev/null \
      || { echo "FAIL A2 HALT status line missing"; rc=1; }

    # DEVLOOP-GITSYNC: dispatch-time fetch+pull --rebase --autostash + three guards
    mkdir -p "$T/gitrepo/docs/planning"
    if ! git -C "$T/gitrepo" init -q -b main 2>/dev/null; then
        git -C "$T/gitrepo" init -q
        git -C "$T/gitrepo" symbolic-ref HEAD refs/heads/main
    fi
    git -C "$T/gitrepo" config user.email selftest@example.invalid
    git -C "$T/gitrepo" config user.name selftest
    printf '# queue header\nBASE\t%s\tkind\t-\t-\t0\tlow\tmulti\n' "$T/cardA" \
        > "$T/gitrepo/docs/planning/dev-queue.tsv"
    printf 'W1\tlex grammar ast\n' > "$T/gitrepo/docs/planning/workspace-map.tsv"
    printf 'base\n' > "$T/gitrepo/note.txt"
    git -C "$T/gitrepo" add -A
    git -C "$T/gitrepo" commit -qm base
    git clone -q --bare "$T/gitrepo" "$T/origin.git"
    git -C "$T/gitrepo" remote add origin "$T/origin.git"
    git -C "$T/gitrepo" fetch -q origin
    git -C "$T/gitrepo" branch -q --set-upstream-to=origin/main main
    git clone -q "$T/origin.git" "$T/peer"
    git -C "$T/peer" config user.email selftest@example.invalid
    git -C "$T/peer" config user.name selftest

    peer_add_row() {
        printf '%s\t%s\tkind\t-\t-\t0\tlow\tmulti\n' "$1" "$T/cardA" \
            >> "$T/peer/docs/planning/dev-queue.tsv"
        git -C "$T/peer" commit -qam "add-$1"
        git -C "$T/peer" push -q origin main
    }
    ready_has() {
        case " $(ordered_ready main | tr '\n' ' ' | sed 's/ $//') " in
            *" $1 "*) return 0 ;;
            *) return 1 ;;
        esac
    }

    REPO="$T/gitrepo"; QUEUE="$REPO/docs/planning/dev-queue.tsv"
    LOG="$T/gitsync.log"; PIDFILE="$T/pi-none.pid"

    # positive fixture: remote queue row is pulled before the next dispatch
    peer_add_row R1
    git_sync
    ready_has R1 || { echo "FAIL gitsync pull: R1 not visible"; rc=1; }

    # guard 1: pi in flight -> skip pull, remote row stays unseen
    peer_add_row R2
    sleep 30 & gpid=$!
    echo "$gpid" > "$PIDFILE"
    git_sync
    kill "$gpid" 2>/dev/null; wait "$gpid" 2>/dev/null
    rm -f "$PIDFILE"
    ready_has R2 && { echo "FAIL gitsync guard pi: R2 pulled while pi busy"; rc=1; }
    grep -q 'gitsync skip: pi 在途' "$LOG" \
        || { echo "FAIL gitsync guard pi: skip reason missing"; rc=1; }

    # guard 2: rebase in progress -> skip pull
    peer_add_row R3
    mkdir -p "$REPO/.git/rebase-merge"
    git_sync
    rmdir "$REPO/.git/rebase-merge"
    ready_has R3 && { echo "FAIL gitsync guard rebase: R3 pulled during rebase"; rc=1; }
    grep -q 'gitsync skip: rebase 进行中' "$LOG" \
        || { echo "FAIL gitsync guard rebase: skip reason missing"; rc=1; }

    # guard 3: dirty worktree -> skip pull, WIP preserved
    peer_add_row R4
    printf 'wip\n' >> "$REPO/note.txt"
    git_sync
    ready_has R4 && { echo "FAIL gitsync guard dirty: R4 pulled on dirty tree"; rc=1; }
    grep -q '^wip$' "$REPO/note.txt" \
        || { echo "FAIL gitsync guard dirty: WIP lost"; rc=1; }
    grep -q 'gitsync skip: 工作树不洁' "$LOG" \
        || { echo "FAIL gitsync guard dirty: skip reason missing"; rc=1; }
    git -C "$REPO" checkout -q -- note.txt

    rm -rf "$T"
    if [ "$rc" -eq 0 ]; then
        echo "dev-loop selftest: OK (scheduling/role/yield fixtures)"
    else
        echo "dev-loop selftest: FAIL" >&2
    fi
    return "$rc"
}

if [ "${1:-}" = "--selftest" ]; then
    run_selftest
    exit $?
fi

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

rm -f "$STATE_FILE"
log "dev-loop[$DOMAIN] start (pid $$, mode=$MODE, max_fails=$MAX_FAILS)"
cur_task=""
while true; do
    if [ -f "$HALT" ]; then
        notify "HALT 文件在位 → 退出（删除该文件 + 重载 systemd/launchd 可恢复）"
        exit 0
    fi
    git_sync
    if is_pi_busy; then
        log "pi 在跑（手工会话或上一任务）→ 等待"
        sleep "$SLEEP_BUSY"
        continue
    fi
    ready=$(ordered_ready "$MODE")
    if [ -z "$ready" ]; then
        if [ "$ONESHOT" = "1" ]; then
            notify "[$DOMAIN] 队列无就绪任务 → 单趟模式退出（PathChanged 再启；A5）"
            exit 0
        fi
        if [ ! -f "$IDLE" ]; then
            touch "$IDLE"
            notify "[$DOMAIN] 队列空/无就绪任务 → 进入待命（等计划线补录；D-128 队列不空窗）"
        fi
        sleep "$SLEEP_IDLE"
        continue
    fi
    if [ -f "$IDLE" ]; then
        rm -f "$IDLE"
        log "[$DOMAIN] 队列补录 → 恢复派发"
    fi
    t=$(select_next)
    if [ -z "$t" ]; then
        touch "$HALT"
        notify "[$DOMAIN] 全队就绪任务均不可推进（失败达上限或待裁决）→ 停机（HALT 已写）；请查 dev-loop.log 与 dev-queue.tsv"
        exit 1
    fi
    if [ "$t" != "$cur_task" ]; then cur_task="$t"; fi
    think=$(awk -F'\t' -v t="$t" '$1==t{print $7}' "$QUEUE")
    think="${DEV_LOOP_THINK:-${think:-low}}"   # 队列第7列指定推理档位，默认 low
    task_domain=$(row_domain "$t")
    role=$(role_header "$task_domain")
    log "[$DOMAIN] 派发任务: $t (domain=$task_domain, thinking=$think)"
    dirty=$(git -C "$REPO" status --porcelain 2>/dev/null | head -3)
    if [ -n "$dirty" ]; then
        log "⚠ 工作树不洁（他席未提交改动在位，任务须只提交自身文件）：$dirty"
    fi
    {
        echo "=== dev-loop 派发任务 ID: $t ==="
        echo ""
        echo "$role"
        echo ""
        cat "$PROMPT"
        echo ""
        echo "本次任务行: $(grep -F "$t" "$QUEUE" | head -1)"
        echo "完成后把 $QUEUE 中该行 done 列改为 1 并随台账一起 commit+push，然后退出。"
    } > "$REPO/.temp/dev-loop-$DOMAIN-task.prompt"
    DEV_LOOP_TASK_ID="$t" DEV_LOOP_TASK_DOMAIN="$task_domain" \
      "$PI_BIN" -p --no-session --append-system-prompt "file:$PROMPT" \
       --thinking "$think" \
       -n "dev-loop:$t" \
       "@$REPO/.temp/dev-loop-$DOMAIN-task.prompt" \
       "请按任务书执行本次队列任务（任务 ID 见任务书首行）并完成收尾动作。" \
       >> "$LOG" 2>&1 &
    echo $! > "$PIDFILE"
    wait $!
    rc=$?
    rm -f "$PIDFILE"
    if row_done "$t"; then
        log "任务 $t 完成 ✓ (pi rc=$rc)"
        state_set "$t" 0 done
        SKIP_ROUND=""
        cur_task=""
    else
        c=$(state_count "$t"); c=$((c + 1))
        if task_is_pending "$t"; then
            state_set "$t" "$c" pending
            log "任务 $t 待裁决（卡面登记）→ 让位轮转"
        else
            state_set "$t" "$c" failed
            log "任务 $t 未标记 done (pi rc=$rc) fail=$c/$MAX_FAILS → 让位轮转"
        fi
        case " $SKIP_ROUND " in
            *" $t "*) ;;
            *) SKIP_ROUND="$SKIP_ROUND $t" ;;
        esac
        sleep "$SLEEP_FAIL"
    fi
done
