#!/usr/bin/env bash
# LANG-77 / LANG-71: explicit `unsafe` call boundary (M3).
#
# Usage: bash test/ast/lang71_unsafe.sh <ct-ast>
# Parts: U1 mapping calls, U2 unsafe functions/methods, U3 pointer casts,
# strict hard errors stay hard, allow units are implicit unsafe, the context
# keyword, transparent regions (declarations survive, empty/nested), and the
# brace-less S1b hard error for if / else / for / while / do / loop.
set -u
CT=${1:?usage: lang71_unsafe.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
CC=${CC:-cc}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
core="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang71u.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang71: $1${2:+: $2}" >&2; }

# compile_strict <file> [extra args...] -> $tmp/out.c and $tmp/out.log
compile_strict() {
    f=$1; shift
    ( cd "$root" && "$CT" compile --c-boundary=strict "$@" "$f" -o "$tmp/out.c" ) >"$tmp/out.log" 2>&1
}

# --- N1: U1 mapping call ----------------------------------------------------
mkdir -p "$tmp/u1"
cat >"$tmp/u1/ct.pkg" <<'PKG'
name = u1
c-boundary = strict
PKG
mkdir -p "$tmp/u1/out"
cat >"$tmp/u1/main.ct" <<'CT'
import core::CharStr;
int f(char *p)
{
    return p.len();
}
int main(void) { return f("abc"); }
CT
if ( cd "$tmp/u1" && CT_CORE_DIR="$core" "$CT" build --emit-c -o out main.ct ) >"$tmp/u1w.log" 2>&1; then
    if grep -qF "a call to the C mapping 'len' must be inside an unsafe block or an unsafe function" "$tmp/u1w.log" \
       && grep -qF "warning:" "$tmp/u1w.log"; then
        ok "U1: mapping call warns by default"
    else
        bad "U1 warning" "$(head -3 "$tmp/u1w.log" | tr '\n' ' ')"
    fi
else
    bad "U1 warning build" "$(head -4 "$tmp/u1w.log" | tr '\n' ' ')"
fi
if ( cd "$tmp/u1" && CT_CORE_DIR="$core" "$CT" build --emit-c --unsafe-level=error -o out main.ct ) >"$tmp/u1e.log" 2>&1; then
    bad "U1 error level" "exit 0"
elif grep -qF "error: a call to the C mapping 'len' must be inside an unsafe block or an unsafe function" "$tmp/u1e.log"; then
    ok "U1: --unsafe-level=error is a hard error"
else
    bad "U1 error text" "$(head -3 "$tmp/u1e.log" | tr '\n' ' ')"
fi
cat >"$tmp/u1/main.ct" <<'CT'
import core::CharStr;
int f(char *p)
{
    unsafe {
        int n = p.len();
        return n;
    }
}
int main(void) { return f("abc") - 3; }
CT
if ( cd "$tmp/u1" && CT_CORE_DIR="$core" "$CT" build --emit-c --unsafe-level=error -o out main.ct ) >"$tmp/u1ok.log" 2>&1; then
    ok "U1: unsafe block turns the mapping call green"
else
    bad "U1 green" "$(head -4 "$tmp/u1ok.log" | tr '\n' ' ')"
fi
# a declaration inside the transparent region survives it
cat >"$tmp/u1/main.ct" <<'CT'
int main(void)
{
    int a = 0;
    unsafe {
        int b = 5;
        a = b;
    }
    return a - 5;
}
CT
if ( cd "$tmp/u1" && CT_CORE_DIR="$core" "$CT" build --unsafe-level=error -o u1bin main.ct ) >"$tmp/u1run.log" 2>&1 \
   && "$tmp/u1/u1bin"; then
    ok "S1: unsafe region is transparent (declaration visible after it)"
else
    bad "S1 transparent region" "$(head -4 "$tmp/u1run.log" | tr '\n' ' ')"
fi

