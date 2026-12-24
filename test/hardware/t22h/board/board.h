/* Board surface the CT fixture calls: USART2 on PA2/PA3 and SysTick. No libc. */
void uart_puts(const char *s);
void uart_putc(char c);
void systick_start(unsigned int reload);
unsigned int tick_count(void);
void board_idle(void);
