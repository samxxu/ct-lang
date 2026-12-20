#!/usr/bin/env bash
# s702_lower_session_batch2.sh - SH-179 / S7-02 batch 2: the LowerExpr trait surface.
#
# `impl LwExprRec for LowerSession` carried 26 methods (1063 lines) in
# `lir/LowerExpr.type.ct`. The trait is implemented exactly once, so the host and the
# impl are one unit: they move together to `LwStep`, which binds the session in a
# local (no file-scope slot, so nested sessions cannot be shadowed).
#
# Usage: bash test/gates/s702_lower_session_batch2.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
EXPR=selfhost/ct-ast/lir/LowerExpr.type.ct
SESS=selfhost/ct-ast/lir/LowerSession.type.ct
fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b2: $1" >&2; }
ok() { echo "ok   $1"; }

# 1) the trait impl and its declaration are gone from LowerSession.
if grep -q 'impl LwExprRec for LowerSession' "$EXPR"; then
    bad "impl LwExprRec for LowerSession is still in LowerExpr.type.ct"
else
    ok "LwExprRec impl left LowerSession"
fi
if grep -q 'pub trait LwExprRec' "$SESS"; then
    bad "pub trait LwExprRec is still declared in LowerSession.type.ct"
else
    ok "LwExprRec declaration left LowerSession.type.ct"
fi

# 2) the host exists and hosts the 26 dispatch-cycle methods under a trait
#    (an inherent impl cannot forward-reference, so the trait is the proto).
STEP=$EXPR
if grep -q 'pub trait LwStepOps' "$STEP" 2>/dev/null; then ok "LwStepOps trait declared"; else bad "LwStepOps trait missing in LowerExpr.type.ct"; fi
n=$(grep -cE '^    int lw_' "$STEP" 2>/dev/null || true)
if [ "${n:-0}" -ge 26 ]; then ok "host carries $n methods"; else bad "LowerExpr.type.ct carries ${n:-0} < 26 host methods"; fi
if grep -q 'impl LwExprRec for LowerSession' "$EXPR"; then bad "impl LwExprRec still in LowerExpr.type.ct"; else ok "LwExprRec impl gone from LowerExpr.type.ct"; fi

# 3) LowerSession drops below the batch-1 figure.
line=$(python3 tools/type_cap_report.py --type LowerSession 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 113 ]; then ok "LowerSession methods $v <= 113"; else bad "LowerSession methods ${v:-?} > 113 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/s702b2b-cap.out 2>&1; then
    ok "type-cap --check green"
else
    bad "type-cap --check red: $(head -2 /tmp/s702b2b-cap.out | tr '\n' ' ')"
fi

exit "$fail"
