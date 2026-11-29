#!/usr/bin/env bash
# LANG-36 S2 probe: the declaration-initialiser half of the whole-struct copy.
#
# `N b = a;` (a declaration initialiser whose right-hand side is a stored
# place) is the same whole-struct copy as `b = a` and must be a hard error with
# the same registry code (E-LANG-001). The explicit user alias `b = a` stays a
# hard error, and its text names an executable fix instead of the in-library
# "explicit protocol". Only a built-in container instance's T / K / V-position
# local is exempt (SH-102); a concrete alias inside a user generic is not.
#
# The positive side -- a call result, or an explicit field copy with
# `String.copy()` -- runs clean under AddressSanitizer. Before this half, the
# same fixture compiled, emitted a shallow `struct N b = a;` and ASan reported
# `heap-use-after-free` in `String_release`.
#
# Usage: bash test/ast/lang36_s2.sh <ct-ast>
set -u
CT=${1:?usage: lang36_s2.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
CC=${CC:-cc}
export CT_CORE_DIR="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/l36s2.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL lang36-s2: $1" >&2; }

fx=test/ast/lang36

neg_case() {
    name=$1
    what=$2
    pattern=$3
    code=$4
    mkdir -p "$tmp/nb_$name"
    if ( cd "$tmp/nb_$name" && "$CT" build "$root/$fx/$name.ct" -o "$tmp/neg_$name" ) \
            >"$tmp/neg_$name.log" 2>&1; then
        bad "$name ($what)" "the build succeeded; a hard error is required"
        return
    fi
    if ! grep -qF -- "$pattern" "$tmp/neg_$name.log"; then
        bad "$name ($what)" "missing diagnostic '$pattern': $(head -2 "$tmp/neg_$name.log")"
        return
    fi
    if [ -n "$code" ]; then
        mkdir -p "$tmp/nc_$name"
        if ! ( cd "$tmp/nc_$name" && "$CT" build --diag-codes "$root/$fx/$name.ct" \
                -o "$tmp/negc_$name" ) >"$tmp/negc_$name.log" 2>&1; then
            if ! grep -qF -- "[$code]" "$tmp/negc_$name.log"; then
                bad "$name ($what)" "--diag-codes did not report [$code]"
                return
            fi
        else
            bad "$name ($what)" "the --diag-codes build succeeded"
            return
        fi
    fi
    ok
    echo "  ok    lang36/$name rejected"
}

# J5: declaration initialiser from a stored place.
neg_case decl_copy "declaration initialiser" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001

# J6: the explicit alias stays hard, and its text is executable.
neg_case assign_copy "explicit alias assignment" \
    "whole-struct assignment would shallow-copy" E-LANG-001
if grep -qF "explicit protocol" "$tmp/neg_assign_copy.log"; then
    bad "assign_copy text" "the diagnostic still says 'explicit protocol'"
else
    if grep -qF "copy each owning field explicitly" "$tmp/neg_assign_copy.log"; then
        ok
        echo "  ok    lang36/alias text is executable"
    else
        bad "assign_copy text" "$(head -2 "$tmp/neg_assign_copy.log")"
    fi
fi

# The exemption is the built-in container protocol only: a concrete alias in a
# user generic is still a user alias.
neg_case generic_alias "concrete alias inside a user generic" \
    "whole-struct declaration initialiser would shallow-copy" ""

# Positive side under AddressSanitizer: no shallow copy, no UAF.
if "$CT" "$fx/decl_ok.ct" -o "$tmp/decl_ok.c" >"$tmp/decl_ok.log" 2>&1; then
    if "$CC" -std=c99 -fsanitize=address -fno-omit-frame-pointer -g \
            "$tmp/decl_ok.c" -o "$tmp/decl_ok" >"$tmp/decl_ok.cc" 2>&1; then
        ASAN_OPTIONS=detect_leaks=0 "$tmp/decl_ok" >"$tmp/decl_ok.out" \
            2>"$tmp/decl_ok.err"
        st=$?
        if [ "$st" -ne 0 ] || grep -Eq 'AddressSanitizer|runtime error:' "$tmp/decl_ok.err"; then
            bad "decl_ok ASan" "exit $st: $(head -3 "$tmp/decl_ok.err" | tr '\n' ' ')"
        else
            ok
            echo "  ok    lang36/decl_ok is ASan-clean"
        fi
    else
        bad "decl_ok ASan build" "$(head -2 "$tmp/decl_ok.cc")"
    fi
else
    bad "decl_ok compile" "$(head -2 "$tmp/decl_ok.log")"
fi

echo "lang36_s2: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
