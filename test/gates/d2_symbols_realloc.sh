#!/bin/sh
# SH-195 D2 slice ⑧ (battle `d045-symbols-vec` + `symrows-private-helper` verdicts):
# the `symbols` domain keeps D-045's raw row blocks and gets ONE private grower
# behind `SymRows::rows_ensure`; every scattered grow site calls it instead of
# carrying its own 8-line doubling block.
#
# The claim:
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   `symbols` domain is <= 3 -- the one grower in `Symbols` plus the two
#   parameter-row reserves in `SymbolsTypeText` (a later slice). `Symbols.h`
#   must stay free of `ct_Vec_symbols__` (D-045/D-052: the leaf's surface is
#   only-down at 19).
#
# Usage: sh test/gates/d2_symbols_realloc.sh [repo-root]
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
for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", "symbols")):
    for f in sorted(fs):
        if f.endswith(".ct"):
            with open(os.path.join(dp, f), encoding="utf-8") as fh:
                n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_symbols_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_symbols_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 3 ]; then
    echo "FAIL d2_symbols_realloc: symbols realloc=$n (expected <= 3)" >&2
    exit 1
fi
if [ -f bootstrap/ct-ast/Symbols.h ]; then
    leaks=$(grep -c "ct_Vec_symbols__" bootstrap/ct-ast/Symbols.h || true)
    if [ "${leaks:-0}" -ne 0 ]; then
        echo "FAIL d2_symbols_realloc: $leaks ct_Vec_symbols__ function(s) leaked into Symbols.h" >&2
        exit 1
    fi
fi
echo "d2_symbols_realloc: OK (symbols realloc=$n, no Vec leak into Symbols.h)"
exit 0
