/* The same program as prog.ct, written by hand in C, for an A7 size
   comparison. Keep the two in step: if one changes, change the other, or the
   comparison stops meaning anything. */

#include "board.h"
#include "clock.h"

enum Phase {
    Idle = 0,
    Armed = 1,
    Fired = 2
};

struct Machine {
    int phase;
    int ticks;
};

int main(void)
{
    struct Machine m;
    int i;

    uart_puts("sz:boot\n");
    clock_init_168();
    m.phase = Idle;
    m.ticks = 0;
    for (i = 0; i < 3; i++) {
        if (m.phase == Idle) {
            m.phase = Armed;
        } else if (m.phase == Armed) {
            m.phase = Fired;
        } else {
            m.phase = Idle;
        }
        m.ticks = m.ticks + 1;
    }
    uart_puts("sz:ticks=");
    uart_putu((unsigned int)m.ticks);
    uart_puts("\nsz:done\n");
    return 0;
}
