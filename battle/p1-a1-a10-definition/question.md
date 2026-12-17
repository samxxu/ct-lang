---
id: p1-a1-a10-definition
head: c08a2bcd7
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, tools/**
---

# battle/p1-a1-a10-definition — 「A1–A10」这十条到底指什么

## 争点

REQ-HW-020 的 P1 验收写：

> P1：一个 ISR + 一个 DMA 通道通过 **A1–A10**

D-26 与 D-103 同样引用这个说法：

```console
$ grep -rn "A1–A10" docs/planning/ docs/decisions/
docs/planning/hardware-readiness-requirements.md:131:  P1：一个 ISR + 一个 DMA 通道通过 A1–A10；...
docs/planning/task-dispatch-2026-12-13.md:37:   P1 = ISR + DMA 通道过 A1–A10 + ...
docs/decisions/D-103.md:15:   A1–A10，生成 C 与手写 C 的体积/周期/栈对比
```

**三处都只是引用，没有一处定义。** 全仓搜不到 A1…A10 各条的正文。

**P1 窗口是 12-22～01-08**，就在五天后。没有清单就无法判定验收是否通过。

## 现状：DEV 已按自己的理解做了 11 个夹具

`test/hardware/` 下的探针与它们对应的判据：

| 夹具 | DEV 认为它覆盖的 A 项 | 依据 |
| --- | --- | --- |
| `p1-isr` | A3（中断确实触发） | 自有判断 |
| `p1-dma` | A4（DMA 传输完成、payload 完整） | 自有判断 |
| `p1-mem` | A5（ISR 内无分配） | `isr-dma-cache-matrix.md` REQ-HW-023 |
| `p1-abi` | A6（跨语言调用边） | 自有判断 |
| `p1-size` | A7 体积 | 自有判断 |
| `p1-timing` | A7 时序 | 自有判断 |
| `p1-stack` | A3 + A5（栈高水位） | 矩阵 I-4 |
| `p1-debug` | A8（源码级调试） | 自有判断 |
| `p1-rtos` | D-32 RTOS 候选 | 自有判断 |
| `p1-faultinject` | A4 失败路径 | 自有判断 |

**问题**：A1、A2、A9、A10 **完全没有对应**，而 DEV 无法凭空补——不知道它们要求什么。

## 两条互斥的解释

| 解释 | 含义 | 后果 |
| --- | --- | --- |
| **甲：A1–A10 是既有清单，只是没落在本仓文档里** | 清单在别处（外部提案、battle 记录、或从未写下的口头共识） | 需要把它找出来或重写 |
| **乙：A1–A10 从未被定义，是单个占位符** | 「通过 A1–A10」这句话本身不成立 | 需要 REQ 重新定义验收判据，或改为按现有夹具逐项列 |

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 本仓是否有任何地方定义了 A1…A10 | 全仓 grep（不只 docs/），给出命中清单 |
| J-2 | 若无，是否有可追溯的原始提案 | 查 `battle/`、`issues/`、`docs/decisions/` 的出处字段 |
| J-3 | DEV 的 11 个夹具覆盖了其中哪些 | 按 J-1 的结论对照 |
| J-4 | 缺口（A1/A2/A9/A10）在 P1 窗口内能否补齐 | 看窗口余量与所需条件（是否要真板） |
| J-5 | 若采乙，验收判据应改成什么 | 给出可执行、可核对的替代写法 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, tools/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不改任何验收判据**，只裁定 A1–A10 是否存在、缺什么、怎么补。
- **单会话偏离**：三席同源，不得宣称独立复核。
