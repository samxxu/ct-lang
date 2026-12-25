#!/bin/sh
# SH-195 D2 slice ⑩: StmtSwitch's label / goto rows grow through one helper.
#
# The claim:
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   `grammar` domain drops to <= 22. `ensure_label_capacity` and
#   `ensure_goto_capacity` in `grammar/StmtSwitch.type.ct` are the same eight
#   lines twice; this slice routes both through one `Stmt` method so the unit
#   keeps a single `realloc` site.
#
# Usage: sh test/gates/d2_grammar3_realloc.sh [repo-root]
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
) || { echo "FAIL d2_grammar3_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_grammar3_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 22 ]; then
    echo "FAIL d2_grammar3_realloc: grammar realloc=$n (expected <= 22)" >&2
    exit 1
fi
echo "d2_grammar3_realloc: OK (grammar realloc=$n)"
exit 0
