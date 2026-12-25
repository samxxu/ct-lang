#!/bin/sh
# SH-195 D3 slice ⑫ (D3 收口): every domain's `snprintf` counter is zero.
#
# The claim (SH-195 验收 D3):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` is 0 in all 16
#   domains. This slice moves the last 17 sites (the buffer-appending
#   builders: Parser pattern text, Cache key + Module ih, pkg row/lock lines,
#   LirPrint vptr items) to `ct_scratch_fmt` + `TextNs::copy_into`.
#
# Usage: sh test/gates/d3_snprintf_zero.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk 'NR > 1 { print $1, $3 }')
[ -n "$row" ] || { echo "FAIL d3_snprintf_zero: no metrics table" >&2; exit 1; }
bad=$(printf '%s\n' "$row" | awk '$2 != 0 { printf "%s=%s ", $1, $2; n++ } END { if (n) print "" }')
if [ -n "$bad" ]; then
    echo "FAIL d3_snprintf_zero: snprintf not zero: $bad" >&2
    exit 1
fi

echo "d3_snprintf_zero: OK (all 16 domains snprintf=0)"
exit 0