# --- N3: U2 unsafe function / method ---------------------------------------
cat >"$tmp/u2.ct" <<'CT'
unsafe int danger(int x) { return x + 1; }
struct S { int v; }
methods S {
    unsafe static int make(int x) { return x + 2; }
}
int safe(int x) { return danger(x); }
int f(void *p)
{
    struct S *s = (struct S *)p;
    struct S *z = (struct S *)0;
    return danger(1) + S::make(2) + s->v + z->v;
}
unsafe int worker(void *p)
{
    struct S *s = (struct S *)p;
    return danger(s->v) + S::make(3);
}
int main(void) { return safe(1); }
CT
if compile_strict "$tmp/u2.ct"; then
    log=$tmp/out.log
    if grep -qF "warning: a call to the unsafe function 'danger' must be inside an unsafe block or an unsafe function" "$log" \
       && grep -qF "warning: a call to the unsafe function 'make' must be inside an unsafe block or an unsafe function" "$log" \
       && grep -qF "warning: a cast from 'void *' to 'struct S *' must be inside an unsafe block or an unsafe function" "$log" \
       && [ "$(grep -c "must be inside an unsafe block" "$log")" -eq 4 ]; then
        ok "U2/U3: unsafe function, static method and void* cast warn; 0 literal / unsafe fn body are clean"
    else
        bad "U2/U3 warnings" "$(grep -E 'warning:|error:' "$log" | head -6 | tr '\n' ' ')"
    fi
else
    bad "U2/U3 compile" "$(head -4 "$tmp/out.log" | tr '\n' ' ')"
fi
if compile_strict "$tmp/u2.ct" --unsafe-level=error >/dev/null 2>&1; then
    bad "U2/U3 error mode" "exit 0"
elif grep -qF "error: a call to the unsafe function 'danger'" "$tmp/out.log"; then
    ok "U2: --unsafe-level=error rejects the safe caller"
else
    bad "U2 error text" "$(grep -m2 -E 'warning:|error:' "$tmp/out.log" | tr '\n' ' ')"
fi
# N4b: literal 0 / 0L / 0x0 and T* -> void* are safe
cat >"$tmp/u3ok.ct" <<'CT'
struct S { int v; }
int f(int n)
{
    struct S *a = (struct S *)0;
    struct S *e = (struct S *)n;
    long *lp = (long *)n;
    void *v = (void *)a;
    return a == 0 && e == 0 && lp == 0 && v == 0 ? 0 : 1;
}
int main(void) { return f(0); }
CT
if compile_strict "$tmp/u3ok.ct"; then
    if grep -qF "warning: a cast from 'int' to 'struct S *'" "$tmp/out.log" \
       && grep -qF "warning: a cast from 'int' to 'long *'" "$tmp/out.log" \
       && ! grep -qF "cast from 'void *' to 'struct S *'" "$tmp/out.log" \
       && [ "$(grep -c 'must be inside an unsafe block' "$tmp/out.log")" -eq 2 ]; then
        ok "U3: integer casts warn; literal 0/0L/0x0 and T*->void* stay clean"
    else
        bad "U3 exemptions" "$(grep -E 'warning:|error:' "$tmp/out.log" | head -6 | tr '\n' ' ')"
    fi
else
    bad "U3 compile" "$(head -4 "$tmp/out.log" | tr '\n' ' ')"
fi
# N4b alone: only literal zero casts, must be clean in error mode
cat >"$tmp/u3zero.ct" <<'CT'
struct S { int v; }
int main(void)
{
    struct S *a = (struct S *)0;
    struct S *b = (struct S *)0L;
    struct S *c = (struct S *)0x0;
    return a == 0 && b == 0 && c == 0 ? 0 : 1;
}
CT
if compile_strict "$tmp/u3zero.ct" --unsafe-level=error; then
    ok "N4b: literal 0 / 0L / 0x0 are the null pointer constant (0 diagnostics)"
else
    bad "N4b zero literal" "$(head -3 "$tmp/out.log" | tr '\n' ' ')"
