---
id: SH-221
title: "A10 审查发现：LineReader 累加用 (int)char，非 ASCII 输入静默出错"
status: open
area: lang
severity: P3
opened: 2026-12-17
confirmed-by: DEV（A10 生成 C 行级审查 + 本机构造复现）
---

# SH-221 · `(int)char` 依赖实现，非 ASCII 输入静默出错

| 项 | 值 |
| --- | --- |
| 模块 | `test/hardware/p1-logic/p1_logic/proto.h.ct`（A9/A10 的共享逻辑单元） |
| 严重度 | **P3**（当前输入全 ASCII 不触发；但非 ASCII 会静默出错） |
| 状态 | **open** |
| 窗口 | P1 窗口内顺手修（一处改动） |
| 锚点 | `be9e44b9e` |
| 来源 | [A10 审查记录](../reviews/2026-12-17-a10-generated-c-audit.md) §2.1 |

## 现象

生成的 C（`proto.c:32`）：

```c
sum = (sum + (int)(_self->buf[i]));
```

`buf` 的元素类型是 `char`。在 `char` 有符号的实现（ARM、x86）上，
字节 `0x80`–`0xFF` 转 `int` 是负数，`sum` 变负，`sum % 10` 为负，
`'0' + 负数` 落到 `'0'` 之前的字符。

**构造复现**（本机 `cc`，`char` 有符号）：

```c
struct S s;
s.buf[0] = (char)0xFF; s.buf[1] = (char)0xFF; s.n = 2;
/* 逐字节 (int) 累加后：sum = -2 */
printf("%c", (char)('0' + (sum % 10)));   /* 输出 '.' (0x2E)，预期 '8' */
```

实测：

```console
sum=-2  ch='.' (0x2E)
```

## 影响

- **当前不触发**：`host_check.ct` 与 `board.ct` 喂的都是 ASCII（`"abc\nxy\n\n"`）；
- **非 ASCII 会静默出错**：二进制帧、UTF-8 文本、任何高位字节；
- 与 A2/A9 无冲突——那两个夹具用的是 ASCII 输入，不受影响。

## 修法

```ct
sum = sum + (int)(unsigned char)self->buf[i];
```

一处改动，不改协议语义，ASCII 输入下输出不变。

## 为什么不在 A10 记录里直接修

A10 是**审查记录**：它描述被审对象在某一锚点的状态。
一边审一边改会让记录与被审对象不一致，复核者无法对照。
**先记录，后修**，修完再更新记录并注明。

## 验收

- 非 ASCII 输入的累加结果为非负（新的单元断言或夹具用例）；
- ASCII 输入的 host/board 记录**逐字节不变**（`p1-logic` 仍绿）；
- A10 记录 §2.1 更新为「已修」，并注明修复锚点。

## 处置（DEV，2026-12-17）

**已修**。`test/hardware/p1-logic/p1_logic/proto.h.ct:52` 改为：

```ct
sum = sum + (int)(unsigned char)self->buf[i];
```

**验证**：

| 输入 | 修复前 | 修复后 |
| --- | --- | --- |
| ASCII `"abc\nxy\n\n"` | `F F F R L3:4 F F R L2:1 R L0:0 SEEK 8` | **完全相同**（`p1log: OK`） |
| 两个 `0xFF` + `\n` | `sum=-2`，输出 `.`（0x2E） | **`L2:0`**（510 % 10 = 0） |

命令：

```console
$ sh test/hardware/p1-logic/run.sh <ct-ast>
ok   host and board transcripts are byte-identical
ok   the transcript exercises the machine (L3:4 present)
p1log: OK
```

非 ASCII 用例是本机的临时探针（未入库）——它可以做成 `p1-logic` 的常驻断言，
但那会让夹具承担「协议正确性」而不只是「A9 等价性」，本条不做。

A10 审查记录 §2.1 已同步为「已修」。
