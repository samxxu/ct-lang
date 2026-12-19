# test/hardware/p1-logic — REQ-HW-020 P1 / **A9 回归（前半）**

> 中文 · A9：「host mock 与目标板测试都通过；生成 C 与手写 C 的差异可解释」

## 这一层证明什么

**同一份逻辑单元，在 host 上和板上跑出的记录逐字节相同。**

host 侧同时用 ASan/UBSan 跑同一份生成 C，补上 A10 记录的动态检测缺口：
没有越界、符号溢出或 sanitizer 报告。

A9 的前半要求 host 与目标板**都通过**。只有把逻辑抽成不碰硬件的单元，
两边的运行才可比——所以机器本体放在 `p1_logic/proto.h.ct`，
没有寄存器、没有 UART、没有时钟。

| 文件 | 角色 |
| --- | --- |
| `p1_logic/proto.h.ct` | **机器本体**：纯逻辑，字节进、字节出 |
| `host_check.ct` | host 驱动，用 `printf` 打印 |
| `board.ct` | 板驱动，用载体的 UART 打印 |
| `run.sh` | 跑两遍、比字节 |

## 协议

一个行读取器：累积字节，遇 `\n` 输出 `L<长度%10>:<字节和%10>`。

选它是因为**任何一处回归都会改变记录**：缓冲位置错、丢字节、算错和——
三种都会变，而不是挂住。

实测输出：

```console
F
F
F
R L3:4      <- "abc"
F
F
R L2:1      <- "xy"
R L0:0      <- 空行
SEEK 8
```

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-logic/run.sh <ct-ast>
ok   the logic unit runs on the host
ok   the generated C is clean under ASan/UBSan
ok   the same unit compiles for the board
ok   the same unit runs on the board
ok   host and board transcripts are byte-identical
ok   the transcript exercises the machine (L3:4 present)
p1log: OK                                                        rc=0
```

## 红证（这条检查是真的，而且形式值得记）

把 `proto.h.ct` 里 `self->buf[self->n] = c;` 改成 `= (char)(c + 1);`：

```console
ok   host and board transcripts are byte-identical
FAIL p1log: the expected response L3:4 is missing -- the transcript is not
  exercising the machine, so an equal-vs-equal comparison proves nothing
```

**注意：host 与 board 仍然一致——两边都变错了。**
抓到它的是最后那条**反空转断言**，不是比对本身。

这正是为什么那条断言不能省：只比「两边是否相同」的夹具，
在逻辑整体坏掉时会**假绿**——两边错得一模一样。

## 不证明什么

- **A9 的后半**：「生成 C 与手写 C 的差异可解释」是一份**书面说明**，不是这个脚本。
  它和 A10 同类，需要记录入 `docs/reviews/`；
- **全量动态覆盖**：ASan/UBSan 只跑 host 驱动；目标板固件仍由 Renode 运行，
  sanitizer 不在 Cortex-M4 交叉构建里；
- **真实传输**：板上用 UART，不是 USB CDC；传输层由 P0 覆盖；
- **并发**：单线程顺序喂字节。

## 与 A2 的区别

`p1-volatile` 比的是**指令**（Ct 生成 vs 手写 C，看优化有没有动访问）；
本夹具比的是**行为**（host vs 板，看同一逻辑两头是否一致）。
两者都叫「对照」，但对照的对象不同。
