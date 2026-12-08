# v1.4.1 · JSON P-4 Ct 侧修复合集

| 项 | 值 |
| --- | --- |
| 版本 | `1.4.1`（PATCH） |
| 状态 | **已排期（2026-12-08 ～ 12-20）** |
| 性质 | 所有权/释放路径修复；不改语言语法、不改 C ABI |
| 来源 | `ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md` · [D-056](../decisions/D-056.md) |
| 目标 | 让 B（递归 ADT）在 P-4 同一组探针下零泄漏，再允许 JSON parse/emit |
| 非目标 | 不实现 JSON；不改 JSON API；不修 R4/R6 设计项 |

> 前置插队：CORE-STR（`Str` 工厂）2026-12-09；v1.4.1 从 12-10 起。

## 1 范围

| 任务 | Issue | 内容 |
| --- | --- | --- |
| R1 | [SH-143](../../issues/selfhost/sh143-return-local-container-move.md) | `return JArr(v)` 按 D-056 move，不 retain 局部容器 |
| R2 | [SH-144](../../issues/selfhost/sh144-pointer-field-overwrite-release.md) | `*p` / 字段覆写释放旧 owning 值；零值/自赋值安全 |
| R3 | [SH-145](../../issues/selfhost/sh145-use-drop-adt-field-cascade.md) | `use Drop` 宿主的 ADT 字段级联 release |
| R5 | [SH-147](../../issues/selfhost/sh147-str-rvalue-method-receiver.md) | `Str` 返回调用直接 `.to_string()` 的 codegen（独立） |

R4（ADT retain 表面）和 R6（Map 键告警）不阻塞 P-4，留 v1.4.x 设计项。

## 2 顺序与排期

| 日期 | 任务 | 验收 |
| --- | --- | --- |
| 12-10 ～ 12-12 | R1（D-056） | `arr_direct` 0 泄漏；cascade 17/17 |
| 12-13 ～ 12-16 | R2 | `set_pointer` / `set_field` 0 泄漏；整值赋值不回退 |
| 12-17 ～ 12-19 | R3 | `delete t` 0 泄漏；字段形状全绿 |
| 12-20 ～ 12-21 | R5 | 最小 repro 编译通过 |
| 12-22 ～ 12-24 | **JSON 组复跑 P-4** | B 整树 0 泄漏、ASan/UBSan 干净；外部执行 |
| 12-22 ～ 12-23 | **G-22 / SH-149** | `ct get` 真实消费链只读验证；不阻塞 P-4 |
| 12-24 | **SH-146 / SH-148 / G-15** | R4 设计、R6 告警口径、借用契约文档；不写代码 |

> R1 的语义已由 [D-056](../decisions/D-056.md) 冻结为 **move**，不再讨论 copy。

## 3 闸门

- R1–R3 全绿后，JSON 组用同一组 P-4 探针复跑；
- B 整树零泄漏前，**不进入 JSON parse/emit**；
- 若仍不绿，只修 Ct 缺口，不用 JSON 侧 workaround 冒充通过；
- A（arena）只作为“立即零泄漏交付”的退路，且必须重开 D-007。

## 4 与单写者队列的关系

v1.4.1 优先于 REF-4 R4-4：

```text
12-10 ～ 12-21  v1.4.1（SH-143 → 144 → 145，SH-147 收尾）
12-22 ～ 12-24  JSON P-4 复跑（外部）
12-22 ～ 12-31  REF-4 R4-4（顺延）
```

R4/R6 文档设计可并行，不改源码。

## 5 完成判据

- SH-143/144/145/147 各有红/绿证据；
- P-4 B 整树 `leaks` 为 0，ASan/UBSan 干净；
- `p_lang27_cascade` 17/17；
- `check-all` / seed 两轮 / goldens 绿；
- tag `v1.4.1`，JSON 组确认可进入 parse/emit。
