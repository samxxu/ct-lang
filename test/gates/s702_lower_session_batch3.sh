#!/usr/bin/env bash
# s702_lower_session_batch3.sh - SH-179 / S7-02 batch 3: the LowerTypes trait surface.
#
# `impl LwTypesRec for LowerSession` carries 8 methods in `lir/LowerTypes.type.ct`.
# They go to `LwTypesStep` the same way batch 2 moved `LwExprRec` to `LwStep`:
# a `use`-hosted trait is the forward declaration the language lacks.
#
# Usage: bash test/gates/s702_lower_session_batch3.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
TYPES=selfhost/ct-ast/lir/LowerTypes.type.ct
SESS=selfhost/ct-ast/lir/LowerSession.type.ct
fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b3: $1" >&2; }
ok() { echo "ok   $1"; }

if grep -q 'impl LwTypesRec for LowerSession' "$TYPES"; then
    bad "impl LwTypesRec for LowerSession still in LowerTypes.type.ct"
else
    ok "LwTypesRec impl left LowerSession"
fi
if grep -q 'pub trait LwTypesRec' "$SESS"; then
    bad "pub trait LwTypesRec still declared in LowerSession.type.ct"
else
    ok "LwTypesRec declaration left LowerSession.type.ct"
fi
# the host re-declares the trait in its own unit so the protos act as the
# forward declaration (an inherent impl has none).
if grep -q 'pub trait LwTypesRec' "$TYPES"; then ok "LwTypesRec redeclared in LowerTypes.type.ct"; else bad "LwTypesRec declaration missing in LowerTypes.type.ct"; fi
if grep -q 'struct LwTypesStep \*lwtypes' "$TYPES" || grep -q 'pub struct LwTypesStep' "$TYPES"; then
    ok "LwTypesStep host declared"
else
    bad "LwTypesStep host missing"
fi

line=$(python3 tools/type_cap_report.py --type LowerSession 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 105 ]; then ok "LowerSession methods $v <= 105"; else bad "LowerSession methods ${v:-?} > 105 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/s702b3-cap.out 2>&1; then
    ok "type-cap --check green"
else
    bad "type-cap --check red: $(head -2 /tmp/s702b3-cap.out | tr '\n' ' ')"
fi

exit "$fail"
