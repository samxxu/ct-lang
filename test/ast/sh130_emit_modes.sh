#!/bin/sh
#
# sh130_emit_modes.sh - the two `--emit-c` product shapes (SH-130).
#
# Usage: sh test/ast/sh130_emit_modes.sh <ct-ast-binary>
#
# The gate pins the contract the issue states:
#   - default `--emit-c`  : user .c/.h + one ct_runtime.c/.h pair, the user TU
#                           includes only "ct_runtime.h", and
#                           `cc user.c ct_runtime.c` builds by itself;
#   - `--emit-c=single`   : one .c, user code first, runtime after it, main in
#                           the first 100 lines, one trace marker per user
#                           function;
#   - `--emit-c=bogus`    : non-zero and both spellings in the usage;
#   - two runs into different directories are byte-identical after output
#     paths are normalised, and no product writes an absolute source path.
set -u

CT="${1:?usage: sh130_emit_modes.sh <ct-ast-binary>}"
[ -x "$CT" ] || { echo "FAIL: not executable: $CT" >&2; exit 1; }
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
work="$(mktemp -d "${TMPDIR:-/tmp}/ct-sh130.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s%s\n' "$1" "${2:+: $2}"; fail=$((fail + 1)); }

mkdir -p "$work/src"
cat >"$work/src/modes.ct" <<'CT'
#include <stdio.h>

int add(int a, int b)
{
    return a + b;
}

int main(void)
{
    String s = "hello";
    printf("%d %d\n", add(2, 3), s.len());
    return 0;
}
CT
printf '5 5\n' >"$work/expected.out"

# --- help and invalid value -------------------------------------------------
"$CT" build --help >"$work/help.out" 2>&1 || true
if grep -q -- '--emit-c=single' "$work/help.out" \
   && grep -q -- '--emit-c' "$work/help.out"; then
    ok "build --help lists both --emit-c shapes"
else
    bad "build --help lists both --emit-c shapes" "$(head -n 3 "$work/help.out")"
fi
if "$CT" build --c-boundary=allow --emit-c=bogus "$work/src/modes.ct" -o "$work/bogus" \
        >"$work/bogus.out" 2>"$work/bogus.err"; then
    bad "--emit-c=bogus is rejected" "exit 0"
elif grep -q 'single' "$work/bogus.err" && grep -q 'multi' "$work/bogus.err"; then
    ok "--emit-c=bogus is rejected and names both shapes"
else
    bad "--emit-c=bogus usage" "$(cat "$work/bogus.err")"
fi

# --- default: user TU + ct_runtime pair -------------------------------------
multi="$work/multi"
mkdir -p "$multi"
if ! TMPDIR="$work" "$CT" build --c-boundary=allow --emit-c "$work/src/modes.ct" -o "$multi" \
        >"$work/multi.out" 2>"$work/multi.err"; then
    bad "default --emit-c runs" "$(cat "$work/multi.err")"
else
    ok "default --emit-c runs"
fi
if [ -f "$multi/modes.c" ] && [ -f "$multi/ct_runtime.c" ] \
   && [ -f "$multi/ct_runtime.h" ]; then
    ok "default product is the user TU plus ct_runtime.c/.h"
else
    bad "default product files" "$(ls "$multi" 2>/dev/null | tr '\n' ' ')"
fi
for stale in Str.c String.c Vec.c Option.c Result.c String_.h; do
    if [ -e "$multi/$stale" ]; then
        bad "default product has no per-unit runtime file" "$stale"
    fi
done
if grep -q '^#include "ct_runtime.h"' "$multi/modes.c" \
   && ! grep -q '^struct String {' "$multi/modes.c"; then
    ok "user TU includes ct_runtime.h and defines no runtime type"
else
    bad "user TU runtime boundary" "$(head -n 6 "$multi/modes.c")"
fi
if cc -Wall -Wextra -std=c99 -I "$multi" "$multi/modes.c" "$multi/ct_runtime.c" \
        -o "$multi/app" >"$work/multi.cc" 2>&1; then
    ok "cc <user>.c ct_runtime.c builds the default product"
