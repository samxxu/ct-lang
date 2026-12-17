# test/hardware/p1-abi — REQ-HW-020 P1 / A6 ABI 冒烟

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**Ct 生成的代码能调用手写 C，且调用边真实存在。**

链接在一起本身证明不了什么——两个目标文件可以并存在镜像里、彼此从不相遇。
真正的问题是：emitted C 能否按 C 调用约定调到 C HAL。本用例在**指令级**判定：

- 反汇编里必须有 `bl <sym>` 指向 C 侧符号；
- **`main`（由 `.ct` 生成）必须直接调用**，不能是载体内部自调。

## 不证明什么

RTOS 集成、跨边界 varargs、**struct 按值传参的 ABI**——需要更丰富的载体，留给 P1 窗口。

## 运行

```sh
sh test/hardware/p1-abi/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

四道检查：emit → 混合链接零警告 → **每个 C 侧符号都有 `bl` 调用边** →
**`main` 直接调用 `uart_puts`**。

## 红绿实测（2026-12-17）

```console
$ sh test/hardware/p1-abi/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   C and Ct objects link into one image with no warnings
ok   3 cross-language call edge(s) present in the disassembly
ok   the generated main calls into the C HAL directly
p1abi: OK                                                            rc=0
```

红证（从 `.ct` 里删掉所有 `uart_puts`/`uart_putu` 调用，只留链接）：

```console
ok   C and Ct objects link into one image with no warnings
FAIL p1abi: nothing calls 'uart_puts' -- the object is linked but unused   rc=1
```

**注意红证的第一步仍是 `ok`**——把 C 目标文件放进去链接永远会成功。
能区分「链上了」与「调得动」的只有反汇编里的调用边，这就是本用例存在的理由。

## 实测到的调用边

```console
$ arm-none-eabi-objdump -d fw.elf | sed -n '/<main>:/,/^$/p' | grep 'bl'
bl  8000358 <uart_puts>
bl  8000358 <uart_puts>
bl  8000300 <uart_putu>
bl  8000358 <uart_puts>
```

`board.c` / `clock.c` / `dma.c` 是纯 C，`.ct` 源码直接调用其中的函数，
链接与调用都成立。
