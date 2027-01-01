#!/usr/bin/env bash
# LANG-79 Wave 0 probe: E1/E2/E3 + A1/A3/A5/A6 support checks.
#
# Usage: bash test/ast/lang79_wave0.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
CT=${1:?usage: lang79_wave0.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
CC=${CC:-cc}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
core="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang79w.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang79: $1${2:+: $2}" >&2; }

# ---------------------------------------------------------------- E1 bridge --
if CT_CORE_DIR="$core" "$CT" "$root/test/ast/adt_builtin_opt_res/prog.ct" -o "$tmp/opt.c" >"$tmp/opt.log" 2>&1; then
    if grep -Eq '_ct_match[0-9]+\.has' "$tmp/opt.c" \
       && grep -Eq '_ct_match[0-9]+\.ok' "$tmp/opt.c" \
       && grep -Eq '_ct_match[0-9]+\.value' "$tmp/opt.c" \
       && grep -Eq '_ct_match[0-9]+\.err' "$tmp/opt.c" \
       && ! grep -Eq '_ct_match[0-9]+\.tag' "$tmp/opt.c"; then
        ok "E1: Option/Result match lowers to has/ok/value/err"
    else
        bad "E1 emitted shape" "$(grep -m3 '_ct_match' "$tmp/opt.c" | tr '\n' ' ')"
    fi
else
    bad "E1 fixture compile" "$(head -4 "$tmp/opt.log" | tr '\n' ' ')"
fi
cat >"$tmp/e1neg.ct" <<'CT'
int main(void)
{
    Option<int> o = { 1, 1 };
    match (o) {
        Option.Some(v) => { return v; }
    }
    return 0;
}
CT
if CT_CORE_DIR="$core" "$CT" "$tmp/e1neg.ct" -o "$tmp/e1neg.c" >"$tmp/e1neg.log" 2>&1; then
    bad "E1 missing arm" "incomplete Option match was accepted"
elif grep -qF "match does not cover variant 'Option.None'" "$tmp/e1neg.log"; then
    ok "E1: missing Option.None is an exhaustiveness error"
else
    bad "E1 missing arm text" "$(head -2 "$tmp/e1neg.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------- E2 switch --
cat >"$tmp/e2.ct" <<'CT'
#include <stdio.h>
enum E { A(int n), B(int n), C() }
int f(E e)
{
    match (e) {
        E.A(n) => { return n; }
        E.B(n) => { return n * 2; }
        E.C() => { return 0; }
    }
    return -1;
}
int g(E *p)
{
    match (p) {
        .A(n) => { return n; }
        _ => { return 0; }
    }
    return -1;
}
int scalar(int k)
{
    int r = 0;
    match (k) {
        1 | 2 => { r = 1; }
        3 => { r = 2; }
        _ => { r = 9; }
    }
    return r;
}
int nested(E e)
{
    match (e) {
        E.A(1) => { return 10; }
        _ => { return 20; }
    }
    return 0;
}
int loopbreak(void)
{
    int t = 0;
    int i;
    for (i = 0; i < 5; i++) {
        match (i) {
            2 => { break; }
            _ => { t = t + i; }
        }
    }
    return t;
}
int main(void)
{
    E a = E.A(3), b = E.B(4), c = E.C();
    printf("%d %d %d %d %d %d %d\n", f(a), f(b), f(c), g(&a),
           scalar(2), nested(E.A(1)) + nested(E.A(2)), loopbreak());
    return 0;
}
CT
if CT_CORE_DIR="$core" "$CT" "$tmp/e2.ct" -o "$tmp/e2.c" >"$tmp/e2.log" 2>&1; then
    if grep -Eq 'switch \(_ct_match[0-9]*\.tag\)' "$tmp/e2.c" \
       && grep -qF 'default: { extern void abort(void); abort(); }' "$tmp/e2.c" \
       && grep -Eq 'switch \(_ct_match[0-9]*->tag\)' "$tmp/e2.c" \
       && grep -Eq 'switch \(\(int\)_ct_match[0-9]*\)' "$tmp/e2.c" \
       && [ "$(grep -c 'switch (' "$tmp/e2.c")" -eq 3 ] \
       && ! grep -qF 'if (1 &&' "$tmp/e2.c"; then
        ok "E2: ADT/pointer/scalar matches emit switch, no redundant 1 &&"
    else
        bad "E2 emitted shape" "$(grep -m4 -E 'switch \(|if \(1 &&' "$tmp/e2.c" | tr '\n' ' ')"
    fi
    if "$CC" -Wall -Wextra -std=c99 "$tmp/e2.c" -o "$tmp/e2.bin" >"$tmp/cc.log" 2>&1 \
       && [ "$("$tmp/e2.bin")" = "3 8 0 3 1 30 1" ]; then
        ok "E2: switch products build warning-free and run correctly"
    else
        bad "E2 run" "$(head -4 "$tmp/cc.log" | tr '\n' ' ')$("$tmp/e2.bin" 2>&1 | tr '\n' ' ')"
    fi
