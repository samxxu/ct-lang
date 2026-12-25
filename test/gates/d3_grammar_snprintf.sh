#!/bin/sh
# SH-195 D3 slice ⑤: the grammar domain's `snprintf` count is down to at most 124.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` for the `grammar`
#   domain is <= 124. This slice moves eleven local message buffers in
#   `Parser.h.ct` (`msg` x10 + `amsg`) to `ct_scratch_fmt`; the rest of the
#   grammar domain (StmtMatch and the parser's other buffers) are later slices.
#
# Usage: sh test/gates/d3_grammar_snprintf.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "grammar" { print; exit }')
[ -n "$row" ] || { echo "FAIL d3_grammar_snprintf: no grammar row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $3 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d3_grammar_snprintf: cannot read the snprintf count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 124 ]; then
    echo "FAIL d3_grammar_snprintf: grammar snprintf=$n (expected <= 124)" >&2
    exit 1
fi

echo "d3_grammar_snprintf: OK (grammar snprintf=$n)"
exit 0
