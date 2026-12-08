#include <stdio.h>
#include "x.abi.h"

int main(void)
{
    struct C *c = ct_C_make(9);
    if (!c) return 1;
    int r = ct_C_get(c);
    printf("%d\n", r);
    return r == 9 ? 0 : 1;
}
