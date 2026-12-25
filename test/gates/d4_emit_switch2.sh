#!/bin/sh
# SH-195 D4 slice ⑭: the emit domain's switches are down to at most 25.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `emit` domain
#   is <= 25. This slice moves two leaf helpers of `LirPrint` (whose first
#   statement is the `e->kind` switch) to `match`; the rest are later slices.
#
# Usage: sh test/gates/d4_emit_switch2.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "emit" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_emit_switch2: no emit row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_emit_switch2: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 25 ]; then
    echo "FAIL d4_emit_switch2: emit switch=$n (expected <= 25)" >&2
    exit 1
fi

echo "d4_emit_switch2: OK (emit switch=$n)"
exit 0
