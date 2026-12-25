#!/bin/sh
# SH-195 D4 slice ②: the tir domain's kind switches are down to at most 6.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `tir` domain
#   is <= 6. This slice moves the three kind dispatchers in `TBuilder.type.ct`
#   (`top_decl`, `vclass`, `expr_kind`) to `match`; the remaining six switches
#   (five kind switches in `type_of`/`expr_children`/`stmt` and one `RT_*`
#   switch in `TModule.type.ct`) are later slices of the same card.
#
# Usage: sh test/gates/d4_tir_switch.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "tir" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_tir_switch: no tir row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_tir_switch: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 6 ]; then
    echo "FAIL d4_tir_switch: tir switch=$n (expected <= 6)" >&2
    exit 1
fi

echo "d4_tir_switch: OK (tir switch=$n)"
exit 0
