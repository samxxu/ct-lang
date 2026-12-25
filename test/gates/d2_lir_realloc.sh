#!/bin/sh
# SH-195 D2 slice ⑤: the lir lowering run's loop/break stacks become `Vec<int>`.
#
# The claim (SH-195 验收 D2, 按批切片):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   lir domain is <= 2. This slice moves `LowerLoops.loops` / `LowerLoops.breaks`
#   onto `Vec<int>` and drops their `*cap` counters; the remaining lir sites
#   (`LModule`'s generic reserve, `LowerExpr`'s CondText) are later slices.
#
# Usage: sh test/gates/d2_lir_realloc.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
n=$(python3 - <<'PY'
import os, re, sys
sys.path.insert(0, os.path.join("tools"))
from dogfood_metrics import strip_comments_and_literals

rx = re.compile(r"\brealloc\s*\(")
n = 0
for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", "lir")):
    for f in sorted(fs):
        if f.endswith(".ct"):
            with open(os.path.join(dp, f), encoding="utf-8") as fh:
                n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_lir_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_lir_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 2 ]; then
    echo "FAIL d2_lir_realloc: lir realloc=$n (expected <= 2)" >&2
    exit 1
fi
echo "d2_lir_realloc: OK (lir realloc=$n)"
exit 0
