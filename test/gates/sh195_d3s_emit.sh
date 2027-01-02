#!/bin/sh
# SH-195 D3S-EMIT slice: `strcmp` -> `Str::eq` / `str_compare` in the
# `emit/` and `build/` domains.
# The scan uses the SH-194 Mode 3 clean body (comments and string/char
# literals stripped), so a prose mention of `strcmp` never counts.
#
# Usage: sh test/gates/sh195_d3s_emit.sh [repo-root]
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

def scan_dir(rel, pat):
    hits = 0
    for dirpath, _dirs, files in os.walk(root + "/" + rel):
        for fname in sorted(files):
            if not fname.endswith(".ct"):
                continue
            with open(os.path.join(dirpath, fname), encoding="utf-8") as fh:
                body = strip_comments_and_literals(fh.read())
            hits += len(re.findall(pat, body))
    return hits

n_emit = scan_dir("selfhost/ct-ast/emit", r"\bstrcmp\s*\(")
if n_emit != 0:
    fail.append("emit/ still has %d clean strcmp calls" % n_emit)
n_build = scan_dir("selfhost/ct-ast/build", r"\bstrcmp\s*\(")
if n_build != 0:
    fail.append("build/ still has %d clean strcmp calls" % n_build)

eq_emit = scan_dir("selfhost/ct-ast/emit", r"\bStr::eq\s*\(")
if eq_emit != 267:
    fail.append("emit/ Str::eq calls = %d (expected 267)" % eq_emit)
eq_build = scan_dir("selfhost/ct-ast/build", r"\bStr::eq\s*\(")
if eq_build != 104:
    fail.append("build/ Str::eq calls = %d (expected 104)" % eq_build)

cmp_emit = scan_dir("selfhost/ct-ast/emit", r"\bstr_compare\s*\(")
if cmp_emit != 6:
    fail.append("emit/ str_compare calls = %d (expected 6)" % cmp_emit)
cmp_build = scan_dir("selfhost/ct-ast/build", r"\bstr_compare\s*\(")
if cmp_build != 0:
    fail.append("build/ str_compare calls = %d (expected 0)" % cmp_build)

if fail:
    print("FAIL sh195_d3s_emit: " + "; ".join(fail))
    sys.exit(1)
print("sh195_d3s_emit: OK (emit strcmp=0 Str::eq=267 str_compare=6; build strcmp=0 Str::eq=104)")
PY
