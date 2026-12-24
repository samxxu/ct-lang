/* STM32F401 register glue: USART2 on PA2 (AF7), SysTick. */
typedef unsigned int u32;
#include "clock.h"
#include "board.h"

#define RCC_AHB1ENR (*(volatile u32 *)0x40023830)
#define RCC_APB1ENR (*(volatile u32 *)0x40023840)
#define GPIOA       ((volatile u32 *)0x40020000)
#define GPIOA_MODER (GPIOA[0x00 / 4])
#define GPIOA_AFR0  (GPIOA[0x20 / 4])
#define USART2      ((volatile u32 *)0x40004400)
#define USART_SR    (USART2[0x00 / 4])
#define USART_DR    (USART2[0x04 / 4])
#define USART_BRR   (USART2[0x08 / 4])
#define USART_CR1   (USART2[0x0C / 4])
#define USART_CR3   (USART2[0x14 / 4])
#define SYST_CSR    (*(volatile u32 *)0xE000E010)
#define SYST_RVR    (*(volatile u32 *)0xE000E014)
#define SYST_CVR    (*(volatile u32 *)0xE000E018)

volatile u32 g_ticks;

static void usart2_init(void)
{
    RCC_AHB1ENR |= 1u;
    RCC_APB1ENR |= 1u << 17;
    /* PA2/PA3 alternate function 7 = USART2 TX/RX. */
    GPIOA_MODER = (GPIOA_MODER & ~((3u << 4) | (3u << 6))) | (2u << 4) | (2u << 6);
    GPIOA_AFR0 = (GPIOA_AFR0 & ~((0xFu << 8) | (0xFu << 12)))
               | (7u << 8) | (7u << 12);
    /* APB1 is 42 MHz after clock_init_84(). */
    USART_BRR = uart_brr(42000000u);
    /* DMAT (CR3 bit 7): the TX DMA request line to DMA1 Stream6. Renode's
       STM32DMA ignores the request line; the real board needs it. */
    USART_CR3 = (1u << 7);
    USART_CR1 = (1u << 13) | (1u << 3) | (1u << 2);
}

void uart_putc(char c)
{
    while ((USART_SR & (1u << 7)) == 0) { }
    USART_DR = (u32)(unsigned char)c;
}

void uart_puts(const char *s)
{
    usart2_init();
    while (*s) uart_putc(*s++);
    /* Wait for TC (bit 6), not just TXE: returning while the last byte still
       sits in DR lets the caller switch the DR writer (DMA) and overwrite it.
       The 12-25 real-board run lost exactly this byte ("pre\n" -> "pre"). */
    while ((USART_SR & (1u << 6)) == 0) { }
}

void systick_start(u32 reload)
{
    g_ticks = 0;
    SYST_RVR = reload;
    SYST_CVR = 0;
    SYST_CSR = 7;
}

u32 tick_count(void)
{
    return g_ticks;
}

void SysTick_Handler(void)
{
    g_ticks = g_ticks + 1;
}

void board_idle(void)
{
    __asm__ volatile ("wfi");
}