else
    bad "E2 fixture compile" "$(head -4 "$tmp/e2.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------- E3 syntax --
if CT_CORE_DIR="$core" "$CT" "$root/test/ast/adt_shorthand_subj/prog.ct" -o "$tmp/e3.c" >"$tmp/e3.log" 2>&1; then
    if grep -q '_self->p.a' "$tmp/e3.c" && ! grep -Eq '(^|[^_])self->p\.a' "$tmp/e3.c" \
       && "$CC" -Wall -Wextra -std=c99 "$tmp/e3.c" -o "$tmp/e3.bin" >"$tmp/e3cc.log" 2>&1 \
       && [ "$("$tmp/e3.bin")" = "2 7 3 5" ]; then
        ok "E3: shorthand variants, method-call subject and compound-literal self"
    else
        bad "E3 run/shape" "$(head -4 "$tmp/e3cc.log" 2>/dev/null | tr '\n' ' ')$("$tmp/e3.bin" 2>/dev/null | tr '\n' ' ')"
    fi
else
    bad "E3 fixture compile" "$(head -4 "$tmp/e3.log" | tr '\n' ' ')"
fi

# --------------------------------------------------------------- A1 from_tag --
if CT_CORE_DIR="$core" "$CT" "$root/test/ast/lang79_from_tag/prog.ct" -o "$tmp/ft.c" >"$tmp/ft.log" 2>&1; then
    if "$CC" -Wall -Wextra -std=c99 "$tmp/ft.c" -o "$tmp/ft.bin" >"$tmp/ftcc.log" 2>&1 \
       && [ "$("$tmp/ft.bin")" = "1 0" ]; then
        ok "A1: from_tag in-range value runs"
    else
        bad "A1 fixture run" "$(head -4 "$tmp/ftcc.log" | tr '\n' ' ')"
    fi
else
    bad "A1 fixture compile" "$(head -4 "$tmp/ft.log" | tr '\n' ' ')"
fi
cat >"$tmp/ftbad.ct" <<'CT'
#include <stdio.h>
#include <stdlib.h>
enum Shape { Circle(int r), Rect(int w, int h) }
int main(void)
{
    Shape s = Shape::from_tag(99);
    printf("%d\n", s.tag);
    return 0;
}
CT
if CT_CORE_DIR="$core" "$CT" "$tmp/ftbad.ct" -o "$tmp/ftbad.c" >"$tmp/ftbad.log" 2>&1; then
    if "$CC" -Wall -Wextra -std=c99 "$tmp/ftbad.c" -o "$tmp/ftbad.bin" >"$tmp/ftbadcc.log" 2>&1; then
        "$tmp/ftbad.bin" >"$tmp/ftbad.out" 2>"$tmp/ftbad.err"
        st=$?
        if [ "$st" -ne 0 ] && grep -qF "Shape: from_tag tag 99 is out of range" "$tmp/ftbad.err"; then
            ok "A1: from_tag(99) traps with type and value"
        else
            bad "A1 out-of-range trap" "rc=$st stderr=$(head -1 "$tmp/ftbad.err")"
        fi
    else
        bad "A1 out-of-range build" "$(head -4 "$tmp/ftbadcc.log" | tr '\n' ' ')"
    fi
