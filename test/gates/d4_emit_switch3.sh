#!/bin/sh
# SH-195 D4 slice ⑮: the emit domain's switches are down to at most 21.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `emit` domain
#   is <= 21. This slice moves three more `LirPrint` `e->kind` dispatchers
#   (`expr_5`, `expr_6`, `expr_7`, whose arms all return) to `match`; the rest
#   are later slices.
#
# Usage: sh test/gates/d4_emit_switch3.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "emit" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_emit_switch3: no emit row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_emit_switch3: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 21 ]; then
    echo "FAIL d4_emit_switch3: emit switch=$n (expected <= 21)" >&2
    exit 1
fi

echo "d4_emit_switch3: OK (emit switch=$n)"
exit 0
