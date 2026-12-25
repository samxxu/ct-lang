#!/bin/sh
# SH-195 D4 slice ⑨: the grammar domain has no `switch` left.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `grammar`
#   domain is 0. This slice moves the `B_*` op-code switch in
#   `StmtSwitch.type.ct` (the number fold) to `match` with integer-literal
#   arms, completing the grammar domain of D4.
#
# Usage: sh test/gates/d4_grammar_switch.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "grammar" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_grammar_switch: no grammar row in the metrics table" >&2; exit 1; }

n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_grammar_switch: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -ne 0 ]; then
    echo "FAIL d4_grammar_switch: grammar switch=$n (expected 0)" >&2
    exit 1
fi

echo "d4_grammar_switch: OK (grammar switch=0)"
exit 0
