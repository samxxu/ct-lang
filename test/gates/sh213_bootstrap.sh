#!/usr/bin/env bash
# sh213_bootstrap.sh - SH-213: the self-hosted source must bootstrap with the seed.
#
# `grammar/ExprTypes.h.ct` carried two `impl ExprTypesHost` blocks; the method
# added to the second one (`cecde107e`) was never registered on the type, so
# every `selfhost/gen-seed.sh` / `check-seed.sh` / `check-ast.sh` run failed at
# `no method 'ck_type_text' for type 'struct grammar_ExprTypesHost'`.
#
# Two assertions, cheap and independent of the long gates:
#   1. one `impl ExprTypesHost {` block per unit (a second block is the defect);
#   2. `get()` returns once (the duplicate `return` was the silent partner).
#
# Usage: bash test/gates/sh213_bootstrap.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
f="$root/selfhost/ct-ast/grammar/ExprTypes.h.ct"
fail=0
bad() { fail=$((fail + 1)); echo "FAIL sh213: $1" >&2; }
ok() { echo "ok   $1"; }

n=$(grep -c '^methods ExprTypesHost {' "$f" || true)
if [ "${n:-0}" = "1" ]; then
    ok "one impl ExprTypesHost block"
else
    bad "$n impl ExprTypesHost block(s) in $f (want 1)"
fi

r=$(grep -c '^        return &g_expr_types;$' "$f" || true)
if [ "${r:-0}" = "1" ]; then
    ok "get() returns once"
else
    bad "$r 'return &g_expr_types;' line(s) in $f (want 1)"
fi

exit "$fail"
