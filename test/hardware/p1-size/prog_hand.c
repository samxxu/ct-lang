#include "board.h"
#include "clock.h"

enum Phase {
    Idle = 0,
    Armed = 1,
    Fired = 2,
    Cooldown = 3,
    Done = 4
};

struct Machine {
    int phase;
    int ticks;
    int acc;
};

int mix(int a, int b)
{
    if (a > b) {
        return a - b;
    } else if (b > a) {
        return b - a;
    }
    return a + b;
}

int advance(struct Machine m)
{
    if (m.phase == Idle) {
        return Armed;
    } else if (m.phase == Armed) {
        return Fired;
    } else if (m.phase == Fired) {
        return Cooldown;
    } else if (m.phase == Cooldown) {
        return Idle;
    }
    return Done;
}

int main(void)
{
    struct Machine m;
    int i;

    uart_puts("sz:boot\n");
    clock_init_168();
    m.phase = Idle;
    m.ticks = 0;
    m.acc = 0;
    for (i = 0; i < 9; i++) {
        m.phase = advance(m);
        m.ticks = m.ticks + 1;
        m.acc = mix(m.acc, m.ticks);
    }
    uart_puts("sz:ticks=");
    uart_putu((unsigned int)m.ticks);
    uart_puts("\nsz:acc=");
    uart_putu((unsigned int)m.acc);
    uart_puts("\nsz:done\n");
    return 0;
}