else
    bad "default product builds" "$(head -n 4 "$work/multi.cc")"
fi
if [ -x "$multi/app" ] && "$multi/app" >"$work/multi.run" 2>&1 \
   && cmp -s "$work/multi.run" "$work/expected.out"; then
    ok "default product runs"
else
    bad "default product runs" "$(cat "$work/multi.run" 2>/dev/null)"
fi
# The runtime is required: the same user TU alone must fail to link.
mkdir -p "$work/alone"
cp "$multi/modes.c" "$work/alone/modes.c"
cp "$multi/Str.shim.h" "$work/alone/" 2>/dev/null || true
if cc -std=c99 -I "$work/alone" "$work/alone/modes.c" -o "$work/alone/app" \
        >"$work/alone.cc" 2>&1; then
    bad "a missing ct_runtime fails the link" "cc succeeded"
else
    ok "a missing ct_runtime fails the link"
fi
nmark="$(grep -c "^/\* .*modes\.ct:[0-9][0-9]* \*/$" "$multi/modes.c")"
if [ "$nmark" -eq 2 ]; then
    ok "default product marks every user function (2)"
else
    bad "default trace markers" "expected 2, got $nmark"
fi

# --- single: one .c, user first, runtime last -------------------------------
single="$work/single"
mkdir -p "$single"
if ! TMPDIR="$work" "$CT" build --c-boundary=allow --emit-c=single "$work/src/modes.ct" -o "$single" \
        >"$work/single.out" 2>"$work/single.err"; then
    bad "--emit-c=single runs" "$(cat "$work/single.err")"
else
    ok "--emit-c=single runs"
fi
nfiles="$(ls "$single"/*.c 2>/dev/null | wc -l | tr -d ' ')"
if [ "$nfiles" -eq 1 ] && [ -f "$single/modes.c" ]; then
    ok "single product is exactly one .c"
else
    bad "single product .c count" "$nfiles"
fi
if grep -q '^/\* ---- ct runtime (lib/core) ---- \*/$' "$single/modes.c"; then
    rtline="$(grep -n '^/\* ---- ct runtime (lib/core) ---- \*/$' "$single/modes.c" | cut -d: -f1)"
    ok "single product has a runtime tail marker"
else
    rtline=0
    bad "single runtime tail marker" "absent"
fi
mainline="$(grep -n '^int main(void) {' "$single/modes.c" | head -n 1 | cut -d: -f1)"
if [ -n "$mainline" ] && [ "$mainline" -le 100 ]; then
    ok "main is within the first 100 lines ($mainline)"
else
    bad "main within 100 lines" "${mainline:-missing}"
fi
nmark="$(grep -c "^/\* .*modes\.ct:[0-9][0-9]* \*/$" "$single/modes.c")"
if [ "$nmark" -eq 2 ]; then
    ok "single product marks every user function (2)"
else
    bad "single trace markers" "expected 2, got $nmark"
fi
lastmark="$(grep -n "^/\* .*modes\.ct:[0-9][0-9]* \*/$" "$single/modes.c" | tail -n 1 | cut -d: -f1)"
if [ "$rtline" -gt 0 ] && [ -n "$lastmark" ] && [ "$lastmark" -lt "$rtline" ]; then
    ok "all user markers precede the runtime tail"
else
    bad "user code precedes the runtime" "last marker ${lastmark:-none}, runtime $rtline"
fi
# SH-153: this fixture reaches the `String` runtime, whose live counter now
# uses the `ct_atomic_*` builtins. The helper definitions are emitted in the
# user unit and are called from the runtime tail, so a static-inline trim that
# only sees the user section must not drop them (the single product then fails
# to compile with undeclared `_ct_atomic_*`). Pin the definition, not only the
# successful build, so the intent survives a future trim change.
if grep -q 'static inline.*_ct_atomic_load_int' "$single/modes.c" \
   && grep -q 'static inline.*_ct_atomic_cas_int' "$single/modes.c"; then
    ok "single product keeps the atomic helpers its runtime calls"
