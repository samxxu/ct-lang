#!/bin/sh
# SH-195 D2 / battle sh195-d2-acceptance (A): the generic substitution row
# helper leaves the raw growth path.
#
# The claim:
#   the clean `realloc(` count in the `symbols` domain drops to <= 2.
#   `EmitGeneric.gtparam`/`gtarg` become `Vec<char *>`;
#   `TypeInstNs::text_rows_reserve` (SymbolsTypeText:390) is removed and its
#   only callers (ShellWriter) set rows directly.
#
# Usage: sh test/gates/d2_symbols2_realloc.sh [repo-root]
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
) || { echo "FAIL d2_symbols2_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_symbols2_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 2 ]; then
    echo "FAIL d2_symbols2_realloc: symbols realloc=$n (expected <= 2)" >&2
    exit 1
fi
echo "d2_symbols2_realloc: OK (symbols realloc=$n)"
exit 0
