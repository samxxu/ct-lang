#!/bin/sh
# SH-195 D4 slice ⑦: the lir domain's switches are down to at most 2.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `lir` domain
#   is <= 2. This slice moves `lw_tir_is_place` and `lw_tir_rhs_place` (two
#   `t->kind` switches in LowerTypes.type.ct) to `match` over TExprKind; the
#   two larger ones (`lw_ret_is_fresh`, `lw_ret_unsafe_place`) are later.
#
# Usage: sh test/gates/d4_lir_switch2.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "lir" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_lir_switch2: no lir row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_lir_switch2: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 2 ]; then
    echo "FAIL d4_lir_switch2: lir switch=$n (expected <= 2)" >&2
    exit 1
fi

echo "d4_lir_switch2: OK (lir switch=$n)"
exit 0
