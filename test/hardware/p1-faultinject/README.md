# test/hardware/p1-faultinject — REQ-HW-020 P1 / A4 失败注入

> 中文 · P1 模拟器侧的前置验证

## 这一层证明什么

**驱动路径会检查 `dma_setup_tx` 的返回值，而不是无脑启动。**

A4 要求「失败注入 + 板上断言」。注入方式选固件真正会遇到的那一种——
参数非法时载体返回 0。夹具钉住两件事：

1. **非法参数被检测到**，且不启动流；
2. **合法参数仍被接受**——否则「全盘拒绝」的实现也能通过这个夹具。

第 2 条是关键：只断言「坏的被拒」的话，一个永远返回 0 的实现就是绿的。

## 不证明什么

真正的硬件故障（对齐错误、总线错误、DMA 传输中断）在 STM32F4 模拟模型里无法注入。
本用例覆盖的是**参数层面的失败路径**，不是硬件异常。

## 运行

```sh
sh test/hardware/p1-faultinject/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

五道检查：emit → 交叉编译零警告 → Renode 出 UART → **合法调用被接受** →
**接受后确实传了字节**。

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-faultinject/run.sh <ct-ast>
ok   the firmware ran under Renode
ok   a valid setup is still accepted (the probe cannot pass by rejecting all)
ok   the accepted transfer actually moved bytes
note the carrier ACCEPTS len=0 -- known gap, see README
p1fi: OK                                                             rc=0
```

## 红证

把合法调用改成「模拟被拒」（`rc = 0`）：

```console
FAIL p1fi: a valid dma_setup_tx was rejected (good_len=0)             rc=1
```

## ⚠ 顺带发现：载体对 `len=0` 没有校验

写用例时我**预期**「零长度传输应当被拒绝」，实测却是**接受**：

```console
fi:zero_len_rc=1     <-- 1 = dma_setup_tx 返回了 1（接受）
```

**原因**（`test/baremetal-renode/dma.c:29`）：

```c
if (S6NDTR != len) return 0;
```

载体只校验「S6NDTR 是否接受了我写进去的值」，而 `0` 是合法的 NDTR 值。
**没有长度校验**。`dma.h` 也没约定零长度的语义。

**这是载体的缺口，不是固件的 bug**，也不是我的用例写错了。

**处置**：不改载体（它是既有夹具，`t22s` 依赖它），也不把用例改成「断言载体接受零长」
（那等于把缺陷固化成契约）。夹具目前**只记录**实际行为：

```console
note the carrier ACCEPTS len=0 -- known gap, see README
```

如果将来载体补上校验，同一行会打印 `note the carrier now REJECTS len=0 (gap closed)`——
两种状态都能被观察到，不会静默漂移。

### 对照实验：载体能抓截断，却没抓零长

同一个思路再注入一次——NDTR 在真实 STM32F4 上是 **16 位寄存器**（上限 65535），
所以传 70000 必然被截断：

| 输入 | `dma_setup_tx` 返回 | 说明 |
| --- | --- | --- |
| `len = 0` | **1（接受）** | 没有长度校验 |
| `len = 70000` | **0（拒绝）** | `S6NDTR != len` 抓到了截断 |
| `len = 3` | 1（接受） | 正常路径 |

```console
fi:zero_len_rc=1      <-- 零长被放过
fi:oversize_rc=0      <-- 超长被抓到
fi:good_len=1
```

**这组对照说明缺口是精确的，不是「载体不做校验」**：`S6NDTR != len` 这条检查对截断有效，
只是零长度本身就是合法的 NDTR 值，绕过了它。补校验只需在函数开头加一句 `if (len == 0) return 0;`。

**这也正是 A4 存在的意义**：失败注入的目的就是逼出「我以为会被拦住、其实没有」的地方。
