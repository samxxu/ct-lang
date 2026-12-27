#!/bin/sh
# SH-209 DG-11: `merge_source_to`'s per-item text has one cleanup helper.
#
# `AmalgamWriter::merge_source_to` in AmalgamWriter.h.ct used a
# `free(text);` ladder at every continue / goto-done site (20 copies in the
# base tree, with no direct malloc/calloc/realloc in the function). The DG-11
# slice routes every site through `AmalgamWriterScanNs::item_done(text, rc)`,
# whose one `free(text)` is the unit's only cleanup site. It is a local helper
# rather than a cleanup label because source-audit H5 ratchets new gotos and the
# function already owns the `src.dispose()` outer cleanup. This focused shape
# probe fails on the ladder and passes on the helper.
#
# The checker selftest pins the negative fixtures (repeated ladder, direct free,
# dropped helper call, missing/empty/double helper free, wrong helper return)
# and the positive single-cleanup helper fixture. It checks source shape only;
# the behaviour gates cover the diagnostics and return values, and runtime
# memory safety comes from the compiler/sanitizer gates, not from this probe.
#
# Usage: sh test/ast/p209_free_ladder_text.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209freeladdertext.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/free_ladder_text: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/free_ladder_text_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (clean, ladder, direct free, dropped call, helper gaps)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/free_ladder_text_check.py --check >"$work/check.out" 2>&1; then
    ok "merge_source_to text cleanup ($(cat "$work/check.out"))"
else
    bad "merge_source_to text cleanup" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_free_ladder_text: OK"
exit "$fail"
