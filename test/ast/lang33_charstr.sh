#!/usr/bin/env bash
# D-036 / LANG-33: the built-in layer's own mapping unit (`CharStr`).
#
# S1 (compiler): a synthetic layer carries a `CharStr.m.ct`; the build-mode
# layer table loads it in slot 8, `import core::CharStr` is idempotent, a
# package mapping of the same host/method loses to the layer without an
# ambiguity error, the mapping is invisible until a consumer resolves a
# binding, and `--freestanding` loads no layer and gives D036-3 / D036-6
# (a literal receiver takes D-035's D035-6 second line instead; both pinned).
# S2 (move): the real `lib/core/CharStr.m.ct` + `Str.shim.h` answer zero import.
# S3 (one implementation): `Str` and `CharStr` share the `ct_str_*` base.
#
# The synthetic layer keeps this probe independent of S2: S1 is judged on the
# compiler's loading/visibility rules, not on the shipped file.
#
# Usage: bash test/ast/lang33_charstr.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
CT=${1:?usage: lang33_charstr.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang33.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang33: %s%s\n' "$1" "${2:+: $2}" >&2; }

# ---- synthetic layer ------------------------------------------------------
layer="$work/layer"
empty="$work/empty"
mkdir -p "$layer" "$empty"
cat >"$layer/CharStr.m.ct" <<'CT'
namespace core;
#include <string.h>

pub trait CharStr {
    int clen();
    int find(const char *needle);
}

map trait CharStr for type char * {
    clen(s) -> ct_str_clen(s);
    find(s, needle) -> ct_str_find(s, needle);
}
CT
cat >"$layer/CharStr.shim.h" <<'C'
#include <string.h>
static inline int ct_str_clen(const char *s)
{
    if (!s) return -1;
    return (int)strlen(s);
}
static inline int ct_str_find(const char *s, const char *n)
{
    const char *p;
    if (!s || !n) return -1;
    p = strstr(s, n);
    return p ? (int)(p - s) : -1;
}
C

# build <dir> <corp-dir> <source> [extra flags...]
# Runs in <dir>, with the synthetic layer as CT_CORE_DIR.
build() {
    bd=$1
    corp=$2
    src=$3
    shift 3
    mkdir -p "$bd/out"
    printf '%s\n' "$src" >"$bd/main.ct"
    ( cd "$bd" && env -u CT_STD_DIR CT_CORE_DIR="$corp" \
        "$CT" build --emit-c -o out "$@" main.ct ) \
        >"$bd/stdout" 2>"$bd/stderr"
}

has() { grep -Fq -- "$2" "$1"; }
# SH-130: every user function carries a `/* file.ct:NN */` marker, so an
# import that adds a source line legitimately moves that line number without
# changing the product. Compare the products with the markers removed.
same_product() {
    sed -E 's|^/\* .*:[0-9][0-9]* \*/$||' "$1" >"$work/.same-a"
    sed -E 's|^/\* .*:[0-9][0-9]* \*/$||' "$2" >"$work/.same-b"
    cmp -s "$work/.same-a" "$work/.same-b"
}
hasnt() { ! grep -Fq -- "$2" "$1"; }

# ---- S1: zero-import auto-load (B1) ---------------------------------------
build "$work/b1" "$layer" 'int main(void) { return "abc".clen(); }'
if [ $? -ne 0 ]; then
    bad "B1 zero-import build" "$(head -3 "$work/b1/stderr" | tr '\n' ' ')"
elif has "$work/b1/out/main.c" 'ct_str_clen(' \
     && has "$work/b1/out/main.c" '"CharStr.shim.h"' \
     && has "$work/b1/stdout" '-I' && has "$work/b1/stdout" "$layer"; then
    if "$cc" -std=c99 -I "$work/b1/out" -I "$layer" "$work/b1/out/main.c" \
            -o "$work/b1/a.out" 2>"$work/b1/cc.err"; then
        "$work/b1/a.out"; rc=$?
        if [ "$rc" -eq 3 ]; then
            ok "B1: zero-import char* method auto-loads slot 8 (len 3)"
        else
            bad "B1 run" "exit $rc"
        fi
    else
        bad "B1 cc" "$(head -3 "$work/b1/cc.err" | tr '\n' ' ')"
    fi
else
    bad "B1 generated C" "expected ct_str_clen + shim include + -I layer"
fi

# ---- S1: import core::CharStr is idempotent (B2) --------------------------
build "$work/b2" "$layer" 'import core::CharStr;
int main(void) { return "abc".clen(); }'
if [ $? -ne 0 ]; then
    bad "B2 core:: import" "$(head -3 "$work/b2/stderr" | tr '\n' ' ')"
elif same_product "$work/b1/out/main.c" "$work/b2/out/main.c"; then
    ok "B2: import core::CharStr resolves and changes no generated C"
else
    bad "B2 C" "the imported and zero-import products differ"
fi

# ---- S1: core:: import of a name the layer does not carry is D036-2 ------
build "$work/b3" "$layer" 'import core::Nope;
int main(void) { return 0; }'
if [ $? -eq 0 ]; then
    bad "D036-2" "import core::Nope was accepted"
elif has "$work/b3/stderr" "cannot resolve import 'core/Nope': 'core' is the built-in layer and has no loaded unit 'Nope' (searched $layer)"; then
    ok "D036-2: core:: import names the searched layer root"
else
    bad "D036-2 text" "$(head -2 "$work/b3/stderr" | tr '\n' ' ')"
fi

# ---- S1: same host+method, the layer wins, one warning --------------------
cat >"$work/other.m.ct" <<'CT'
#include <string.h>

pub trait OtherCharStr {
    int clen();
}

map trait OtherCharStr for type char * {
    clen(s) -> other_clen(s);
}
CT
cat >"$work/Other.shim.h" <<'C'
static inline int other_clen(const char *s) { return s ? 99 : -1; }
C
mkdir -p "$work/prio/out"
cp "$work/other.m.ct" "$work/prio/Other.m.ct"
cp "$work/Other.shim.h" "$work/prio/Other.shim.h"
printf 'import Other;\nint main(void) { return "abc".clen(); }\n' >"$work/prio/main.ct"
( cd "$work/prio" && env -u CT_STD_DIR CT_CORE_DIR="$layer" \
    "$CT" build --emit-c -o out main.ct ) >"$work/prio/stdout" 2>"$work/prio/stderr"
if [ $? -ne 0 ]; then
    bad "D4 priority" "$(head -3 "$work/prio/stderr" | tr '\n' ' ')"
elif has "$work/prio/out/main.c" 'ct_str_clen(' \
     && hasnt "$work/prio/out/main.c" 'other_clen('; then
    nwarn=$(grep -c "has moved into the built-in layer 'core'" "$work/prio/stderr")
    if [ "$nwarn" -eq 1 ]; then
        ok "D4: core wins the same host/method and warns exactly once"
    else
        bad "D4 warning count" "$nwarn (stderr: $(head -2 "$work/prio/stderr" | tr '\n' ' '))"
    fi
else
    bad "D4 recipe" "the package recipe won (or the layer one is absent)"
fi

# ---- S1: activation gate — an unused mapping stays invisible --------------
build "$work/plain" "$layer" 'int main(void) { return 0; }'
if [ $? -ne 0 ]; then
    bad "zero-regression build" "$(head -3 "$work/plain/stderr" | tr '\n' ' ')"
else
    cp "$work/plain/stdout" "$work/plain/cc.layer"
    cp "$work/plain/out/main.c" "$work/plain/c.layer"
    build "$work/plain2" "$empty" 'int main(void) { return 0; }'
    if [ $? -ne 0 ]; then
        bad "zero-regression no-layer build" "$(head -3 "$work/plain2/stderr" | tr '\n' ' ')"
    elif cmp -s "$work/plain/c.layer" "$work/plain2/out/main.c" \
         && cmp -s "$work/plain/cc.layer" "$work/plain2/stdout"; then
        ok "D3: an unused mapping leaves C + cc byte-identical"
    else
        bad "D3 zero regression" "the unused layer changed the product"
    fi
fi
# --emit-map: an unused mapping has no row; an activated one does.
build "$work/mapoff" "$layer" 'int main(void) { return 0; }'
( cd "$work/mapoff" && CT_CORE_DIR="$layer" "$CT" build --emit-c --emit-map "$work/mapoff/m.json" \
    -o out main.ct ) >/dev/null 2>&1
build "$work/mapon" "$layer" 'int main(void) { return "abc".clen(); }'
( cd "$work/mapon" && CT_CORE_DIR="$layer" "$CT" build --emit-c --emit-map "$work/mapon/m.json" \
    -o out main.ct ) >/dev/null 2>&1
if ! grep -q '"CharStr"' "$work/mapoff/m.json" 2>/dev/null \
   && grep -q '"CharStr"' "$work/mapon/m.json" 2>/dev/null; then
    ok "D3: --emit-map lists the mapping only after activation"
else
    bad "--emit-map activation" "off=$(grep -c CharStr "$work/mapoff/m.json" 2>/dev/null) on=$(grep -c CharStr "$work/mapon/m.json" 2>/dev/null)"
fi

# ---- S1: compile mode keeps eight slots (U4) -----------------------------
mkdir -p "$work/cm"
printf 'int main(void) { return "abc".clen(); }\n' >"$work/cm/main.ct"
( cd "$work/cm" && CT_CORE_DIR="$layer" "$CT" compile main.ct -o out.c ) \
    >"$work/cm/out" 2>"$work/cm/err"
if [ $? -eq 0 ]; then
    bad "U4 compile mode" "compile mode resolved a char* mapping (the slot must stay 8)"
elif has "$work/cm/err" "no method 'clen' for type 'char *'"; then
    ok "U4: compile mode keeps eight slots (no method for char *)"
else
    bad "U4 compile diagnostic" "$(head -2 "$work/cm/err" | tr '\n' ' ')"
fi

# ---- S1: --freestanding loads no layer -----------------------------------
# LANG-32 / D-035 D6.2 refines the *literal receiver* case: the literal's
# second candidate is the compile-time `Str` view, so `"abc".clen()` reports
# D035-6's second line. A `char *` variable keeps D036-6 unchanged, so both
# texts stay pinned here (D-035 splits by receiver shape, it does not retire
# D036-6).
build "$work/fs6" "$layer" 'int main(void) { return "abc".clen(); }' --freestanding
if [ $? -eq 0 ]; then
    bad "D036-6" "a freestanding literal receiver was accepted"
elif has "$work/fs6/stderr" "a string literal receiver needs the built-in 'Str' view; it is not available in a freestanding build"; then
    ok "D035-6 (2nd line): freestanding literal receiver names the missing Str view"
else
    bad "D035-6 text" "$(head -2 "$work/fs6/stderr" | tr '\n' ' ')"
fi
build "$work/fs6v" "$layer" 'int main(void) { char *p = "abc"; return p.clen(); }' --freestanding
if [ $? -eq 0 ]; then
    bad "D036-6" "a freestanding char* method was accepted"
elif has "$work/fs6v/stderr" "'clen' is not available on 'char *' in a freestanding build: the built-in layer is not loaded"; then
    ok "D036-6: freestanding char* variable names the missing layer"
else
    bad "D036-6 text" "$(head -2 "$work/fs6v/stderr" | tr '\n' ' ')"
fi
build "$work/fs3" "$layer" 'import core::CharStr;
int main(void) { return 0; }' --freestanding
if [ $? -eq 0 ]; then
    bad "D036-3" "a freestanding core:: import was accepted"
elif has "$work/fs3/stderr" "import 'core/CharStr' is not available in a freestanding build: the built-in layer is not loaded"; then
    ok "D036-3: freestanding core:: import is refused at the import line"
else
    bad "D036-3 text" "$(head -2 "$work/fs3/stderr" | tr '\n' ' ')"
fi

# ---- S2: the real layer (`lib/core/CharStr.m.ct` + `Str.shim.h`) ----------
real="$root/lib/core"
build_real() {
    bd=$1
    src=$2
    shift 2
    mkdir -p "$bd/out"
    printf '%s\n' "$src" >"$bd/main.ct"
    ( cd "$bd" && env -u CT_STD_DIR CT_CORE_DIR="$real" \
        "$CT" build --emit-c -o out "$@" main.ct ) \
        >"$bd/stdout" 2>"$bd/stderr"
}
if [ ! -f "$real/CharStr.m.ct" ] || [ ! -f "$real/Str.shim.h" ]; then
    bad "S2 layout" "lib/core/CharStr.m.ct or Str.shim.h is missing"
elif [ -e "$real/CharStr.shim.h" ]; then
    bad "S2 shim" "lib/core/CharStr.shim.h must not exist (D-036 D5.1)"
elif grep -q '^namespace core;' "$real/CharStr.m.ct" \
     && [ "$(grep -c -- ' -> ' "$real/CharStr.m.ct")" -eq 38 ] \
     && grep -q -- '-> ct_str_len(s)' "$real/CharStr.m.ct"; then
    ok "S2: CharStr lives in core with 38 bindings (data/printf split)"
else
    bad "S2 CharStr shape" "namespace / binding count / recipe prefix"
fi
if grep -rq 'std_str_' "$real" 2>/dev/null; then
    bad "S2 prefix" "lib/core still names std_str_"
else
    ok "S2: lib/core names no std_str_"
fi
build_real "$work/real1" 'int main(void){ if ("abc".length() != 3) return 1; if ("abc".len() != 3) return 2; if ("abc".find("bc") != 1) return 3; return 0; }'
if [ $? -ne 0 ]; then
    bad "S2 zero-import methods" "$(head -3 "$work/real1/stderr" | tr '\n' ' ')"
elif ! "$cc" -std=c99 -I "$real" -I "$work/real1/out" "$work/real1/out/main.c" \
        -o "$work/real1/a.out" 2>"$work/real1/cc.err"; then
    bad "S2 cc" "$(head -3 "$work/real1/cc.err" | tr '\n' ' ')"
else
    "$work/real1/a.out"; rc=$?
    if [ "$rc" -eq 0 ] && has "$work/real1/out/main.c" 'ct_str_len('; then
        ok "S2: zero import length/len/find resolve to ct_str_*"
    else
        bad "S2 zero-import run" "exit $rc"
    fi
fi
if [ -f "$work/real1/out/Str.shim.h" ]; then
    ok "S2: an activated built-in mapping copies the layer shim into the product"
else
    bad "S2 product shim" "Str.shim.h is not next to the generated C"
fi
build_real "$work/real2" 'import core::CharStr;
int main(void){ if ("abc".length() != 3) return 1; if ("abc".len() != 3) return 2; if ("abc".find("bc") != 1) return 3; return 0; }'
if [ $? -ne 0 ]; then
    bad "S2 core::CharStr" "$(head -3 "$work/real2/stderr" | tr '\n' ' ')"
elif same_product "$work/real1/out/main.c" "$work/real2/out/main.c"; then
    ok "S2: import core::CharStr is an idempotent spelling"
else
    bad "S2 idempotent" "the imported and zero-import products differ"
fi

# ---- S3: one C base, shared by Str / String / CharStr --------------------
if ! grep -q '#include "Str.shim.h"' "$real/Str.h.ct"; then
    bad "S3 Str base" "Str.h.ct does not include Str.shim.h"
elif ! grep -q 'fwrite(self->ptr, 1, (size_t)self->len, stdout)' "$real/Str.h.ct" \
     || ! grep -q "fputc('\\\\n', stdout)" "$real/Str.h.ct" \
     || ! grep -q 'a runtime string is not a format string' "$real/Str.h.ct" \
     || ! grep -q 'ct_str_find_n(self->ptr, self->len' "$real/Str.h.ct" \
     || ! grep -q 'ct_str_compare_n(a.ptr, a.len, b.ptr, b.len)' "$real/Str.h.ct"; then
    bad "S3 Str calls" "Str does not route data print/println/printf(suppressed) and find/compare through the base"
else
    ok "S3: Str includes and calls the shared ct_str_* base"
fi
build_real "$work/s3" 'int main(void)
{
    Str a = "a\x80";
    Str b = "b";
    Str s = "a\0b";
    if (str_compare(a, b) != -1) return 1;
    if (str_compare(b, a) != 1) return 2;
    if (str_compare(a, a) != 0) return 3;
    if ("a\0b".len() != 1) return 4;
    if (s.len() != 3) return 5;
    Str n = "bc";
    if (s.byte_index_of_from(n, 2) != -1) return 6;
    Str t = "abcabc";
    if (t.byte_index_of_from(n, 2) != 4) return 7;
    "a\0b".print();
    "x".println();
    s.print();
    s.println();
    return 0;
}'
if [ $? -ne 0 ]; then
    bad "S3 shared-base build" "$(head -3 "$work/s3/stderr" | tr '\n' ' ')"
elif ! "$cc" -std=c99 -I "$real" -I "$work/s3/out" "$work/s3/out"/*.c \
        -o "$work/s3/a.out" 2>"$work/s3/cc.err"; then
    bad "S3 shared-base cc" "$(head -3 "$work/s3/cc.err" | tr '\n' ' ')"
else
    "$work/s3/a.out" >"$work/s3/out.bin"; rc=$?
    printf 'ax\na\0ba\0b\n' >"$work/s3/want.bin"
    if [ "$rc" -ne 0 ]; then
        bad "S3 shared-base run" "exit $rc"
    elif ! cmp -s "$work/s3/want.bin" "$work/s3/out.bin"; then
        bad "S3 byte semantics" "Str data keeps the NUL; char* stops at it"
    elif has "$work/s3/out/main.c" 'fprintf(' \
         && grep -A20 '^static inline void ct_str_emit(' "$real/Str.shim.h" | grep -q 'vfprintf(stdout' \
         && grep -A20 '^static inline void ct_str_emit(' "$real/Str.shim.h" | grep -q 'fputc'; then
        ok "S3: one base; data keeps NUL; printf still has one vfprintf"
    else
        bad "S3 base definitions" "vfprintf/fputc are not in the ct_str_emit definition"
    fi
fi

# ---- D4.6: one `char *` row, no shadowed package shim (LANG-33 B1) --------
# The migration-period shape is std 0.20.0's `std::str::CharStr`: a package
# mapping whose host key and method set overlap the built-in `core` row. The
# package row stays registered (the qualified spelling below still selects it)
# but is shadowed: the unqualified surface and `--emit-map` skip it, and its
# prologue / `-I` root / shim copy disappear unless a qualified call used it.
# On the unfixed compiler this fixture lists two `char *` rows and copies
# CharStr.shim.h, which is exactly the failure this section pins.
pkg="$work/stdpkg"
mkdir -p "$pkg/std/str"
cat >"$pkg/std/str/CharStr.m.ct" <<'CT'
namespace std::str;
#include <string.h>

pub trait CharStr {
    int length();
}

map trait CharStr for type char * {
    length(s) -> pkg_str_len(s);
}
CT
cat >"$pkg/std/str/CharStr.shim.h" <<'C'
#include <string.h>
static inline int pkg_str_len(const char *s) { return s ? (int)strlen(s) : -1; }
C

build_pkg() {
    bd=$1
    src=$2
    shift 2
    mkdir -p "$bd/out"
    printf '%s\n' "$src" >"$bd/main.ct"
    ( cd "$bd" && env -u CT_STD_DIR CT_CORE_DIR="$real" \
        "$CT" build --emit-c --emit-map "$bd/m.json" -I "$pkg" -o out "$@" main.ct ) \
        >"$bd/stdout" 2>"$bd/stderr"
}

build_pkg "$work/d46" 'import std::str::CharStr;
int main(void) { return "abc".length(); }'
rc=$?
rows=$(grep -o '"host":"type","type":"char \*"' "$work/d46/m.json" 2>/dev/null | wc -l | tr -d ' ')
if [ "$rc" -ne 0 ]; then
    bad "D4.6 fixture build" "$(head -3 "$work/d46/stderr" | tr '\n' ' ')"
elif [ "$rows" -ne 1 ]; then
    bad "D4.6 --emit-map" "$rows 'char *' type-host row(s), want exactly 1 (shadowed std row leaked)"
elif grep -q 'std_str_CharStr' "$work/d46/m.json" 2>/dev/null; then
    bad "D4.6 --emit-map std row" "the shadowed std_str_CharStr row is still listed"
elif ! grep -q '"trait":"CharStr"' "$work/d46/m.json" 2>/dev/null; then
    bad "D4.6 --emit-map core row" "the core CharStr row is missing"
elif [ -e "$work/d46/out/CharStr.shim.h" ]; then
    bad "D4.6 product shim" "the product copied the shadowed package shim"
elif has "$work/d46/out/main.c" '"CharStr.shim.h"'; then
    bad "D4.6 product prologue" "the generated C still includes CharStr.shim.h"
elif has "$work/d46/stdout" "$pkg/std/str"; then
    bad "D4.6 cc root" "the cc line still carries the shadowed package root"
elif ! "$cc" -std=c99 -I "$work/d46/out" "$work/d46/out/main.c" \
        -o "$work/d46/a.out" 2>"$work/d46/cc.err"; then
    bad "D4.6 cc" "$(head -3 "$work/d46/cc.err" | tr '\n' ' ')"
else
    "$work/d46/a.out"; rc=$?
    if [ "$rc" -eq 3 ]; then
        ok "D4.6: --emit-map has exactly one core char* row; no std row, shim or root"
    else
        bad "D4.6 run" "exit $rc"
    fi
fi

# D4.4 escape hatch: the qualified spelling still selects the shadowed row, and
# the two shims coexist in one TU (D-036 D5.2). The `used` mark keeps the
# package shim and its root in the product.
build_pkg "$work/d46q" 'import std::str::CharStr;
int main(void)
{
    if (std::str::CharStr::length("abcd") != 4) return 1;
    return "abc".len();
}'
rc=$?
rows=$(grep -o '"host":"type","type":"char \*"' "$work/d46q/m.json" 2>/dev/null | wc -l | tr -d ' ')
if [ "$rc" -ne 0 ]; then
    bad "D4.4 qualified std call" "$(head -3 "$work/d46q/stderr" | tr '\n' ' ')"
elif ! has "$work/d46q/out/main.c" 'pkg_str_len('; then
    bad "D4.4 qualified recipe" "the qualified call did not use the package recipe"
elif ! has "$work/d46q/out/main.c" 'ct_str_len('; then
    bad "D4.4 core recipe" "the unqualified call did not use the core recipe"
elif [ ! -f "$work/d46q/out/CharStr.shim.h" ]; then
    bad "D4.4 used shim" "a qualified call must keep the package shim in the product"
elif ! has "$work/d46q/stdout" "$pkg/std/str"; then
    bad "D4.4 used root" "a qualified call must keep the package -I root"
elif [ "$rows" -ne 1 ] || grep -q 'std_str_CharStr' "$work/d46q/m.json" 2>/dev/null; then
    bad "D4.6 qualified map JSON" "$rows core row(s); the shadowed std row must stay out"
elif ! "$cc" -std=c99 -I "$work/d46q/out" "$work/d46q/out/main.c" \
        -o "$work/d46q/a.out" 2>"$work/d46q/cc.err"; then
    bad "D4.4 cc" "$(head -3 "$work/d46q/cc.err" | tr '\n' ' ')"
else
    "$work/d46q/a.out"; rc=$?
    if [ "$rc" -eq 3 ]; then
        ok "D4.4/D4.6: qualified std spelling still selects the shadowed row"
    else
        bad "D4.4 run" "exit $rc"
    fi
fi

# ---- S7: LANG-54 slice/compare map to the existing C base ----------------
build_real "$work/s7" 'int main(void)
{
    char buf[32];
    char *s = "hello";
    if (s.slice(1, 3, buf, 32) != 0) return 1;
    if (buf[0] != 101 || buf[1] != 108 || buf[2] != 0) return 2;
    if (s.slice(4, 2, buf, 32) != -1) return 3;
    if (s.slice(0, 9, buf, 32) != -1) return 4;
    if ("abc".compare("abd") != -1) return 5;
    if ("abc".compare("abc") != 0) return 6;
    if ("abd".compare("abc") != 1) return 7;
    return 0;
}'
if [ $? -ne 0 ]; then
    bad "S7 LANG-54 build" "$(head -3 "$work/s7/stderr" | tr '\n' ' ')"
elif ! "$cc" -std=c99 -I "$real" -I "$work/s7/out" "$work/s7/out/main.c" \
        -o "$work/s7/a.out" 2>"$work/s7/cc.err"; then
    bad "S7 LANG-54 cc" "$(head -3 "$work/s7/cc.err" | tr '\n' ' ')"
else
    "$work/s7/a.out"; rc=$?
    if [ "$rc" -eq 0 ] && has "$work/s7/out/main.c" 'ct_str_slice_copy(' \
            && has "$work/s7/out/main.c" 'ct_str_compare_cstr('; then
        ok "S7: LANG-54 slice/compare map to ct_str_slice_copy/ct_str_compare_cstr"
    else
        bad "S7 LANG-54 run" "exit $rc or wrong C mapping"
    fi
fi

[ "$fail" -eq 0 ] && echo "lang33_charstr: OK"
exit "$fail"
