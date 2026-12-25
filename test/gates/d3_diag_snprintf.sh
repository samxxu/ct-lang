#!/bin/sh
# SH-195 D3 slice ①: the diag domain's `snprintf` count is 0.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` for the `diag`
#   domain is 0. This slice moves `Diag.h.ct`'s fixed `csuf[64]` suffix buffer
#   to `source::ct_scratch_fmt` text; the other domains are later slices.
#
# Usage: sh test/gates/d3_diag_snprintf.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "diag" { print; exit }')
[ -n "$row" ] || { echo "FAIL d3_diag_snprintf: no diag row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $3 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d3_diag_snprintf: cannot read the snprintf count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -ne 0 ]; then
    echo "FAIL d3_diag_snprintf: diag snprintf=$n (expected 0)" >&2
    exit 1
fi

echo "d3_diag_snprintf: OK (diag snprintf=0)"
exit 0
