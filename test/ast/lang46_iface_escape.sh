#!/bin/sh
# LANG-46: the interface-value escape lint.
#
# An interface value is a borrowed view: `T x = obj;` emits `(void *)&obj` and
# keeps no lifetime of `obj`. Storing a block-scope local into a container that
# outlives the frame leaves a dangling view (ASan: stack-use-after-return).
# The lint is a warning in `ct build` / `ct compile` and an error under
# `ct check`, the same policy as SH-106's `Str` view escape.
#
# Negatives (must warn): J1 a helper stores a local into the caller's Subject,
# J3 a file-scope container, J8 a loop-local into an outer container.
# Positives (must stay silent): J2 the same-frame observer fixture, J4 a heap
# source, J5 a block-scope `static`, J9 an interface consumed by a call, and
# the `ct: allow-escape` opt-out.
#
# J4 note: the heap shape borrows the payload out of a `Box<T>` (`b.at()`), which
# the classifier sees as a pointer dereference and never treats as a local
# address; the probe asserts that it earns no `[W-TYPE-003]` false positive.
#
# Usage: sh test/ast/lang46_iface_escape.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
ctast=${1:?usage: lang46_iface_escape.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang46iface.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL lang46/iface: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
cd "$root" || exit 1
d=test/ast/lang46_iface_escape

build_one() {
    "$ctast" build --diag-codes "$d/$1.ct" -o "$work/$1.bin" >"$work/$1.log" 2>&1
}
check_one() {
    "$ctast" check --diag-codes "$d/$1.ct" >"$work/$1.check.log" 2>&1
}
expect_warn() {
    if ! build_one "$1"; then
        bad "$1" "the warning fixture did not build: $(sed -n '1,3p' "$work/$1.log")"
    elif ! grep -Fq "[W-TYPE-003]" "$work/$1.log"; then
        bad "$1" "warning missing: $(sed -n '1,3p' "$work/$1.log")"
    elif ! grep -Eq ':[0-9]+:[0-9]+: warning: ' "$work/$1.log"; then
        bad "$1" "warning has no file:line:col position: $(sed -n '1,3p' "$work/$1.log")"
    else
        ok "$1 ($2)"
    fi
}
expect_silent() {
    if ! build_one "$1"; then
        bad "$1" "the safe fixture did not build: $(sed -n '1,3p' "$work/$1.log")"
    elif grep -Fq "[W-TYPE-003]" "$work/$1.log"; then
        bad "$1" "unexpected iface escape warning: $(sed -n '1,3p' "$work/$1.log")"
    else
        ok "$1 ($2)"
    fi
}
expect_no_code() {
    if ! build_one "$1"; then
        bad "$1" "the safe fixture did not build: $(sed -n '1,3p' "$work/$1.log")"
    elif grep -Fq "[W-TYPE-003]" "$work/$1.log"; then
        bad "$1" "unexpected iface escape warning: $(sed -n '1,3p' "$work/$1.log")"
    else
        ok "$1 ($2)"
    fi
}
expect_check_error() {
    if check_one "$1"; then
        bad "$1" "ct check accepted the escape"
    elif ! grep -Fq "error: interface value of the local" "$work/$1.check.log"; then
        bad "$1" "ct check did not report an error: $(sed -n '1,3p' "$work/$1.check.log")"
    else
        ok "$1 (ct check reports an error)"
    fi
}
expect_check_ok() {
    if ! check_one "$1"; then
        bad "$1" "ct check rejected a safe fixture: $(sed -n '1,3p' "$work/$1.check.log")"
    elif grep -Fq "interface value of the local" "$work/$1.check.log"; then
        bad "$1" "ct check still warned: $(sed -n '1,3p' "$work/$1.check.log")"
    else
        ok "$1 (ct check is clean)"
    fi
}

# --- negatives: the source local dies before the container -----------------
expect_warn warn_helper "J1: a helper stores a local through a pointer parameter"
expect_warn warn_global "J3: a file-scope container receives a local"
expect_warn warn_loop "J8: a loop-local into an outer container"

# --- the same findings under `ct check` (the warning becomes an error) -----
expect_check_error warn_helper
expect_check_error warn_global
expect_check_error warn_loop

# --- positives: the source outlives the container -------------------------
expect_silent safe_same_frame "J2: Subject and payload in one frame"
expect_silent safe_static "J5: a block-scope static source"
expect_silent safe_consume "J9: an interface value consumed by the call"
expect_silent safe_allow "the ct: allow-escape opt-out"
expect_no_code safe_new "J4: a heap source never earns a false escape warning"

# --- and `ct check` stays clean on the safe shapes ------------------------
expect_check_ok safe_same_frame
expect_check_ok safe_static
expect_check_ok safe_consume
expect_check_ok safe_allow

[ "$fail" -eq 0 ] && echo "lang46_iface_escape: OK"
exit "$fail"
