#!/bin/sh
# SH-195 D2 slice ①: the tir graph's node / edge tables become core `Vec<T>`.
#
# The claim (SH-195 验收 D2, 按批切片):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   tir domain is <= 2. This slice moves `TGraph`'s hand-grown `nodes` / `edges`
#   rows (one `tg_reserve` helper) onto `Vec<Tnode>` / `Vec<Tedge>`; the two
#   remaining sites (`TModule`'s `tir_reserve`, `TBuilder`'s reserve) are later
#   slices of the same card.
#
# Usage: sh test/gates/d2_tir_realloc.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
n=$(python3 - <<'PY'
import os, re, sys
sys.path.insert(0, os.path.join("tools"))
sys.path.insert(0, os.path.join("tools", "gates"))
from dogfood_metrics import strip_comments_and_literals

rx = re.compile(r"\brealloc\s*\(")
n = 0
for dirpath, _dirs, files in os.walk(os.path.join("selfhost", "ct-ast", "tir")):
    for f in sorted(files):
        if not f.endswith(".ct"):
            continue
        with open(os.path.join(dirpath, f), encoding="utf-8") as fh:
            n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_tir_realloc: cannot count tir realloc" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_tir_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 2 ]; then
    echo "FAIL d2_tir_realloc: tir realloc=$n (expected <= 2)" >&2
    exit 1
fi

echo "d2_tir_realloc: OK (tir realloc=$n)"
exit 0
