#!/bin/sh
# SH-209 DG-11: the nine Module helper hosts keep a typed back-pointer.
#
# They used `void *m` with `(void *)self` at the bind and
# `(struct Module *)self->m` at every read. DG-11 types the field as
# `struct Module *m` (Module is already forward-declared). Inside a Ct impl
# method `self` is a value, so the bind keeps one typed receiver conversion
# `(struct Module *)self` (the `(void *)` spelling is gone) and each read
# drops its cast.
#
# The checker selftest pins the negative fixtures (one void *m field, a cast
# back at the bind, a cast back at the read, a missing host struct) and the
# positive all-typed fixture.
#
# Usage: sh test/ast/p209_module_backptr.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209backptr.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/module_backptr: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/module_backptr_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (void field, bind cast, read cast, missing host)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/module_backptr_check.py --check >"$work/check.out" 2>&1; then
    ok "Module helper back-pointers ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "Module helper back-pointers" "$(sed -n '1,8p' "$work/check.out")"
fi

[ "$fail" -eq 0 ] && echo "p209_module_backptr: OK"
exit "$fail"