else
    bad "A1 out-of-range compile" "$(head -4 "$tmp/ftbad.log" | tr '\n' ' ')"
fi
cat >"$tmp/ftdot2.ct" <<'CT'
#include <stdio.h>
#include <stdlib.h>
enum Shape { Circle(int r), Rect(int w, int h) }
int main(void)
{
    Shape s = Shape.from_tag(0);
    printf("%d\n", s.tag);
    return 0;
}
CT
if CT_CORE_DIR="$core" "$CT" "$tmp/ftdot2.ct" -o "$tmp/ftdot2.c" >"$tmp/ftdot2.log" 2>&1; then
    ok "A1: Type.from_tag dot spelling also works"
else
    bad "A1 dot spelling" "$(head -3 "$tmp/ftdot2.log" | tr '\n' ' ')"
fi
cat >"$tmp/view.ct" <<'CT'
enum Shape { Circle(int r), Rect(int w, int h) }
int main(void)
{
    Shape s = (Shape){ .tag = 1 };
    return s.tag;
}
CT
if CT_CORE_DIR="$core" "$CT" check --types "$tmp/view.ct" >"$tmp/view.log" 2>&1; then
    bad "A1 view lint" "hand-written view was not reported"
elif grep -qF "hand-written ADT view '(Shape){ .tag = ... }'; use 'Shape::from_tag(...)'" "$tmp/view.log"; then
    ok "A1: --types lints a hand-written (T){ .tag = ... } view"
else
    bad "A1 view lint text" "$(head -2 "$tmp/view.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------- A3 arm types -----
if bash "$root/test/ast/lang79_a3_arm_types.sh" "$CT" >"$tmp/a3.log" 2>&1; then
    ok "A3: $("/usr/bin/tail" -n 2 "$tmp/a3.log" | head -1)"
else
    bad "A3 arm types" "$(head -4 "$tmp/a3.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------- A5 wildcard lint --
cat >"$tmp/big.ct" <<'CT'
enum Big { A(), B(), C(), D(), E(), F(), G(), H() }
int f(Big b)
{
    match (b) {
        Big.A() => { return 1; }
        _ => { return 0; }
    }
    return -1;
}
int main(void) { return f(Big.A()); }
CT
if CT_CORE_DIR="$core" "$CT" check --types "$tmp/big.ct" >"$tmp/big.log" 2>&1; then
    bad "A5 wildcard lint" ">=8-variant wildcard was not reported"
elif grep -qF "match-wildcard-over-kind: wildcard arm '_' on ADT 'Big'" "$tmp/big.log"; then
    ok "A5: --types reports wildcard over a >=8-variant ADT"
else
    bad "A5 wildcard lint text" "$(head -2 "$tmp/big.log" | tr '\n' ' ')"
fi
cat >"$tmp/bigok.ct" <<'CT'
enum Big { A(), B(), C(), D(), E(), F(), G(), H() }
int f(Big b)
{
    match (b) {
        Big.A() => { return 1; }
        /* ct: wildcard-ok external kinds */
        _ => { return 0; }
    }
    return -1;
}
int main(void) { return f(Big.A()); }
CT
if CT_CORE_DIR="$core" "$CT" check --types "$tmp/bigok.ct" >"$tmp/bigok.log" 2>&1; then
    ok "A5: a ct: wildcard-ok comment exempts the arm"
else
    bad "A5 exemption" "$(head -2 "$tmp/bigok.log" | tr '\n' ' ')"
fi
cat >"$tmp/small.ct" <<'CT'
enum Small { A(), B() }
int f(Small s)
{
    match (s) {
        Small.A() => { return 1; }
        _ => { return 0; }
    }
    return -1;
}
int main(void) { return f(Small.A()); }
CT
if CT_CORE_DIR="$core" "$CT" check --types "$tmp/small.ct" >"$tmp/small.log" 2>&1; then
    ok "A5: <8-variant wildcard stays silent in --types"
else
    bad "A5 small" "$(head -2 "$tmp/small.log" | tr '\n' ' ')"
fi

echo "lang79_wave0: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
