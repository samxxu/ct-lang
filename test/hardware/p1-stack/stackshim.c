/* Paint the unused stack, then report the deepest word that changed.

   _ebss .. _estack is the region the stack lives in: .bss ends at _ebss and the
   initial stack pointer is _estack. Painting the whole span and scanning from
   the bottom up gives the high-water mark without any hardware support. */

#include "stackshim.h"

extern unsigned int _estack;
extern unsigned int _ebss;

#define PATTERN 0x5A5A5A5A

void stack_paint(void)
{
    unsigned int *p;
    for (p = &_ebss; p < &_estack; p++) *p = PATTERN;
}

unsigned int stack_used(void)
{
    unsigned int *p;
    unsigned int *lowest;

    lowest = &_estack;
    for (p = &_ebss; p < &_estack; p++) {
        if (*p != PATTERN) {
            lowest = p;
            break;
        }
    }
    return (unsigned int)((char *)&_estack - (char *)lowest);
}
