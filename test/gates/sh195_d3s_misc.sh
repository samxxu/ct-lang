#!/bin/sh
# SH-195 D3S-MISC slice: `strcmp` -> `Str::eq` in the `source/` and `lib/core/`
# remainder, plus the pool ledger reconciliation.  The scan uses the SH-194
# Mode 3 clean body (comments and string/char literals stripped), so a prose
# mention of `strcmp` never counts.
#
# Usage: sh test/gates/sh195_d3s_misc.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
cd "$root" || exit 1

python3 - "$root" <<'PY'
import re, sys
sys.path.insert(0, "tools")
from dogfood_metrics import strip_comments_and_literals

root = sys.argv[1].rstrip("/")
fail = []

def read(rel):
    with open(root + "/" + rel, encoding="utf-8") as fh:
        return fh.read()

def clean_strcmp(text):
    body = strip_comments_and_literals(text)
    return len(re.findall(r"\bstrcmp\s*\(", body))

n_src = clean_strcmp(read("selfhost/ct-ast/source/Intern.h.ct"))
if n_src != 0:
    fail.append("source/Intern.h.ct still has %d clean strcmp calls" % n_src)
n_vec = clean_strcmp(read("lib/core/Vec.h.ct"))
if n_vec != 0:
    fail.append("lib/core/Vec.h.ct still has %d clean strcmp calls" % n_vec)

str_src = read("lib/core/Str.h.ct")
if not re.search(r"pub\s+static\s+int\s+eq\s*\(\s*Str\s+a\s*,\s*Str\s+b\s*\)", str_src):
    fail.append("lib/core/Str.h.ct is missing `pub static int eq(Str a, Str b)`")

intern = strip_comments_and_literals(read("selfhost/ct-ast/source/Intern.h.ct"))
if len(re.findall(r"\bStr::eq\s*\(", intern)) != 3:
    fail.append("source/Intern.h.ct does not use Str::eq at the 3 converted sites")


if fail:
    print("FAIL sh195_d3s_misc: " + "; ".join(fail))
    sys.exit(1)
print("sh195_d3s_misc: OK (source strcmp=0, lib/core strcmp=0, Str::eq in place)")
PY
