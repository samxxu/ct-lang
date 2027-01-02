#!/bin/sh
# SH-126 S11: the grammar fixed_buf/array_field pool.  The tracked units' C-style
# fixed buffers and array fields are replaced by core Vec<T> declarations /
# borrow-free slices (behaviour unchanged).
#
# GB1 cleared StmtCore.type.ct; GB2 extended the target set to ExprCore.type.ct,
# ExprPure.type.ct and ExprTypeParse.type.ct; GB3 added Expr.h.ct and Stmt.h.ct;
# GB4 adds ExprTypeText.type.ct, StmtMatch.type.ct, StmtSwitch.type.ct and
# StmtLoop.type.ct.
#
# Usage: sh test/gates/s11_grammar_fixedbuf.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want=0

cd "$root" || exit 1
n=$(python3 - <<'PY'
import os, sys
sys.path.insert(0, os.path.join("tools"))
from dogfood_metrics import strip_comments_and_literals, DOWN

targets = [
    os.path.join("selfhost", "ct-ast", "grammar", "StmtCore.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "ExprCore.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "ExprPure.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "ExprTypeParse.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "Expr.h.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "Stmt.h.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "ExprTypeText.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "StmtMatch.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "StmtSwitch.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "StmtLoop.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "CallSite.type.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "MapBuild.h.ct"),
    os.path.join("selfhost", "ct-ast", "grammar", "ParseSupport.h.ct"),
]
n = 0
for target in targets:
    with open(target, encoding="utf-8") as fh:
        body = strip_comments_and_literals(fh.read())
    for name, rx in DOWN:
        if name in ("fixed_buf", "array_field"):
            n += len(rx.findall(body))
print(n)
PY
) || { echo "FAIL s11_grammar_fixedbuf: cannot count" >&2; exit 1; }
case "$n" in
    ''|*[!0-9]*) echo "FAIL s11_grammar_fixedbuf: bad count '$n'" >&2; exit 1 ;;
esac
if [ "$n" -gt "$want" ]; then
    echo "FAIL s11_grammar_fixedbuf: GB1..GB5 fixed_buf/array_field=$n (expected <= $want)" >&2
    exit 1
fi
echo "s11_grammar_fixedbuf: OK (GB1..GB5 fixed_buf/array_field=$n <= $want)"
