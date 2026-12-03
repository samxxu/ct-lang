#include "root.abi.h"
#include <stdio.h>

int main(void)
{
    printf("%d %d\n", ct_answer(), ct_mul(6, 7));
    return 0;
}
