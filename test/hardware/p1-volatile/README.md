# test/hardware/p1-volatile — REQ-HW-020 P1 / **A2 寄存器与 volatile**

> 中文 · 提案 §4 的 A2：「读写宽度、顺序、位操作与手写 C 一致；反汇编确认未被意外优化」

## 这一层证明什么

**Ct 生成的 volatile 访问，在反汇编里与手写 C 逐条一致——宽度、顺序、位操作都没被优化掉。**

「编译通过」**不是** A2。被优化器合并、加宽或删掉的访问照样编译通过，
只在板上才暴露：寄存器忽略回读、LED 永远不翻转。

## 做法

同一段序列写两遍：

| 文件 | 内容 |
| --- | --- |
| `prog.ct` | Ct 源码，`static volatile unsigned int g_reg` + 三次写一次读 |
| `hand.c` | **逐字对应**的手写 C 参考 |

两份都 `-O1` 编译、`objdump` 反汇编，然后比**指令**：

1. 生成 C 里 4 次访问都在；
2. `str` / `ldr` / `orr.w` / `bic.w` 的条数 Ct **不少于**手写 C；
3. **没有**窄化访问（`ldrb`/`strb`/`ldrh`/`strh`）——32 位寄存器必须按自己的宽度碰；
4. 读-改-写是**先 load 后 store**（反过来就是丢了读改写）。

## 一个实测发现：函数会被内联并改名

`a2_sequence` 在生成的 C 里叫 `ct_a2_sequence`，且 `-O1` 后**被内联进 `main`**——
符号表里根本没有这个函数。

所以夹具**不按函数名断言**，按**指令模式**断言。按函数名找会永远找不到，
写成一个「找不到就跳过」的判断，就成了假绿。

实测的指令序列（Ct 与手写 C 一致）：

```asm
str   r2, [r3]        ; 1. 存字
ldr   r2, [r3]        ; 2a. 读
orr.w r2, r2, #256    ; 2b. 置位 bit 8
str   r2, [r3]        ; 2c. 写回
ldr   r2, [r3]        ; 3a. 读
bic.w r2, r2, #1      ; 3b. 清 bit 0
str   r2, [r3]        ; 3c. 写回
ldr   r3, [r3]        ; 4. 读
```

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-volatile/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   the generated C keeps 3 volatile stores and 4 loads
ok   both compile; disassembly captured
ok   instruction counts: Ct >= hand for str/ldr/orr.w/bic.w
ok   no narrowed accesses: the 32-bit register is touched at full width
ok   the read-modify-write is load-then-store in the emitted code
p1vol: OK                                                        rc=0
```

## 红证（关键——这条检查是真的）

把 `prog.ct` 的 `static volatile` 去掉一个词：

```console
$ sed -i '' 's/^static volatile unsigned int g_reg;/static unsigned int g_reg;/' prog.ct
$ sh test/hardware/p1-volatile/run.sh <ct-ast>
ok   the generated C keeps 3 volatile stores and 4 loads
ok   both compile; disassembly captured
FAIL p1vol: Ct emitted 0 'str' but hand-written C has 3
  the optimiser merged or dropped an access on the Ct side          rc=1
```

**优化器把三次 store 全删了。** 注意「生成 C」那一项仍然是绿的——
源码层面访问还在，是**编译成指令时**被消掉的。
这正是为什么 A2 必须看反汇编而不是看生成的 C。

## 不证明什么

- **真实外设行为**：`g_reg` 是载体内的普通内存，不是真寄存器。它证明的是「访问没被优化掉」，
  不是「写外设生效」——后者要真板（D-31 一次性口径）；
- **`volatile` 的内存序**：单核单线程下不涉及；
- **编译器版本差异**：指令序列随 GCC 版本可能变，本夹具比的是**同一次编译**里
  Ct 与手写 C 的差异，不是绝对指令序列。
