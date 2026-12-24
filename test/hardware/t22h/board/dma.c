/* TEST-22 / T22-H: DMA1 Stream6 -> USART2_TX (channel 4). This is the real
   F401CCU6 register map; CHSEL is the field Renode's STM32F4 platform does
   not model, so the channel-selection proof only exists on the board.
   dma_setup_tx leaves EN clear; dma_start_tx is the only place that sets it.
   The bad-buffer variant points M0AR at an unmapped FMC address so the stream
   raises TEIF (the error path T22-H records). */
typedef unsigned int u32;

#define RCC_AHB1ENR (*(volatile u32 *)0x40023830)
#define DMA1        ((volatile u32 *)0x40026000)
#define S6CR        (DMA1[0xA0 / 4])
#define S6NDTR      (DMA1[0xA4 / 4])
#define S6PAR       (DMA1[0xA8 / 4])
#define S6M0AR      (DMA1[0xAC / 4])
#define S6FCR       (DMA1[0xB4 / 4])
#define HISR        (DMA1[0x04 / 4])
#define HIFCR       (DMA1[0x0C / 4])
#define USART2_DR   0x40004404u
#define TCIF6       (1u << 21)
#define TEIF6       (1u << 19)
#define BAD_M0AR    0x60000000u

static int setup(const void *buf, unsigned int len, u32 m0ar)
{
    RCC_AHB1ENR = RCC_AHB1ENR | (1u << 21);
    S6CR = 0;
    S6NDTR = len;
    S6PAR = USART2_DR;
    S6M0AR = m0ar;
    S6FCR = 0;
    /* DIR = memory->peripheral, MINC = memory increment, CHSEL = 4. */
    S6CR = (1u << 4) | (1u << 6) | (1u << 10) | (4u << 25);
    if (S6PAR != USART2_DR) return 0;
    if (S6M0AR != m0ar) return 0;
    if (S6NDTR != len) return 0;
    if ((S6CR & ((1u << 4) | (1u << 6) | (1u << 10))) != ((1u << 4) | (1u << 6) | (1u << 10))) return 0;
    (void)buf;
    return 1;
}

int dma_setup_tx(const void *buf, unsigned int len)
{
    return setup(buf, len, (u32)buf);
}

int dma_setup_tx_bad(unsigned int len)
{
    return setup(0, len, BAD_M0AR);
}

int dma_start_tx(void)
{
    S6CR = S6CR | 1u; /* EN: start the stream (direction comes from S6CR). */
    return 1;
}

int dma_tx_busy(void)
{
    return (int)(S6NDTR != 0);
}

void dma_clear_flags(void)
{
    HIFCR = TCIF6 | TEIF6;
}

int dma_tc_flag(void)
{
    return (int)((HISR >> 21) & 1u);
}

int dma_te_flag(void)
{
    return (int)((HISR >> 19) & 1u);
}
