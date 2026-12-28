#!/bin/sh
# SH-209 DG-11: `Cache::store`'s end-only multi-buffer cleanup uses the
# canonical release helper.
#
# `Cache::store` in Cache.type.ct owns three cross-boundary buffers (`dir` and
# `kf` from `Cache::paths`, `hp` from `prog_text_dup`) and then spelled
# `free(hp); free(dir); free(kf);` at its single tail cleanup (3 copies in the
# base tree, with no direct malloc/calloc/realloc in the function). This is an
# end-only cleanup block rather than an early-return ladder; it is the
# next-largest functional free-only function after the ladder slices. The
# DG-11 slice routes every site through `source::TextNs::release(&hp, &hpcap)`,
# `source::TextNs::release(&dir, &dircap)` and
# `source::TextNs::release(&kf, &kfcap)`, the existing helper that owns the one
# `free` and clears both the pointer and cap. It adds no new cleanup method, no
# new `char *` source spelling and no goto. This focused shape probe fails on
# the raw free calls and passes on the canonical helper.
#
# The checker selftest pins the negative fixtures (repeated ladder, direct free,
# dropped release call) and the positive canonical-helper fixture. It checks
# source shape only; the cache behaviour gates cover the output and diagnostics,
# and runtime memory safety comes from the compiler/sanitizer gates, not from
# this probe.
#
# Usage: sh test/ast/p209_free_ladder_store.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209freeladderstore.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/free_ladder_store: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/free_ladder_store_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (canonical helper, ladder, direct free, dropped call)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/free_ladder_store_check.py --check >"$work/check.out" 2>&1; then
    ok "Cache.store hp/dir/kf cleanup ($(cat "$work/check.out"))"
else
    bad "Cache.store hp/dir/kf cleanup" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_free_ladder_store: OK"
exit "$fail"
