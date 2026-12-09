# selfhost 单写者队列（2026-12-08 排；2026-12-10 已关闭）

> 任何时刻只允许一个工作流修改 `selfhost/ct-ast/**`、`test/ast/**`、goldens 或 seed。
> 只读审计/ADR/清单可以并行；源码修改必须按本队列串行。
> `v1.3.6` / `v1.3.7` / `v1.3.8` / `v1.4.0` 均已发布或已交付；本队列从 CORE-STR 开始；v1.4.1 顺延一天，REF-4 R4-4 顺延。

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
| 并行 | 2027-01-04 ～ 01-05 | REF-3 O2 设计 | 不写 | `AmalgamWriter` 边界/协作者/回退；设计签字才开 O2 |
| 5 | 2027-01-06 ～ 01-08 | REF-3 O2 | 写 selfhost | `RuntimeAmalgam` → `AmalgamWriter`；逐字节 |
| 6 | 2027-01-11 ～ 01-20 | REF-3 O3 | 写 selfhost | `EmitEntry`/`EmitDecl`/`EmitShell`；清 `g_plan` |
| 7 | 2027-01-21 ～ 01-27 | REF-3 O4 | 写 selfhost | `TBuilder` → 对象方法 + 子 builder |
| 8 | 2027-01-28 ～ 02-10 | REF-3 O5 | 写 selfhost | `Expr`/`Parser`/`Stmt`；内含 3 片 |
| 9 | 2027-02-11 ～ 02-24 | REF-3 O6 | 写 selfhost | `EmitWriters`/`Module`；内含 2 片 |


## 规则

1. 同一窗口只开一个写源码工作流；其他工作流只做只读/文档。
2. 上一项未收口，下一项不因日期自动开工。
3. 每个写窗口结束都跑该工作流自己的验收；不等于全量发布。
4. REF-3 / REF-4 不 bump、不打 tag；两者都不改 C ABI、用户语法、诊断。
5. 任一阶段延期，后面整体顺延；不让后续阶段插队。

## 当前闸门

- REF-4 R4-2 必须等 R4-1 通过；R4-1 不过则 R4-2 停工，先改 emitter/符号登记；
- REF-4 R4-4 每批必须独立提交、可单独回退；
- REF-3 O2 必须等 O2 设计签字，且排在 REF-4 R4-5 后；
- REF-3 O3 之后每阶段必须等上一阶段收口证据，不以日期开工；
- 所有源码窗口单写者。

## 阻塞项（不进队列）

| 项 | 状态 | 唤醒条件 |
| --- | --- | --- |
| REQ-UNITPARITY-1（P0，planned） | 阻塞 | `battle/unit-parity-1` 出 EDITOR 判决；判决后 3 个工作日内出施工卡，再入队列 |
| REQ-PKG-CSTD-1 C 路（open） | 阻塞 | `ct build` 消费包元数据 + 锁 schema 定案 |
| REQ-PKG-1（planned） | 外部 | ct-pkg 侧可调用 shell `check` |
| REQ-STD-COVER-1（planned） | 外部 | CTPKG 评估结论 |
| REQ-ABI-2（open） | 触发式 | 下游出现 `#if` 编译期 pin 需求 |
| REQ-MEM-1（dormant） | 冻结 | 复评触发 |
| TEST-22 / HW-1 / HW-2 | deferred | 真板到位 |
