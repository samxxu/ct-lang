#!/bin/sh
# SH-209 DG-11: `ppa_struct_pattern`'s seen scratch has one cleanup helper.
#
# `ppa_struct_pattern` in StmtMatch.type.ct used a `free(seen); return ...;` ladder
# at every error site (12 copies in the base tree). The DG-11 slice routes every
# post-allocation return through `StmtMatchNs::pm_seen_done(seen, ...)`,
# whose one `free(seen)` is the unit's only cleanup site. It is a local helper
# rather than a cleanup `goto` because source-audit H5 ratchets new gotos. This
# focused shape probe fails on the ladder and passes on the helper.
#
# The checker selftest pins the negative fixtures (repeated ladder, direct
# free, bare return, missing/empty/double helper free) and the positive
# single-cleanup helper fixture. It checks source shape only; the behaviour
# gates cover the diagnostics and return values, and runtime memory safety comes
# from the compiler/sanitizer gates, not from this probe.
#
# Usage: sh test/ast/p209_free_ladder_seen.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209freeladderseen.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/free_ladder_seen: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/free_ladder_seen_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (clean, ladder, direct free, bare return, helper gaps)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/free_ladder_seen_check.py --check >"$work/check.out" 2>&1; then
    ok "ppa_struct_pattern seen cleanup ($(cat "$work/check.out"))"
else
    bad "ppa_struct_pattern seen cleanup" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_free_ladder_seen: OK"
exit "$fail"
