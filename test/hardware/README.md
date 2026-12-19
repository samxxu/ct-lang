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
| `p1-nested` | A3 | **高优先级 SysTick 抢占低优先级 IRQ0**（自旋等待 tick 前进） | Renode |
| `p1-dma` | A4 前置 | 传输完成、payload 完整 | Renode |
| `p1-mem` | A5 前置 | 链接期无分配器、静态占用 | ARM 工具链 |
| `p1-abi` | A6 | **指令级**调用边 + struct 按值/返回、varargs、C→Ct 回调运行验证 | ARM 工具链 + Renode |
| `p1-size` | A7 前置 | 与手写 C 的体积比 | ARM 工具链 |
| `p1-debug` | A8 前置 | 断点命中、**映射指回 `.ct`** | Renode + gdb-multiarch |
| `p1-rtos` | D-32 RTOS | FreeRTOS 双任务 + 队列，字节精确 | FreeRTOS + Renode |
| `p1-stack` | A3 + A5 | **栈高水位实测**（图案填充 + 扫描） | Renode |
| `p1-faultinject` | A4 | DMA 失败路径被检测；**暴露载体无长度校验** | Renode |
| `p1-timing` | A7 | 固定负载的 **SysTick 周期数**（1108） | Renode |
| `p1-volatile` | **A2** | **反汇编对照**：volatile 访问宽度/顺序/位操作 | 容器（arm-none-eabi）|
| `p1-logic` | **A9 + A10** | **host/board 双跑**逐字节相同；host 生成 C 过 ASan/UBSan | Renode |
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

## 一个待确认的 CI 疑点（2026-12-17 观察，未处置）

`ci.yml` L48-55 从官方 `renode-1.17.0.linux-portable.tar.gz` 解压到 `.temp/renode-linux/`，
随后 L58 直接执行 `.temp/renode-linux/renode`。但实测该 tarball **不含名为 `renode`
的可执行文件**——只有 `Renode.dll` 与一堆 `.so`：

```console
$ curl -fsSL -o r.tgz .../renode-1.17.0.linux-portable.tar.gz
$ tar -xzf r.tgz --strip-components=1 && ls | grep -x renode
（无输出）
$ tar -tzf r.tgz | grep -E '/renode$'
（无输出）
```

而本机 `.temp/renode-linux/renode` **是存在的**，且是 `ELF 64-bit ARM aarch64` ——
与那个 portable 包（x86_64 的 .NET 发行）不是同一种东西。本机这份来源不明。

**两条互斥的解释**：①CI 那段其实没跑通过（或有前置步骤未在此文件内）；
②官方包在某次更新后改了布局。**我无法判定是哪一种**，也不应在这里替 CI 改配置
（DB-5：发现别处问题只登记不代改）。

**对 P1 的影响**：P1 夹具在本地靠 `.temp/renode-linux/`（aarch64 + 容器）验证，
不依赖 CI 这条路径。若要在 CI 里跑 `run-all.sh`，**必须先查清上面这个问题**，
否则会挂在一个「可执行文件不存在」上。留给 CI 线或 P1 窗口处理。
