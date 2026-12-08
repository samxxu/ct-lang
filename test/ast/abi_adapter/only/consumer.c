#include <stdio.h>
#include "x.abi.h"

int main(void)
{
    struct Counter *c = ct_Counter_new(7);
    if (!c) return 1;
    int r = ct_Counter_step(c, 5);
    ct_Counter_free(c);
    printf("%d\n", r);
    return r == 12 ? 0 : 1;
}
