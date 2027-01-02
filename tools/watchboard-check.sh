#!/usr/bin/env bash
# tools/watchboard-check.sh — WATCHBOARD-SCRIPT (USER 2027-01-02).
#
# L1 zero-LLM watchboard check (run by launchd every 25 min, 0 token):
#   1. git pull --rebase --autostash (skippable with WATCHBOARD_NO_PULL=1)
#   2. count unfinished / dispatchable rows per domain in dev-queue.tsv
#   3. read docs/planning/seat-map.tsv (seat -> domain)
#   4. decide trigger conditions (quota exhausted / idle with ready work /
#      seat-map vs queue contradiction)
# Normal: exit 0, no stdout (silent). Trigger: exit 1 and machine-readable
# ACTION= lines on stdout:
#   ACTION=rebalance seat=<id> to=<domain> reason=<...>
#   ACTION=backfill  seat=<id> reason=<...>
#   ACTION=warn      seat=<id> reason=<...>
# Each trigger is appended to .temp/watchboard-TRIGGER.log with a timestamp
# and a macOS notification is shown when osascript is available.
#
# Env overrides (fixtures/selftest): WATCHBOARD_REPO / WATCHBOARD_QUEUE /
#   WATCHBOARD_SEAT_MAP / WATCHBOARD_LOG / WATCHBOARD_TRIGGER_LOG /
#   WATCHBOARD_IDLE_SECS / WATCHBOARD_NOW / WATCHBOARD_NO_PULL /
#   WATCHBOARD_NO_NOTIFY.

set -u
SELF="${BASH_SOURCE[0]}"
REPO="${WATCHBOARD_REPO:-/Users/samxx/dsh-ws/ct-lang}"
QUEUE="${WATCHBOARD_QUEUE:-$REPO/docs/planning/dev-queue.tsv}"
SEAT_MAP="${WATCHBOARD_SEAT_MAP:-$REPO/docs/planning/seat-map.tsv}"
LOG="${WATCHBOARD_LOG:-$REPO/.temp/dev-loop.log}"
TRIGGER_LOG="${WATCHBOARD_TRIGGER_LOG:-$REPO/.temp/watchboard-TRIGGER.log}"
IDLE_SECS="${WATCHBOARD_IDLE_SECS:-3600}"
NOW="${WATCHBOARD_NOW:-$(date +%s)}"
NO_PULL="${WATCHBOARD_NO_PULL:-0}"
NO_NOTIFY="${WATCHBOARD_NO_NOTIFY:-0}"

ts_now() { date '+%F %T'; }

emit_triggers() {
    # stdin: ACTION lines. Appends to trigger log, notifies, prints, returns 1.
    local lines ts
    lines=$(cat)
    [ -n "$lines" ] || return 0
    ts=$(ts_now)
    mkdir -p "$(dirname "$TRIGGER_LOG")" 2>/dev/null || true
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        printf '%s %s\n' "$ts" "$line" >> "$TRIGGER_LOG"
    done <<< "$lines"
    if [ "$NO_NOTIFY" != "1" ] && command -v osascript >/dev/null 2>&1; then
        local first
        first=$(printf '%s' "$lines" | head -1 | sed 's/"/\\"/g')
        osascript -e "display notification \"$first\" with title \"ct watchboard trigger\"" >/dev/null 2>&1 || true
    fi
    printf '%s\n' "$lines"
    return 1
}

