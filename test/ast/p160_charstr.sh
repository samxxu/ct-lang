#!/usr/bin/env bash
# v1-PH-6 S3/S4 probe: `CharStr` (and every static mapping trait) as a type
# class, per D-058/D-059.
#
# Only a local declaration with an initializer is materialised: the host type
# is inferred from the initializer (a single type host is the fallback), the
# declaration carries the host's C spelling, and no `CharStr` struct / iface /
# vtable reaches the generated C. Every other position (no initializer,
# parameter, return, container element) keeps a fixed diagnostic.
#
# Usage: bash test/ast/p160_charstr.sh <ct-ast>
set -u
CT=${1:?usage: p160_charstr.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
core="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/p160char.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL p160charstr: $1${2:+: $2}" >&2; }

emit() { ( cd "$1" && CT_CORE_DIR="$core" "$CT" build --emit-c -o "$2" "$3" ); }
run()  { ( cd "$1" && CT_CORE_DIR="$core" "$CT" build -o "$2" "$3" ); }

# ------------------------------------------------------- S3: local inference --
p="$tmp/infer"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

int main(void)
{
    CharStr cs = "some char";
    CharStr z = "";
    printf("%d %d\n", cs.len(), z.len());
    return 0;
}
CT
rm -rf "$p/out"
mkdir -p "$p/out"
if emit "$p" out main.ct >"$tmp/infer.log" 2>&1; then
    ok "S3: a CharStr local with an initializer is accepted"
    if grep -q "char \* cs = \"some char\"" "$p/out/main.c" \
       && ! grep -Eq "struct CharStr|CharStr_iface|CharStr_vtbl|CharStr \*" "$p/out/main.c"; then
        ok "S3: the emitted C is the host type (char *), no struct / iface / vtable"
    else
        bad "S3 emitted shape" "$(grep -n "cs" "$p/out/main.c" | head -2 | tr '\n' ' ')"
    fi
else
    bad "S3 build" "$(head -3 "$tmp/infer.log" | tr '\n' ' ')"
fi
if run "$p" "$tmp/infer.bin" main.ct >"$tmp/infer2.log" 2>&1 \
   && [ "$("$tmp/infer.bin")" = "9 0" ]; then
    ok "S3: the inferred local runs and its methods map to the char * host"
else
    bad "S3 run" "$(head -3 "$tmp/infer2.log" | tr '\n' ' ')"
fi

# `CharStr cs;` cannot infer a host: fixed diagnostic.
p="$tmp/noinit"
mkdir -p "$p"
printf 'import core::CharStr;\n\nint main(void) { CharStr cs; return 0; }\n' >"$p/main.ct"
if emit "$p" "$tmp/noinit.out" main.ct >"$tmp/noinit.log" 2>&1; then
    bad "S3 no initializer" "expected a non-zero exit"
elif grep -q "needs an initializer to infer its host type" "$tmp/noinit.log"; then
    ok "S3: an uninitialized CharStr local is a fixed diagnostic"
else
    bad "S3 no initializer diagnostic" "$(head -2 "$tmp/noinit.log" | tr '\n' ' ')"
fi

# an initializer that does not fit the inferred host is refused.
p="$tmp/badinit"
mkdir -p "$p"
printf 'import core::CharStr;\n\nint main(void) { CharStr cs = 1; return 0; }\n' >"$p/main.ct"
if emit "$p" "$tmp/badinit.out" main.ct >"$tmp/badinit.log" 2>&1; then
    bad "S3 bad initializer" "expected a non-zero exit"
elif grep -qi "initializer" "$tmp/badinit.log"; then
    ok "S3: an initializer incompatible with the host is refused"
else
    bad "S3 bad initializer diagnostic" "$(head -2 "$tmp/badinit.log" | tr '\n' ' ')"
fi

# the alias form works with the local inference (LANG-59 + LANG-60).
p="$tmp/alias"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr as cs;

int main(void)
{
    cs s = "x";
    printf("%d\n", s.len());
    return 0;
}
CT
if run "$p" "$tmp/alias.bin" main.ct >"$tmp/alias.log" 2>&1 \
   && [ "$("$tmp/alias.bin")" = "1" ]; then
    ok "S3: an aliased type class infers the same host"
else
    bad "S3 alias" "$(head -3 "$tmp/alias.log" | tr '\n' ' ')"
fi

# --------------------------------------------------- S4: a second host +边界 --
# Any static mapping trait is a type class, not just CharStr: a synthetic unit
# binds W16 to `unsigned short *` and the same declaration infers that host.
p="$tmp/second"
mkdir -p "$p/alt"
cat >"$p/alt/w16.m.ct" <<'CT'
#include <string.h>

namespace alt;

pub trait W16 {
    int wlen();
}

map trait W16 for type unsigned short * {
    wlen(s) -> strlen((char *)s);
}
CT
cat >"$p/main.ct" <<'CT'
import alt::w16;
import alt::w16::W16;

int main(void)
{
    unsigned short *p = (unsigned short *)0;
    W16 w = p;
    printf("%d\n", w.wlen());
    return 0;
}
CT
rm -rf "$p/out"
mkdir -p "$p/out"
if emit "$p" out main.ct >"$tmp/second.log" 2>&1 \
   && grep -q "unsigned short \* w = p" "$p/out/main.c"; then
    ok "S4: a second static mapping trait infers its own host"
else
    bad "S4 second host" "$(head -3 "$tmp/second.log" | tr '\n' ' ')"
