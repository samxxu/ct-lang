#!/bin/sh
# SH-195 D3 slice ③: the emit domain's `snprintf` count is down to at most 8.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` for the `emit`
#   domain is <= 8. This slice moves seven local-buffer formatting sites in
#   `EmitWriters.h.ct` (`expr`, `tname`, `dmsg` x2, `msg` x2) to
#   `ct_scratch_fmt`; the `out`/`cap` API sites (LirPrint + EmitWriters) and
#   the small emitter helpers are later slices.
#
# Usage: sh test/gates/d3_emit_snprintf2.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "emit" { print; exit }')
[ -n "$row" ] || { echo "FAIL d3_emit_snprintf2: no emit row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $3 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d3_emit_snprintf2: cannot read the snprintf count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 8 ]; then
    echo "FAIL d3_emit_snprintf2: emit snprintf=$n (expected <= 8)" >&2
    exit 1
fi

echo "d3_emit_snprintf2: OK (emit snprintf=$n)"
exit 0
