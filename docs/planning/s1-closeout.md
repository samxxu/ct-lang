# S1 收口卡（GLM，2026-12-12）

| 项 | 值 |
| --- | --- |
| 性质 | 计划/验收口径文档；**不含代码改动** |
| 作者 | GLM（排期/文档执行者；[handoff](glm-handoff.md) H-02） |
| 范围 | S1-05、S1-06 的收口口径与证据归集 |
| 签收 | **未签**：S1-06 复核归 REV `review-p42`；S1 收口结论归 REV/EDITOR（本文不得自签） |
| 依据 | [任务板](oo-task-board.md) §4 S1-03 交接记录 · [SH-181](../../issues/selfhost/sh181-strict-boundary-test-helpers.md) · [D-087](../decisions/D-087.md) §3 |

## 1 S1 已完成部分（汇总）

| ID | 内容 | 证据 |
| --- | --- | --- |
| S1-01 | TModule DDR / 48 方法 / 6 const view / `graph_has_cycle` | `5eac6e567` |
| S1-02 | 6 facade 全删（B1–B6） | `c8e16c4f9`；`grep ct_Tmod` = 0 |
| S1-03 | 141 写穿归零：136 view 写 + 5 计数器 → 41 setter + 4 计数器；`const_views=6 mutable_views=0 legacy=0 view_writes=0 host_writes=0 view_method_calls=0` | `ae8185482`；seed 重钉 `a2d0c3a72`；check-seed 两轮逐字节；p88 emitted pin 189501 → 189939 |
| S1-04 | 724 `.ct` 引用迁移收尾：`tmod_adt_add_*` → `adt_view_add_*`（4 处） | `dae1b31cc`；seed 重钉 |

`CT_C_BOUNDARY=allow` 下：`check-ast` `1893 passed / 0 failed / 7 skipped`；`check-all` `OK (10 hard gates green)`。

## 2 S1-05：strict 基线 6 红（非 S1 范围）

默认 strict `CT_C_BOUNDARY` 下 `check-ast` 为 `1887 passed / 6 failed / 7 skipped`：

| # | 夹具 | 归因 |
| --- | --- | --- |
| 1 | `p64_freestanding` | SH-181（SH-158 strict 边界） |
| 2 | `lang32/r2` | SH-181 |
| 3 | `lang32/t` | SH-181 |
| 4 | `lang37/format` | SH-181 |
| 5 | `lang43/payload` | SH-181 |
| 6 | `PH-72-R1 maxcalls` | SH-181 |

**归因**：干净 HEAD 归档（`bf721e7b2` 的 seed 编译器）逐项复现；SH-158 的 strict C 边界把运行时 helper（`ct_str_*`）、`--alloc` 映射的 `malloc` 与未定义原型误拒。**不属 S1-03/S1 的迁移面**，已立案 [SH-181](../../issues/selfhost/sh181-strict-boundary-test-helpers.md)（P1，`open`，锚点 `v1.7.11`）。

**S1-05 验收口径（二选一，由 REV/EDITOR 裁定，GLM 不代裁）**：

| 口径 | 内容 | 影响 |
| --- | --- | --- |
| A（推荐） | S1-05 按 `CT_C_BOUNDARY=allow` 下 `check-ast 0 failed` + `check-all 10 门绿` 验收；strict 6 红由 SH-181 独立关闭，**不阻塞 S2** | S1 可先收口；SH-181 关闭前 strict 全绿门禁暂缓 |
| B | S1-05 必须在 strict 下 `0 failed` | S1 收口被 SH-181 阻塞；S2 顺延 |

## 3 S1-06：REV 复核与 revert 演练

REV 对以下提交做**单提交 revert 演练**（revert 后 `check-ast` 恢复该提交前状态、再重新 apply）：

| 提交 | 内容 | 演练点 |
| --- | --- | --- |
| `c8e16c4f9` | S1-02 删 6 facade | revert 后 facade 恢复、调用点回退可编译 |
| `ae8185482` | S1-03 141 写穿归零 | revert 后 `check-oo-view --check` 回到 `view_writes=136` 预期值 |
| `a2d0c3a72` | S1-03 seed 重钉 | revert 后 check-seed 恢复旧 pin |

另：S1-04（`dae1b31cc`）是否纳入演练由 REV 决定（handoff 未列；建议纳入，因其同样重钉 seed）。

REV 复核清单：

1. 上表 3（或 4）个提交逐个 `git revert --no-commit` + 编译 + 回退；
2. `check-oo-view.py --check` 数值与 S1-03 交接记录一致；
3. DDR 517 行中 TModule 相关门与代码一致；
4. 结论写入复核报告，回链本文档。

## 4 收口结论（待 REV/EDITOR 填）

- [ ] 口径裁定：A 或 B（§2）；
- [ ] S1-06 演练通过（§3）；
- [ ] REV 复核报告落库；
- [ ] EDITOR 复签 S1 收口。

在四项完成前，S1 状态保持 `open`（任务板 §7 不改）；**S1 未收口，S2 不开工**（[oo-refactor-schedule.md](oo-refactor-schedule.md) §4 依赖）。