fi

# parameters, returns and container elements are not materialised in v1.
for shape in param ret vec; do
    p="$tmp/$shape"
    mkdir -p "$p"
    case "$shape" in
        param) printf 'import core::CharStr;\n\nint f(CharStr s) { return s.len(); }\nint main(void) { return 0; }\n' >"$p/main.ct" ;;
        ret)   printf 'import core::CharStr;\n\nCharStr f(void) { return "x"; }\nint main(void) { return 0; }\n' >"$p/main.ct" ;;
        vec)   printf 'import core::CharStr;\nimport core::Vec;\n\nint main(void) { Vec<CharStr> v = Vec<CharStr>::new(); return 0; }\n' >"$p/main.ct" ;;
    esac
    if emit "$p" "$tmp/$shape.out" main.ct >"$tmp/$shape.log" 2>&1; then
        bad "S4 $shape" "expected a non-zero exit"
    elif grep -q "a static trait has no interface value" "$tmp/$shape.log"; then
        ok "S4: $shape keeps the fixed 'static trait is not a type' diagnostic"
    else
        bad "S4 $shape diagnostic" "$(head -2 "$tmp/$shape.log" | tr '\n' ' ')"
    fi
done

# the C ABI sees only the host: no `CharStr` spelling in any product.
p="$tmp/abi"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr;

int main(void)
{
    CharStr cs = "abc";
    char *p = cs;
    printf("%d\n", cs.len());
    return p[0] == 'a' ? 0 : 1;
}
CT
rm -rf "$p/out"
mkdir -p "$p/out"
if emit "$p" out main.ct >"$tmp/abi.log" 2>&1 \
   && ! grep -q "CharStr" "$p/out/main.c" "$p/out/main.h" 2>/dev/null \
   && run "$p" "$tmp/abi.bin" main.ct >/dev/null 2>&1 \
   && "$tmp/abi.bin" >/dev/null 2>&1; then
    ok "S4: the C ABI carries no CharStr spelling; char * interop is unchanged"
else
    bad "S4 ABI" "$(head -3 "$tmp/abi.log" | tr '\n' ' ')"
fi

# SH-166: a capped write must refuse an over-long request, never truncate
# silently and never write past the caller's capacity. `fill`/`copy_from`/
# `move_from` grew a `cap` parameter for this; the assertion is on BOTH the
# return value and the bytes actually written.
p="$tmp/cap"; mkdir -p "$p"
cat >"$p/main.ct" <<'CTEOF'
import core::CharStr;
int main(void)
{
    char buf[4];
    char *p = buf;
    int rc;
    buf[0] = 'z'; buf[1] = 'z'; buf[2] = 'z'; buf[3] = 'z';
    rc = p.fill(65, 64, 4);          /* 64 bytes into a 4-byte buffer */
    printf("over=%d untouched=%c\n", rc, buf[0]);
    rc = p.fill(65, 4, 4);           /* exactly the capacity: allowed */
    printf("exact=%d first=%c\n", rc, buf[0]);
    rc = p.copy_from("abcdefgh", 8, 4);
    printf("copy_over=%d\n", rc);
    return 0;
}
CTEOF
if run "$p" "$tmp/cap.bin" main.ct >"$tmp/cap.log" 2>&1 \
   && "$tmp/cap.bin" >"$tmp/cap.out" 2>&1 \
   && grep -q '^over=-1 untouched=z$' "$tmp/cap.out" \
   && grep -q '^exact=0 first=A$' "$tmp/cap.out" \
   && grep -q '^copy_over=-1$' "$tmp/cap.out"; then
    ok "SH-166: an over-long capped write returns -1 and leaves the buffer alone"
else
    bad "SH-166 capped write" "$(cat "$tmp/cap.log" "$tmp/cap.out" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

# SH-165: a RUNTIME receiver of `.printf` is data, never a format string.
# Before the fix this printed leaked addresses for "%p%p"; the assertion is that
# the bytes come out literally AND nothing that looks like an address appears.
p="$tmp/fmt"; mkdir -p "$p"
cat >"$p/main.ct" <<'CTEOF'
import core::Str;
int main(void)
{
    Str s = Str::from_char_str("leak=%p%p%p");
    s.printf();
    "literal=%d\n".printf(7);
    return 0;
}
CTEOF
if run "$p" "$tmp/fmt.bin" main.ct >"$tmp/fmt.log" 2>&1 \
   && "$tmp/fmt.bin" >"$tmp/fmt.out" 2>"$tmp/fmt.err"; then
    if grep -qE '0x[0-9a-f]{6,}' "$tmp/fmt.out" "$tmp/fmt.err"; then
        bad "SH-165 runtime printf" "an address-shaped token was emitted: $(head -2 "$tmp/fmt.out" | tr '\n' ' ')"
    elif ! grep -qF 'leak=%p%p%p' "$tmp/fmt.out"; then
        bad "SH-165 runtime printf" "the receiver was not echoed literally: $(head -2 "$tmp/fmt.out" | tr '\n' ' ')"
    elif ! grep -qF 'literal=7' "$tmp/fmt.out"; then
        bad "SH-165 runtime printf" "a literal receiver stopped formatting: $(head -2 "$tmp/fmt.out" | tr '\n' ' ')"
    else
        ok "SH-165: a runtime .printf receiver is data (no leak); a literal still formats"
    fi
else
    bad "SH-165 runtime printf" "$(cat "$tmp/fmt.log" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

echo "p160charstr: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
