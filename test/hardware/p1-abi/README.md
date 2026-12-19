# test/hardware/p1-abi — REQ-HW-020 P1 / A6 ABI 冒烟与调用约定

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**Ct 生成的代码能调用手写 C，且调用边真实存在；P1 补齐 struct 按值/返回、
跨边界 varargs 与 C → Ct 回调。**

链接在一起本身证明不了什么——两个目标文件可以并存在镜像里、彼此从不相遇。
真正的问题是：emitted C 能否按 C 调用约定调到 C HAL。本用例在**指令级**判定：

- 反汇编里必须有 `bl <sym>` 指向 C 侧符号；
- **`main`（由 `.ct` 生成）必须直接调用**，不能是载体内部自调。
- P1 追加运行部分：`struct Pair` 按值传入 C、由 C 按值返回、C 变参函数，
  以及 C shim 回调 `pub` Ct 函数；Renode 的 UART 输出必须与 `expected.out`
  逐字节相同。

## 不证明什么

RTOS 任务切换/优先级/栈空间由 `p1-rtos` `p1-isr` 的覆盖范围分别负责；
本用例只钉住 C ABI 的传参、返回、变参和回调调用边。

## 运行

```sh
sh test/hardware/p1-abi/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

七道检查：emit → 混合链接零警告 → **每个 C 侧符号都有 `bl` 调用边** →
**`main` 直接调用 `uart_puts`** → **C shim 调到 `pub` Ct 函数** →
Renode 运行 → **UART 输出与 `expected.out` 逐字节相同**。

## 红绿实测（2026-12-17）

```console
$ sh test/hardware/p1-abi/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   C and Ct objects link into one image with no warnings
ok   7 cross-language call edge(s) present in the disassembly
ok   the generated main calls into the C HAL directly
ok   the C shim calls the pub Ct function directly
ok   the ABI probe ran under Renode
ok   struct/varargs/callback values match expected.out
p1abi: OK                                                            rc=0
```

`expected.out` 的关键值：

```text
abi:sum=7        struct Pair{3,4} 按值传入 C
abi:make=30      C 按值返回 struct Pair{10,20}
abi:var=6        C 变参函数 shim_vsum(3,1,2,3)
abi:callback=15  C shim 回调 pub Ct 函数 ct_abi_add(7,8)
abi:done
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
链接与调用都成立。P1 的调用边还包含 `shim_pair_sum` / `shim_pair_make` /
`shim_vsum` / `shim_call_ct`，覆盖 C ABI 的 struct 值传递、返回值与变参。
