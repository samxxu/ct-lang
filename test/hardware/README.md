# test/hardware — 硬件侧夹具总览

> 中文 · 从 P0 真板到 P1 模拟器

## 一条命令跑全部

```sh
sh test/hardware/run-all.sh <ct-ast>
# 0 全绿 / 1 有红 / 77 一个都跑不了（工具链全缺）
```

它不替代各夹具——每个仍保有自己的红绿证据。这是「开工前跑一遍」和「评审指这里」的入口。

## 夹具清单

| 夹具 | 对应 | 证明什么 | 依赖 |
| --- | --- | --- | --- |
| `p0` | REQ-HW-020 P0 | `ct --emit-c` → ARM 链接 → 有效 UF2 → **真板字节** | ARM 容器 + picotool + Podman |
| `p1-isr` | A3 前置 | 中断触发、主流程不被卡死 | Renode |
| `p1-dma` | A4 前置 | 传输完成、payload 完整 | Renode |
| `p1-mem` | A5 前置 | 链接期无分配器、静态占用 | ARM 工具链 |
| `p1-abi` | A6 前置 | **指令级**跨语言调用边 | ARM 工具链 |
| `p1-size` | A7 前置 | 与手写 C 的体积比 | ARM 工具链 |
| `p1-debug` | A8 前置 | 断点命中、**映射指回 `.ct`** | Renode + gdb-multiarch |
| `p1-rtos` | D-32 RTOS | FreeRTOS 双任务 + 队列，字节精确 | FreeRTOS + Renode |
| `t22s` | TEST-22-S | DMA1 Stream6 → USART2（既有的 STM32 夹具） | Renode |

## 依赖与获取

| 依赖 | 位置 / 获取方式 |
| --- | --- |
| ARM 工具链 | `podman pull --platform linux/amd64 docker.io/wischner/gcc-arm-none-eabi`（宿主 Homebrew 版**无 newlib**） |
| Renode | `.temp/renode-linux/`（**aarch64** 二进制，须 `--platform linux/arm64` 运行） |
| Renode 配置 | 各脚本生成 `renode.config`，`HOME`/`TMPDIR` 指进工作目录 |
| FreeRTOS 内核 | `.temp/FreeRTOS-Kernel` |
| picotool | `brew install picotool`（P0 打包与烧录用） |

## 三条踩出来的规矩

1. **工作目录必须在仓库内**（`.temp/`）。Renode 容器只挂载 `$root`，
   `/tmp` 下的 `mktemp` 目录它看不见，`CreateFileBackend` 会**永久阻塞**。
2. **ARM 构建用 amd64 容器，Renode 用 arm64 容器**。写错平台会报
   `/renode/renode: not found`——不是缺文件，是架构不匹配。
3. **标 green 的判据必须能红**。本仓两次出现过「检查永远通过」：
   UF2 校验器与生成器共用错误常数、`nm` 查符号但 `-O1` 把分配器内联了。
   写新夹具时，先构造一个必须失败的红例。

## 真板说明（D-31）

RP2040 **没有模拟器**，真板只走真机测试，不设上板硬上限、以调试/仲裁必要为准。
其余能走模拟器（QEMU/Renode）的一律走模拟器。

P0 真板验收已于 2026-12-17 通过（`p0: board verified`，55 字节逐字节相同）。
