#!/bin/sh
# SH-209 DG-11: `parse_type_class_decl`'s spelling buffer uses the canonical
# owning-text release helper.
#
# `Stmt::parse_type_class_decl` in Stmt.h.ct built its type spelling through
# `source::TextNs::cat` and then spelled `free(spell);` at every error exit plus
# the one unconditional release (9 copies in the base tree, with no direct
# malloc/calloc/realloc in the function). The DG-11 slice routes every site
# through `source::TextNs::release(&spell, &scap)`, the existing helper that owns
# the one `free` and clears both the pointer and cap. It does not add a new
# cleanup method or a goto. This focused shape probe fails on the ladder and
# passes on the canonical helper.
#
# The checker selftest pins the negative fixtures (repeated ladder, direct free,
# dropped release call) and the positive canonical-helper fixture. It checks
# source shape only; the behaviour gates cover the diagnostics and return values,
# and runtime memory safety comes from the compiler/sanitizer gates, not from
# this probe.
#
# Usage: sh test/ast/p209_free_ladder_release.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209freeladderrelease.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/free_ladder_release: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/free_ladder_release_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (canonical helper, ladder, direct free, dropped call)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/free_ladder_release_check.py --check >"$work/check.out" 2>&1; then
    ok "parse_type_class_decl spell cleanup ($(cat "$work/check.out"))"
else
    bad "parse_type_class_decl spell cleanup" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_free_ladder_release: OK"
exit "$fail"
