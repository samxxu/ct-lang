/*
 * SH-192 probe: the Pkg SHA-256 rotate is a helper, not the CT_ROR macro.
 *
 * When CT_ROR is still defined this file is the pre-fix negative fixture: the
 * macro evaluates its argument twice and shifts by 32 at n == 0 (undefined
 * behaviour, caught by the runner's -fsanitize=undefined build).
 *
 * Once the macro is gone the runner passes the emitted static inline helper
 * in through -include (which also defines ROR_FN), and this file checks normal
 * rotation, all 32 counts, n == 0, and single evaluation of the argument.
 */
#include <stddef.h>
#include <stdio.h>
#include "Pkg.shim.h"

#ifdef CT_ROR
static unsigned int calls;

static unsigned int next(unsigned int v)
{
    calls++;
    return v;
}

int main(int argc, char **argv)
{
    if (argc > 1 && argv[1][0] == 'z') {
        volatile unsigned int n = (argc > 2) ? 1u : 0u;
        unsigned int r = CT_ROR(0xdeadbeefu, n);
        if (r != 0xdeadbeefu) {
            fprintf(stderr, "FAIL p192: CT_ROR(x, 0) returned 0x%08x\n", r);
            return 3;
        }
        return 0;
    }
    calls = 0;
    if (CT_ROR(next(0x80000001u), 1u) != 0xc0000000u) {
        fprintf(stderr, "FAIL p192: CT_ROR(0x80000001, 1) is wrong\n");
        return 2;
    }
    if (calls != 1u) {
        fprintf(stderr, "FAIL p192: CT_ROR evaluated its argument %u times\n",
                calls);
        return 2;
    }
    return 0;
}
#else
#ifndef ROR_FN
#error "p192_ct_ror_probe.c needs the emitted helper via -include (ROR_FN)"
#endif
static unsigned int calls;

static unsigned int next(unsigned int v)
{
    calls++;
    return v;
}

static unsigned int reference(unsigned int x, unsigned int n)
{
    return n == 0u ? x : (x >> n) | (x << (32u - n));
}

int main(void)
{
    static const unsigned int xs[] = {
        0x00000000u, 0x00000001u, 0x80000000u, 0x80000001u,
        0xdeadbeefu, 0xffffffffu, 0x12345678u
    };
    unsigned int x, n, r;
    size_t i;

    if (ROR_FN(0x80000001u, 1u) != 0xc0000000u) {
        fprintf(stderr, "FAIL p192: rotate(0x80000001, 1) is wrong\n");
        return 1;
    }
    if (ROR_FN(0x12345678u, 8u) != 0x78123456u) {
        fprintf(stderr, "FAIL p192: rotate(0x12345678, 8) is wrong\n");
        return 1;
    }
    for (i = 0; i < sizeof xs / sizeof xs[0]; i++) {
        x = xs[i];
        for (n = 0; n < 32u; n++) {
            r = ROR_FN(x, n);
            if (r != reference(x, n)) {
                fprintf(stderr,
                        "FAIL p192: rotate(0x%08x, %u) = 0x%08x, want 0x%08x\n",
                        x, n, r, reference(x, n));
                return 1;
            }
        }
    }
    if (ROR_FN(0xdeadbeefu, 0u) != 0xdeadbeefu) {
        fprintf(stderr, "FAIL p192: rotate(x, 0) must return x\n");
        return 1;
    }
    calls = 0;
    if (ROR_FN(next(0x12345678u), 8u) != 0x78123456u) {
        fprintf(stderr, "FAIL p192: the argument value changed the result\n");
        return 1;
    }
    if (calls != 1u) {
        fprintf(stderr, "FAIL p192: the helper evaluated its argument %u times\n",
                calls);
        return 1;
    }
    puts("ok   p192 Pkg SHA-256 rotate helper (all counts, n == 0, once)");
    return 0;
}
#endif
