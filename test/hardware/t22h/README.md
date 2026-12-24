# T22-H：DMA1 Stream6 → USART2（真板 STM32F401CCU6）

> 中文

[TEST-22](../../../issues/testing/test22-dma-real-transfer-hardware-gated.md) 的真板项
（D-71 解冻，真板窗 12-25～12-31）。与 [T22-S](../t22s/README.md) 同构：固件先打印
`pre\n`，把 4 字节 `DMA\n` 交给 DMA1 Stream6 → USART2_TX，等 NDTR 归零后打印
`post\n`；真板上再记录 TCIF、并以 M0AR 指向未映射地址触发 TEIF 错误路径。PA2 接
LA（fx2lafw + sigrok-cli）捕获线上字节，逐字节比对 [expected.out](expected.out)：

```text
pre
DMA
post
TCIF=1
TEIF=1
done
```

## 与 T22-S 的差异（真板特有的面）

| 项 | T22-S（Renode/F407） | T22-H（WeAct F401CCU6） |
| --- | --- | --- |
| 时钟 | HSI 16 MHz → 168 MHz | **HSE 25 MHz** → PLL M=25/N=336/P=4 → **84 MHz**（F401 上限），APB1 42 MHz |
| 容量 | 1 MiB flash / 128 KiB SRAM | **256 KiB flash / 64 KiB SRAM**（`board/link.ld`） |
| DMA 通道 | 不建模 CHSEL | **CHSEL=4**（DMA1 Stream6 → USART2_TX，RM0368 映射）实板验证 |
| 状态位 | 无 | TCIF6（HISR bit21）/ TEIF6（HISR bit19）读写 |
| 错误路径 | 无 | `dma_setup_tx_bad()`：M0AR=0x60000000（未映射 FMC 区）触发 TEIF |

12-19 真板失败的嫌疑面之一正是时钟假设（F4Discovery 用 8 MHz HSE / HSI 16 MHz，
WeAct 板是 25 MHz HSE），本夹具显式按 25 MHz 配 RCC。

## 运行

```bash
# 只构建（不需要板子；检查 Ct→C→arm-none-eabi-gcc 链路）
sh test/hardware/t22h/run.sh <ct-ast> --build-only

# 真板（一次性证据，D-51；需要板子 + ST-Link + LA，PA2 接 LA 的 T22H_LA_CHANNEL）
sh test/hardware/t22h/run.sh <ct-ast>
```

环境变量：`T22H_LA_CHANNEL`（默认 `D0`）、`T22H_LA_SAMPLERATE`（默认 `2M`）、
`T22H_LA_MS`（默认 `5000`）、`T22H_WORK`（默认 `.temp/t22h`）。

真板流程（`run.sh` 自动执行）：

1. `st-flash read` dump 旧固件 256 KiB → `.temp/t22h/flash-dump.bin`（已有则保留）；
2. 启动 LA 捕获 → `st-flash --reset write` 烧录并运行 → 等捕获结束；
3. `sigrok-cli -P uart:rx=<channel>:baudrate=115200 -A uart=rx-data` 解码 → 转字节
   → `cmp expected.out`。

原始产物固定在 `.temp/t22h/`：`flash-dump.bin`、`fw.elf`、`fw.bin`、`la.sr`、
`uart.txt`、`uart.bin`。

## 边界

- 真板一次性证据，不接入 CI / 常设门禁（D-51）；
- LA 通道按实际接线由 `T22H_LA_CHANNEL` 指定；若 PA2 未接 LA，第 3 步比对会红
  ——那是接线问题，不是固件绿证。
