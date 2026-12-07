/* DMA1 Stream6 -> USART2_TX: descriptor setup, start, and a busy readback. */
int dma_setup_tx(const void *buf, unsigned int len);
int dma_start_tx(void);
int dma_tx_busy(void);
