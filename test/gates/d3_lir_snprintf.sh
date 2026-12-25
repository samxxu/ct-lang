#!/bin/sh
# SH-195 D3 slice ④: the lir domain's `snprintf` count is down to at most 7.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` for the `lir`
#   domain is <= 7. This slice moves five `LowerTypes.type.ct` sites
#   (`lw_spelling_is_trait`, `lw_result_tag`, the vptr `lead` and the two
#   recursive prefix builders) off `snprintf`; the caller-buffer builders stay.
#
# Usage: sh test/gates/d3_lir_snprintf.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "lir" { print; exit }')
[ -n "$row" ] || { echo "FAIL d3_lir_snprintf: no lir row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $3 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d3_lir_snprintf: cannot read the snprintf count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 7 ]; then
    echo "FAIL d3_lir_snprintf: lir snprintf=$n (expected <= 7)" >&2
    exit 1
fi

echo "d3_lir_snprintf: OK (lir snprintf=$n)"
exit 0
