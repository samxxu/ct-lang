# ESP32 · pilot 支持面（REQ-HW-027）

| 项 | 值 |
| --- | --- |
| 模块 | 硬件线（REQ-HW-027） |
| 类型 | 支持面缺口：可行性已实测通过，「能跑」→「能用」三缺口 |
| 严重度 | Low（不阻塞任何主线；纯增量） |
| 状态 | **verified**（2026-12-20：三缺口真板验收通过、证据归档封存；REV 复核挂 REV 窗签收） |
| 窗口 | **12-26～12-31**（D-54，硬件线原 P0 窗腾出；不占 selfhost 单写者） |
| 真机口径 | D-51 全局原则：一次性做好、证据口径开工前定死、此后封存 |

## 可行性依据（2026-12-19，先行证据）

[2026-12-19 Ct→ESP32 可行性实测](../../docs/reviews/2026-12-19-ct-esp32-feasibility.md)：
blinky 全链路（Ct → emit-c → xtensa-esp-elf-gcc 16.2.0 → 全 IRAM 链接 → esptool elf2image → 板上运行）通过，
USER 确认节奏符合规格；入口符号标准 C 契约已落库 REQ-HW-026 并挂门禁（check-all 13g）。

## 范围（三缺口，验收真板）

| # | 缺口 | 内容 | 验收 |
| --- | --- | --- | --- |
| ① | UART 通道 | UART0 轮询输出（`#ct-raw` 写 `UART0` 寄存器或 shim），115200；pilot 证据通道 | 串口逐字节日志（`od -c` 口径，同 RP2040 p0） |
| ② | 启动层规范化 | entry stub + 链接脚本 + 时钟基准（80MHz 现状文档化；提频到 240MHz 为可选项，需 RTC/PLL 寄存器序列）模板化，进 `test/hardware/esp32/` | 与 `test/hardware/p0/` 同口径可复现 |
| ③ | MMIO/寄存器层约定 | `#ct-raw` 边界用法、GPIO/定时器的 Ct 写法约定 | 一份 bindings 约定文档 + 编译通过的夹具 |

## 约束

- 证据口径开工前定死（① 的日志格式 + ② 的复现命令序列），按 D-51 执行后封存
- 烧录工具 esptool v5.7 已通；bootloader/分区表沿用 MicroPython 标准件（可行性实测已验证）
- 不改发射器（REQ-HW-026 门禁保证入口契约）；`#ct-raw` 之外的 Ct 代码保持 strict 边界
- 分区表/固件布局：bootloader 0x1000 / 分区表 0x8000 / app 0x10000（factory）

## 实现与证据（2026-12-20）

- 已落 `test/hardware/esp32/`：`entry.S`、`link.ld`、`blinky.ct`、`uart0.ct`、`README.md`、`MMIO.md`；
- UART0 轮询输出真机通过：115200 串口收到 `ct esp32 pilot\r\n`（见 [真机证据](../../docs/reviews/2026-12-20-req-hw-027-esp32-uart.md)）；
- 启动模板与 MMIO/寄存器约定已按 D-51 口径固化；真机证据封存。
- 仍待 REV 复核。
