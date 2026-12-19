/* Hand-written C half of the A6 ABI probe: struct-by-value, struct return,
   varargs, and a C -> Ct callback. */
#include "p1_abi_shim.h"
#include <stdarg.h>

int shim_pair_sum(struct Pair p)
{
    return p.a + p.b;
}

struct Pair shim_pair_make(int a, int b)
{
    struct Pair p;
    p.a = a;
    p.b = b;
    return p;
}

int shim_vsum(int n, ...)
{
    va_list ap;
    int i;
    int s = 0;
    va_start(ap, n);
    for (i = 0; i < n; i++) {
        s += va_arg(ap, int);
    }
    va_end(ap);
    return s;
}

int shim_call_ct(int a, int b)
{
    return ct_abi_add(a, b);
}
