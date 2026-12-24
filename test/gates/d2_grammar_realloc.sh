#!/bin/sh
# SH-195 D2 slice ④: the grammar unit's Mem2Writes edge tables become `Vec<T>`.
#
# The claim (SH-195 验收 D2, 按批切片):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   grammar domain is <= 23. This slice moves the two process-scoped
#   Mem2Writes tables (`mem2_args`, `mem2_calls`) onto `Vec<ct_mem2_arg>` /
#   `Vec<ct_mem2_call>` and drops their `*n*` / `*cap` counters; the rest of
#   the grammar domain (StmtMatch 6, Expr 6, MapBuild 5, ...) is later slices.
#
# Usage: sh test/gates/d2_grammar_realloc.sh [repo-root]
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
for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", "grammar")):
    for f in sorted(fs):
        if f.endswith(".ct"):
            with open(os.path.join(dp, f), encoding="utf-8") as fh:
                n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_grammar_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_grammar_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 23 ]; then
    echo "FAIL d2_grammar_realloc: grammar realloc=$n (expected <= 23)" >&2
    exit 1
fi
echo "d2_grammar_realloc: OK (grammar realloc=$n)"
exit 0
