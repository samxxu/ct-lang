#!/bin/sh
# SH-195 D4 slice ⑥: the lir domain's switches are down to at most 4.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `lir` domain
#   is <= 4. This slice moves `LModule.lir_tmp_prefix` (one `LTK_*` switch) to
#   `match` with integer-literal arms; the four `t->kind` switches in
#   LowerTypes.type.ct are later slices.
#
# Usage: sh test/gates/d4_lir_switch.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "lir" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_lir_switch: no lir row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_lir_switch: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 4 ]; then
    echo "FAIL d4_lir_switch: lir switch=$n (expected <= 4)" >&2
    exit 1
fi

echo "d4_lir_switch: OK (lir switch=$n)"
exit 0
