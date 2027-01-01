#!/bin/sh
# SH-195 D3S-SYMSEM slice: `strcmp` -> `Str::eq` in the `symbols/` and
# `semantics/` domains.  The scan uses the SH-194 Mode 3 clean body (comments
# and string/char literals stripped), so a prose mention of `strcmp` never
# counts.
#
# Usage: sh test/gates/sh195_d3s_symsem.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
cd "$root" || exit 1

python3 - "$root" <<'PY'
import os, re, sys
sys.path.insert(0, "tools")
from dogfood_metrics import strip_comments_and_literals

root = sys.argv[1].rstrip("/")
fail = []

def scan_dir(rel):
    calls = 0
    for dirpath, _dirs, files in os.walk(root + "/" + rel):
        for fname in sorted(files):
            if not fname.endswith(".ct"):
                continue
            with open(os.path.join(dirpath, fname), encoding="utf-8") as fh:
                body = strip_comments_and_literals(fh.read())
            calls += len(re.findall(r"\bstrcmp\s*\(", body))
    return calls

def count_eq(rel):
    hits = 0
    for dirpath, _dirs, files in os.walk(root + "/" + rel):
        for fname in sorted(files):
            if not fname.endswith(".ct"):
                continue
            with open(os.path.join(dirpath, fname), encoding="utf-8") as fh:
                body = strip_comments_and_literals(fh.read())
            hits += len(re.findall(r"\bStr::eq\s*\(", body))
    return hits

n_sym = scan_dir("selfhost/ct-ast/symbols")
if n_sym != 0:
    fail.append("symbols/ still has %d clean strcmp calls" % n_sym)
n_sem = scan_dir("selfhost/ct-ast/semantics")
if n_sem != 0:
    fail.append("semantics/ still has %d clean strcmp calls" % n_sem)

eq_sym = count_eq("selfhost/ct-ast/symbols")
if eq_sym != 92:
    fail.append("symbols/ Str::eq calls = %d (expected 92)" % eq_sym)
eq_sem = count_eq("selfhost/ct-ast/semantics")
if eq_sem != 83:
    fail.append("semantics/ Str::eq calls = %d (expected 83)" % eq_sem)

if fail:
    print("FAIL sh195_d3s_symsem: " + "; ".join(fail))
    sys.exit(1)
print("sh195_d3s_symsem: OK (symbols strcmp=0 Str::eq=92, semantics strcmp=0 Str::eq=83)")
PY
