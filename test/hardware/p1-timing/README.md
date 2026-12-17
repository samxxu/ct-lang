# test/hardware/p1-timing — REQ-HW-020 P1 / A7 时序

> 中文 · P1 模拟器侧的前置验证

## 这一层证明什么

**固定工作负载消耗多少个 SysTick 周期，有数字可查。**

A7 要「关键路径周期数」。Renode 的 STM32F4 模型**没有指令计数器**，
但载体已经驱动 SysTick，所以单位是「SysTick 周期」——足以比较两个实现、
足以抓住让负载变成病态慢的改动；**不足以当作纳秒口径**，也不能被那样引用。

## 不证明什么

- **真实周期数/纳秒数**：需要 cycle-accurate 模型或真板逻辑分析仪；
- **ISR 延迟**：需要可注入中断并按周期计时的机制；
- **跨平台可比性**：Renode 的 TCG 执行速度与真机无关，这个数字只在与自己比时有意义。

## 运行

```sh
sh test/hardware/p1-timing/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

五道检查：emit → 交叉编译零警告 → Renode 出 UART → **周期数 > 0** →
**不超过记录上限（10000）**。

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-timing/run.sh <ct-ast>
ok   the firmware ran under Renode
ok   workload measured at 1108 SysTick period(s)
ok   the count is within the recorded envelope (baseline 1108, limit 10000)
p1tm: OK                                                             rc=0
```

## ⚠ 两次踩空，都记在这里

### 一：3 次循环 → 测出 0

首版负载沿用其它探针的「3 次状态机转移」：

```console
tm:before=0
tm:after=0          <-- 一个 tick 都没跨过
```

**不是负载太快，是仪器分辨率不够**：Renode 会推进 SysTick，但要足够长的执行才跨过
哪怕是 `TICK_RELOAD=1000` 的一格。

### 二：把 reload 调小没用

试过 `TICK_RELOAD` 从 `0xFFFFFF` 降到 `1000`，结果仍是 0——**缩短 tick 周期不解决问题**，
因为工作负载本身在一个 tick 内就跑完了。

### 修法：把负载加长到能落在刻度上

`200000` 次循环 → **1108 个周期**。

**关键是夹具拒绝 0**：`delta <= 0` 判**失败**，理由是「低于仪器分辨率，这次测量什么也没测」。
如果不这样，一个永远返回 0 的探针会一直绿——那正是前几轮 `nm` 假绿、
UF2 自证其错的同一个坑。

## 红证

把负载改回 3 次：

```console
FAIL p1tm: 0 SysTick periods elapsed -- the workload is below the
  instrument's resolution, so this run measures nothing. Lengthen it.     rc=1
```

## 上限的含义

上限 10000（基线的约 9 倍）**不是性能预算**，是「病态回归」哨兵。
真正的性能门限要等 A7 在 P1 窗口用真板或 cycle-accurate 模型重新定标。
