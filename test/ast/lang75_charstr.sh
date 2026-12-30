#!/usr/bin/env bash
# LANG-75: CharStr const host + MutableCharStr split + type-class field
# materialisation.
#
# A1: a single-host type class is legal as a struct field and lowers to its
#     host spelling (`const char *text;`), C ABI unchanged.
# A3: CharStr's three write methods live in MutableCharStr (`char *` host) with
#     the `mut` marker; const/literal receivers are a build warning and a
#     hard error under `ct check`.
# A4: a multi-host type class is a fixed hard error in a field position.
# A5: find_byte returns `const char *`.
#
# Usage: bash test/ast/lang75_charstr.sh <ct-ast>
set -u
CT=${1:?usage: lang75_charstr.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
core="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang75.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang75: $1${2:+: $2}" >&2; }

# ---------------------------------------------------------------- A1 field --
p="$tmp/a1"
mkdir -p "$p/out"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

struct Node {
    CharStr text;
};

int main(void)
{
    struct Node n;
    n.text = "hello";
    printf("%d\n", n.text.len());
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build --emit-c -o out main.ct ) >"$tmp/a1.log" 2>&1; then
    ok "A1: a CharStr field is accepted"
    if grep -q "const char \* text;" "$p/out/main.c" \
       && ! grep -Eq "struct CharStr|CharStr_iface|CharStr_vtbl" "$p/out/main.c"; then
        ok "A1: the field emits the const char * host spelling"
    else
        bad "A1 emitted shape" "$(grep -n "text" "$p/out/main.c" | head -2 | tr '\n' ' ')"
    fi
    if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build -o a.out main.ct ) >"$tmp/a1run.log" 2>&1 \
       && [ "$("$p/a.out")" = "5" ]; then
        ok "A1: the field value runs through the CharStr mapping"
    else
        bad "A1 run" "$(head -3 "$tmp/a1run.log" | tr '\n' ' ')"
    fi
else
    bad "A1 field build" "$(head -3 "$tmp/a1.log" | tr '\n' ' ')"
fi

# ------------------------------------------------------ A3 mutable methods --
p="$tmp/a3"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

int main(void)
{
    char buf[8];
    char *p = buf;
    if (p.fill(65, 3, 8) != 0) return 1;
    if (buf[0] != 'A' || buf[2] != 'A') return 2;
    if (p.copy_from("abc", 3, 8) != 0) return 3;
    if (buf[0] != 'a' || buf[2] != 'c') return 4;
    if (p.move_from("de", 2, 8) != 0) return 5;
    if (buf[0] != 'd' || buf[1] != 'e') return 6;
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build -o a3.bin main.ct ) >"$tmp/a3.log" 2>&1 \
   && "$p/a3.bin"; then
    ok "A3: MutableCharStr methods work on a char * buffer"
else
    bad "A3 mutable methods" "$(head -3 "$tmp/a3.log" | tr '\n' ' ')"
fi
if grep -Eq 'pub trait MutableCharStr' "$core/CharStr.m.ct" \
   && grep -Eq 'map trait MutableCharStr for type char \*' "$core/CharStr.m.ct" \
   && grep -Eq 'map trait CharStr for type const char \*' "$core/CharStr.m.ct" \
   && grep -Eq 'int fill\(int c, int n, int cap\) mut;' "$core/CharStr.m.ct" \
   && grep -Eq 'int copy_from\(const char \*src, int n, int cap\) mut;' "$core/CharStr.m.ct" \
   && grep -Eq 'int move_from\(const char \*src, int n, int cap\) mut;' "$core/CharStr.m.ct"; then
    ok "A3: CharStr is const-host and the three mut methods moved to MutableCharStr"
else
    bad "A3 trait split" "CharStr.m.ct shape does not match the const/MutableCharStr split"
fi

# A3: a const variable receiver is a build warning and a hard `ct check` error.
p="$tmp/a3c"
mkdir -p "$p/out"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

int main(void)
{
    CharStr cs = "abc";
    cs.fill('a', 1, 4);
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build --emit-c -o out main.ct ) >"$tmp/a3cb.log" 2>&1 \
   && grep -q "writes its receiver, but the receiver is a top-level const value" "$tmp/a3cb.log"; then
    ok "A3: build warns when a const receiver calls a mut method"
else
    bad "A3 const build warning" "$(head -3 "$tmp/a3cb.log" | tr '\n' ' ')"
fi
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" check main.ct ) >"$tmp/a3cc.log" 2>&1; then
    bad "A3 const check" "expected a non-zero exit"
elif grep -q "error: 'fill' writes its receiver, but the receiver is a top-level const value" "$tmp/a3cc.log"; then
    ok "A3: ct check makes a const receiver mut call a hard error"
else
    bad "A3 const check diagnostic" "$(head -3 "$tmp/a3cc.log" | tr '\n' ' ')"
fi

# A3: a literal receiver is a hard `ct check` error.
p="$tmp/a3l"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

int main(void)
{
    "abc".fill('a', 1, 4);
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" check main.ct ) >"$tmp/a3lc.log" 2>&1; then
    bad "A3 literal check" "expected a non-zero exit"
elif grep -q "error: 'fill' writes its receiver, but the receiver is a literal" "$tmp/a3lc.log"; then
    ok "A3: ct check makes a literal receiver mut call a hard error"
else
    bad "A3 literal check diagnostic" "$(head -3 "$tmp/a3lc.log" | tr '\n' ' ')"
fi

# --------------------------------------------------- A4 multi-host field --
p="$tmp/a4"
mkdir -p "$p/alt" "$p/out"
cat >"$p/alt/dual.m.ct" <<'CT'
#include <string.h>

namespace alt;

pub trait Dual {
    int d();
}

map trait Dual for type int * {
    d(s) -> strlen((char *)s);
}

map trait Dual for type long * {
    d(s) -> strlen((char *)s);
}
CT
cat >"$p/main.ct" <<'CT'
import alt::dual;
import alt::dual::Dual;

struct Holder {
    Dual value;
};

int main(void) { return 0; }
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build --emit-c -o out main.ct ) >"$tmp/a4.log" 2>&1; then
    bad "A4 multi-host field" "expected a non-zero exit"
elif grep -q "more than one host type" "$tmp/a4.log"; then
    ok "A4: a multi-host type class field is a fixed hard error"
else
    bad "A4 diagnostic" "$(head -3 "$tmp/a4.log" | tr '\n' ' ')"
fi

# -------------------------------------------------------- A5 find_byte const --
p="$tmp/a5"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

int main(void)
{
    CharStr s = "abc";
    const char *p = s.find_byte('b', 3);
    if (p == 0) return 1;
    if (*p != 'b') return 2;
    if (s.find_byte('z', 3) != 0) return 3;
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build -o a5.bin main.ct ) >"$tmp/a5.log" 2>&1 \
   && "$p/a5.bin"; then
    ok "A5: find_byte returns a const pointer and addresses the byte"
else
    bad "A5 find_byte run" "$(head -3 "$tmp/a5.log" | tr '\n' ' ')"
fi
if grep -Eq 'const char \*find_byte\(int c, int n\);' "$core/CharStr.m.ct" \
   && grep -Eq 'static const char \*ct_str_find_byte\(' "$core/Str.shim.h" \
   && grep -Eq 'static inline const char \*ct_str_find_byte\(' "$core/Str.shim.h"; then
    ok "A5: find_byte is const in the trait and the shared C base"
else
    bad "A5 find_byte const shape" "CharStr.m.ct / Str.shim.h still returns char *"
fi

echo "lang75_charstr: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
