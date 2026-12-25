#!/bin/sh
# SH-195 D3 slice ⑨: the unreferenced `out`/`cap` wrappers are gone.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` is <= 37 for the
#   `grammar` domain, <= 6 for `emit` and <= 24 for `symbols`. This slice
#   deletes the twelve `out`/`cap` wrapper functions that no unit calls any
#   more (their `_text` replacements are the live API): each one is a
#   `snprintf("%s", ...)` copy into a caller buffer.
#
# Usage: sh test/gates/d3_dead_wrappers.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null)
for spec in grammar:37 emit:6 symbols:24; do
    dom=${spec%%:*}; want=${spec##*:}
    n=$(printf '%s\n' "$row" | awk -v d="$dom" '$1 == d { print $3; exit }')
    case "$n" in
        ''|*[!0-9]*) echo "FAIL d3_dead_wrappers: cannot read the snprintf count for $dom" >&2; exit 1 ;;
    esac
    if [ "$n" -gt "$want" ]; then
        echo "FAIL d3_dead_wrappers: $dom snprintf=$n (expected <= $want)" >&2
        exit 1
    fi
done

echo "d3_dead_wrappers: OK"
exit 0
