#!/bin/sh
# SH-195 D2 slice ③: the emit domain's three layout-state memo arrays become
# core `Vec<int>`.
#
# The claim (SH-195 验收 D2, 按批切片):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   emit domain is <= 10. This slice moves `DeclWriter`'s
#   `adt_layout_state` / `inst_layout_state` and the shared
#   `EmitHoistScratch.shell_emit_state` onto `Vec<int>` (their `*_cap` grow
#   helpers go away); the remaining emit sites (EmitWriters 7, EntryWriter 3)
#   are later slices.
#
# Usage: sh test/gates/d2_emit_realloc.sh [repo-root]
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
) || { echo "FAIL d2_emit_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_emit_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 10 ]; then
    echo "FAIL d2_emit_realloc: emit realloc=$n (expected <= 10)" >&2
    exit 1
fi
echo "d2_emit_realloc: OK (emit realloc=$n)"
exit 0