# Both fixed-domain and main seat modes use the same readiness rule as
# tools/dev-loop.sh ordered_ready/select_next: dep satisfied by a row with
# done=1; a card carrying a "待裁决:" line yields the task (not dispatchable).
queue_stats() {
    awk -F'\t' -v repo="$REPO" '
        $1 ~ /^[[:space:]]*#/ || NF < 6 { next }
        {
            rows[++n] = $0
            split($0, f, "\t")
            id = f[1]
            dom = f[8]; if (dom == "") dom = "multi"
            seen[dom]++
            if (f[6] == "1") done[id] = 1
        }
        END {
            for (i = 1; i <= n; i++) {
                split(rows[i], f, "\t")
                id = f[1]; card = f[2]; dep = f[5]; dom = f[8]
                if (dom == "") dom = "multi"
                if (f[6] == "1") continue
                unfin[dom]++; unfin_all++
                if (dep != "-" && dep != "" && !(dep in done)) continue
                pend = 0
                if (card != "") {
                    path = (card ~ /^\//) ? card : repo "/" card
                    while ((getline line < path) > 0) {
                        if (line ~ /^[[:space:]]*(##[[:space:]]*)?待裁决[:：]/) pend = 1
                    }
                    close(path)
                }
                if (pend) { printf "PENDING\t%s\t%s\n", id, dom; continue }
                ready[dom]++; ready_all++
            }
            for (d in seen) {
                printf "SEEN\t%s\t%d\n", d, seen[d]
                printf "UNFIN\t%s\t%d\n", d, (d in unfin ? unfin[d] : 0)
                printf "READY\t%s\t%d\n", d, (d in ready ? ready[d] : 0)
            }
            printf "TOTAL\tREADY\t%d\n", ready_all
            printf "TOTAL\tUNFIN\t%d\n", unfin_all
        }
    ' "$QUEUE" 2>/dev/null
}

stat_value() {
    # $1 = kind (SEEN/UNFIN/READY/TOTAL), $2 = domain (or READY/UNFIN for TOTAL)
    awk -F'\t' -v k="$1" -v d="$2" '$1 == k && $2 == d { print $3; exit }' "$STATS"
}

file_mtime() {
    stat -f %m "$1" 2>/dev/null || stat -c %Y "$1" 2>/dev/null || echo 0
}

collect_triggers() {
    local triggers="" stats_line seat domain known
    local total_ready total_unfin ready_d unfin_d seen_d
    local occupied="" seats="" donor donor_n

    # Pull first (skipped in selftest/fixtures).
    if [ "$NO_PULL" != "1" ] && [ -d "$REPO/.git" ]; then
        if ! git -C "$REPO" pull --rebase --autostash >/dev/null 2>&1; then
            triggers="${triggers}ACTION=manual seat=planner reason=pull_failed"$'\n'
        fi
    fi

    [ -f "$QUEUE" ] || { echo "ACTION=manual seat=planner reason=queue_missing"; return 1; }
    [ -f "$SEAT_MAP" ] || { echo "ACTION=manual seat=planner reason=seat_map_missing"; return 1; }

    STATS=$(mktemp "${TMPDIR:-/tmp}/watchboard-stats.XXXXXX") || return 1
    queue_stats > "$STATS"

    total_ready=$(stat_value TOTAL READY); total_ready=${total_ready:-0}
    total_unfin=$(stat_value TOTAL UNFIN); total_unfin=${total_unfin:-0}

    # Occupied domains: every non-main seat row (valid format only).
    occupied=$(awk -F'\t' '
        /^[[:space:]]*#/ || NF < 2 { next }
        { d = $2; gsub(/\r/, "", d); gsub(/[ \t]/, "", d)
          if (d != "" && d != "main" && !(d in seen)) { seen[d]=1; print d } }
    ' "$SEAT_MAP" 2>/dev/null | LC_ALL=C sort | tr '\n' ' ')

    # Per-seat trigger checks.
    while IFS=$'\t' read -r seat domain; do
        [ -n "$seat" ] || continue
        domain=${domain%$'\r'}
        case "$domain" in
            main) continue ;;
            W1|W2|W3|W4|W5|W6|W7) ;;
            *)
                triggers="${triggers}ACTION=warn seat=${seat} reason=unknown_domain"$'\n'
                continue ;;
        esac
        # Duplicate domain ownership (two non-main seats claim one domain).
        if [ "$(awk -F'\t' -v d="$domain" '/^[[:space:]]*#/ || NF < 2 { next }
                { x=$2; gsub(/\r/, "", x); gsub(/[ \t]/, "", x); if (x==d) c++ }
                END { print c+0 }' "$SEAT_MAP")" -gt 1 ]; then
            triggers="${triggers}ACTION=warn seat=${seat} reason=duplicate_domain"$'\n'
            continue
        fi
        seen_d=$(stat_value SEEN "$domain"); seen_d=${seen_d:-0}
        unfin_d=$(stat_value UNFIN "$domain"); unfin_d=${unfin_d:-0}
        ready_d=$(stat_value READY "$domain"); ready_d=${ready_d:-0}
        [ "$ready_d" -gt 0 ] && continue

        # Find a donor domain: dispatchable work in a domain no seat owns yet.
        donor=""; donor_n=0
        for d in W1 W2 W3 W4 W5 W6 W7 multi; do
            case " $occupied " in *" $d "*) continue ;; esac
            known=$(stat_value READY "$d"); known=${known:-0}
            if [ "$known" -gt "$donor_n" ]; then donor="$d"; donor_n=$known; fi
        done

        if [ "$seen_d" -eq 0 ]; then
            if [ -n "$donor" ]; then
                triggers="${triggers}ACTION=rebalance seat=${seat} to=${donor} reason=seat_domain_absent"$'\n'
            else
                triggers="${triggers}ACTION=backfill seat=${seat} reason=seat_domain_absent"$'\n'
            fi
        elif [ "$donor_n" -gt 0 ]; then
            triggers="${triggers}ACTION=rebalance seat=${seat} to=${donor} reason=starvation"$'\n'
        else
            triggers="${triggers}ACTION=backfill seat=${seat} reason=starvation"$'\n'
        fi
    done < <(awk -F'\t' '
        /^[[:space:]]*#/ || NF < 2 { next }
        { id=$1; d=$2; gsub(/\r/, "", id); gsub(/\r/, "", d); gsub(/[ \t]/, "", d)
          if (id != "" && d != "") printf "%s\t%s\n", id, d }
    ' "$SEAT_MAP" 2>/dev/null)

    # Main seat check: dispatchable work it can take (all domains minus
    # occupied seats' domains).
    if awk -F'\t' '/^[[:space:]]*#/ || NF < 2 { next }
        { d=$2; gsub(/\r/, "", d); gsub(/[ \t]/, "", d); if (d=="main") found=1 }
        END { exit !found }' "$SEAT_MAP"; then
        main_ready=$total_ready
        for d in $occupied; do
            rd=$(stat_value READY "$d"); rd=${rd:-0}
            main_ready=$((main_ready - rd))
        done
        if [ "$main_ready" -le 0 ] && [ "$total_ready" -gt 0 ]; then
            # Ready work exists only in domains owned by other seats.
            triggers="${triggers}ACTION=backfill seat=main reason=starvation"$'\n'
        fi
    fi

    # Global quota-exhausted check (口粮告罄).
    if [ "$total_ready" -eq 0 ]; then
        if [ "$total_unfin" -eq 0 ]; then
            triggers="${triggers}ACTION=backfill seat=planner reason=queue_empty"$'\n'
        else
            triggers="${triggers}ACTION=backfill seat=planner reason=all_seats_starved"$'\n'
        fi
    fi

    # Idle-with-ready-work check: dispatchable work exists but dev-loop has
    # been silent for more than IDLE_SECS (default 1h).
    if [ "$total_ready" -gt 0 ] && [ -f "$LOG" ]; then
        mtime=$(file_mtime "$LOG")
        if [ "$mtime" -gt 0 ] && [ $((NOW - mtime)) -gt "$IDLE_SECS" ]; then
            triggers="${triggers}ACTION=warn seat=planner reason=idle_ready"$'\n'
        fi
    fi

    rm -f "$STATS"
    if [ -n "$triggers" ]; then
        printf '%s' "$triggers" | sed '/^$/d' | emit_triggers
        return $?
    fi
    return 0
}

run_selftest() {
    local T rc=0 out rc2
    T=$(mktemp -d "${TMPDIR:-/tmp}/watchboard-selftest.XXXXXX") || return 1
    mkdir -p "$T/cards" "$T/repo"
    printf 'W1\tlex grammar ast\n' > "$T/wsmap.tsv"
    : > "$T/cards/ok.md"; : > "$T/cards/done.md"

    run_case() {
        # $1 = case label, rest = env assignments via caller variables
        local label="$1" expect_rc="$2" want_pat="$3" forbidden_pat="${4:-}"
        out=$(WATCHBOARD_REPO="$T/repo" \
              WATCHBOARD_QUEUE="$T/q.tsv" \
              WATCHBOARD_SEAT_MAP="$T/seat-map.tsv" \
              WATCHBOARD_LOG="$T/dev-loop.log" \
              WATCHBOARD_TRIGGER_LOG="$T/TRIGGER.log" \
              WATCHBOARD_IDLE_SECS=3600 \
              WATCHBOARD_NOW="${CASE_NOW:-10000}" \
              WATCHBOARD_NO_PULL=1 \
              WATCHBOARD_NO_NOTIFY=1 \
              bash "$SELF" 2>&1)
        rc2=$?
        if [ "$rc2" -ne "$expect_rc" ]; then
            echo "FAIL $label: rc=$rc2 want $expect_rc out=[$out]"; rc=1
        fi
        if [ -n "$want_pat" ] && ! printf '%s' "$out" | grep -q -- "$want_pat"; then
            echo "FAIL $label: missing [$want_pat] in [$out]"; rc=1
        fi
        if [ -n "$forbidden_pat" ] && printf '%s' "$out" | grep -q -- "$forbidden_pat"; then
            echo "FAIL $label: unexpected [$forbidden_pat] in [$out]"; rc=1
        fi
    }

    # Case 1: healthy state — W1 seat has ready work, main has multi ready,
    # loop log fresh → exit 0 silent.
    {
        printf '# queue\n'
        printf 'T1\t%s\tk\t-\t-\t0\tlow\tW1\n' "$T/cards/ok.md"
        printf 'T2\t%s\tk\t-\t-\t0\tlow\tmulti\n' "$T/cards/ok.md"
    } > "$T/q.tsv"
    printf '# seat map\nmacmini\tmain\tlocal\naliyun-sh\tW1\tcloud\n' > "$T/seat-map.tsv"
    : > "$T/dev-loop.log"
    CASE_NOW=10000
    run_case healthy 0 "" "ACTION="

    # Case 2: starvation — W1 seat has no ready work, W2 has dispatchable work.
    {
        printf 'T1\t%s\tk\t-\tT9\t0\tlow\tW1\n' "$T/cards/ok.md"
        printf 'T3\t%s\tk\t-\t-\t0\tlow\tW2\n' "$T/cards/ok.md"
    } > "$T/q.tsv"
    CASE_NOW=10000
    run_case starvation 1 "ACTION=rebalance seat=aliyun-sh to=W2 reason=starvation"
    grep -q 'ACTION=rebalance seat=aliyun-sh to=W2 reason=starvation' "$T/TRIGGER.log" \
        || { echo "FAIL trigger log append missing"; rc=1; }

    # Case 3: queue empty → backfill planner.
    printf '# queue\n' > "$T/q.tsv"
    CASE_NOW=10000
    run_case queue_empty 1 "ACTION=backfill seat=planner reason=queue_empty"

    # Case 4: all tasks blocked by deps (all seats starved).
    {
        printf 'T1\t%s\tk\t-\tT9\t0\tlow\tW1\n' "$T/cards/ok.md"
        printf 'T2\t%s\tk\t-\tT9\t0\tlow\tmulti\n' "$T/cards/ok.md"
    } > "$T/q.tsv"
    CASE_NOW=10000
    run_case all_starved 1 "ACTION=backfill seat=planner reason=all_seats_starved"

    # Case 5: seat-map contradiction — duplicate domain ownership.
    {
        printf 'T1\t%s\tk\t-\t-\t0\tlow\tW1\n' "$T/cards/ok.md"
    } > "$T/q.tsv"
    printf 'macmini\tmain\tlocal\naliyun-sh\tW1\tcloud\nother-sh\tW1\tcloud\n' > "$T/seat-map.tsv"
    CASE_NOW=10000
    run_case duplicate_domain 1 "ACTION=warn seat=other-sh reason=duplicate_domain"

    # Case 6: seat domain absent from queue entirely.
    printf 'T1\t%s\tk\t-\t-\t0\tlow\tmulti\n' "$T/cards/ok.md" > "$T/q.tsv"
    printf 'macmini\tmain\tlocal\naliyun-sh\tW1\tcloud\n' > "$T/seat-map.tsv"
    CASE_NOW=10000
    run_case domain_absent 1 "reason=seat_domain_absent"

    # Case 7: unknown domain in seat-map.
    printf 'macmini\tmain\tlocal\naliyun-sh\tW9\tcloud\n' > "$T/seat-map.tsv"
    CASE_NOW=10000
    run_case unknown_domain 1 "ACTION=warn seat=aliyun-sh reason=unknown_domain"

    # Case 8: idle with ready work — fresh log exits 0, stale log (>1h) triggers.
    printf 'macmini\tmain\tlocal\naliyun-sh\tW1\tcloud\n' > "$T/seat-map.tsv"
    {
        printf 'T1\t%s\tk\t-\t-\t0\tlow\tW1\n' "$T/cards/ok.md"
        printf 'T2\t%s\tk\t-\t-\t0\tlow\tmulti\n' "$T/cards/ok.md"
    } > "$T/q.tsv"
    log_epoch=$(date -r "$T/dev-loop.log" +%s 2>/dev/null || stat -c %Y "$T/dev-loop.log")
    CASE_NOW=$((log_epoch + 100))
    run_case idle_fresh 0 "" "ACTION="
    CASE_NOW=$((log_epoch + 7200))
    run_case idle_stale 1 "ACTION=warn seat=planner reason=idle_ready"

    rm -rf "$T"
    if [ "$rc" -eq 0 ]; then
        echo "watchboard-check selftest: OK (8 fixtures)"
    else
        echo "watchboard-check selftest: FAIL" >&2
    fi
    return "$rc"
}

if [ "${1:-}" = "--selftest" ]; then
    run_selftest
    exit $?
fi

collect_triggers
exit $?
