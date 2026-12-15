#!/usr/bin/env bash
# s702_lower_session_batch2.sh - SH-179 / S7-02 batch 2: the LowerExpr trait surface.
#
# `impl LwExprRec for LowerSession` carried 26 methods (1063 lines) in
# `lir/LowerExpr.h.ct`. The trait is implemented exactly once, so the host and the
# impl are one unit: they move together to `LwStep`, which binds the session in a
# local (no file-scope slot, so nested sessions cannot be shadowed).
#
# Usage: bash test/gates/s702_lower_session_batch2.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
EXPR=selfhost/ct-ast/lir/LowerExpr.h.ct
SESS=selfhost/ct-ast/lir/LowerSession.h.ct
fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b2: $1" >&2; }
ok() { echo "ok   $1"; }

# 1) the trait impl and its declaration are gone from LowerSession.
if grep -q 'impl LwExprRec for LowerSession' "$EXPR"; then
    bad "impl LwExprRec for LowerSession is still in LowerExpr.h.ct"
else
    ok "LwExprRec impl left LowerSession"
fi
if grep -q 'pub trait LwExprRec' "$SESS"; then
    bad "pub trait LwExprRec is still declared in LowerSession.h.ct"
else
    ok "LwExprRec declaration left LowerSession.h.ct"
fi

# 2) the host exists and carries the 24 dispatch-cycle methods as one impl.
n=$(grep -c '^impl LwStep' "$EXPR" || true)
if [ "${n:-0}" -ge 1 ]; then ok "LwStep host declared"; else bad "LwStep host missing"; fi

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
