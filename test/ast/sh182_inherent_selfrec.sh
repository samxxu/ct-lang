#!/bin/sh
# SH-182 constraint-1 batch (inherent impl): N_METHOD pre-registration makes a
# method's own name resolvable inside its body. Group:
#   1. inherent self-recursion compiles, runs, and the recursion is correct;
#   2. the local-receiver control (pre-existing workaround) does not regress.
# Usage: sh test/ast/sh182_inherent_selfrec.sh <ct-ast>
set -u
ctast=${1:?usage: sh182_inherent_selfrec.sh <ct-ast>}
export CT_C_BOUNDARY=allow
work=$(mktemp -d)
fail=0
ok(){ echo "ok   $1"; }
bad(){ echo "FAIL $1"; fail=$((fail+1)); }

cat >"$work/selfrec.ct" <<'CT'
#include <stdio.h>

struct Counter { int n; }

static struct Counter g_counter;

impl Counter {
    int down()
    {
        if (self->n <= 0) return 0;
        self->n--;
        return self->down();
    }
}

int main(void)
{
    g_counter.n = 3;
    printf("%d\n", g_counter.down());
    return 0;
}
CT
if "$ctast" "$work/selfrec.ct" -o "$work/selfrec.c" 2>"$work/selfrec.err"; then
    if cc -w "$work/selfrec.c" -o "$work/selfrec" 2>/dev/null && [ "$("$work/selfrec")" = 0 ]; then
        ok "inherent self-recursion builds and runs"
    else
        bad "selfrec build/run wrong" "$(cc -w "$work/selfrec.c" -o "$work/selfrec" 2>&1 | head -2)"
    fi
else
    bad "selfrec refused" "$(head -1 "$work/selfrec.err")"
fi

cat >"$work/local.ct" <<'CT'
#include <stdio.h>

struct P { int x; }

static struct P g_p;

impl P {
    static struct P *get()
    {
        return &g_p;
    }
    int x1()
    {
        return self->x;
    }
}

int main(void)
{
    g_p.x = 7;
    struct P *pp = P::get();
    int r = pp->x1();
    printf("%d\n", r);
    return 0;
}
CT
if "$ctast" "$work/local.ct" -o "$work/local.c" 2>/dev/null \
   && cc -w "$work/local.c" -o "$work/local" 2>/dev/null && [ "$("$work/local")" = 7 ]; then
    ok "local-receiver control unchanged"
else
    bad "local-receiver control regressed"
fi

rm -rf "$work"
[ "$fail" = 0 ] && echo "sh182_inherent_selfrec: OK" || { echo "sh182_inherent_selfrec: $fail failed"; exit 1; }
