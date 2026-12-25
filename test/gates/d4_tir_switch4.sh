#!/bin/sh
# SH-195 D4 slice ⑤: the tir domain's switches are down to at most 3.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `tir` domain
#   is <= 3. This slice moves the `RT_*` target-kind switch in
#   `TModule.type.ct` (`stat_ms`) to `match` with integer-literal arms; the
#   three remaining kind switches (type_of / expr / stmt) are later slices.
#
# Usage: sh test/gates/d4_tir_switch4.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "tir" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_tir_switch4: no tir row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_tir_switch4: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 3 ]; then
    echo "FAIL d4_tir_switch4: tir switch=$n (expected <= 3)" >&2
    exit 1
fi

echo "d4_tir_switch4: OK (tir switch=$n)"
exit 0
