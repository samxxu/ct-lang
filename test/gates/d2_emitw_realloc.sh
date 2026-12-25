#!/bin/sh
# SH-195 D2 slice ⑦: EmitWriters' hoist/into rows and receiver chains go Vec.
#
# The claim (SH-195 验收 D2, 按批切片):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   emit domain is 0. This slice moves `EmitHoistScratch`'s `hoist_calls` /
#   `stmt_hoists` and `EmitIntoScratch`'s `into_nodes` onto `Vec<int>`, the
#   reach text buffer onto `Vec<char>`, the two per-call receiver `chain`
#   arrays onto local `Vec<int>`, and the last site (`self->p`) onto `Vec<char>`.
#
# Usage: sh test/gates/d2_emitw_realloc.sh [repo-root]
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
for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", "emit")):
    for f in sorted(fs):
        if f.endswith(".ct"):
            with open(os.path.join(dp, f), encoding="utf-8") as fh:
                n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_emitw_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_emitw_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -ne 0 ]; then
    echo "FAIL d2_emitw_realloc: emit realloc=$n (expected 0)" >&2
    exit 1
fi
echo "d2_emitw_realloc: OK (emit realloc=0)"
exit 0
