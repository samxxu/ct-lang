#!/usr/bin/env bash
# s702_lower_session_batch4.sh - SH-179 / S7-02 batch 4: the statement trait surface.
#
# `impl LwStmtRec for LowerSession` carried the 19 statement-dispatch methods in
# `lir/LowerStmt.type.ct` (410-1538). They move to `LwStmtStep` the same way batches
# 2 and 3 moved theirs: `use Trait` on the host makes the protos the forward
# declaration an inherent impl does not have.
#
# Usage: bash test/gates/s702_lower_session_batch4.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
STMT=selfhost/ct-ast/lir/LowerStmt.type.ct
SESS=selfhost/ct-ast/lir/LowerSession.type.ct
fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b4: $1" >&2; }
ok() { echo "ok   $1"; }

if grep -q 'impl LwStmtRec for LowerSession' "$STMT"; then
    bad "impl LwStmtRec for LowerSession still in LowerStmt.type.ct"
else
    ok "LwStmtRec impl left LowerSession"
fi
if grep -q 'impl LwStmtRec for LwStmtStep' "$STMT"; then ok "impl LwStmtRec for LwStmtStep present"; else bad "impl for LwStmtStep missing"; fi
if grep -q 'pub trait LwStmtRec' "$SESS"; then
    bad "pub trait LwStmtRec still declared in LowerSession.type.ct"
else
    ok "LwStmtRec declaration left LowerSession.type.ct"
fi
if grep -q 'pub struct LwStmtStep' "$STMT"; then ok "LwStmtStep host declared"; else bad "LwStmtStep host missing"; fi

line=$(python3 tools/type_cap_report.py --type LowerSession 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 86 ]; then ok "LowerSession methods $v <= 86"; else bad "LowerSession methods ${v:-?} > 86 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/s702b4-cap.out 2>&1; then
    ok "type-cap --check green"
else
    bad "type-cap --check red: $(head -2 /tmp/s702b4-cap.out | tr '\n' ' ')"
fi

exit "$fail"
