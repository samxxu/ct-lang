/* DMA1 Stream6 -> USART2_TX (channel 4): descriptor setup, start, busy and
   the status flags T22-H records (TCIF / TEIF). */
int dma_setup_tx(const void *buf, unsigned int len);
int dma_setup_tx_bad(unsigned int len);
int dma_start_tx(void);
int dma_tx_busy(void);
void dma_clear_flags(void);
int dma_tc_flag(void);
int dma_te_flag(void);
