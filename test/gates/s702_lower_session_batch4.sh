#!/usr/bin/env bash
# s702_lower_session_batch4.sh - SH-179 / S7-02 batch 4: the LowerStmt trait surface.
#
# `impl LwStmtRec for LowerSession` carries the 8 statement-dispatch methods in
# `lir/LowerStmt.h.ct`. They move to `LwStmtStep` the same way batches 2 and 3
# moved their trait surfaces: the trait protos are the forward declaration the
# language lacks for a mutually recursive method set.
#
# Usage: bash test/gates/s702_lower_session_batch4.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
STMT=selfhost/ct-ast/lir/LowerStmt.h.ct
SESS=selfhost/ct-ast/lir/LowerSession.h.ct
fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b4: $1" >&2; }
ok() { echo "ok   $1"; }

if grep -q 'impl LwStmtRec for LowerSession' "$STMT"; then
    bad "impl LwStmtRec for LowerSession still in LowerStmt.h.ct"
else
    ok "LwStmtRec impl left LowerSession"
fi
if grep -q 'pub trait LwStmtRec' "$SESS"; then
    bad "pub trait LwStmtRec still declared in LowerSession.h.ct"
else
    ok "LwStmtRec declaration left LowerSession.h.ct"
fi
if grep -q 'pub struct LwStmtStep' "$STMT"; then ok "LwStmtStep host declared"; else bad "LwStmtStep host missing"; fi

line=$(python3 tools/type_cap_report.py --type LowerSession 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 97 ]; then ok "LowerSession methods $v <= 97"; else bad "LowerSession methods ${v:-?} > 97 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/s702b4-cap.out 2>&1; then
    ok "type-cap --check green"
else
    bad "type-cap --check red: $(head -2 /tmp/s702b4-cap.out | tr '\n' ' ')"
fi

exit "$fail"
