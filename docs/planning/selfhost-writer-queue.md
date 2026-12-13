# selfhost 单写者队列（2026-12-08 排；2026-12-10 重开登记 REF-3c 规划）

> **2026-12-13**：本表为 REF-3c 时代的历史登记（O7 全链已交付）；现行 DEV 队列与全景派工见 [task-dispatch-2026-12-13](task-dispatch-2026-12-13.md)（冲突以彼为准）。

> 任何时刻只允许一个工作流修改 `selfhost/ct-ast/**`、`test/ast/**`、goldens 或 seed。
> 只读审计/ADR/清单可以并行；源码修改必须按本队列串行。
> `v1.3.6` / `v1.3.7` / `v1.3.8` / `v1.4.0` 均已发布或已交付；本队列从 CORE-STR 开始；v1.4.1 顺延一天，REF-4 R4-4 顺延。
> **2026-12-10 重开**：REF-3 O0–O6、REF-4 R4-0–R4-5 均已交付；本次只登记 [REF-3c](ref3c-free-function-closeout.md) 的 O7.0–O7.11 **规划窗口**（冻结，未启用），不改变任何在途工作流。
> **2026-12-10 排期（provisional，所有者批准）**：REF-3c 全链窗口按工作日、跳过法定假日；O7.0 `2026-12-11 ～ 12-17`（owner DEV）；[LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [v1-PH-7](../phases/v1-PH-7/card.md) `2026-12-18 ～ 12-24`；O7.1 `2026-12-25 ～ 2027-01-05`；O7.2 `01-06 ～ 01-15`；O7.3 `01-18 ～ 01-29`；O7.4 `02-01 ～ 02-09`；O7.5 `02-10 ～ 02-23`；O7.6 `02-24 ～ 03-04`；O7.7 `03-05 ～ 03-18`；O7.8 `03-19 ～ 03-26`；O7.9 `03-29 ～ 04-06`；O7.10 `04-07 ～ 04-14`；O7.11 `04-15 ～ 04-19`。日期是 provisional，不是承诺：**真实开工条件是上一批收口 + 门禁绿**，上一项未收口不顺延开工。REF-3c O7.6 另需 LANG-61 的 E7-6 满足。

| 顺序 | 窗口 | 工作流 | 写不写源码 | 说明 |
| ---: | --- | --- | --- | --- |
| 0 | 2026-12-09 | CORE-STR `Str` 工厂 | 写 core | `from_char_str` / `from_bytes` / `CharStr.to_str`；`ct_str_view` 收口 |
| 1 | 2026-12-10 ～ 12-21 | `v1.4.1` JSON P-4 fixes | 写 selfhost | SH-143 → SH-144 → SH-145；SH-147 12-20..21 |
| 并行 | 2026-12-09 ～ 12-20 | THREAD-1 | 部分 | T0/T2 文档；T1 测试；T3 源码条件项 |
| 并行 | 2026-12-09 ～ 12-24 | CQ-1 | 不写 selfhost | 只改 `tools/`/CI |
| 2 | 2026-12-22 ～ 12-24 | JSON P-4 rerun + G-22/SH-149 | 不写 Ct | P-4 外部；G-22 只读验证 |
| 2b | 2026-12-24 | SH-146 / SH-148 / G-15 | 不写代码 | R4 设计、R6 口径、借用契约文档 |
| 3 | 2026-12-22 ～ 12-31 | REF-4 R4-4 | 写 selfhost | 按 unit 分批；每批独立提交/回退 |
| 4 | 2027-01-04 ～ 01-05 | REF-4 R4-5 | 写 selfhost | 收口：seed、check-ast、goldens；无 ABI 变化 |
| 并行 | 已作废 | REF-3 O2 设计 | 不写 | **已作废**：REF-3 O0–O6 已交付（2026-12-09），不再单独排设计/实施窗口 |
| 5 | 已交付 | REF-3 O2 | 写 selfhost | `RuntimeAmalgam` → `AmalgamWriter`；**已交付** |
| 6 | 已交付 | REF-3 O3 | 写 selfhost | `EmitEntry`/`EmitDecl`/`EmitShell`；清 `g_plan`；**已交付** |
| 7 | 已交付 | REF-3 O4 | 写 selfhost | `TBuilder` → 对象方法 + 子 builder；**已交付** |
| 8 | 已交付 | REF-3 O5 | 写 selfhost | `Expr`/`Parser`/`Stmt`；内含 3 片；**已交付** |
| 9 | 已交付 | REF-3 O6 | 写 selfhost | `EmitWriters`/`Module`；内含 2 片；**已交付** |
| REF-3c.0 | **已启动 2026-12-10 ～ 12-17**（owner DEV） | REF-3c O7.0 口径与裁定 | 不写 selfhost（改 `test/ref1/check_type_caps.py` 计数口径与 `tools/**`） | 9 项：B1/B2/B3/B4/B5/B6/B7/B9/B12；见 [O7.0 启动卡](ref3c-o70-start.md) |
| LANG-61 | 2026-12-18 ～ 12-24（provisional；owner DEV） | LANG-61 / [v1-PH-7](../phases/v1-PH-7/card.md) 指针型临时接收者 | 写 selfhost + `test/ast` | ✅ **已完成（2026-12-10 提前收口；未打 tag / 未 push）**：只放宽指针型临时接收者，值型仍拒；`E-LOWER-001` 文案/码不变；ABI/值接收者不变；E7-6 满足，REF-3c.6 可开窗 |
| REF-3c.1 | **已交付 2026-12-10**（提前；原 provisional 12-25 ～ 2027-01-05） | REF-3c O7.1 解析支撑与边界 | 写 selfhost | 178 条 → 0（1,425 → 1,247）；6 个 ParseSupport + 5 个 ParseUnit + 5 个 ParseBoundary companion、`ct_PeEntry`；[落地记录](ref3c-o71-landing.md) |
| REF-3c.2 | **已交付 2026-12-10**（提前；原 provisional 2027-01-06 ～ 01-15） | REF-3c O7.2 所有权与类型推断 | 写 selfhost | 137 条 → 0（1,247 → 1,110）；`ct_OwnPlanner` 宿主 + 11 companion、`ct_TypeInfer` 子对象 + 5 companion；[落地记录](ref3c-o72-landing.md) |
| REF-3c.3 | **已交付 2026-12-10**（提前；原 provisional 2027-01-18 ～ 01-29） | REF-3c O7.3 LIR 降级 | 写 selfhost | 236 条 → 0（1,110 → 874）；`LowerSession` 收 153 方法 + 6 静态，4 个递归 trait，10 个 `ct_` companion；[落地记录](ref3c-o73-landing.md) |
| REF-3c.4 | **已交付 2026-12-10**（提前；原 provisional 2027-02-01 ～ 02-09） | REF-3c O7.4 模块与 TIR | 写 selfhost | 116 条 → 0（874 → 758）；`LModule`/`TModule` 保持 row，`TGraph`/`Verifier` 薄方法面，`ct_TirEntry`；[落地记录](ref3c-o74-landing.md) |
| REF-3c.5 | **已交付 2026-12-10**（提前；原 provisional 2027-02-10 ～ 02-23） | REF-3c O7.5 发射与发射边界 | 写 selfhost | 150 条 → 0（758 → 608）；`ct_LirPrinter` + 5 子对象，`ct_EmitBind`/`Cfg`/`Run`、`ct_EntryText`/`Map`、3 个 `ct_EmitBoundary*`；[落地记录](ref3c-o75-landing.md) |
| REF-3c.6 | 2027-02-24 ～ 03-04（provisional；依赖 LANG-61 E7-6） | REF-3c O7.6 诊断、符号与源位置 | 写 selfhost | 134 条；`Symbols` 方法化（9 方法 + 14 inline + 6 private `ct_SymRows`、删 10 条 facade 例外、1,058 处调用点不改）；前置 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) |
| REF-3c.7 | 2027-03-05 ～ 03-18（provisional） | REF-3c O7.7 grammar 其余 | 写 selfhost | 197 条；`Stmt` 既有红入基线 |
| REF-3c.8 | 2027-03-19 ～ 03-26（provisional） | REF-3c O7.8 semantics 其余与 program | 写 selfhost | 87 条；`check_check_entry` 同 commit |
| REF-3c.9 | 2027-03-29 ～ 04-06（provisional） | REF-3c O7.9 pkg | 写 selfhost | 103 条 |
| REF-3c.10 | 2027-04-07 ～ 04-14（provisional） | REF-3c O7.10 build 其余、ast、cli、lex、main | 写 selfhost | 87 条；`lower_boundary_*` fixture |
| REF-3c.11 | 2027-04-15 ～ 04-19（provisional） | REF-3c O7.11 tagged-only 单元 `pure` 收口 | 写 selfhost | 23 条 `pure`；三单元不在 1,425 内 |
| REQ-CAP-CONV-1 | 2027-04-20 起（provisional） | [REQ-CAP-CONV-1](req-cap-conv-1-card.md) 既有超限类型 cap 收敛与 `row` 归位 | 写 selfhost | 独立卡（70–130 工作日）；**不占 REF-3c 出口**，在 REF-3c.11 收口后开窗；同文件单写者按本队列串行 |

