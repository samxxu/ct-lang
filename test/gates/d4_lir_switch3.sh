#!/bin/sh
# SH-195 D4 slice ⑧: the lir domain has no `switch` left.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `lir` domain
#   is 0. This slice moves the last two `t->kind` switches
#   (`lw_ret_is_fresh`, `lw_ret_unsafe_place`) in LowerTypes.type.ct to `match`
#   over TExprKind, completing the lir domain of D4.
#
# Usage: sh test/gates/d4_lir_switch3.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "lir" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_lir_switch3: no lir row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_lir_switch3: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -ne 0 ]; then
    echo "FAIL d4_lir_switch3: lir switch=$n (expected 0)" >&2
    exit 1
fi

echo "d4_lir_switch3: OK (lir switch=0)"
exit 0
