/* Vector table and reset path for STM32F401 (Cortex-M4). The table keeps the
   F407-sized 82 IRQ slots; only SysTick and WWDG are referenced here. */
extern unsigned int _estack;
extern unsigned int _sidata;
extern unsigned int _sdata;
extern unsigned int _edata;
extern unsigned int _sbss;
extern unsigned int _ebss;

extern int main(void);
void Reset_Handler(void);
void SysTick_Handler(void);
void WWDG_IRQHandler(void) __attribute__((weak, alias("Default_Handler")));

void Default_Handler(void)
{
    for (;;) { }
}

__attribute__((section(".vectors"), used))
void (*const g_vectors[16 + 82])(void) = {
    (void (*)(void))&_estack,
    Reset_Handler,
    Default_Handler, Default_Handler, Default_Handler, Default_Handler,
    Default_Handler, 0, 0, 0, 0,
    Default_Handler, 0, 0,
    Default_Handler,
    SysTick_Handler,
    WWDG_IRQHandler,
    /* IRQ 1..81 have no handler yet. */
};

void Reset_Handler(void)
{
    unsigned int *src = &_sidata;
    unsigned int *dst = &_sdata;
    while (dst < &_edata) *dst++ = *src++;
    for (dst = &_sbss; dst < &_ebss; dst++) *dst = 0;
    (void)main();
    for (;;) { }
}
