#!/bin/sh
# SH-195 D4 slice: the semantics domain has no `switch` left on a node kind.
#
# The claim (SH-195 验收 D4, 按批切片):
#   the D4 counter `switch` in `tools/dogfood_metrics.py` for the `semantics`
#   domain is 0 -- the kind dispatch there goes through `match` and reads the
#   discriminant once. Other domains are separate slices of the same card and
#   are not asserted here (T-5: one task covers one slice, not the phase).
#
# Usage: sh test/gates/d4_semantics_switch.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null | awk '$1 == "semantics" { print; exit }')
[ -n "$row" ] || { echo "FAIL d4_semantics_switch: no semantics row in the metrics table" >&2; exit 1; }

# columns: domain switch snprintf fixed_buf array_field ...
n=$(printf '%s\n' "$row" | awk '{ print $2 }')
case "$n" in
    ''|*[!0-9]*) echo "FAIL d4_semantics_switch: cannot read the switch count from: $row" >&2; exit 1 ;;
esac
if [ "$n" -ne 0 ]; then
    echo "FAIL d4_semantics_switch: semantics switch=$n (expected 0)" >&2
    exit 1
fi

echo "d4_semantics_switch: OK (semantics switch=0)"
exit 0
