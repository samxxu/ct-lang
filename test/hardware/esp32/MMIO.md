# ESP32 pilot：MMIO / 寄存器层约定

## 边界

- `#ct-raw` 只承载 Ct 语法无法表达的部分：MMIO 读写、Xtensa 内联汇编、启动/链接约定；
- 业务逻辑留在 Ct AST（`main`、循环、条件、状态机）；`main` 入口逐字保留（REQ-HW-026）；
- 不假定 libc、SDK、Flash cache；当前模板是 freestanding 全 IRAM 链接；
- 不把裸 C 结构体/va_list 暴露到 Ct 层；C-only 辅助经 `.shim.h` 或 `#ct-raw` 局部隔离。

## 已验证地址

| 对象 | 地址/偏移 | 用途 |
| --- | --- | --- |
| GPIO2 | `0x3FF44008` W1TS / `0x3FF4400C` W1TC / `0x3FF44024` ENABLE_W1TS | 板载蓝灯 |
| UART0 FIFO | `0x3FF40000` | 写入待发送字节 |
| UART0 STATUS | `0x3FF4001C`，bits 16–23 `TXFIFO_CNT` | 轮询发送 FIFO |
| DRAM | `0x3FFB0000`，192K | 数据/BSS/栈保护区 |
| IRAM | `0x40080000`，128K | 代码与入口 |

## 时钟与串口

- 复位后 CPU 默认 **80MHz**；`ccount` 延时按 80MHz 基准计算（`delay_cycles` 的单位是 CPU 周期）；
- 不配置 RTC/PLL 时不要按 240MHz 计算延时；
- UART0 默认沿用 bootloader 的 115200 8N1；本 pilot 不改波特率寄存器；
- 真机串口证据按 `od -c` 口径记录原始字节。

## 约定

- 使用 MMIO 的代码集中在 `#ct-raw` 段或 `.shim.h`，其余代码保持 strict C 边界；
- 寄存器地址、位域、时钟假设必须写进本文件并在真机前冻结；
- 真机一次性执行后封存，不把真板测试加进常规 CI/回归（D-51）。
