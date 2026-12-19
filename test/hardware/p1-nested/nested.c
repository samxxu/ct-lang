/* A3 nested-interrupt probe: SysTick is left at its reset priority (high);
   WWDG IRQ0 is lowered to 0x80.  The low handler spins until SysTick advances,
   so it can only finish if the higher-priority interrupt actually preempts it. */
#include "nested.h"
#include "board.h"

#define NVIC_ISER0 (*(volatile unsigned int *)0xE000E100)
#define NVIC_STIR  (*(volatile unsigned int *)0xE000EF00)
#define NVIC_IPR0  (*(volatile unsigned int *)0xE000E400)

static volatile unsigned int g_low;
static volatile unsigned int g_before;
static volatile unsigned int g_after;

void nested_init(void)
{
    NVIC_IPR0 = (NVIC_IPR0 & ~0xFFu) | 0x80u; /* IRQ0 low priority */
    NVIC_ISER0 = 1u;
    systick_start(10000u);
    __asm__ volatile ("cpsie i" ::: "memory");
}

void WWDG_IRQHandler(void)
{
    g_low = g_low + 1;
    g_before = tick_count();
    while (tick_count() == g_before) { }
    g_after = tick_count();
}

void nested_trigger(void)
{
    NVIC_STIR = 0u;
}

unsigned int nested_low(void) { return g_low; }
unsigned int nested_before(void) { return g_before; }
unsigned int nested_after(void) { return g_after; }
unsigned int nested_was_nested(void)
{
    return (g_after > g_before) ? 1u : 0u;
}
