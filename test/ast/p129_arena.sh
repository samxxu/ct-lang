#!/bin/sh
# test/ast/p129_arena.sh - SH-129 small-input arena baseline.
#
# The node pool used to start at MAX_NODES (262144 nodes) on the first
# `grow_nodes`, i.e. ~24 MiB of zeroed memory for a one-line program. This
# probe pins the small-input peak RSS: 1, 10 and 100 line `ct check` runs must
# stay under 12 MiB (the pre-SH-129 baseline was ~27 MiB on macOS/arm64), and
# `CT_ARENA_INIT=262144` must still buy the old capacity (the documented
# override), so the small default is not a removed escape hatch.
#
# The 50k timing guard stays in test/security/perf-sec08.sh; this file only
# checks memory and the override, and skips (exit 0) where `/usr/bin/time`
# reports no peak RSS.
#
# Usage: sh test/ast/p129_arena.sh <ct-ast>
set -u
ctast=${1:?usage: p129_arena.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/p129arena.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
export CT_C_BOUNDARY=allow

os=$(uname -s)
case "$os" in
    Darwin) timeflag=-l; rss_field=1 ;;
    Linux)  timeflag=-v; rss_field=last ;;
    *) echo "skip p129/arena: no peak-RSS support on $os"; exit 0 ;;
esac
if ! /usr/bin/time "$timeflag" true >/dev/null 2>"$work/t.log" \
        || ! grep -qi 'maximum resident set size' "$work/t.log"; then
    echo "skip p129/arena: /usr/bin/time $timeflag reports no peak RSS on $os"
    exit 0
fi

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p129/arena: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

printf 'int main(void) { return 0; }\n' >"$work/in1.ct"
awk 'BEGIN{for(i=0;i<9;i++)printf "struct P%d { int x; }\n",i; print "int main(void) { return 0; }"}' \
    >"$work/in10.ct"
awk 'BEGIN{for(i=0;i<99;i++)printf "struct P%d { int x; }\n",i; print "int main(void) { return 0; }"}' \
    >"$work/in100.ct"

# peak_kb <src> [env assignment] - median of three peak-RSS readings, in KiB.
peak_kb() {
    src="$1"
    shift
    i=0
    vals=""
    while [ "$i" -lt 3 ]; do
        env "$@" /usr/bin/time "$timeflag" "$ctast" check "$src" \
            >/dev/null 2>"$work/rss.log"
        case "$rss_field" in
            last) bytes=$(grep -i 'maximum resident set size' "$work/rss.log" | awk '{print $NF}') ;;
            *)    bytes=$(grep -i 'maximum resident set size' "$work/rss.log" | awk '{print $1}') ;;
        esac
        [ -n "$bytes" ] || { echo ""; return; }
        if [ "$os" = Darwin ]; then
            vals="$vals $((bytes / 1024))"
        else
            vals="$vals $bytes"
        fi
        i=$((i + 1))
    done
    printf '%s\n' $vals | sort -n | sed -n '2p'
}

limit_kb=12288   # 12 MiB
for n in 1 10 100; do
    kb=$(peak_kb "$work/in$n.ct")
    if [ -z "$kb" ]; then
        bad "$n-line input" "could not read peak RSS"
    elif [ "$kb" -le "$limit_kb" ]; then
        ok "$n-line ct check peak RSS ${kb} KiB <= ${limit_kb} KiB"
    else
        bad "$n-line input" "peak RSS ${kb} KiB > ${limit_kb} KiB"
    fi
done

# The override still wins: a 262144-node first block is the old ~24 MiB pool.
kb=$(peak_kb "$work/in1.ct" CT_ARENA_INIT=262144)
if [ -z "$kb" ]; then
    bad "CT_ARENA_INIT override" "could not read peak RSS"
elif [ "$kb" -ge 20480 ]; then
    ok "CT_ARENA_INIT=262144 still allocates the old capacity (${kb} KiB >= 20480 KiB)"
else
    bad "CT_ARENA_INIT override" "peak RSS ${kb} KiB < 20480 KiB; the override was lost"
fi

[ "$fail" -eq 0 ] && echo "p129_arena: OK ($os)"
exit "$fail"
