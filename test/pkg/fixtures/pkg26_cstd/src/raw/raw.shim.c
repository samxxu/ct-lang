/* PKG-26 fixture: a package `.shim.c` with a C11 object. */
#include "raw.shim.h"

static _Atomic(int) g_raw_bumps;

int raw_bump(int *p)
{
    g_raw_bumps++;
    return ++*p;
}
