# T22-S：DMA1 Stream6 → USART2（Renode 软件模拟）

> 中文

[TEST-22](../../../issues/testing/test22-dma-real-transfer-hardware-gated.md) 拆出的
软件模拟项。固件先打印 `pre\n`，再把固定 4 字节 `DMA\n` 交给 DMA1 Stream6
（USART2_TX），等 NDTR 归零后打印 `post\n`；`run.sh` 逐字节比对 UART 文件与
[expected.out](expected.out)：

```text
pre
DMA
post
```

`DMA` 三个字母只可能来自 DMA 搬运：`pre` / `post` 走 `uart_puts`，`dma_setup_tx`
保持 EN=0，只有 `dma_start_tx()` 置 EN。描述符缺 DIR（bit 6）时，Renode 的
STM32DMA 会把 USART2_DR 读进内存，UART 文件只剩 `pre\npost\n`，比对失败——这正是
T22-S 的红证。

## 运行

```bash
# Linux/CI：用 portable Renode（.temp/renode-linux/renode）
RENODE_MODE=local sh test/hardware/t22s/run.sh <ct-ast>

# macOS：把同一个 Linux 版放进容器（写只落在工作树内）
# 可用 RENODE_LINUX_DIR 指向另一份已解包的 portable 包。
RENODE_MODE=podman RENODE_LINUX_DIR=/path/to/renode-linux \
  sh test/hardware/t22s/run.sh <ct-ast>

# 宿主直跑：需要可写的 Renode 用户目录（agent 沙箱内会 skip）
RENODE_MODE=host sh test/hardware/t22s/run.sh <ct-ast>
```

退出码：`0` 绿、`1` 红、`77` 跳过（工具链或 Renode 缺失/沙箱不允许）。
`auto` 在 Linux 优先 `local`，在 macOS 优先 `podman`，否则宿主 `renode`。

原始产物固定在 `.temp/t22s/`：`out/uart.txt`（UART 字节）、`renode.log`、
`ct.log`、`cc.log`、`fw.elf`。CI 的 `ubuntu-gcc` 在 hard gates 后上传该目录；
`check-ast.sh` 的 `t22s_dma_uart` 行出现 `ok` 才表示这条路径真的跑了（不是 skip）。

## 边界（不要读成真板证据）

- Renode 不建模 CHSEL（平台把 CR bit 27 标为 RESERVED），所以**不能**证明通道复用正确；
- Renode 的 USART 不采样波特率，也没有真实 USART2 对端；
- TCIF、DMA 错误路径、真实板卡的 USART 握手仍归 **T22-H / HW-1**，无板不伪造。

真板项在 TEST-22 中保持 `deferred`；本目录只交付 T22-S 的软件模拟证据。
