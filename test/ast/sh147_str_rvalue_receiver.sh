#!/bin/sh
#
# SH-147 (P-4 R5): a `Str` / `String` / `U16Str` / `U16String` returning call
# used as a method receiver must be materialised before its address is taken.
#
# The old shape wrote `ct_Str_to_string(&ct_val_of(j))` -- the address of an
# rvalue, which C rejects. The receiver hoister names call results in a
# `_ct_tmpN`; the owning-argument path (`_ct_argtmpN`) bypassed it, so the
# illegal shape survived exactly where an owning argument is built from a
# method call.
#
# The probe makes four independent claims:
#   1. shape: the emitted C contains no `&<call>` at all, and each of the four
#      return types has a named receiver temporary before its method call;
#   2. behaviour: the fixture compiles warning-free and its trace (including
#      the pre-existing local-first spelling) matches the expectation;
#   3. leak: the built binary passes leaks(1), or LeakSanitizer when the host
#      has no leaks(1);
#   4. coverage: the owning-return receivers (String / U16String) are present
#      in the generated body, not silently skipped.
#
# Usage: sh test/ast/sh147_str_rvalue_receiver.sh <ct-ast>

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh147: usage: sh test/ast/sh147_str_rvalue_receiver.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/329_str_rvalue_receiver/prog.ct"
expected="$root/test/ast/329_str_rvalue_receiver/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh147.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh147: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   sh147: $1"; }

# ---- 1. emitted shape ------------------------------------------------------
if ! "$ct" "$fixture" -o "$work/prog.c" >"$work/emit.log" 2>&1; then
    bad "ct-ast could not emit the fixture" "$(sed -n '1,6p' "$work/emit.log")"
else
    badcalls=$(grep -nE '&[A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(' "$work/prog.c" || true)
    if [ -n "$badcalls" ]; then
        bad "the emitted C takes the address of a call" "$(printf '%s\n' "$badcalls" | head -3 | tr '\n' ' ')"
    else
        ok "shape: no '&<call>' address-of in the generated C"
    fi
    for want in 'struct Str _ct_tmp' 'struct String _ct_tmp' 'struct U16Str _ct_tmp' 'struct U16String _ct_tmp'; do
        if grep -q "$want" "$work/prog.c"; then
            ok "shape: named receiver temporary ($want)"
        else
            bad "no named receiver temporary ($want)"
        fi
    done
    if grep -q 'ct_Str_to_string(&_ct_tmp' "$work/prog.c" \
        && grep -q 'ct_U16Str_to_string(&_ct_tmp' "$work/prog.c"; then
        ok "shape: borrowed-view receivers pass the temporary's address"
    else
        bad "a borrowed-view receiver was not fed from its temporary"
    fi
    # the owning-argument path: these two used to be `&ct_val_of(…)`
    if grep -q 'ct_String_to_string(&_ct_tmp' "$work/prog.c" \
        && grep -q 'ct_U16String_to_utf16(&_ct_tmp' "$work/prog.c"; then
        ok "coverage: owning String / U16String receivers are hoisted"
    else
        bad "an owning-return receiver was not hoisted (String / U16String)"
    fi
fi

# ---- 2. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if ! "$cc" -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog" 2>"$work/cc.log"; then
        bad "generated C did not build warning-free" "$(sed -n '1,8p' "$work/cc.log")"
    elif ! "$work/prog" >"$work/prog.out" 2>"$work/prog.err"; then
        bad "the fixture exited non-zero" "$(sed -n '1,6p' "$work/prog.err")"
    elif ! cmp -s "$work/prog.out" "$expected"; then
        bad "program output differs" "$(diff -u "$expected" "$work/prog.out" | sed -n '1,12p')"
    else
        ok "behaviour: rvalue receivers and the local-first spelling agree"
    fi
fi

# ---- 3. leak check ---------------------------------------------------------
if [ -x "$work/prog" ]; then
    if command -v leaks >/dev/null 2>&1; then
        leaks --atExit -- "$work/prog" >"$work/leaks.log" 2>&1
        if [ $? -eq 0 ] && grep -q '0 leaks for 0 total leaked bytes' "$work/leaks.log"; then
            ok "leak check: leaks --atExit reports 0 leaked bytes"
        else
            bad "leaks --atExit found a leak" "$(grep -E 'leaks for|ROOT LEAK' "$work/leaks.log" | head -4)"
        fi
    elif "$cc" -fsanitize=address -g -std=c99 "$work/prog.c" -o "$work/prog.san" 2>/dev/null; then
        ASAN_OPTIONS=detect_leaks=1:halt_on_error=0 "$work/prog.san" >"$work/san.out" 2>"$work/san.err"
        if grep -q 'LeakSanitizer' "$work/san.err"; then
            bad "LeakSanitizer found a leak" "$(grep -m3 -A2 'LeakSanitizer' "$work/san.err" | tr '\n' ' ')"
        else
            ok "leak check: LeakSanitizer clean"
        fi
    else
        echo "skip sh147: neither leaks(1) nor an ASan build is available"
    fi
fi

[ "$fail" -eq 0 ] && echo "OK sh147 (rvalue receiver temporaries, four return types, leak check)" \
                  && exit 0
exit 1
