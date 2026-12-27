#!/bin/sh
# SH-209 DG-10: the lir module's dependency declaration is checked, not prose.
#
# `lir` used to import `grammar::Parser` for the parser's CallTemps rows while
# `lir/module.toml` did not declare `grammar`. DG-10 routes the rows through
# the lower config/entry instead. This probe keeps both halves of that
# decision: no lir -> grammar import, and module.toml deps == imports.
#
# The checker's selftest pins the negative fixtures (undeclared import,
# forbidden grammar edge even when declared, declared-but-unused dep) and the
# positive ones (exact declaration, same-module import).
#
# Usage: sh test/ast/p209_lir_deps.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209deps.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/lir_deps: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/lir_deps_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (undeclared, forbidden, unused, exact)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/lir_deps_check.py --check >"$work/check.out" 2>&1; then
    ok "lir deps ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "lir deps" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_lir_deps: OK"
exit "$fail"
