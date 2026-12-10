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
# LANG-36 S2 / F1 adds the parameter-place shapes: a by-value function
# parameter is a stored place, so `N b = a;`, `b = a;` and
# `for (N b = a; 0; )` inside a function that takes `N a` must all be refused
# in both `ct build` and `ct compile`. Before the fix the body was printed from
# LIR without the guard and emitted a shallow `struct N b = a;` (ASan
# heap-use-after-free in `String_release`).
#
# LANG-36 S2 / F2 closes the same-source residuals: a bare `return a;` from a
# parameter (function or method), the assignment-in-`for` initialiser
# (`for (b = a, i = 0; ...)`), and whole-struct writes through a member /
# deref target (`h->n = a`, `*out = a`). They were emitted as C shallow copies
# and were ASan heap-use-after-free. A local `return a;` is the documented
# move (the local's scope release is skipped) and stays accepted.
#
# The positive side -- a call result, a brace list, an explicit field copy with
# `String.copy()`, a local / call-result return, and a member / deref target
# written from a call result -- runs clean under AddressSanitizer.
#
# LANG-36 S2 / F3: a built-in container instance body is the only place the
# element-move exemption may apply. The instance name used to leak out of the
# body (`self->ginst` was never restored), so every later function in the same
# unit -- and every later unit -- skipped the declaration / assignment /
# return guards. `Vec<N>`, `Map<int, N>`, `Vec<int>` and a dependency that uses
# a `Vec` internally are all covered below; a unit that uses `Vec` plus only
# the documented replacements stays ASan-clean (`vec_then_ok`).
#
# LANG-36 S2 / F4: a conditional or parenthesised comma right-hand side is
# still a place when the branch that supplies the value is one:
# `N r = c ? a : b;`, `*out = c ? a : b;`, `N r = (a, b);` and
# `return c ? a : b;` are the same shallow copy and must be E-LANG-001. A
# conditional whose branches are all call results is fresh and stays accepted
# (`ternary_ok`).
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
    # FR-09: the diagnostic must also carry a file:line:col position.
    if ! grep -Eq ':[0-9]+:[0-9]+: error: ' "$tmp/neg_$name.log"; then
        bad "$name ($what)" "diagnostic has no file:line:col position: $(head -2 "$tmp/neg_$name.log")"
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
    # F1: the single-TU compile path must refuse the same shape. It used to
    # print the body from the LIR seam, the same hole `ct build` had.
    mkdir -p "$tmp/cm_$name"
    if ( cd "$tmp/cm_$name" && "$CT" "$root/$fx/$name.ct" -o "$tmp/cm_$name.c" ) \
            >"$tmp/cm_$name.log" 2>&1; then
        bad "$name ($what)" "the compile-mode build succeeded; a hard error is required"
        return
    fi
    if ! grep -qF -- "$pattern" "$tmp/cm_$name.log"; then
        bad "$name ($what)" "compile mode missing diagnostic '$pattern': $(head -2 "$tmp/cm_$name.log")"
        return
    fi
    if ! grep -Eq ':[0-9]+:[0-9]+: error: ' "$tmp/cm_$name.log"; then
        bad "$name ($what)" "compile mode diagnostic has no file:line:col position: $(head -2 "$tmp/cm_$name.log")"
        return
    fi
    ok
    echo "  ok    lang36/$name rejected"
}

# J5: declaration initialiser from a stored place, and from a by-value
# function parameter (F1).
neg_case decl_copy "declaration initialiser" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001
neg_case param_decl_copy "declaration initialiser from a parameter" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001

# J6: the explicit alias stays hard, and its text is executable. F1 adds the
# parameter-place form.
neg_case assign_copy "explicit alias assignment" \
    "whole-struct assignment would shallow-copy" E-LANG-001
neg_case param_assign_copy "explicit alias from a parameter" \
    "whole-struct assignment would shallow-copy" E-LANG-001

# F1: the `for` initialiser form with a parameter place.
neg_case param_for_copy "for initialiser from a parameter" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001

# F3: a container instantiation earlier in the unit must not exempt the
# declaration / assignment / return guards.
neg_case vec_then_decl "declaration after a Vec instance" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001
neg_case vec_then_assign "assignment after a Vec instance" \
    "whole-struct assignment would shallow-copy" E-LANG-001
neg_case vec_then_return "return after a Vec instance" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case vec_then_target "deref target after a Vec instance" \
    "whole-struct assignment would shallow-copy" E-LANG-001
