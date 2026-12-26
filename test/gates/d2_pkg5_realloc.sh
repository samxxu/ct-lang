#!/bin/sh
# SH-195 D2 / battle sh195-d2-acceptance (A): the accumulated ct.lock text
# leaves the raw growth path.
#
# The claim:
#   the clean `realloc(` count in the `pkg` domain drops to <= 7.
#   `LockBuffer.buf` in `pkg/PkgText.h.ct` becomes `Vec<char>`;
#   `PkgLockNs::pkgo_lock_reserve` is removed, and PkgInstall appends the lock
#   text to the Vec (NUL appended only for the final `fputs`).
#
# Usage: sh test/gates/d2_pkg5_realloc.sh [repo-root]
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
for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", "pkg")):
    for f in sorted(fs):
        if f.endswith(".ct"):
            with open(os.path.join(dp, f), encoding="utf-8") as fh:
                n += len(rx.findall(strip_comments_and_literals(fh.read())))
print(n)
PY
) || { echo "FAIL d2_pkg5_realloc: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL d2_pkg5_realloc: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt 7 ]; then
    echo "FAIL d2_pkg5_realloc: pkg realloc=$n (expected <= 7)" >&2
    exit 1
fi
echo "d2_pkg5_realloc: OK (pkg realloc=$n)"
exit 0
