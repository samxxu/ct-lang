#!/usr/bin/env bash
# D-036 / LANG-33: the built-in layer's own mapping unit (`CharStr`).
#
# S1 (compiler): a synthetic layer carries a `CharStr.m.ct`; the build-mode
# layer table loads it in slot 8, `import core::CharStr` is idempotent, a
# package mapping of the same host/method loses to the layer without an
# ambiguity error, the mapping is invisible until a consumer resolves a
# binding, and `--freestanding` loads no layer and gives D036-3 / D036-6.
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
hasnt() { ! grep -Fq -- "$2" "$1"; }

# ---- S1: zero-import auto-load (B1) ---------------------------------------
build "$work/b1" "$layer" 'int main(void) { return "abc".clen(); }'
if [ $? -ne 0 ]; then
    bad "B1 zero-import build" "$(head -3 "$work/b1/stderr" | tr '\n' ' ')"
elif has "$work/b1/out/main.c" 'ct_str_clen(' \
     && has "$work/b1/out/main.c" '"CharStr.shim.h"' \
     && has "$work/b1/stdout" "-I $layer"; then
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
elif cmp -s "$work/b1/out/main.c" "$work/b2/out/main.c"; then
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
build "$work/fs6" "$layer" 'int main(void) { return "abc".clen(); }' --freestanding
if [ $? -eq 0 ]; then
    bad "D036-6" "a freestanding char* method was accepted"
elif has "$work/fs6/stderr" "'clen' is not available on 'char *' in a freestanding build: the built-in layer is not loaded"; then
    ok "D036-6: freestanding char* method names the missing layer"
else
    bad "D036-6 text" "$(head -2 "$work/fs6/stderr" | tr '\n' ' ')"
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
     && [ "$(grep -c -- ' -> ' "$real/CharStr.m.ct")" -eq 34 ] \
     && grep -q -- '-> ct_str_len(s)' "$real/CharStr.m.ct"; then
    ok "S2: CharStr lives in core with 34 bindings over ct_str_*"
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
build_real "$work/real2" 'import core::CharStr;
int main(void){ if ("abc".length() != 3) return 1; if ("abc".len() != 3) return 2; if ("abc".find("bc") != 1) return 3; return 0; }'
if [ $? -ne 0 ]; then
    bad "S2 core::CharStr" "$(head -3 "$work/real2/stderr" | tr '\n' ' ')"
elif cmp -s "$work/real1/out/main.c" "$work/real2/out/main.c"; then
    ok "S2: import core::CharStr is an idempotent spelling"
else
    bad "S2 idempotent" "the imported and zero-import products differ"
fi

[ "$fail" -eq 0 ] && echo "lang33_charstr: OK"
exit "$fail"
