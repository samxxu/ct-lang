#!/bin/sh
# SH-195 D3 slice ⑩: the `snprintf("%s")` copies become `TextNs::copy_into`.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` is down to
#   grammar 7 / semantics 6 / pkg 6 / symbols 3 / emit 4 / build 8 / lir 7 /
#   cli 0. This slice replaces every plain `snprintf(out, cap, "%s", s)`
#   copy (104 sites) with the bounded-copy text helper so the out/cap APIs
#   stay byte-identical without C formatting; formatted sites are later
#   slices.
#
# Usage: sh test/gates/d3_plain_copy.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null)
for spec in grammar:7 semantics:6 pkg:6 symbols:3 emit:4 build:8 lir:7 cli:0; do
    dom=${spec%%:*}; want=${spec##*:}
    n=$(printf '%s\n' "$row" | awk -v d="$dom" '$1 == d { print $3; exit }')
    case "$n" in
        ''|*[!0-9]*) echo "FAIL d3_plain_copy: cannot read the snprintf count for $dom" >&2; exit 1 ;;
    esac
    if [ "$n" -gt "$want" ]; then
        echo "FAIL d3_plain_copy: $dom snprintf=$n (expected <= $want)" >&2
        exit 1
    fi
done

echo "d3_plain_copy: OK"
exit 0
