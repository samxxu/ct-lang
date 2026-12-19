# test/hardware/esp32 — REQ-HW-027 ESP32 pilot 支持面

> 硬件线；按 D-51：真机证据开工前定死、一次性执行后封存，不进常规 CI。

## 模板内容

- `entry.S`：装栈 `0x3FFE0000` + `call0 main`；
- `link.ld`：代码进 IRAM、数据/BSS 进 DRAM，无 flash cache、无 libc；
- `blinky.ct`：可行性实测的 GPIO2 闪灯样例（`#ct-raw` MMIO + Ct AST 主循环）；
- `uart0.ct`：pilot 串口通道，UART0 轮询输出 `ct esp32 pilot\r\n`（`#ct-raw` 只包 MMIO）。

## 构建（本地工具链验证）

```sh
~/.local/share/xtensa-esp-elf/bin/xtensa-esp32-elf-gcc \
    -nostdlib -T test/hardware/esp32/link.ld test/hardware/esp32/entry.S \
    "$(pwd)/.temp/uart0.c" -o "$(pwd)/.temp/uart0.elf"
```

`uart0.c` 由当前 `ct` 生成：

```sh
ct --c-boundary=allow --emit-c test/hardware/esp32/uart0.ct -o .temp/uart0.c
```

## 真机验收口径（D-54 / REQ-HW-027）

- 串口 115200，抓取原始字节：期望 `ct esp32 pilot\r\n`（`od -c` 口径）；
- 烧录布局：bootloader 0x1000 / 分区表 0x8000 / factory app 0x10000；
- 真机执行按 D-51 一次性封存；本目录不自动烧录、不进 CI。
