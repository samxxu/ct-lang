#!/usr/bin/env bash
# LANG-32 S3 / D-035 D3: `...` on methods (V).
#
# The claims this fixture pins (issue §5 S3, D-035 D3/D4/D5):
#   1. a struct inherent method may be variadic, including zero explicit named
#      parameters (`void show(...)`); `self` is the `va_start` anchor, and the
#      body actually receives the tail (`va_arg`);
#   2. a dynamic trait method may be variadic, through the vtable: the slot is
#      `ret (*)(void *, <named...>, ...)` and the dispatch passes the tail;
#   3. a trait default body may be variadic and expands with `, ...`;
#   4. a static inherent method keeps the free-function rule: at least one
#      explicit named parameter, `...` after it is allowed;
#   5. a free function / static method with `...` and no named parameter still
#      reports `'...' needs a named parameter before it`;
#   6. the arity exemption is `got >= nparams` for variadic methods only; a
#      non-variadic method keeps its arity warning verbatim;
#   7. D035-7 (trait/impl `variadic` disagree), D035-8 (closure in the tail),
#      D035-W1 (one raw-stderr warning per callee, rc/stdout untouched, free
#      functions stay silent);
#   8. `.m.ct` static trait forwarding is unchanged: no D035-W1, same output.
#
# Usage: bash test/ast/lang32_v.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
CT=${1:?usage: lang32_v.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang32v.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang32v: %s%s\n' "$1" "${2:+: $2}" >&2; }

compile() { # <src> <out.c> [extra flags...]
    src=$1; outc=$2; shift 2
    ( cd "$root" && "$CT" compile "$@" "$src" -o "$outc" )
}
build_emit() {
    mkdir -p "$2"
    ( cd "$root" && "$CT" build --emit-c "$1" -o "$2" )
}
cc_run() {
    "$cc" -Wall -Wextra -std=c99 -I "$(dirname "$1")" "$1" -o "$2" 2>"$2.cc" || return 1
    [ -s "$2.cc" ] && return 2
    "$2" >"$3" 2>"$3.err"
}
cc_mod_run() {
    "$cc" -Wall -Wextra -std=c99 -I "$1" "$1"/*.c -o "$2" 2>"$2.cc" || return 1
    [ -s "$2.cc" ] && return 2
    "$2" >"$3" 2>"$3.err"
}
same() { cmp -s - "$1"; }

# run_one <tag> <src> <expected stdout>: compile + cc + run, byte compare
run_one() {
    tag=$1; src=$2; want=$3
    if ! compile "$src" "$work/$tag.c" >"$work/$tag.log" 2>&1; then
        bad "$tag" "$(head -2 "$work/$tag.log")"
    elif ! cc_run "$work/$tag.c" "$work/$tag.bin" "$work/$tag.out"; then
        bad "$tag cc/run" "$(head -3 "$work/$tag.bin.cc" 2>/dev/null | tr '\n' ' ')$(head -2 "$work/$tag.out.err" 2>/dev/null | tr '\n' ' ')"
    elif ! printf '%s' "$want" | same "$work/$tag.out"; then
        bad "$tag output" "$(od -An -c "$work/$tag.out" | head -2 | tr '\n' ' ')"
    else
        ok "$tag"
    fi
}

# ---------------------------------------------------------------------------
# 1. inherent methods: zero named parameters, then one named + tail
# ---------------------------------------------------------------------------
cat >"$work/inh0.ct" <<'CT'
#include <stdarg.h>

struct S { int base; }

methods S {
    int show(...) {
        va_list ap;
        int n;
        va_start(ap, self);
        n = va_arg(ap, int);
        va_end(ap);
        return self->base + n;
    }
}

int main(void) {
    struct S s;
    s.base = 40;
    printf("%d\n", s.show(2));
    return 0;
}
CT
run_one inh0 "$work/inh0.ct" "42
"

cat >"$work/inh1.ct" <<'CT'
#include <stdarg.h>

struct S { int base; }

methods S {
    int sum(int n, ...) {
        va_list ap;
        int i, total;
        total = self->base;
        va_start(ap, n);
        for (i = 0; i < n; i = i + 1)
            total = total + va_arg(ap, int);
        va_end(ap);
        return total;
    }
    static int pick(int first, ...) {
        va_list ap;
        int second;
        va_start(ap, first);
        second = va_arg(ap, int);
        va_end(ap);
        return first * 100 + second;
    }
}

int main(void) {
    struct S s;
    s.base = 1;
    printf("%d\n", s.sum(3, 10, 20, 30));
    printf("%d\n", S::pick(4, 2));
    return 0;
}
CT
run_one inh1 "$work/inh1.ct" "61
402
"

# ---------------------------------------------------------------------------
# 2. dynamic trait methods: vtable slot, dispatch, default body
# ---------------------------------------------------------------------------
cat >"$work/tr0.ct" <<'CT'
#include <stdarg.h>

trait P { int pick(...); }

struct Q { int k; } use P;

impl P for Q {
    int pick(...) {
        va_list ap;
        int v;
        va_start(ap, self);
        v = va_arg(ap, int);
        va_end(ap);
        return self->k * v;
    }
}

int main(void) {
    struct Q q;
    q.k = 6;
    P p = q;
    printf("%d\n", p.pick(7));
    return 0;
}
CT
run_one tr0 "$work/tr0.ct" "42
"

cat >"$work/tr1.ct" <<'CT'
#include <stdarg.h>

trait Sink { int add(int a, ...); }

struct L { int base; } use Sink;

impl Sink for L {
    int add(int a, ...) {
        va_list ap;
        int b;
        va_start(ap, a);
        b = va_arg(ap, int);
        va_end(ap);
        return self->base + a + b;
    }
}

int main(void) {
    struct L l;
    l.base = 40;
    Sink s = l;
    printf("%d\n", s.add(1, 1));
    return 0;
}
CT
run_one tr1 "$work/tr1.ct" "42
"

cat >"$work/def.ct" <<'CT'
#include <stdarg.h>

trait D {
    int d(...) {
        va_list ap;
        int n;
        va_start(ap, self);
        n = va_arg(ap, int);
        va_end(ap);
        return n;
    }
}

struct E { int z; } use D;

int main(void) {
    struct E e;
    e.z = 0;
    printf("%d\n", e.d(42));
    return 0;
}
CT
run_one def "$work/def.ct" "42
"

# the emitted shapes: vtable slot, impl definition, inherent definition
if compile "$work/tr1.ct" "$work/tr1.c" >/dev/null 2>&1; then
    if grep -q 'int (\*add)(void \*, int, \.\.\.);' "$work/tr1.c" \
       && grep -q 'L_Sink_add(void \*self, int a, \.\.\.)' "$work/tr1.c"; then
        ok "emitted C: vtable slot and impl definition both carry '...'"
    else
        bad "emitted variadic signature" "$(grep -E 'Sink_vtbl|Sink_add' "$work/tr1.c" | head -4 | tr '\n' ' ')"
    fi
else
    bad "tr1 shape compile" "$(head -2 "$work/tr1.log")"
fi
if compile "$work/inh0.ct" "$work/inh0.c" >/dev/null 2>&1; then
    if grep -q 'S_show(struct S \*self, \.\.\.)' "$work/inh0.c"; then
        ok "emitted C: inherent zero-named method is (struct S *self, ...)"
    else
        bad "inherent variadic definition" "$(grep -n 'S_show' "$work/inh0.c" | head -3 | tr '\n' ' ')"
    fi
fi

# ---------------------------------------------------------------------------
# 3. free functions / static methods keep the named-parameter rule
# ---------------------------------------------------------------------------
cat >"$work/neg_free.ct" <<'CT'
int f(...) { return 0; }
int main(void) { return f(1); }
CT
if compile "$work/neg_free.ct" "$work/neg_free.c" >"$work/neg_free.log" 2>&1; then
    bad "free f(...)" "accepted"
elif grep -qF "'...' needs a named parameter before it" "$work/neg_free.log"; then
    ok "free function with no named parameter is still rejected"
else
    bad "free f(...) text" "$(head -2 "$work/neg_free.log")"
fi
cat >"$work/neg_static.ct" <<'CT'
struct S { int v; }
methods S {
    static int g(...) { return 0; }
}
int main(void) { struct S s; s.v = 0; return S::g(1); }
CT
if compile "$work/neg_static.ct" "$work/neg_static.c" >"$work/neg_static.log" 2>&1; then
    bad "static g(...)" "accepted"
elif grep -qF "'...' needs a named parameter before it" "$work/neg_static.log"; then
    ok "static method with no named parameter is still rejected"
else
    bad "static g(...) text" "$(head -2 "$work/neg_static.log")"
fi

# ---------------------------------------------------------------------------
# 4. D035-7: trait and impl disagree on `variadic`
# ---------------------------------------------------------------------------
cat >"$work/neg_tv1.ct" <<'CT'
trait T { int m(int a, ...); }
struct S { int v; } use T;
impl T for S {
    int m(int a) { return a + self->v; }
}
int main(void) { struct S s; s.v = 0; T t = s; return t.m(1, 2); }
CT
if compile "$work/neg_tv1.ct" "$work/neg_tv1.c" >"$work/neg_tv1.log" 2>&1; then
    bad "D035-7 trait-only" "accepted"
elif grep -qF "'m' is variadic in the trait but not in the impl (or the reverse)" "$work/neg_tv1.log"; then
    ok "D035-7: trait variadic + impl fixed is red"
else
    bad "D035-7 text" "$(head -2 "$work/neg_tv1.log")"
fi
cat >"$work/neg_tv2.ct" <<'CT'
trait T { int m(int a); }
struct S { int v; } use T;
impl T for S {
    int m(int a, ...) { return a + self->v; }
}
int main(void) { struct S s; s.v = 0; T t = s; return t.m(1); }
CT
if compile "$work/neg_tv2.ct" "$work/neg_tv2.c" >"$work/neg_tv2.log" 2>&1; then
    bad "D035-7 impl-only" "accepted"
elif grep -qF "'m' is variadic in the trait but not in the impl (or the reverse)" "$work/neg_tv2.log"; then
    ok "D035-7: impl variadic + trait fixed is red"
else
    bad "D035-7 reverse text" "$(head -2 "$work/neg_tv2.log")"
fi

# ---------------------------------------------------------------------------
# 5. arity: variadic exempt (got >= nparams), non-variadic unchanged
# ---------------------------------------------------------------------------
cat >"$work/arity.ct" <<'CT'
struct S { int v; }
methods S {
    int fixed(int a) { return a + self->v; }
    int any(int a, ...) { return a + self->v; }
}
int main(void) {
    struct S s;
    s.v = 1;
    printf("%d\n", s.any(1, 2, 3, 4, 5));
    printf("%d\n", s.fixed(1, 2));
    return 0;
}
CT
if compile "$work/arity.ct" "$work/arity.c" >"$work/arity.log" 2>&1; then
    if grep -qF "arity mismatch: 'fixed' takes 1 argument(s), 2 given" "$work/arity.log" \
       && ! grep -qF "arity mismatch: 'any'" "$work/arity.log"; then
        ok "arity: variadic tail is exempt, a non-variadic method keeps its warning"
    else
        bad "arity warning set" "$(grep 'arity mismatch' "$work/arity.log" | tr '\n' ' ')"
    fi
else
    bad "arity fixture" "$(head -2 "$work/arity.log")"
fi

# ---------------------------------------------------------------------------
# 6. D035-8: a closure cannot be passed in a `...` tail
# ---------------------------------------------------------------------------
cat >"$work/neg_cl.ct" <<'CT'
struct S { int v; }
methods S {
    int m(int a, ...) { return a + self->v; }
}
int main(void) {
    struct S s;
    s.v = 0;
    return s.m(1, (int x) => x + 1);
}
CT
if compile "$work/neg_cl.ct" "$work/neg_cl.c" >"$work/neg_cl.log" 2>&1; then
    bad "D035-8" "a closure in the tail was accepted"
elif grep -qF "a closure cannot be passed in a '...' tail" "$work/neg_cl.log"; then
    ok "D035-8: a closure in a '...' tail is a hard error"
else
    bad "D035-8 text" "$(head -2 "$work/neg_cl.log")"
fi

# ---------------------------------------------------------------------------
# 7. D035-W1: one raw stderr line per callee; rc and stdout untouched; free
#    variadic calls and `.m.ct` static recipes stay silent
# ---------------------------------------------------------------------------
cat >"$work/warn.ct" <<'CT'
#include <stdarg.h>

struct S { int v; }

methods S {
    int m(int a, ...) {
        va_list ap;
        int b;
        va_start(ap, a);
        b = va_arg(ap, int);
        va_end(ap);
        return a + b + self->v;
    }
}

static int free_sum(int n, ...) {
    va_list ap;
    int i, total;
    total = 0;
    va_start(ap, n);
    for (i = 0; i < n; i = i + 1) total = total + va_arg(ap, int);
    va_end(ap);
    return total;
}

int main(void) {
    struct S s;
    s.v = 0;
    printf("%d %d\n", s.m(1, 2), s.m(3, 4));
    printf("%d\n", free_sum(2, 5, 6));
    return 0;
}
CT
if compile "$work/warn.ct" "$work/warn.c" >"$work/warn.out" 2>"$work/warn.err"; then
    n=$(grep -cF "ctc: warning: the '...' arguments of 'm' are passed through unchecked; types and count are the caller's responsibility" "$work/warn.err" || true)
    freen=$(grep -cF "free_sum" "$work/warn.err" || true)
    if [ "$n" = "1" ] && [ "$freen" = "0" ]; then
        ok "D035-W1: one stderr line per callee, free variadic call stays silent"
    else
        bad "D035-W1 count" "m=$n free_sum=$freen ($(head -3 "$work/warn.err" | tr '\n' ' '))"
    fi
    if cc_run "$work/warn.c" "$work/warn.bin" "$work/warn.txt" \
       && printf '3 7\n11\n' | same "$work/warn.txt"; then
        ok "D035-W1: rc 0 and stdout unchanged"
    else
        bad "D035-W1 run" "$(od -An -c "$work/warn.txt" 2>/dev/null | head -2 | tr '\n' ' ')"
    fi
else
    bad "D035-W1 build" "$(head -2 "$work/warn.out" "$work/warn.err" | tr '\n' ' ')"
fi

# `.m.ct` static trait forwarding is unchanged: builds, same bytes, no W1.
mod=test/modules/map_unit_varargs
if ( cd "$root" && "$CT" build "$mod/main.ct" -o "$work/mapbin" ) >"$work/map.out" 2>"$work/map.err"; then
    if "$work/mapbin" >"$work/map.txt" 2>"$work/map.run.err" \
       && same "$work/map.txt" <"$root/$mod/expected.out"; then
        if grep -qF "passed through unchecked" "$work/map.err"; then
            bad ".m.ct forwarding" "a static recipe call raised D035-W1"
        else
            ok ".m.ct static trait forwarding unchanged (same output, no D035-W1)"
        fi
    else
        bad ".m.ct forwarding output" "$(od -An -c "$work/map.txt" 2>/dev/null | head -2 | tr '\n' ' ')"
    fi
else
    bad ".m.ct forwarding build" "$(head -3 "$work/map.out" "$work/map.err" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# 8. ct check accepts a variadic method; every mode agrees
# ---------------------------------------------------------------------------
kre=0
( cd "$root" && "$CT" check "$work/inh0.ct" ) >/dev/null 2>&1 || kre=$?
if [ "$kre" -eq 0 ]; then
    ok "ct check accepts a zero-named variadic method"
else
    bad "ct check" "exit $kre"
fi
if build_emit "$work/inh1.ct" "$work/inh1.mod" >"$work/inh1.b.log" 2>&1 \
   && cc_mod_run "$work/inh1.mod" "$work/inh1.bbin" "$work/inh1.bout" \
   && printf '61\n402\n' | same "$work/inh1.bout"; then
    ok "ct build: same bytes as ct compile"
else
    bad "build mode" "$(head -3 "$work/inh1.b.log")"
fi

# ---------------------------------------------------------------------------
# 9. D-035 D3.1 / REV F2: an instantiated generic impl declares and implements
#    variadic methods. Header prototype, definition and trait vtable slot all
#    carry `, ...`; `ct build` (cc) accepts them and va_arg reads the tail.
# ---------------------------------------------------------------------------
cat >"$work/gen_inh.ct" <<'CT'
#include <stdarg.h>

struct Box<T> { T value; }

methods<T> Box<T> {
    int show(...) {
        va_list ap;
        int n;
        va_start(ap, self);
        n = va_arg(ap, int);
        va_end(ap);
        return self->value + n;
    }
    int sum(int n, ...) {
        va_list ap;
        int i, total;
        total = self->value;
        va_start(ap, n);
        for (i = 0; i < n; i = i + 1) total = total + va_arg(ap, int);
        va_end(ap);
        return total;
    }
}

int main(void) {
    Box<int> b;
    b.value = 1;
    printf("%d %d\n", b.show(41), b.sum(2, 10, 31));
    return 0;
}
CT
if compile "$work/gen_inh.ct" "$work/gen_inh.c" >"$work/gen_inh.log" 2>&1; then
    if grep -q 'Box_int_show(void \*self, \.\.\.)' "$work/gen_inh.c" \
       && grep -q 'Box_int_sum(void \*self, int n, \.\.\.)' "$work/gen_inh.c"; then
        ok "emitted C: instantiated impl definition carries '...' (zero-named and named)"
    else
        bad "instantiated impl signature" "$(grep -E 'Box_int_(show|sum)\(' "$work/gen_inh.c" | head -4 | tr '\n' ' ')"
    fi
else
    bad "gen_inh compile" "$(head -2 "$work/gen_inh.log")"
fi
if build_emit "$work/gen_inh.ct" "$work/gen_inh.mod" >"$work/gen_inh.b.log" 2>&1 \
   && cc_mod_run "$work/gen_inh.mod" "$work/gen_inh.bbin" "$work/gen_inh.bout" \
   && printf '42 42\n' | same "$work/gen_inh.bout"; then
    ok "ct build: instantiated generic inherent variadic impl runs (va_arg 42 42)"
else
    bad "gen_inh build mode" "$(head -4 "$work/gen_inh.b.log") $(head -3 "$work/gen_inh.bbin.cc" 2>/dev/null | tr '\n' ' ')"
fi

cat >"$work/gen_trait.ct" <<'CT'
#include <stdarg.h>

trait Show { int add(int a, ...); }

struct Box<T> { T value; }

impl<T> Box<T> use Show {
    int add(int a, ...) {
        va_list ap;
        int b;
        va_start(ap, a);
        b = va_arg(ap, int);
        va_end(ap);
        return self->value + a + b;
    }
}

int main(void) {
    Box<int> b;
    b.value = 40;
    Show s = b;
    printf("%d\n", s.add(1, 1));
    return 0;
}
CT
if compile "$work/gen_trait.ct" "$work/gen_trait.c" >"$work/gen_trait.log" 2>&1; then
    if grep -q 'int (\*add)(void \*, int, \.\.\.);' "$work/gen_trait.c" \
       && grep -q 'Box_int_Show_add(void \*self, int a, \.\.\.)' "$work/gen_trait.c"; then
        ok "emitted C: instantiated trait impl matches the vtable slot type"
    else
        bad "instantiated trait impl signature" "$(grep -E 'Show_vtbl|Show_add' "$work/gen_trait.c" | head -4 | tr '\n' ' ')"
    fi
else
    bad "gen_trait compile" "$(head -2 "$work/gen_trait.log")"
fi
if build_emit "$work/gen_trait.ct" "$work/gen_trait.mod" >"$work/gen_trait.b.log" 2>&1 \
   && cc_mod_run "$work/gen_trait.mod" "$work/gen_trait.bbin" "$work/gen_trait.bout" \
   && printf '42\n' | same "$work/gen_trait.bout"; then
    ok "ct build: instantiated generic trait variadic impl runs (vtable, va_arg 42)"
else
    bad "gen_trait build mode" "$(head -4 "$work/gen_trait.b.log") $(head -3 "$work/gen_trait.bbin.cc" 2>/dev/null | tr '\n' ' ')"
fi

[ "$fail" -eq 0 ] && echo "lang32_v: OK ($pass checks)"
exit "$fail"
