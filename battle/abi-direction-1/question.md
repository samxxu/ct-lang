---
id: abi-direction-1
head: d0953026
trigger: B-5 unresolved-owner
proposer: REQ
opposition: REVIEW
judge: EDITOR
forbidden: selfhost/**, test/**
---

# battle/abi-direction-1 — 导出 ABI 的四个方向

## 争点

上一场 [unit-parity-1](../unit-parity-1/verdict.md) 把 B-5 判为 `unresolved-owner`：同一 `struct` 在生产方与消费方尺寸不同（`sizeof=4/8`），运行静默出错。本场只解决**方向选择**，不重新裁定「一致性是否硬需求」（B-1 已判 A）。

四个立场：

| ID | 立场 | 一句话 |
| --- | --- | --- |
| A | 导出头一律给完整布局 | `pub` 退化为「可见但不能写」的约定，无私有 ABI |
| B | 带非 `pub` 字段的类型一律不透明句柄 | 只发 `struct Vis;` + 指针 API，按值不可用 |
| C | 按「布局是否完整可见」划界 | 全可见才按值；看不见只能走指针；删除双视图 |
| S | 维持双视图，只加检测 | 保留 `#ifdef CT_UNIT_PRIVATE`，用诊断/指纹兜底 |

> A / B 是两端；C 是「按声明可见性二分」的规则化中间态；S 是现状。四者都必须被认真 steelman，S 不得被当成陪跑。

## 证据底座（本场必须实际引用）

1. 实测：[2026-12-02-unit-parity-abi-code-walkthrough.md](../../docs/reviews/2026-12-02-unit-parity-abi-code-walkthrough.md) 的真实输出 `consumer sizeof=4 producer sizeof=8`、`peek(v)=0`、`arr[1].id=99`（生成物原文与失败解释见该文 §2–§6）。
2. 两条血脉合流：
   - `1e08d0c9`（2026-11-19，LANG-9 R1）引入 `#ifdef CT_UNIT_PRIVATE` 双视图；
   - `f46b5d18`（2026-11-13，P34 S11a）把「消费方发射实例 / `Option`、`Result` 层头只留前向声明」写进规范。
3. [LANG-9](../../issues/lang/lang-9-struct-field-visibility-abi.md) 原文：字段全导出的 ABI 锁死；「不透明句柄」被判为**能力缺口、不算缺陷**；处置只记提交与探针。
4. **当时无 ADR**：LANG-9 与 `1e08d0c9` 的处置记录只有提交与 `p73_*` 探针；**从未评估「同一 tag 两种尺寸」**的后果。
5. R2 的 `duplicate struct` 检测（[Parser.h.ct:3575](../../selfhost/ct-ast/frontend/parse/Parser.h.ct)）按单个 `defined` 标志在 AST 层拒绝第二个 body；[p73_abi.sh](../../test/ast/p73_abi.sh) 只覆盖**全 `pub`** 的两个 struct（不触发 `#ifdef` 分支），对双视图的字段差异结构性失明。

## 逐条判据（J-1…J-12）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 单单元 / 跨单元能力一致（REQ-UNITPARITY-1） | 同一类型在两套组织下的 `sizeof`、按值传参、数组步长一致 |
| J-2 | 声明处可静态判定「按值使用是否安全」 | 只看声明与 `pub` 标记即可判定，不依赖使用点 |
| J-3 | 私有字段可自由改动而不破坏 ABI | 加/删/重排私有字段后，消费方无需重编、行为不变 |
| J-4 | 按值可用性 | 栈上 `Vis v;`、`sizeof`、`Vis arr[n]`、按值传参是否保留 |
| J-5 | 调用方成本 | 迁移到该方向需要改多少消费方代码（访问器/指针/重编） |
| J-6 | C 宿主互操作 | `extern "C"` 头、布局稳定性、外部代码能否安全持有该类型 |
| J-7 | 与 `Vec` / `Map` 句柄先例一致 | 是否复用既有句柄语义，而不是新增第三种范式 |
| J-8 | 迁移与破坏面 | 既有 `pub struct`、包、golden、`.abi.h` 的改动量 |
| J-9 | 双视图能否干净删除 | `#ifdef CT_UNIT_PRIVATE` 是否可移除且无残留 |
| J-10 | fail-closed | 误用（按值使用不可见布局）是否在 Ct 阶段硬错，而非 `cc`/运行时 |
| J-11 | 源码兼容与 `pub` 语义 | `pub` 字段的既有含义是否保留、是否需要改写源码 |
| J-12 | 性能 | 按值复制 vs 指针间接、内联字段访问 vs 访问器调用的量级 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | REVIEW |
| judge | EDITOR（只裁方向，不代实现方选型细节） |
| 禁止触碰 | `selfhost/**`、`test/**` |

- 四个立场的 steelman 见 `positions/a.md`、`b.md`、`c.md`、`s.md`；每份必须写明「什么证据会让它认输」。
- 证据按 E1–E5 提交；`claim.md` 收「布局可见阵营（A / C）」，`counter.md` 收「隐藏布局阵营（B / S）」。
- 主张方只备料，不写 `verdict.md`；最终由 EDITOR 裁定。
- 最多 3 轮；无结论按 §7.10 出 C 或 open-question。
