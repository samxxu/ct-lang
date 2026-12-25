#!/bin/sh
# SH-195 D3 slice ⑧: the grammar domain's `snprintf` count is down to at most 53.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` for the `grammar`
#   domain is <= 53. This slice turns the `PsDiag` `errfile` / `errcode`
#   fixed arrays into recorded texts (`ct_intern` / `code_for_error`), so the
#   parser's diagnostic state carries no copied buffer.
#
# Usage: sh test/gates/d3_grammar_snprintf4.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "grammar" { print; exit }')
[ -n "$row" ] || { echo "FAIL d3_grammar_snprintf4: no grammar row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $3 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d3_grammar_snprintf4: cannot read the snprintf count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -gt 53 ]; then
    echo "FAIL d3_grammar_snprintf4: grammar snprintf=$n (expected <= 53)" >&2
    exit 1
fi

echo "d3_grammar_snprintf4: OK (grammar snprintf=$n)"
exit 0
