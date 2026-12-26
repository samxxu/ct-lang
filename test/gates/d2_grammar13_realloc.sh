#!/bin/sh
# SH-195 D2 / battle sh195-d2-acceptance (A): the DNF pattern-group array
# leaves the raw growth path.
#
# The claim:
#   the clean `realloc(` count in the grammar domain drops to <= 5.
#   `PatCtx.grp` and the base/acc group rows become `Vec<PatGroup>`;
#   `pat_groups_append` appends copied rows, removing its one growth site in
#   grammar/StmtMatch.type.ct.
#
# Usage: sh test/gates/d2_grammar13_realloc.sh [repo-root]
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
) || { echo "FAIL d2_grammar13_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_grammar13_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 5 ]; then
    echo "FAIL d2_grammar13_realloc: grammar realloc=$n (expected <= 5)" >&2
    exit 1
fi
echo "d2_grammar13_realloc: OK (grammar realloc=$n)"
exit 0