> REF-3c.0–REF-3c.11 是**规划登记**，上面的日历窗口是 provisional，不是排期承诺：D-067 已签 B1–B4/B6–B12；B5 由所有者 2026-12-10 改判为 `Symbols` 方法化（依赖 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md)）；真实开工条件是**上一批收口 + 门禁绿**；**O7.6 在 LANG-61 的 E7-6 满足前不得开窗**。REF-3c.11 之后是独立的 [REQ-CAP-CONV-1](req-cap-conv-1-card.md)（2027-04-20 起，70–130 工作日），它**不占 REF-3c 出口**，也不改变上表 O7.0–O7.11 的验收。


## 规则

1. 同一窗口只开一个写源码工作流；其他工作流只做只读/文档。
2. 上一项未收口，下一项不因日期自动开工。
3. 每个写窗口结束都跑该工作流自己的验收；不等于全量发布。
4. REF-3 / REF-3b / REF-3c / REF-4 不 bump、不打 tag；都不改 C ABI、用户语法、诊断。
5. 任一阶段延期，后面整体顺延；不让后续阶段插队。

## 当前闸门

- REF-4 R4-0–R4-5、REF-3 O0–O6 已交付：上表对应行只作历史记录，不再占用窗口；
- REF-3c 的 O7.0 不写 selfhost（改 `test/ref1/check_type_caps.py` 计数口径与 `tools/**`），可与只读工作并行；但 9 项裁定结论必须落文档后，O7.x 才可申请窗口；
- REF-3c O7.1–O7.4 在 O7.0 落地前冻结；O7.5–O7.7 在 LANG-61（`v1-PH-7`）之后；**O7.6 冻结至 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) 的 E7-6 满足**（B5 已裁方法化）；
- REF-3c 每批的 seed 重钉（`gen-seed.sh` + MANIFEST）与 unit 同 commit；上一批收口证据（`free_fn_check` / `type_level_check` / `check-all` / seed / goldens / docs）齐全才开下一批；
- 所有源码窗口单写者。

## 阻塞项（不进队列）

| 项 | 状态 | 唤醒条件 |
| --- | --- | --- |
| REQ-FREE-FN-ZERO-1（P2，planned；REF-3c O7.0–O7.11） | 冻结 | A9 计数口径定稿 + O7.0 完成；O7.6 另需 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) 落地；其余批次按 O7.0 落地开窗 |
| REQ-UNITPARITY-1（P0，planned） | 阻塞 | `battle/unit-parity-1` 出 EDITOR 判决；判决后 3 个工作日内出施工卡，再入队列 |
| REQ-PKG-CSTD-1 C 路（open） | 阻塞 | `ct build` 消费包元数据 + 锁 schema 定案 |
| REQ-PKG-1（planned） | 外部 | ct-pkg 侧可调用 shell `check` |
| REQ-STD-COVER-1（planned） | 外部 | CTPKG 评估结论 |
| REQ-ABI-2（open） | 触发式 | 下游出现 `#if` 编译期 pin 需求 |
| REQ-MEM-1（dormant） | 冻结 | 复评触发 |
| TEST-22 / HW-1 / HW-2 | deferred | 真板到位 |
