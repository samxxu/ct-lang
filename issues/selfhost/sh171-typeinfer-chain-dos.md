# SH-171 · TypeInfer 链式输入 O(N³) 超时

| 项 | 值 |
| --- | --- |
| 模块 | semantics / TypeInfer |
| 严重度 | **P1（DoS）** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 8db07967f、87e5aa780、3beb54b8e、d8404c441（ALG-3 基准入库；1200 层链 19.7s→1.8s 且超 128 层明确拒绝，DoS 消除）；REV 复核窗签收挂账。线性化残余性能债已按卡内「遗留」段另立卡处置。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | SEC 批 01-27～02-02（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-4 |

## 现象

- `q->p->p...` 300 节点 >3s；
- `p[0][0]...` 1000 节点 >6s；
- `tc_expr_type_text` 每层 malloc 64KB，并重走前缀；
- <1KB 输入可 CPU DoS。

## 修复

- memoize 链式类型；
- 避免每层 `TEXT_LIMIT` 分配；
- member/arrow/deref/index 改迭代；
- 加规模基准。

## 验收

- 1KB/10KB 链在时间上限内；
- 输出语义不变；
- 无新增泄漏；
- benchmark 进 ALG-3。

## 处置（DEV，2026-12-21）

- 复现：`q->p` 600 层 3.3s、1200 层 19.7s（超线性）；采样热点 `TypeInfer.tc_expr_type_text` → `tc_expr_member_or_arrow`，每层 `malloc(TEXT_LIMIT)` 且从根重算。
- 尝试：按节点 memo 使夹具降到 35ms，但**自举失败**（`Symbols.type.ct:1724 cannot infer the receiver type for a type-host map`），已回退（battle `sh171-chain-fix` 明令禁止该路线）。
- 采用 battle 裁决的兜底 D：`tc_expr_member_or_arrow` 对超过 **128 层**的成员链报 `member chain is too long (limit 128); split it into intermediate locals`，把 DoS 变成可诊断的拒绝。
- 红证：`test/ast/sh171_chain_type_cost.sh`（`baseline: 8db07967f`；1200 链节 19.7s）。
- 绿灯：夹具 3/3（1200 层带诊断拒绝、600/1200 近似线性、1200 层 8s 内）；`check-seed` 两轮逐字节（自举不受影响）；`g1`、`type_cap_report --check`、p88（`emitted_after` 193433）、`check-all` 16 硬门禁通过。
- 未做：真正的线性化（迭代式前缀求值）仍为性能债，需另立卡。

## ALG-3 规模基准（2026-12-22）

卡面「加规模基准」由统一入口提供：`bash test/bench/alg3_lookup_scale.sh <ct-ast>`（`test/bench/` 目录首个基准）。它按 D-083 §2 的 ALG 模板覆盖本卡涉及的调用规模。

实测（`f2575911d` 树上的编译器）：

```
ALG-3 symbol/type lookup scale
case              input      wall      result
member-200         708B     356 ms  rc=0
member-400        1308B     931 ms  rc=0
member-1200       3708B    1842 ms  rc=0
stars-2000        2048B      13 ms  rc=0
stars-10000      10048B      20 ms  rc=0
decls-5000      107813B      43 ms  rc=0
decls-20000     457813B     133 ms  rc=0
```

**观察（如实记录）**：`member-*` 行仍呈超线性（200→400 链节 ≈ 2.6×），这是 SH-171 兜底（128 层上限）之后的**残余性能债**，见本卡「遗留」段；`stars-*` 与 `decls-*` 已近似线性（SH-172/SH-173 的修复目标达成）。

## 遗留（2026-12-22）

**真正的线性化未做**：本卡的处置（battle `sh171-chain-fix` 兜底 D）用 128 层上限把超长链变成明确诊断，消除了 19.7s 的 DoS，但没有把 `tc_expr_member_or_arrow` 的前缀重算改成迭代式。

`test/bench/alg3_lookup_scale.sh` 的实测仍显示残余超线性：

| 规模 | 耗时 |
| --- | --- |
| member-200（708 B） | 356 ms |
| member-400（1308 B） | 931 ms |
| member-1200（3708 B） | 1842 ms |

200→400 链节约 2.6×，高于线性的 2×。**目标**：在 128 层上限内做到近似线性；**约束**：跨调用 memo 已实测破坏自举（`Symbols.type.ct:1724`），只可走迭代式前缀求值。
