#!/bin/sh
# SH-128 FR-12: the import-direction ledger is a ratchet, not prose.
#
# `docs/design/sh128-layering.md` states the allowed directions and the
# numbers measured on the baseline. This probe re-derives them with
# `tools/layering_check.py` and fails when the tree grows a dependency the
# ledger does not allow:
#
#   - a parse unit may only reach `backend::mem::Memory` (the AutoDrop pass);
#   - the number of parse units reaching Memory may not exceed the budget
#     (the slice removes two dead imports, so the budget goes 28 -> 26);
#   - every other frontend->backend import is either a named build-driver
#     seam or carries an explicit SH-128 exception marker;
#   - backend->frontend may not exceed 178 import lines, and its
#     `frontend::parse` targets stay the parsed-AST seam (Expr /
#     ExprTypeText).
#
# The checker's own selftest pins that a forbidden import is rejected, that a
# marked exception passes and that a budget overflow is rejected.
#
# Usage: sh test/ast/p128_layering.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p128lay.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p128/layering: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/layering_check.py --check >"$work/check.out" 2>&1; then
    ok "direction ledger ($(sed -n '1,3p' "$work/check.out" | tr '\n' ';' | sed 's/;*$//'))"
else
    bad "direction ledger" "$(sed -n '1,4p' "$work/check.out")"
fi

if python3 tools/layering_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (forbidden import, marked exception, budget overflow)"
else
    bad "checker selftest" "$(sed -n '1,4p' "$work/selftest.out")"
fi

[ "$fail" -eq 0 ] && echo "p128_layering: OK"
exit "$fail"
