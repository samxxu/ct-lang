#!/bin/sh
# SH-195 D3S-IR slice: `strcmp` -> `Str::eq` in the `tir/` and `lir/` domains.
# The scan uses the SH-194 Mode 3 clean body (comments and string/char
# literals stripped), so a prose mention of `strcmp` never counts.
#
# Usage: sh test/gates/sh195_d3s_ir.sh [repo-root]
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

n_tir = scan_dir("selfhost/ct-ast/tir")
if n_tir != 0:
    fail.append("tir/ still has %d clean strcmp calls" % n_tir)
n_lir = scan_dir("selfhost/ct-ast/lir")
if n_lir != 0:
    fail.append("lir/ still has %d clean strcmp calls" % n_lir)

eq_tir = count_eq("selfhost/ct-ast/tir")
if eq_tir != 75:
    fail.append("tir/ Str::eq calls = %d (expected 75)" % eq_tir)
eq_lir = count_eq("selfhost/ct-ast/lir")
if eq_lir != 58:
    fail.append("lir/ Str::eq calls = %d (expected 58)" % eq_lir)

if fail:
    print("FAIL sh195_d3s_ir: " + "; ".join(fail))
    sys.exit(1)
print("sh195_d3s_ir: OK (tir strcmp=0 Str::eq=75, lir strcmp=0 Str::eq=58)")
PY
