#include <stdio.h>
#include "x.abi.h"

int main(void)
{
    struct Counter *c = ct_Counter_new(7);
    struct Other *o = ct_Other_new(3);
    struct ct_StepObj *a = ct_StepObj_from_Counter(c);
    struct ct_StepObj *b = ct_StepObj_from_Other(o);
    int x = ct_StepObj_step(a, 5);
    int y = ct_StepObj_step(b, 5);
    ct_StepObj_free(a);
    ct_StepObj_free(b);
    ct_Counter_free(c);
    ct_Other_free(o);
    printf("%d %d\n", x, y);
    return (x == 12 && y == 15) ? 0 : 1;
}
