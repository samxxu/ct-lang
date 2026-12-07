#!/usr/bin/env bash
# LANG-55 / P0: the retain / release glue of an exported ADT must keep external
# linkage in the public header.
#
# LANG-29 S2 / B3 emits one `retain` / `release` pair per owning ADT. When the
# ADT is declared in an exported `.h.ct`, the header used to spell the pair
# `static` while the owner `.c` defined it with external linkage. Every copy,
# parameter, return value, `match` binding and container element in a consumer
# then referenced `_ct_<T>_release` / `_ct_<T>_retain`, so the link failed with
# `Undefined symbols` (or, with clang, first warned `-Wundefined-internal`).
#
# This probe pins the fix end to end:
#
#   * non-recursive exported enum: local temporary, by-value parameter and
#     return value; the consumer builds and prints `take=3 / again=3 / tmp=3`;
#   * recursive `JsonNode` with `Vec<JsonNode>` / `Map<String, JsonNode>`
#     payloads: the consumer builds a nested tree, matches it and prints
#     `obj=1 / name=ct / arr=2`;
#   * nested export: one exported header uses another exported header's enum,
#     both as a payload and as a `Vec<Inner>` element;
#   * each public header declares the glue without `static`, and each instance
#     is still defined exactly once, in its owner `.c`;
#   * the same fixtures stay clean under ASan / UBSan (and `leaks` on macOS);
#   * `--lib` still publishes a tag-only, glue-free `.abi.h` and a C consumer
#     of that ABI surface compiles with `-Werror`.
#
# Usage: bash test/ast/lang55_export_glue.sh <ct-ast>
set -u
CT=${1:?usage: lang55_export_glue.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
CC=${CC:-cc}
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang55.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL lang55: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }
dump() { sed 's/^/    /' "$1" >&2; }
has() { grep -qF -- "$2" "$1"; }

# build_case <dir> <ct build args...>: run in <dir>, log to <dir>/build.log.
build_case() {
    d=$1
    shift
    mkdir -p "$d/out"
    ( cd "$d" && "$CT" build "$@" ) >"$d/build.log" 2>&1
}