fi
# N5: allow unit is implicit unsafe for U1/U2/U3
cat >"$tmp/allow.ct" <<'CT'
unsafe int danger(int x) { return x + 1; }
struct S { int v; }
int main(void)
{
    void *p = (void *)0;
    struct S *s = (struct S *)p;
    return danger(1) + s->v;
}
CT
if ( cd "$root" && "$CT" compile --c-boundary=allow --unsafe-level=error "$tmp/allow.ct" -o "$tmp/allow.c" ) >"$tmp/allow.log" 2>&1; then
    ok "N5: allow unit needs no unsafe markers"
else
    bad "N5 allow unit" "$(head -3 "$tmp/allow.log" | tr '\n' ' ')"
fi
# N6: strict hard errors are not exempted by unsafe
cat >"$tmp/hard.ct" <<'CT'
int main(void)
{
    unsafe {
        void *p = malloc(4);
        return p != 0;
    }
}
CT
if compile_strict "$tmp/hard.ct" --unsafe-level=error >/dev/null 2>&1; then
    bad "N6 strict hard error" "malloc accepted inside unsafe"
elif grep -qF "a strict C boundary forbids a call to undeclared function 'malloc'" "$tmp/out.log"; then
    ok "N6: strict malloc hard error is not exempted by unsafe"
else
    bad "N6 hard error text" "$(head -3 "$tmp/out.log" | tr '\n' ' ')"
fi
# N7: context keyword
cat >"$tmp/kw.ct" <<'CT'
struct S { int unsafe; }
int unsafe(int x) { return x + 1; }
int main(void)
{
    int unsafe = 3;
    struct S s;
    s.unsafe = unsafe(unsafe);
    return s.unsafe - 4;
}
CT
if compile_strict "$tmp/kw.ct" --unsafe-level=error; then
    ok "N7: unsafe stays an ordinary identifier outside its two positions"
else
    bad "N7 context keyword" "$(head -3 "$tmp/out.log" | tr '\n' ' ')"
fi
# S1: empty / nested regions; S1b braceless errors for all six parents
cat >"$tmp/regions.ct" <<'CT'
int main(void)
{
    unsafe { }
    unsafe { unsafe { } }
    return 0;
}
CT
if compile_strict "$tmp/regions.ct" --unsafe-level=error; then
    ok "S1: empty and nested unsafe regions are legal"
else
    bad "S1 empty/nested" "$(head -3 "$tmp/out.log" | tr '\n' ' ')"
fi
for kw in if else for while do loop; do
    case $kw in
        if)   code='if (c) unsafe { c = 1; }';;
        else) code='if (c) { c = 1; } else unsafe { c = 2; }';;
        for)  code='for (i = 0; i < 1; i++) unsafe { c = 1; }';;
        while) code='while (c) unsafe { c = 0; }';;
        do)   code='do unsafe { c = 0; } while (c);';;
        loop) code='loop(1) unsafe { c = 1; }';;
    esac
    cat >"$tmp/brace_$kw.ct" <<CT
int main(void)
{
    int c = 0; int i;
    $code
    return c;
}
CT
    if compile_strict "$tmp/brace_$kw.ct" >/dev/null 2>&1; then
        bad "S1b brace-less $kw" "accepted"
    elif grep -qF "an unsafe block cannot be the body of a brace-less '$kw'; add braces around the body" "$tmp/out.log"; then
        ok "S1b: brace-less '$kw' body is E-PARSE-024"
    else
        bad "S1b brace-less $kw text" "$(head -2 "$tmp/out.log" | tr '\n' ' ')"
    fi
done
# ct check keeps this family warnings (no severity escalation, exit 0)
if "$CT" check --c-boundary=strict "$tmp/u3zero.ct" >"$tmp/chk.log" 2>&1; then
    ok "ct check: unsafe family is not escalated"
else
    bad "ct check escalation" "$(head -3 "$tmp/chk.log" | tr '\n' ' ')"
fi
if [ "$fail" -eq 0 ]; then
    echo "OK lang71/unsafe ($pass passed)"
    exit 0
fi
echo "FAIL lang71/unsafe ($pass passed, $fail failed)" >&2
exit 1