else
    bad "single product keeps the atomic helpers its runtime calls" \
        "missing the static-inline _ct_atomic_load_int/_ct_atomic_cas_int definitions in $single/modes.c"
fi
if cc -Wall -Wextra -std=c99 "$single/modes.c" -o "$single/app" \
        >"$work/single.cc" 2>&1; then
    ok "single product builds by itself"
else
    bad "single product builds" "$(head -n 4 "$work/single.cc")"
fi
if [ -x "$single/app" ] && "$single/app" >"$work/single.run" 2>&1 \
   && cmp -s "$work/single.run" "$work/expected.out"; then
    ok "single product runs"
else
    bad "single product runs" "$(cat "$work/single.run" 2>/dev/null)"
fi

# --- SH-153: the atomic helper block is scoped to the units that need it -----
# The fixture above reaches the `String` runtime and therefore the atomic
# block. A program that reaches neither must stay byte-invisible to it: the
# block would otherwise lift every product's `-std=c99` line to c11 and reject
# an explicit gnu99. Pin the negative and the explicit gnu99 path here.
mkdir -p "$work/plain/multi" "$work/plain/single" "$work/plain/gnu99"
cat >"$work/src/plain.ct" <<'CT'
#include <stdio.h>

int main(void)
{
    printf("plain\n");
    return 0;
}
CT
plain_ok=1
TMPDIR="$work" "$CT" build --c-boundary=allow --emit-c "$work/src/plain.ct" -o "$work/plain/multi" \
    >"$work/plain/multi.out" 2>"$work/plain/multi.err" || plain_ok=0
TMPDIR="$work" "$CT" build --c-boundary=allow --emit-c=single "$work/src/plain.ct" -o "$work/plain/single" \
    >"$work/plain/single.out" 2>"$work/plain/single.err" || plain_ok=0
if [ "$plain_ok" -eq 1 ] \
   && ! grep -q '_ct_atomic' "$work/plain/multi/plain.c" \
   && ! grep -q '_ct_atomic' "$work/plain/multi/ct_runtime.c" \
   && ! grep -q '_ct_atomic' "$work/plain/single/plain.c"; then
    ok "plain program carries no atomic helper block"
else
    bad "plain program carries no atomic helper block" \
        "$(cat "$work/plain/multi.err" "$work/plain/single.err" 2>/dev/null | head -n 2 | tr '\n' ' ')"
fi
if TMPDIR="$work" "$CT" build --c-boundary=allow --std=gnu99 --emit-c "$work/src/plain.ct" -o "$work/plain/gnu99" \
        >"$work/plain/gnu99.out" 2>"$work/plain/gnu99.err" \
   && grep -Fq -- "-std=gnu99" "$work/plain/gnu99.out"; then
    ok "plain program keeps an explicit gnu99"
else
    bad "plain program keeps an explicit gnu99" "$(cat "$work/plain/gnu99.err" | head -n 2 | tr '\n' ' ')"
fi

