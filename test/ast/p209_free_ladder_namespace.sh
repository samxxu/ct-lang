#!/bin/sh
# SH-209 DG-11: `parse_namespace` uses the canonical release helper for its
# path and prefix buffers.
#
# `ParseDecl::parse_namespace` in Parser.h.ct builds the namespace path
# (`path`) and its C prefix (`prefix`) through `source::TextNs::cat` and then
# spelled `free(path);` and `free(prefix);` at the `done:` cleanup label shared
# by every error exit (2 copies in the base tree, with no direct
# malloc/calloc/realloc in the function). The DG-11 slice routes every site
# through `source::TextNs::release(&path, &pathcap)` and
# `source::TextNs::release(&prefix, &prefixcap)`, the existing helper that owns
# the one `free` and clears both the pointer and cap. It adds no new cleanup
# method, no new `char *` source spelling and no goto. This focused shape probe
# fails on the ladder and passes on the canonical helper.
#
# The checker selftest pins the negative fixtures (repeated ladder, direct free,
# dropped release call) and the positive canonical-helper fixture. It checks
# source shape only; the behaviour gates cover the namespace diagnostics and
# generated output, and runtime memory safety comes from the compiler/sanitizer
# gates, not from this probe.
#
# Usage: sh test/ast/p209_free_ladder_namespace.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209freeladdernamespace.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/free_ladder_namespace: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/free_ladder_namespace_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (canonical helper, ladder, direct free, dropped call)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/free_ladder_namespace_check.py --check >"$work/check.out" 2>&1; then
    ok "parse_namespace path/prefix cleanup ($(cat "$work/check.out"))"
else
    bad "parse_namespace path/prefix cleanup" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_free_ladder_namespace: OK"
exit "$fail"