neg_case map_then_decl "declaration after a Map instance" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001
neg_case vecint_then_decl "declaration after a non-owning Vec<int>" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001

# F3: the leak also crossed the unit boundary. Compile mode has no `import`,
# so this shape is build-only.
neg_multi_case() {
    name=$1
    what=$2
    pattern=$3
    code=$4
    mkdir -p "$tmp/nb_$name"
    if ( cd "$tmp/nb_$name" && "$CT" build --diag-codes -I "$root/$fx/multi" \
            "$root/$fx/multi/main.ct" -o "$tmp/neg_$name" ) \
            >"$tmp/neg_$name.log" 2>&1; then
        bad "$name ($what)" "the build succeeded; a hard error is required"
        return
    fi
    if ! grep -qF -- "$pattern" "$tmp/neg_$name.log"; then
        bad "$name ($what)" "missing diagnostic '$pattern': $(head -2 "$tmp/neg_$name.log")"
        return
    fi
    if [ -n "$code" ] && ! grep -qF -- "[$code]" "$tmp/neg_$name.log"; then
        bad "$name ($what)" "--diag-codes did not report [$code]"
        return
    fi
    ok
    echo "  ok    lang36/$name rejected"
}
neg_multi_case multi_container "declaration after an importing dependency's Vec" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001

# F4: conditional / comma right-hand sides.
neg_case decl_ternary "declaration from a conditional place" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001
neg_case assign_ternary "deref target from a conditional place" \
    "whole-struct assignment would shallow-copy" E-LANG-001
neg_case decl_comma "declaration from a comma place" \
    "whole-struct declaration initialiser would shallow-copy" E-LANG-001
neg_case ternary_return "conditional return of a place" \
    "whole-struct return would shallow-copy" E-LANG-001

# F2: the return / assignment-expression / non-local-target forms.
neg_case ret_param_copy "bare return of a parameter" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case ret_method_copy "method return of a parameter" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case ret_global_copy "return of a global" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case ret_member_copy "return of an arrow member" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case ret_deref_copy "return of a deref place" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case ret_static_copy "return of a block-scope static" \
    "whole-struct return would shallow-copy" E-LANG-001
neg_case for_assign_copy "assignment in a for initialiser" \
    "whole-struct assignment would shallow-copy" E-LANG-001
neg_case deref_lhs_copy "whole-struct write through a deref target" \
    "whole-struct assignment would shallow-copy" E-LANG-001
neg_case member_lhs_copy "whole-struct write through an arrow member" \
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

# Positive side: `ct build` accepts the replacements, the single-TU path emits
# C under AddressSanitizer with no shallow copy, no UAF, and no leaked handle.
positive_case() {
    name=$1
    if ! "$CT" build "$fx/$name.ct" -o "$tmp/$name.bin" >"$tmp/$name.build.log" 2>&1; then
        bad "$name build" "$(head -2 "$tmp/$name.build.log")"
        return
    fi
    if ! "$CT" "$fx/$name.ct" -o "$tmp/$name.c" >"$tmp/$name.log" 2>&1; then
        bad "$name compile" "$(head -2 "$tmp/$name.log")"
        return
    fi
    if ! "$CC" -std=c99 -fsanitize=address -fno-omit-frame-pointer -g \
            "$tmp/$name.c" -o "$tmp/$name" >"$tmp/$name.cc" 2>&1; then
        bad "$name ASan build" "$(head -2 "$tmp/$name.cc")"
        return
    fi
    ASAN_OPTIONS=detect_leaks=0 "$tmp/$name" >"$tmp/$name.out" 2>"$tmp/$name.err"
    st=$?
    if [ "$st" -ne 0 ] || grep -Eq 'AddressSanitizer|runtime error:' "$tmp/$name.err"; then
        bad "$name ASan" "exit $st: $(head -3 "$tmp/$name.err" | tr '\n' ' ')"
        return
    fi
    if ! grep -qF "live=0" "$tmp/$name.out"; then
        bad "$name live" "expected live=0: $(tr '\n' ' ' <"$tmp/$name.out")"
        return
    fi
    ok
    echo "  ok    lang36/$name is ASan-clean"
}

positive_case decl_ok
positive_case param_ok
positive_case ret_ok
positive_case target_ok
positive_case vec_then_ok
positive_case ternary_ok

echo "lang36_s2: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
