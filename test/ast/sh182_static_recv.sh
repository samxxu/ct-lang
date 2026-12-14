#!/bin/sh
# SH-182 P3: a static method call that returns a pointer is an inline-legal
# receiver. The emitter materialises it once into a `_ct_tmpN` local (the same
# shape v1-PH-7 established for argument positions), so the call is evaluated
# exactly once and the method dispatch sees a stable receiver.
# Usage: sh test/ast/sh182_static_recv.sh <ct-ast>
set -u
ctast=${1:?usage: sh182_static_recv.sh <ct-ast>}
export CT_C_BOUNDARY=allow
work=$(mktemp -d "${TMPDIR:-/tmp}/sh182p3.XXXXXX") || exit 1
fail=0
ok(){ echo "ok   $1"; }
bad(){ echo "FAIL $1"; fail=$((fail+1)); }

cat >"$work/recv.ct" <<'CT'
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
    int r = P::get()->x1();
    printf("%d\n", r);
    return 0;
}
CT
if "$ctast" "$work/recv.ct" -o "$work/recv.c" 2>"$work/recv.err"; then
    if grep -q 'struct P \* _ct_tmp' "$work/recv.c" && \
       cc -w "$work/recv.c" -o "$work/recv" 2>/dev/null && [ "$("$work/recv")" = 7 ]; then
        ok "static-call receiver materialised once and runs"
    else
        bad "receiver not materialised or wrong run" "$(grep -n 'x1' "$work/recv.c" | head -2 | tr '\n' ' ')"
    fi
else
    bad "refused: $(head -1 "$work/recv.err")"
fi

# SH-210: the AST oracle path (CT_LIR=0) must agree with the default LIR path.
# Once the hoist scan names a receiver `_ct_tmpN`, every later emission reads
# the temporary -- so the static call is evaluated exactly once on both paths
# and the two products are byte-identical.
if "$ctast" "$work/recv.ct" -o "$work/recv-lir-ref.c" 2>/dev/null \
   && CT_LIR=0 "$ctast" "$work/recv.ct" -o "$work/recv-ast.c" 2>"$work/recv-ast.err"; then
    tmp=$(sed -n 's/.*struct P \* \(_ct_tmp[0-9]*\) = ct_P_get();.*/\1/p' "$work/recv-ast.c" | head -1)
    if ! diff -q "$work/recv-lir-ref.c" "$work/recv-ast.c" >/dev/null 2>&1; then
        bad "SH-210 AST path diverges from LIR" "$(diff "$work/recv-lir-ref.c" "$work/recv-ast.c" | head -4 | tr '\n' ' ')"
    elif [ -z "$tmp" ] || ! grep -q "ct_P_x1($tmp)" "$work/recv-ast.c" \
         || grep -q "ct_P_x1(ct_P_get())" "$work/recv-ast.c"; then
        bad "SH-210 AST path evaluates the receiver twice" "$(grep -n 'ct_P_x1' "$work/recv-ast.c" | head -2 | tr '\n' ' ')"
    else
        ok "SH-210 AST/LIR parity: receiver named and evaluated once"
    fi
else
    bad "SH-210 AST path refused the fixture: $(head -1 "$work/recv-ast.err" 2>/dev/null)"
fi

rm -rf "$work"
[ "$fail" = 0 ] && echo "sh182_static_recv: OK" || { echo "sh182_static_recv: $fail failed"; exit 1; }
