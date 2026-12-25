#!/bin/sh
# SH-195 D2 slice ⑫: AmalgamWriter's three organic grows share one helper.
#
# The claim (battle `d2-charstr-ratchet` verdict: the shared grower uses an
# `int`-slot base, never a `char *` one, so this slice LOWERS the unit's
# `char *` count):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   `build` domain drops to <= 7. `Amal_buf::reserve`, the `Amal_list` /
#   pointer-list adds and the `Tr_item` parse row grow through
#   `AmalgamWriterTextNs::amal_rows_grow`.
#
# Usage: sh test/gates/d2_build_realloc.sh [repo-root]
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
for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", "build")):
    for f in sorted(fs):
        if f.endswith(".ct"):
            with open(os.path.join(dp, f), encoding="utf-8") as fh:
                n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_build_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_build_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 7 ]; then
    echo "FAIL d2_build_realloc: build realloc=$n (expected <= 7)" >&2
    exit 1
fi
echo "d2_build_realloc: OK (build realloc=$n)"
exit 0