# --- determinism and absolute paths ----------------------------------------
normalise() { # <src-dir> <dst>
    sed -e "s|$1|<OUT>|g" \
        -e "s|$root|<ROOT>|g" \
        -e "s|$work|<WORK>|g" "$2"
}
for shape in multi single; do
    if [ "$shape" = multi ]; then flag=--emit-c; else flag=--emit-c=single; fi
    a="$work/det-$shape-a"
    b="$work/det-$shape-b"
    mkdir -p "$a" "$b"
    TMPDIR="$work" "$CT" build --c-boundary=allow "$flag" "$work/src/modes.ct" -o "$a" >/dev/null 2>&1
    TMPDIR="$work" "$CT" build --c-boundary=allow "$flag" "$work/src/modes.ct" -o "$b" >/dev/null 2>&1
    diffbad=0
    for f in "$a"/*; do
        [ -f "$f" ] || continue
        nb="$(basename "$f")"
        normalise "$a" "$f" >"$work/na"
        normalise "$b" "$b/$nb" >"$work/nb" 2>/dev/null || { diffbad=1; continue; }
        cmp -s "$work/na" "$work/nb" || diffbad=1
    done
    if [ "$diffbad" -eq 0 ]; then
        ok "$shape is deterministic across output directories"
    else
        bad "$shape determinism"
    fi
    if grep -R -q -E '/Users/|/home/|/tmp/' "$a"/*.c "$a"/*.h 2>/dev/null; then
        bad "$shape writes no absolute source path" \
            "$(grep -R -h -E '/Users/|/home/|/tmp/' "$a"/*.c "$a"/*.h 2>/dev/null | head -n 1)"
    else
        ok "$shape writes no absolute source path"
    fi
done

if cmp -s "$work/multi.run" "$work/single.run"; then
    ok "both shapes produce the same program output"
else
    bad "both shapes agree" "multi=$(cat "$work/multi.run") single=$(cat "$work/single.run")"
fi


# --- method backtrace lines (O1) --------------------------------------------
# SH-130 O1: a method node must carry the line of its declaration, not the
# line of the token after its body. The fixture covers the three method
# creation sites (inherent impl, trait impl, generic impl) plus a free
# function and `main`, which must not regress.
cat >"$work/src/methods.ct" <<'CT'
struct Pt {
    int x;
}

impl Pt {
    int get() {
        return self->x;
    }
}

trait Shape {
    int area();
}

struct Sq {
    int s;
} use Shape;

impl Shape for Sq {
    int area() {
        return self->s * self->s;
    }
}

struct Gen<T> {
    T v;
}

impl<T> Gen<T> {
    T getg() {
        return self->v;
    }
}

int helper(int n) {
    return n + 1;
}

int main(void)
{
    struct Pt p;
    struct Sq q;
    Gen<int> g;
    p.x = 3;
    q.s = 4;
    g.v = 5;
    printf("%d %d %d %d\n", p.get(), q.area(), g.getg(), helper(0));
    return 0;
}
CT
line_of() { grep -n "$1" "$work/src/methods.ct" | head -n 1 | cut -d: -f1; }
m_get="$(line_of 'int get()')"
m_area="$(line_of 'int area() {')"
m_getg="$(line_of 'T getg()')"
m_helper="$(line_of 'int helper(int n)')"
m_main="$(line_of 'int main(void)')"
mout="$work/methods-single"
mkdir -p "$mout"
if ! TMPDIR="$work" "$CT" build --c-boundary=allow --emit-c=single \
        "$work/src/methods.ct" -o "$mout" >"$work/methods.emit" 2>&1; then
    bad "method fixture emits" "$(tail -n 2 "$work/methods.emit" | tr '\n' ' ')"
elif [ ! -f "$mout/methods.c" ]; then
    bad "method fixture product" "methods.c missing"
else
    grep -o '^/\* [^ ]*methods\.ct:[0-9][0-9]* \*/$' "$mout/methods.c" \
        | sed 's/.*methods\.ct:\([0-9][0-9]*\) \*\/$/\1/' | sort -n | uniq \
        >"$work/methods.got"
    printf '%s\n%s\n%s\n%s\n%s\n' "$m_get" "$m_area" "$m_getg" "$m_helper" "$m_main" \
        | sort -n | uniq >"$work/methods.want"
    if cmp -s "$work/methods.want" "$work/methods.got"; then
        ok "method/free/main trace markers carry the declaration line"
    else
        bad "method trace lines" \
            "want $(tr '\n' ',' <"$work/methods.want") got $(tr '\n' ',' <"$work/methods.got")"
    fi
    if [ "$(wc -l <"$work/methods.got" | tr -d ' ')" -eq 5 ]; then
        ok "method fixture marks every user function once (5)"
    else
        bad "method marker count" "$(wc -l <"$work/methods.got" | tr -d ' ')"
    fi
fi

if [ "$fail" -eq 0 ]; then
    printf 'sh130-emit-modes: %d passed\n' "$pass"
else
    printf 'sh130-emit-modes: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
fi
[ "$fail" -eq 0 ]
