#include <stdio.h>
#include "x.abi.h"

int main(void)
{
    struct C *c = ct_C_new(4);
    if (!c) return 1;
    int r = ct_C_get(c);
    ct_C_free(c);
    printf("%d\n", r);
    return r == 4 ? 0 : 1;
}
