#!/usr/bin/env bash
# LANG-53 S2 / E3-10: the compile-mode single product is trimmed to what the
# program reaches.
#
# v1.3.0 expanded every `static inline` helper of the layer's `*.shim.h` and
# every body of the live layer unit into `ct hello.ct --emit-c=single`
# (~1293 lines for the owning-handle hello). S2 reuses the SH-133 keep-set on
# that product: the emitter tags layer bodies with `/*@ct-lib*/` and the trim
# keeps one only when a user / glue item names it. This fixture pins:
#
#   A3a  `hello_single` compile-mode single is <= 170 lines (the signed-off
#        budget; v1.3.0 measured 1293; SH-153 adds the atomic helper block);
#   A3b  it builds warning-free, prints `Hello, Ct!`, exits 0 -- and produces
#        exactly the bytes the `ct build` executable prints for the same
#        source;
#   A3c  the trim tags never reach the product;
#   A3d  two emissions are byte-identical;
#   A3e  the shim is on demand: an unreached helper (`ct_str_find_n`) is
#        absent, while the reached path (`ct_str_view`) is present.
#
# Usage: bash test/ast/lang53_compile.sh <ct-ast>
set -u
ctast=${1:?usage: lang53_compile.sh <ct-ast>}
case "$ctast" in /*) ;; *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang53compile.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cc=${CC:-cc}
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang53-compile: %s%s\n' "$1" "${2:+: $2}" >&2; }

src="$root/test/ast/emit_size/hello_single.ct"
budget=170

# ---- A3a: the line budget -------------------------------------------------
mkdir -p "$work/one"
if ! "$ctast" "$src" --emit-c=single -o "$work/one/hello_single.c" >"$work/emit.log" 2>&1; then
    bad "A3a compile-mode single emits" "$(tail -n 2 "$work/emit.log" | tr '\n' ' ')"
    echo; printf 'lang53-compile: FAIL\n'; exit 1
fi
lines=$(wc -l <"$work/one/hello_single.c" | tr -d ' ')
if [ "$lines" -le "$budget" ]; then
    ok "A3a compile-mode hello_single <= $budget lines ($lines)"
else
    bad "A3a compile-mode hello_single <= $budget lines" "$lines lines"
fi

# ---- A3c: no trim tags in the product -------------------------------------
if grep -q '@ct-lib' "$work/one/hello_single.c"; then
    bad "A3c no trim tag in the product" "$(grep -c '@ct-lib' "$work/one/hello_single.c") tag(s)"
else
    ok "A3c no trim tag in the product"
fi

# ---- A3e: the shim is on demand ------------------------------------------
# `ct_str_view` is on the reached path; `ct_str_find_n` is one of the ~40
# `static inline` helpers the untrimmed product carried for every program.
if grep -q 'ct_str_view' "$work/one/hello_single.c"; then
    ok "A3e reached shim helper ct_str_view present"
else
    bad "A3e reached shim helper ct_str_view present"
fi
if grep -q 'ct_str_find_n' "$work/one/hello_single.c"; then
    bad "A3e unreached shim helper ct_str_find_n absent" \
        "$(grep -c 'ct_str_find_n' "$work/one/hello_single.c") line(s)"
else
    ok "A3e unreached shim helper ct_str_find_n absent"
fi

# ---- A3d: determinism -----------------------------------------------------
mkdir -p "$work/two"
if ! "$ctast" "$src" --emit-c=single -o "$work/two/hello_single.c" >"$work/emit2.log" 2>&1; then
    bad "A3d second emission" "$(tail -n 2 "$work/emit2.log" | tr '\n' ' ')"
elif cmp -s "$work/one/hello_single.c" "$work/two/hello_single.c"; then
    ok "A3d two emissions are byte-identical"
else
    bad "A3d two emissions are byte-identical"
fi

# ---- A3b: warning-free build, same bytes as the build-mode executable -----
if ! "$cc" -std=c99 -Wall -Wextra -I "$root/lib/core" -I "$work/one" \
        "$work/one/hello_single.c" -o "$work/one/single.bin" >"$work/one.cc" 2>&1; then
    bad "A3b compile-mode product builds warning-free" \
        "$(head -n 3 "$work/one.cc" | tr '\n' ' ')"
elif "$work/one/single.bin" >"$work/one.out" 2>"$work/one.err"; then
    if [ "$(cat "$work/one.out")" = "Hello, Ct!" ]; then
        ok "A3b compile-mode product prints 'Hello, Ct!'"
    else
        bad "A3b compile-mode product output" "got '$(cat "$work/one.out")'"
    fi
    # The default build of the same source is the reference behaviour.
    mkdir -p "$work/build"
    if "$ctast" build "$src" -o "$work/build/hello_single" >"$work/build.log" 2>&1 \
       && "$work/build/hello_single" >"$work/build.out" 2>"$work/build.err"; then
        if cmp -s "$work/one.out" "$work/build.out"; then
            ok "A3b compile-mode stdout equals the build-mode executable"
        else
            bad "A3b compile-mode stdout equals the build-mode executable"
        fi
    else
        bad "A3b build-mode reference runs" "$(tail -n 2 "$work/build.log" | tr '\n' ' ')"
    fi
else
    bad "A3b compile-mode product exits 0" "exit $?"
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'lang53-compile: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'lang53-compile: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
