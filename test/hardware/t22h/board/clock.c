/* RCC bring-up for the WeAct STM32F401CCU6 (HSE 25 MHz crystal).
   PLL: HSE 25 / M=25 = 1 MHz; * N=336 = 336 MHz; / P=4 = 84 MHz SYSCLK
   (the F401 maximum; 168 MHz is an F407 value and is invalid here).
   APB1 /2 = 42 MHz, APB2 /1 = 84 MHz. */
typedef unsigned int u32;

#define RCC         ((volatile u32 *)0x40023800)
#define RCC_CR      (RCC[0x00 / 4])
#define RCC_PLLCFGR (RCC[0x04 / 4])
#define RCC_CFGR    (RCC[0x08 / 4])
#define FLASH_ACR   (*(volatile u32 *)0x40023C00)

#define PLL_M 25u
#define PLL_N 336u
#define PLL_P 1u   /* encoding: 01 -> /4 */
#define PLL_Q 7u

#define BAUD 115200u

static u32 g_hz;

static int wait_bit(volatile u32 *reg, u32 mask)
{
    u32 n = 0;
    while (((*reg) & mask) == 0 && n < 1000000u) {
        n++;
    }
    return ((*reg) & mask) != 0;
}

void clock_init_84(void)
{
    RCC_CR = RCC_CR | (1u << 16);          /* HSEON */
    (void)wait_bit(&RCC_CR, 1u << 17);     /* HSERDY */
    /* 84 MHz at 2.7-3.6 V needs two flash wait states; raise the latency
       BEFORE the PLL switch (the F407 Renode model has no flash latency, so
       this is the real-board step the software fixture never needed). */
    FLASH_ACR = 0x2u | (1u << 8) | (1u << 9) | (1u << 10);
    (void)wait_bit(&FLASH_ACR, 0x2u);
    /* PLLCFGR: M=25, N=336, P=/4, source = HSE (bit 22), Q=7. */
    RCC_PLLCFGR = (PLL_M & 0x3Fu)
                | ((PLL_N & 0x1FFu) << 6)
                | ((PLL_P & 0x3u) << 16)
                | (1u << 22)
                | ((PLL_Q & 0xFu) << 24);
    RCC_CR = RCC_CR | (1u << 24);          /* PLLON */
    (void)wait_bit(&RCC_CR, 1u << 25);     /* PLLRDY */
    /* CFGR: AHB /1, APB1 /2 (bits 12:10 = 100), APB2 /1, SYSCLK = PLL. */
    RCC_CFGR = (0x4u << 10) | 0x2u;
    (void)wait_bit(&RCC_CFGR, 0x2u << 2);  /* SWS = PLL */
    g_hz = 84000000u;
}

unsigned int clock_hz(void)
{
    return g_hz;
}

/* USARTDIV = pclk / (16 * baud); BRR carries four fractional bits, i.e.
   numerically round(pclk / baud). USART2 sits on APB1 (42 MHz). */
unsigned int uart_brr(unsigned int pclk)
{
    return (pclk + BAUD / 2u) / BAUD;
}
