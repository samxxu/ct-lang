# 2026-12-19 · Ct→ESP32 可行性实测（blinky 全链路）

> 性质：真机一次性验证证据归档（D-51 口径：执行前口径定死、红→绿证完整、执行后归档封存）。
> 结论：**Ct→ESP32 可行**——`--emit-c` 产物为平台无关 C，Xtensa 工具链编译、无 SDK 自主运行、板上节奏符合规格。
> 关联：[hardware-readiness](https://github.com/samxxu/ct-governance/blob/main/docs/planning/hardware-readiness-requirements.md)（D-53 / REQ-HW-026 / REQ-HW-027）· [esp32-pilot 卡](../../issues/testing/esp32-pilot.md)

## 环境与设备

| 项 | 值 |
| --- | --- |
| 板 | ESP32-D0WD-V3 rev v3.1（Xtensa LX6 双核，MAC `f4:65:0b:d6:3b:9c`，DOIT 类 devkit，板载蓝灯 = GPIO2，电源红灯不计） |
| 串口 | CH340 `/dev/cu.usbserial-2140`（esptool v5.7.0 全通） |
| 工具链 | `xtensa-esp-elf-gcc 16.2.0`（crosstool-NG release `esp-16.2.0_20261109`，aarch64-apple-darwin tarball 解压至 `~/.local/share/xtensa-esp-elf`；**brew 无此包**，`espressif/tap` tap 已被官方删除，唯一来源 = GitHub releases） |
| 编译器 | `ct`（seed v1.8.2 行为同安装版：`main`/`ct_` 前缀名透传，其余用户符号加 `ct_` 前缀） |

## 链路（全部无 ESP-IDF / SDK）

```
esp32_blinky.ct --ct--> esp32_blinky.c --xtensa-gcc+entry.S+blinky.ld--> ct_blinky.elf
    --esptool elf2image--> ct_app.bin --write-flash 0x10000--> 板上运行
```

四件套（落 `/tmp/esp-blinky/`，真机一次性验证不进常规夹具）：

| 文件 | 角色 | 归属 |
| --- | --- | --- |
| `esp32_blinky.ct` | Ct 源：`#ct-raw` 透传 MMIO/内联汇编，`int main(void)` + 主循环节奏逻辑走 AST | Ct |
| `entry.S`（4 行） | 装栈（`movi a1, 0x3FFE0000`）+ `call0 main` | 标准 C freestanding |
| `blinky.ld` | 全 IRAM 链接（iram 0x40080000 / dram 0x3FFB0000），无 flash cache、无 libc | 标准 C 工具链 |
| `partition.bin` + 借 MicroPython bootloader（0x1000） | second-stage 加载 factory app @0x10000 | 标准 C 工具链 |

## 红→绿证（踩坑实录）

| # | 现象 | 根因 | 处置 | 状态 |
| --- | --- | --- | --- | --- |
| 1 | 首烧后灯不闪，串口见 `ota data partition invalid and no factory` | 板上原 ESP-AT 固件的 `otadata` 恰在 0x10000，被我们的 app 覆盖；bootloader 捡起别处残留旧固件（wifi 日志为证） | 补分区表 | 红 |
| 2 | 手写分区表被拒：`Incorrect MD5 checksum` | MD5 记录布局错——真格式为 `EBEB + FF×16 + digest(16B)`（34 字节，digest 在偏移 18，覆盖全部 entry） | 改用 MicroPython 固件内自带标准分区表（factory 恰在 0x10000 / 1.94MB） | 绿 |
| 3 | 入口符号被发射为 `ct_app_main` | 发射器对非 `main`/`ct_` 前缀名统一加 `ct_` 前缀，非 pub 加 `static` | USER 裁定入口完全遵照标准 C → 入口命名 `main`（发射器完整特判：逐字保留、不加 static、无 pub 必要）；契约落库 **REQ-HW-026** + 门禁 `test/gates/entry_c_name.sh`（check-all 13g，阳性对照 + 红注入） | 绿 |
| 4 | 节奏呈「两次长灭一次双跳」（周期 6s） | ESP32 复位后 CPU 默认 **80MHz**，裸机未配时钟；延时基准误按 240MHz 计算全体 ×3 | 基准改 80000000u；时钟管理归 C 侧启动层（同 REQ-HW-024 口径），提频属后续项 | 绿 |

## 验收观察（USER 实测）

- C 版先行验证链路，CT 版同链路复验：板上节奏 = 单跳秒「亮100→灭900」、双跳秒「亮100→灭50→亮100→灭750」（每秒一跳、逢偶数次连跳两次隔 50ms、跳宽 100ms）——USER 确认符合
- 串口日志（复位捕获）：bootloader 静默加载 factory app，无分区表报错、无重启循环
- 镜像：app 256B（单 IRAM 段 0xB8），`main @ 0x4008002c` 逐字保留

## 结论与边界

- ✅ 可行：Ct 写 ESP32 固件全链路通；`--emit-c` 是平台无关 C（修正 hardware-readiness 原记录「`--emit-c` 目标为 ARM Thumb」的过时结论）
- 边界（后续卡范围，见 REQ-HW-027）：UART 通道（当前固件哑）、启动层规范化、MMIO/寄存器层约定、时钟管理
- 本验证按 D-51 一次性封存，不进常规回归；ESP32 pilot 后续真板动作以 [esp32-pilot 卡](../../issues/testing/esp32-pilot.md) 口径为准