# static_glue <dir>: any `static ... _retain(` / `_release(` in a emitted header.
static_glue() {
    grep -hE '^static[^;]*_(retain|release)\(' "$1"/.ctbuild/*.h 2>/dev/null
}

# defs <dir> <exact definition prefix>: count across every emitted `.c`.
defs() {
    grep -hF -- "$2" "$1"/.ctbuild/*.c 2>/dev/null | wc -l | tr -d ' '
}

# assert_glue <dir> <label> <prototype return+name> <release prototype>
# <retain definition> <release definition>
# Four assertions: both prototypes are non-static, no header carries static
# glue, and each definition occurs exactly once.
assert_glue() {
    d=$1
    label=$2
    rprot=$3
    lprot=$4
    rdef=$5
    ldef=$6

    if grep -qhF -- "$rprot" "$d"/.ctbuild/*.h 2>/dev/null; then
        ok
    else
        bad "$label: header lacks the external retain prototype '$rprot'"
    fi
    if grep -qhF -- "$lprot" "$d"/.ctbuild/*.h 2>/dev/null; then
        ok
    else
        bad "$label: header lacks the external release prototype '$lprot'"
    fi
    sg=$(static_glue "$d")
    if [ -z "$sg" ]; then
        ok
    else
        bad "$label: a public header still declares glue static" "$(printf '%s\n' "$sg" | head -2 | tr '\n' ' ')"
    fi
    n=$(defs "$d" "$rdef")
    m=$(defs "$d" "$ldef")
    if [ "$n" -eq 1 ] && [ "$m" -eq 1 ]; then
        ok
    else
        bad "$label: each glue definition must occur once (retain=$n release=$m)"
    fi
}

# run_san <dir> <label> <expected.out>: ASan/UBSan build+run of the emitted C.
run_san() {
    d=$1
    label=$2
    want=$3
    san="-fsanitize=address,undefined -fno-omit-frame-pointer"
    # shellcheck disable=SC2086
    if ! "$CC" $san -Wall -Wextra -std=c99 -I "$d/.ctbuild" "$d"/.ctbuild/*.c \
            -o "$d/san.bin" >"$d/san.cc.log" 2>&1; then
        bad "$label: sanitizer build failed" "$(sed -n '1,4p' "$d/san.cc.log" | tr '\n' ' ')"
    else
        ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
            "$d/san.bin" >"$d/san.out" 2>"$d/san.err"
        st=$?
        if [ "$st" -ne 0 ]; then
            bad "$label: sanitized run exited $st" "$(sed -n '1,4p' "$d/san.err" | tr '\n' ' ')"
        elif grep -Eq 'AddressSanitizer|LeakSanitizer|UndefinedBehaviorSanitizer|runtime error:' "$d/san.err"; then
            bad "$label: a sanitizer report is present" "$(grep -E 'AddressSanitizer|LeakSanitizer|UndefinedBehaviorSanitizer|runtime error:' "$d/san.err" | head -2 | tr '\n' ' ')"
        elif ! cmp -s "$d/san.out" "$want"; then
            bad "$label: sanitized output differs" "$(tr '\n' ' ' <"$d/san.out")"
        else
            ok
        fi
    fi
    # macOS has no LeakSanitizer; use its `leaks` tool when present.
    if command -v leaks >/dev/null 2>&1; then
        if leaks --atExit -- "$d/out/prog" >"$d/leaks.out" 2>/dev/null \
           && grep -q '0 leaks for 0 total leaked bytes' "$d/leaks.out"; then
            ok
        else
            bad "$label: the leak check did not report 0 leaked bytes" \
                "$(grep 'leaks for' "$d/leaks.out" 2>/dev/null | head -1)"
        fi
    fi
}

# ---- 1. non-recursive exported enum: local, parameter, return -------------
d=$tmp/lang55_simple
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
#include <stdio.h>

pub enum V {
    VNull(),
    VStr(String s),
    VArr(Vec<int> items),
}

pub V make_v(Str s) { return V.VStr(s.to_string()); }

pub int take_v(V v) {
    match (v) {
        V.VStr(s) => { return s.len(); }
        V.VArr(a) => { return a.len(); }
        _ => { return -1; }
    }
}
CT
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>
import x;

V pass_through(V v) { return v; }

int main(void) {
    V v = make_v("abc");
    printf("take=%d\n", take_v(v));

    V w = pass_through(v);
    printf("again=%d\n", take_v(w));

    {
        V t = make_v("xyz");
        printf("tmp=%d\n", take_v(t));
    }
    return 0;
}
CT
printf 'take=3\nagain=3\ntmp=3\n' >"$d/expected.out"
if build_case "$d" -I lib prog.ct -o out/prog; then
    ok
    assert_glue "$d" "simple" \
        'struct V ct_V_retain(struct V *)' 'void ct_V_release(struct V *)' \
        'struct V ct_V_retain(struct V *self)' 'void ct_V_release(struct V *self)'
    if [ -x "$d/out/prog" ] && "$d/out/prog" >"$d/out.txt" 2>&1 \
       && cmp -s "$d/out.txt" "$d/expected.out"; then
        ok
    else
        bad "simple: consumer output differs" "$(tr '\n' ' ' <"$d/out.txt" 2>/dev/null)"
    fi
    run_san "$d" "simple" "$d/expected.out"
else
    bad "simple: an exported ADT consumer did not build" "$(sed -n '1,6p' "$d/build.log" | tr '\n' ' ')"
fi

# ---- 2. recursive JsonNode: Vec / Map payloads, match --------------------
d=$tmp/lang55_recursive
mkdir -p "$d/lib"
cat >"$d/lib/j.h.ct" <<'CT'
pub enum JsonNode {
    JNull(),
    JBool(int b),
    JStr(String s),
    JArr(Vec<JsonNode> items),
    JObj(Map<String, JsonNode> fields),
}

pub JsonNode jnull(void) { return JsonNode.JNull(); }
pub JsonNode jstr(Str s) { return JsonNode.JStr(s.to_string()); }
pub JsonNode jarr(Vec<JsonNode> items) { return JsonNode.JArr(items); }
pub JsonNode jobj(Map<String, JsonNode> fields) { return JsonNode.JObj(fields); }
CT
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>
import j;

int main(void) {
    Map<String, JsonNode> fields = {};
    Str k = "k";
    fields.put(k, jstr("v"));
    JsonNode obj = jobj(fields);
    fields.release();
    match (obj) {
        JsonNode.JObj(m) => { printf("obj=%d\n", m.len()); }
        _ => { printf("obj=?\n"); }
    }

    JsonNode name = jstr("ct");
    match (name) {
        JsonNode.JStr(s) => { printf("name="); s.print(); printf("\n"); }
        _ => { printf("name=?\n"); }
    }

    Vec<JsonNode> items = {};
    items.push(jstr("a"));
    items.push(jstr("b"));
    JsonNode arr = jarr(items);
    items.release();
    match (arr) {
        JsonNode.JArr(v) => { printf("arr=%d\n", v.len()); }
        _ => { printf("arr=?\n"); }
    }
    return 0;
}
CT
printf 'obj=1\nname=ct\narr=2\n' >"$d/expected.out"
if build_case "$d" -I lib prog.ct -o out/prog; then
    ok
    assert_glue "$d" "recursive" \
        'struct JsonNode ct_JsonNode_retain(struct JsonNode *)' \
        'void ct_JsonNode_release(struct JsonNode *)' \
        'struct JsonNode ct_JsonNode_retain(struct JsonNode *self)' \
        'void ct_JsonNode_release(struct JsonNode *self)'
    # The instance glue is already external; the ADT pair it binds to was the
    # static one. Pin both names so a regression cannot hide behind them.
    if grep -qhF 'ct_Vec_JsonNode_retain' "$d"/.ctbuild/*.h \
       && grep -qhF 'ct_Map_String_JsonNode_retain' "$d"/.ctbuild/*.h; then
        ok
    else
        bad "recursive: the Vec / Map instance glue is not declared in the header"
    fi
    if [ -x "$d/out/prog" ] && "$d/out/prog" >"$d/out.txt" 2>&1 \
       && cmp -s "$d/out.txt" "$d/expected.out"; then
        ok
    else
        bad "recursive: consumer output differs" "$(tr '\n' ' ' <"$d/out.txt" 2>/dev/null)"
    fi
    run_san "$d" "recursive" "$d/expected.out"
else
    bad "recursive: the JsonNode consumer did not build" "$(sed -n '1,6p' "$d/build.log" | tr '\n' ' ')"
fi

# ---- 3. nested export: outer header carries an inner enum by value / Vec --
d=$tmp/lang55_nested
mkdir -p "$d/lib"
cat >"$d/lib/base.h.ct" <<'CT'
namespace lib;

pub enum Inner {
    INone(),
    IStr(String s),
}

pub Inner inner_make(Str s) { return Inner.IStr(s.to_string()); }

pub int inner_len(Inner v) {
    match (v) {
        Inner.IStr(s) => { return s.len(); }
        _ => { return 0; }
    }
}
CT
cat >"$d/lib/outer.h.ct" <<'CT'
import lib::base;
namespace lib;

pub enum Outer {
    ONone(),
    OInner(Inner v),
    OVec(Vec<Inner> items),
}

pub Outer outer_inner(Inner v) { return Outer.OInner(v); }
pub Outer outer_vec(Vec<Inner> items) { return Outer.OVec(items); }

pub int outer_len(Outer v) {
    match (v) {
        Outer.OInner(i) => { return inner_len(i); }
        Outer.OVec(items) => { return items.len(); }
        _ => { return -1; }
    }
}
CT
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>
import lib::base;
import lib::outer;

int main(void) {
    Inner i = lib::inner_make("abc");
    Outer o = lib::outer_inner(i);
    printf("inner=%d\n", lib::outer_len(o));

    Vec<Inner> v = {};
    v.push(lib::inner_make("x"));
    v.push(lib::inner_make("yz"));
    Outer o2 = lib::outer_vec(v);
    v.release();
    printf("vec=%d\n", lib::outer_len(o2));
    return 0;
}
CT
printf 'inner=3\nvec=2\n' >"$d/expected.out"
if build_case "$d" -I . prog.ct -o out/prog; then
    ok
    assert_glue "$d" "nested inner" \
        'struct lib_Inner ct_lib_Inner_retain(struct lib_Inner *)' \
        'void ct_lib_Inner_release(struct lib_Inner *)' \
        'struct lib_Inner ct_lib_Inner_retain(struct lib_Inner *self)' \
        'void ct_lib_Inner_release(struct lib_Inner *self)'
    assert_glue "$d" "nested outer" \
        'struct lib_Outer ct_lib_Outer_retain(struct lib_Outer *)' \
        'void ct_lib_Outer_release(struct lib_Outer *)' \
        'struct lib_Outer ct_lib_Outer_retain(struct lib_Outer *self)' \
        'void ct_lib_Outer_release(struct lib_Outer *self)'
    if [ -x "$d/out/prog" ] && "$d/out/prog" >"$d/out.txt" 2>&1 \
       && cmp -s "$d/out.txt" "$d/expected.out"; then
        ok
    else
        bad "nested: consumer output differs" "$(tr '\n' ' ' <"$d/out.txt" 2>/dev/null)"
    fi
    run_san "$d" "nested" "$d/expected.out"
else
    bad "nested: the two-header consumer did not build" "$(sed -n '1,8p' "$d/build.log" | tr '\n' ' ')"
fi

# ---- 4. --lib keeps its tag-only, glue-free ABI surface -------------------
d=$tmp/lang55_abi
mkdir -p "$d/lib"
cat >"$d/lib/a.h.ct" <<'CT'
namespace lib;

pub enum E {
    ENone(),
    EStr(String s),
}

pub E *e_new(void) { return 0; }
pub int e_len(E *e) { return 0; }
CT
if ( cd "$d" && "$CT" build --lib -I . lib/a.h.ct --outdir abiout ) >"$d/abi.log" 2>&1; then
    ok
    abi=$d/abiout/a.abi.h
    if [ -f "$abi" ] && has "$abi" 'struct lib_E;' && ! grep -qF '{' "$abi"; then
        ok
    else
        bad "--lib: the ABI header must forward the tag and carry no layout" "$(sed -n '1,12p' "$abi" 2>/dev/null | tr '\n' ' ')"
    fi
    if [ -f "$abi" ] && ! grep -qE '(_retain|_release|_Drop_drop)' "$abi"; then
        ok
    else
        bad "--lib: the ABI header leaked the ownership glue" "$(grep -E '(_retain|_release|_Drop_drop)' "$abi" 2>/dev/null | head -2 | tr '\n' ' ')"
    fi
    cat >"$d/consumer.c" <<'C'
#include "a.abi.h"
int main(void) { return 0; }
C
    if cp "$abi" "$d/a.abi.h" 2>/dev/null \
       && "$CC" -std=c99 -Wall -Wextra -Werror -I "$d" "$d/consumer.c" -o "$d/consumer" >"$d/cc.log" 2>&1; then
        ok
    else
        bad "--lib: the ABI consumer did not compile" "$(sed -n '1,6p' "$d/cc.log" 2>/dev/null | tr '\n' ' ')"
    fi
else
    bad "--lib failed" "$(sed -n '1,8p' "$d/abi.log" | tr '\n' ' ')"
fi

# ---- 5. single-TU compile mode: prototype and definition must agree ------
# There is no export surface in compile mode, so the glue may stay static; what
# must not happen is an external prototype followed by a static definition (the
# same LANG-55 mismatch on the other side). The generated C is the judge.
d=$tmp/lang55_compile
mkdir -p "$d"
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>

pub enum V {
    VNull(),
    VStr(String s),
}

int main(void) {
    V v = V.VStr("abc".to_string());
    match (v) {
        V.VStr(s) => { printf("compile=%d\n", s.len()); }
        _ => { printf("compile=?\n"); }
    }
    return 0;
}
CT
if ( cd "$d" && "$CT" prog.ct -o prog.c ) >"$d/compile.log" 2>&1; then
    ok
    if "$CC" -std=c99 -Wall -Wextra -Werror "$d/prog.c" -o "$d/prog" >"$d/cc.log" 2>&1; then
        ok
    else
        bad "compile: the single-TU C does not compile (prototype/definition linkage)"             "$(sed -n '1,4p' "$d/cc.log" | tr '\n' ' ')"
    fi
    if [ -x "$d/prog" ] && "$d/prog" >"$d/out.txt" 2>&1 \
       && [ "$(cat "$d/out.txt")" = "compile=3" ]; then
        ok
    else
        out=
        [ -f "$d/out.txt" ] && out=$(tr '\n' ' ' <"$d/out.txt")
        bad "compile: the single-TU program output differs" "$out"
    fi
    n=$(grep -cF 'struct V ct_V_retain(struct V *self)' "$d/prog.c" 2>/dev/null)
    m=$(grep -cF 'void ct_V_release(struct V *self)' "$d/prog.c" 2>/dev/null)
    if [ "$n" -eq 1 ] && [ "$m" -eq 1 ]; then
        ok
    else
        bad "compile: each glue definition must occur once (retain=$n release=$m)"
    fi
else
    bad "compile: the single-TU source did not compile" "$(sed -n '1,4p' "$d/compile.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
printf 'lang55: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
