#!/bin/sh
# SH-195 D3 slice ②: the emit domain's `snprintf` count is down to at most 15.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` for the `emit`
#   domain is <= 15. This slice removes the ten local-buffer formatting sites
#   in `LirPrint.type.ct` (temporary names and the `extra` variant/type split)
#   by reusing the `lmod_temp_name` text and `ct_scratch_fmt`; the two
#   `out`/`cap` API sites and EmitWriters are later slices.
#
# Usage: sh test/gates/d3_emit_snprintf.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "emit" { print; exit }')
[ -n "$row" ] || { echo "FAIL d3_emit_snprintf: no emit row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $3 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d3_emit_snprintf: cannot read the snprintf count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 15 ]; then
    echo "FAIL d3_emit_snprintf: emit snprintf=$n (expected <= 15)" >&2
    exit 1
fi

echo "d3_emit_snprintf: OK (emit snprintf=$n)"
exit 0
