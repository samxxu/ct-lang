# S1 收口卡（GLM，2026-12-12）

| 项 | 值 |
| --- | --- |
| 性质 | 计划/验收口径文档；**不含代码改动** |
| 作者 | GLM（排期/文档执行者；[handoff](glm-handoff.md) H-02） |
| 范围 | S1-05、S1-06 的收口口径与证据归集 |
| 签收 | **已签**：S1-06 复核 REV `review-p42`（2026-12-12）；S1 收口 EDITOR `judge-p39-2`（2026-12-12） |
| 依据 | [任务板](oo-task-board.md) §4 S1-03 交接记录 · [SH-181](../../issues/selfhost/sh181-strict-boundary-test-helpers.md) · [D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §3 |

## 1 S1 已完成部分（汇总）

| ID | 内容 | 证据 |
| --- | --- | --- |
| S1-01 | TModule DDR / 48 方法 / 6 const view / `graph_has_cycle` | `5eac6e567` |
| S1-02 | 6 facade 全删（B1–B6） | `c8e16c4f9`；`grep ct_Tmod` = 0 |
| S1-03 | 141 写穿归零：136 view 写 + 5 计数器 → 41 setter + 4 计数器；`const_views=6 mutable_views=0 legacy=0 view_writes=0 host_writes=0 view_method_calls=0` | `ae8185482`；seed 重钉 `a2d0c3a72`；check-seed 两轮逐字节；p88 emitted pin 189501 → 189939 |
| S1-04 | 724 `.ct` 引用迁移收尾：`tmod_adt_add_*` → `adt_view_add_*`（4 处） | `dae1b31cc`；seed 重钉 |

`CT_C_BOUNDARY=allow` 下：`check-ast` `1893 passed / 0 failed / 7 skipped`；`check-all` `OK (10 hard gates green)`。

> REV 注（2026-12-12）：本表 `c8e16c4f9`/`ae8185482`/`a2d0c3a72` 在 `issue/s102f`，
> main 对应 `d26402cb7`/`8a97926ae`/`fe2907f00`（patch-id 相同）；S1-01 的“48 方法”
> 是 DDR 验收文本的旧数，方法列实为 49（5 static 含 `get` + 44 instance，含 6 view
> 与 `graph_has_cycle`）；详见 [复核报告](../reviews/2026-12-12-oo-s1-06-rev.md) §3–§4。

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

### REV 复核（2026-12-12，`review-p42`）

上述 6 红归因**不成立**。独立复现（3 个夹具，`TMPDIR` 仓外/仓内对照）显示 6 红是
**仓内 `TMPDIR` 假红**：夹具把生成的 `.ct` 写进 `${TMPDIR}`，`test/c-boundary-wrap.sh`
只把仓外临时副本当临时文件；仓外时默认 strict 全量 `1895 passed / 0 failed /
6 skipped`（日志 `/tmp/rev-checkast.log`）。guard `a018502c4` 已在构建前拒绝仓内
`TMPDIR`/`CT_SHORT_TMP`（exit 2，未进入构建）。

**裁定：B 已满足；A/B 二选一不再必要。** S1-05 按 strict 0 failed 验收，不需要
`CT_C_BOUNDARY=allow`。SH-181 不是编译器缺陷；建议 REQ 按非缺陷 `rejected`，
guard 记为测试卫生修复，不 bump。证据：[S1-06 复核报告](../reviews/2026-12-12-oo-s1-06-rev.md) §1–§2。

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

### REV 演练结果（2026-12-12）

哈希口径先更正：`c8e16c4f9`/`ae8185482`/`a2d0c3a72` 在 `issue/s102f`，**不在 main**；
main 对应 `d26402cb7`/`8a97926ae`/`fe2907f00`（patch-id 相同）。`c8e16c4f9` 只是
B6 一个 facade，不是 6 个。

| 提交（main） | 单提交 rc | 冲突 / 结果 |
| --- | ---: | --- |
| `d26402cb7` B6 | 1 | `docs/history/p88_metrics.md`、`selfhost/ct-ast/tir/TBuilder.type.ct` |
| `8a97926ae` S1-03 | 0 | clean；单独回退后 `view_writes=136 legacy=0` |
| `fe2907f00` S1-03 seed | 1 | `bootstrap/MANIFEST.sha256`、`bootstrap/ct-ast/TModule.c` |
| `dae1b31cc` S1-04 | 1 | 仅 `docs/planning/oo-task-board.md`（代码/seed 干净） |

逆序批量在 `699b510e6`（S1-05 任务板编辑前）：4/4 clean；完整 15 提交批量
（B1–B6 + 6 seed + S1-03 + seed + S1-04）15/15 clean。回退后实测 `ct_Tmod` 引用
724、6 个 facade、`check-oo-view legacy=6 view_writes=141 host_writes=84`、
`--check` rc=1（预期）、seed 编译通过；S1-01 `5eac6e567` 再回退 rc=0。
结论：**整段 S1 可逆序回退；单提交冲突是后续同文件改动/seed 重钉所致，边界清楚。**
详见报告 §3。

## 4 收口结论（REV/EDITOR）

- [x] 口径裁定：**B**（strict 0 failed；A/B 已无必要）；
- [x] S1-06 演练通过（逆序批量；单提交冲突边界见报告 §3）；
- [x] REV 复核报告落库（[2026-12-12-oo-s1-06-rev.md](../reviews/2026-12-12-oo-s1-06-rev.md)）；
- [x] EDITOR 复签 S1 收口（`judge-p39-2`，2026-12-12）。

四项均已完成；**S1 已收口**（OO 维护程序，不 bump；任务板 §7 同步）。S2 可开工
（[oo-refactor-schedule.md](oo-refactor-schedule.md) §4 依赖）。

两项文档更正已落地：S1-06 表 §1 的“第 94 个方法”更正（`760a34ed1`，改为
49 + 45）；本卡与任务板的 hash 漂移注（REV `1b7d66973`；main 对应
`d26402cb7`/`8a97926ae`/`fe2907f00`，patch-id 相同）。
