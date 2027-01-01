#!/bin/sh
# SH-195 D3S-GRAMMAR slice: `strcmp` -> `Str::eq` across `selfhost/ct-ast/grammar/**`.
# The scan uses the SH-194 Mode 3 clean body (comments and string/char literals
# stripped), so prose mentions of `strcmp` never count.
#
# Usage: sh test/gates/sh195_d3s_grammar.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
cd "$root" || exit 1

python3 - "$root" <<'PY'
import glob, re, sys
sys.path.insert(0, "tools")
from dogfood_metrics import strip_comments_and_literals

root = sys.argv[1].rstrip("/")
lines = 0
calls = 0
for path in sorted(glob.glob(root + "/selfhost/ct-ast/grammar/*.ct")):
    with open(path, encoding="utf-8") as fh:
        body = strip_comments_and_literals(fh.read())
    n = len(re.findall(r"\bstrcmp\s*\(", body))
    calls += n
    if n:
        for ln in body.splitlines():
            if re.search(r"\bstrcmp\s*\(", ln):
                lines += 1

if lines != 0 or calls != 0:
    print("FAIL sh195_d3s_grammar: grammar still has %d clean strcmp lines (%d calls)" % (lines, calls))
    sys.exit(1)
print("sh195_d3s_grammar: OK (grammar clean strcmp lines=0, calls=0)")
PY
