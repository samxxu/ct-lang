#!/bin/sh
# SH-195 D4 slice ⑲: the emit domain has no `switch` left.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `emit` domain
#   is 0. This slice moves the three main `LirPrint` dispatchers (`expr`,
#   `expr_0`, `stmt`) to `match`, completing the emit domain of D4.
#
# Usage: sh test/gates/d4_emit_switch7.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "emit" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_emit_switch7: no emit row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_emit_switch7: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -ne 0 ]; then
    echo "FAIL d4_emit_switch7: emit switch=$n (expected 0)" >&2
    exit 1
fi

echo "d4_emit_switch7: OK (emit switch=0)"
exit 0
