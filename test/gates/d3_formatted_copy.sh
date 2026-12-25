#!/bin/sh
# SH-195 D3 slice ⑪: the formatted `snprintf` sites go through `ct_scratch_fmt`.
#
# The claim (SH-195 验收 D3, 按批切片):
#   the D3 counter `snprintf` in `tools/dogfood_metrics.py` is down to
#   grammar 7 / semantics 0 / pkg 3 / symbols 0 / emit 0 / build 5 / lir 2 /
#   cli 0. This slice moves the plain formatted sites (name/type spelling,
#   temp names, choice/stamp/mode text) to `ct_scratch_fmt` + `copy_into`;
#   the buffer-appending builders (Cache key, Module ih, Parser pattern
#   text, pkg lock/row lines, LirPrint vptr items) are later slices.
#
# Usage: sh test/gates/d3_formatted_copy.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
row=$(python3 tools/dogfood_metrics.py --print-main 2>/dev/null)
for spec in grammar:7 semantics:0 pkg:3 symbols:0 emit:0 build:5 lir:2 cli:0; do
    dom=${spec%%:*}; want=${spec##*:}
    n=$(printf '%s\n' "$row" | awk -v d="$dom" '$1 == d { print $3; exit }')
    case "$n" in
        ''|*[!0-9]*) echo "FAIL d3_formatted_copy: cannot read the snprintf count for $dom" >&2; exit 1 ;;
    esac
    if [ "$n" -gt "$want" ]; then
        echo "FAIL d3_formatted_copy: $dom snprintf=$n (expected <= $want)" >&2
        exit 1
    fi
done

echo "d3_formatted_copy: OK"
exit 0
