#!/bin/sh
#
# abi_adapter.sh - v1-PH-4 S4: the trait-method C ABI adapter (`--lib`).
#
# The fixtures under test/ast/abi_adapter/ exercise the documented D-055
# surface end to end:
#
#   a      one implementation (A): `ABI static new/free` + `ABI` trait method;
#          the header is the whole export set (no pub free function)
#   b      two implementations (B): the opaque `ct_StepObj` tag dispatch
#   only   ABI methods only: the D3 "at least one export" rule is a union
#   pub    `ABI pub` reuses the existing `<Type>_<method>` symbol (no `.abi.c`)
#   xunit  the impl lives in an imported unit; the bridge follows that unit
#
# Every positive fixture is compiled, linked against the archive and run by a
# C consumer. The negative block pins the D-055 D8 diagnostics and proves no
# `.abi.h`/`.abi.c`/archive is written when the scan refuses the input.
#
# Usage: sh test/ast/abi_adapter.sh <ct-ast>
# Exit: 0 all checks pass, 1 otherwise.
set -u

ctast=${1:?usage: abi_adapter.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/abiadapter.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
cc=${CC:-cc}

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL abi-adapter: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

build() { # <fixture-dir> <outdir>
    mkdir -p "$2" || return 1
    ( cd "$1" && "$ctast" build --lib -I lib lib/x.h.ct --outdir "$2" ) \
        >"$work/build.log" 2>&1
}

consumer() { # <fixture-dir> <outdir> <archive> <expected>
    name=$1; out=$2; ar=$3; want=$4
    "$cc" -Wall -Wextra -std=c99 -I "$out" "$root/test/ast/abi_adapter/$name/consumer.c" \
        "$ar" -o "$out/consumer" >"$work/consumer.log" 2>&1 || {
        bad "$name: consumer compiles/links" "$(tail -n 3 "$work/consumer.log" | tr '\n' ' ')"
        return 1
    }
    got=$("$out/consumer") || {
        bad "$name: consumer exits 0" "output: $got"
        return 1
    }
    if [ "$got" = "$want" ]; then
        ok "$name: C consumer runs ($got)"
    else
        bad "$name: C consumer output" "expected '$want', got '$got'"
    fi
}

abi_clean() { # <header> <label>
    if grep -Eq '_vtbl|_iface|__vptr' "$1"; then
        bad "$2: no vtable/iface spelling" "$(grep -E '_vtbl|_iface|__vptr' "$1" | head -n 2 | tr '\n' ' ')"
    else
        ok "$2: no vtable/iface spelling in .abi.h"
    fi
    if grep -q '{' "$1"; then
        bad "$2: .abi.h carries declarations only"
    else
        ok "$2: .abi.h carries declarations only"
    fi
}

echo "== A: single implementation =="
if build "$root/test/ast/abi_adapter/a" "$work/a"; then
    ok "a: --lib builds"
    if [ -f "$work/a/x.abi.h" ]; then
        ok "a: x.abi.h emitted"
        abi_clean "$work/a/x.abi.h" a
        for s in ct_Counter_new ct_Counter_step ct_Counter_free; do
            if grep -q "$s" "$work/a/x.abi.h"; then
                ok "a: $s declared"
            else
                bad "a: $s declared"
            fi
        done
        if grep -q 'StepObj' "$work/a/x.abi.h"; then
            bad "a: no B surface for one implementation"
        else
            ok "a: no B surface for one implementation"
        fi
        cp "$work/a/x.abi.h" "$work/a-first.abi.h"
        consumer a "$work/a" "$work/a/libx.a" "12"
        if build "$root/test/ast/abi_adapter/a" "$work/a2" \
           && cmp -s "$work/a-first.abi.h" "$work/a2/x.abi.h"; then
            ok "a: two builds have the same .abi.h"
        else
            bad "a: two builds have the same .abi.h"
        fi
    else
        bad "a: x.abi.h emitted"
    fi
else
    bad "a: --lib builds" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

echo "== B: two implementations, opaque dispatch =="
if build "$root/test/ast/abi_adapter/b" "$work/b"; then
    ok "b: --lib builds"
    if [ -f "$work/b/x.abi.h" ]; then
        abi_clean "$work/b/x.abi.h" b
        for s in 'struct ct_StepObj;' ct_StepObj_from_Counter ct_StepObj_from_Other \
                 ct_StepObj_step ct_StepObj_free; do
            if grep -qF "$s" "$work/b/x.abi.h"; then
                ok "b: $s declared"
            else
                bad "b: $s declared"
            fi
        done
        if [ -f "$work/b/x.abi.c" ] && grep -q 'struct ct_StepObj {' "$work/b/x.abi.c"; then
            ok "b: ct_StepObj layout is private to .abi.c"
        else
            bad "b: ct_StepObj layout is private to .abi.c"
        fi
        if [ -f "$work/b/x.abi.c" ] && ! grep -Eq '_vtbl|_iface|__vptr' "$work/b/x.abi.c"; then
            ok "b: .abi.c has no vtable"
        else
            bad "b: .abi.c has no vtable"
        fi
        consumer b "$work/b" "$work/b/libx.a" "12 15"
    else
        bad "b: x.abi.h emitted"
    fi
else
    bad "b: --lib builds" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

echo "== only: ABI methods are the export set =="
if build "$root/test/ast/abi_adapter/only" "$work/only"; then
    ok "only: --lib builds without a pub free function"
    consumer only "$work/only" "$work/only/libx.a" "12"
else
    bad "only: --lib builds without a pub free function" \
        "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

echo "== pub: ABI pub reuses the existing symbol =="
if build "$root/test/ast/abi_adapter/pub" "$work/pub"; then
    ok "pub: --lib builds"
    if [ ! -f "$work/pub/x.abi.c" ]; then
        ok "pub: no .abi.c for an ABI-pub-only project"
    else
        bad "pub: no .abi.c for an ABI-pub-only project"
    fi
    if grep -q 'ct_C_make' "$work/pub/x.abi.h" && grep -q 'ct_C_get' "$work/pub/x.abi.h"; then
        ok "pub: both ABI pub names declared"
    else
        bad "pub: both ABI pub names declared"
    fi
    consumer pub "$work/pub" "$work/pub/libx.a" "9"
else
    bad "pub: --lib builds" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

echo "== xunit: bridge follows the definition unit =="
if build "$root/test/ast/abi_adapter/xunit" "$work/xu"; then
    ok "xunit: --lib builds"
    if grep -q 'ct_abi_bridge_C_get' "$work/xu/impl.c"; then
        ok "xunit: bridge is emitted in the definition unit"
    else
        bad "xunit: bridge is emitted in the definition unit"
    fi
    if grep -q 'ct_abi_bridge_C_get' "$work/xu/x.abi.c"; then
        ok "xunit: .abi.c externs the bridge"
    else
        bad "xunit: .abi.c externs the bridge"
    fi
    consumer xunit "$work/xu" "$work/xu/libx.a" "4"
else
    bad "xunit: --lib builds" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

echo "== negative: D-055 D8 diagnostics, no products =="
neg_case() { # <name> <expected substring> <source>
    name=$1; want=$2; src=$3
    d="$work/neg-$name"
    mkdir -p "$d/lib"
    printf '%s\n' "$src" >"$d/lib/x.h.ct"
    if ( cd "$d" && "$ctast" build --lib -I lib lib/x.h.ct --outdir "$d/out" ) \
            >"$d/log" 2>&1; then
        bad "neg $name: refused"
    elif grep -qF "$want" "$d/log"; then
        ok "neg $name: $want"
        if find "$d" -name '*.abi.h' -o -name '*.abi.c' -o -name '*.a' | grep -q .; then
            bad "neg $name: no product before the scan succeeds"
        else
            ok "neg $name: no product before the scan succeeds"
        fi
    else
        bad "neg $name: $want" "$(grep 'error:' "$d/log" | head -n 2 | tr '\n' ' ')"
    fi
}

neg_case iface "trait value" 'pub trait T { int m(int n); }
pub struct S { pub int n; }
impl T for S { int m(int n) { return n; } }
impl S { ABI int bad(T t) { return 0; } }
pub int answer(void) { return 0; }'
neg_case box "Box<T>" 'pub struct B { pub int n; }
impl B { ABI int bad(Box<B> b) { return 0; } }
pub int answer(void) { return 0; }'
neg_case byval "by-value struct" 'pub struct B { pub int n; }
pub struct C { pub int n; }
impl B { ABI int bad(C c) { return 0; } }
pub int answer(void) { return 0; }'
neg_case std "std type" 'pub struct B { pub int n; }
impl B { ABI int bad(Vec<int> v) { return 0; } }
pub int answer(void) { return 0; }'
neg_case own "own" 'pub struct B { pub int n; }
impl B { ABI int bad(own B *b) { return 0; } }
pub int answer(void) { return 0; }'
neg_case vararg "variadic method" 'pub struct B { pub int n; }
impl B { ABI int bad(int n, ...) { return n; } }
pub int answer(void) { return 0; }'
neg_case genimpl "generic impl" 'pub struct B { pub int n; }
impl<T> B { ABI int bad() { return 0; } }
pub int answer(void) { return 0; }'
neg_case adt "must be a non-generic struct" 'pub enum E { A(int n), B() }
impl E { ABI int bad() { return 0; } }
pub int answer(void) { return 0; }'
neg_case drop "an ABI marker is not allowed on this method" 'pub struct D { int n; }
impl Drop for D { ABI void drop() { } }
pub int answer(void) { return 0; }'
neg_case dup "duplicate 'ABI' on one method" 'pub struct D { pub int n; }
impl D { ABI ABI int bad() { return 0; } }
pub int answer(void) { return 0; }'

echo
if [ "$fail" -eq 0 ]; then
    printf 'abi-adapter: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'abi-adapter: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
