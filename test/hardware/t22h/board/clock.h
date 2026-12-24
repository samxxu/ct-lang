/* STM32F401CCU6 clock tree: HSE 25 MHz -> PLL -> 84 MHz SYSCLK, APB1 42 MHz.
   WeAct "Black Pill" boards carry a 25 MHz HSE crystal (the F407 Discovery
   board the Renode fixture models uses HSI 16 MHz -> 168 MHz instead). */
void clock_init_84(void);
unsigned int clock_hz(void);
unsigned int uart_brr(unsigned int pclk);
