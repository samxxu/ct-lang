#!/bin/sh
# SH-209 DG-11: `pir_load_rows`' row-error buffer uses the canonical release
# helper.
#
# `PkgCommandNs::pir_load_rows` in Pkg.h.ct accumulates row errors in a
# realloc-backed byte buffer (`errs`, record count `cerr`) and then spelled
# `free(errs);` at both error exits (2 copies in the base tree, with no direct
# malloc/calloc/realloc in the function). The DG-11 slice routes every site
# through `source::TextNs::release(&errs, &cerr)`, the existing helper that owns
# the one `free` and clears both the pointer and record count. It adds no new
# cleanup method, no new `char *` source spelling and no goto. This focused
# shape probe fails on the ladder and passes on the canonical helper.
#
# The checker selftest pins the negative fixtures (repeated ladder, direct free,
# dropped release call) and the positive canonical-helper fixture. It checks
# source shape only; the behaviour gates cover the diagnostics and generated
# output, and runtime memory safety comes from the compiler/sanitizer gates, not
# from this probe.
#
# Usage: sh test/ast/p209_free_ladder_rows.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209freeladderrows.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/free_ladder_rows: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/free_ladder_rows_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (canonical helper, ladder, direct free, dropped call)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/free_ladder_rows_check.py --check >"$work/check.out" 2>&1; then
    ok "pir_load_rows errs cleanup ($(cat "$work/check.out"))"
else
    bad "pir_load_rows errs cleanup" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_free_ladder_rows: OK"
exit "$fail"
