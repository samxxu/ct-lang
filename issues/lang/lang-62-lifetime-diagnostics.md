# LANG-62 · 生命周期/悬垂诊断加强

| 项 | 值 |
| --- | --- |
| 模块 | language（类型/借用诊断） |
| 定性 | 改进方向：局部生命周期诊断，不引入 borrow checker |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open** |
| 窗口 | **M4 窗 04-02～05-09**（D-77 顺延，原 D-72 窗 03-30～05-06；设计输入 01-27～02-06 不变；依赖 M3 窗 02-20～03-16） |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 现象

- `Str`、slice、interface 值可悬垂；
- 非 immortal `Str` 进容器目前只有 warning；
- 调用方可能保存借用视图越过 owner 生命周期。

## 2 目标

- 加强 `Str`/slice/interface 的**局部**逃逸/生命周期诊断；
- 容器存非 owning 视图维持 warning（1.x 不收紧为硬错）；
- 明确“借用不得跨 owner 生命周期”的契约；
- **不做 borrow checker**，只做局部、可判定的诊断；跨过程/跨单元显式列为非目标。

## 3 验收

> 口径：按 LANG-70 D1–D8（USER 2026-12-12 确认），见 [memory-model](../../docs/memory-model.md) §7。

- 返回局部 owning 视图、临时接收者视图返回/绑定局部：固定 warning（`ct check` 升 error）；
- 非 immortal `Str` 存 `Vec`/`Option`/ADT/全局/`static`：维持 warning，不升级硬错；
- 安全形态（owner 在作用域内、immortal 字面量、参数/字段借用）不误报；
- 与 `borrow`/`Handback` 契约一致；
- 不改 C ABI、不改 `Str` 布局；
- `goto` 跨 `own` 在 M4 改硬错；跨过程/跨单元生命周期明确不做；
- 正负例（含“跨过程不被诊断”负例）。

## 4 不做

- 不做完整借用检查器；
- 不追踪跨线程生命周期；
- 不改 `Str` 布局；
- 不把 warning 全部升 error。

## 处置（DEV，2027-01-01）

M4 / LANG-62 按 LANG-70 D5/D6 边界落地（与 S7 收口解耦，D-132）。

- **验收映射**：
  - 返回局部 owning 视图 / 临时接收者视图：SH-106 固定 warning，`ct check` 升 error；
    夹具 `test/ast/p106_str_escape.sh` 绿。
  - 非 immortal `Str` 存 `Vec`/`Option`/ADT/全局/`static`：维持 warning（`ct check` 升
    error；裸 `Str` ADT 载荷按 LANG-29 声明硬错不变）；夹具 `test/ast/lang22_str_store.sh` 绿。
  - interface 值局部逃逸：LANG-46 warning/`ct check` error；夹具
    `test/ast/lang46_iface_escape.sh` 绿；安全形态（owner 在作用域/immortal/参数/字段）不误报。
  - `goto` 跨 `own` 改硬错（本轮新实现，红提交 `dec15ca44`，`baseline: f639aa2b2`；
    实现提交 `81e3755a6`）：解析期在真实登记 AutoDrop 的 `own` 块上打标记（复用
    `defer_block_err` bit 2，不增字段/方法），`func_end` 按 goto/label 路径 LCA 报
    `a goto cannot cross a block with own`；跨出/跨入/嵌套负例 red→green，同块/sibling/
    零值 own 正例与既有 SH-102 `owning String` 整函数拒绝均保持。
  - 与 `borrow`/`Handback` 契约一致：局部 borrow 返回仍报 `a borrowed pointer escapes
    through 'return'` 并取消注入（`lang62_lifetime.sh` 的 `borrow_return`）。
  - 跨过程/跨单元明确不做：`lang62_lifetime.sh` 的 `xproc_helper` 负例断言 helper 透传
    本地视图不被诊断；`docs/memory-model.md` §7.3/§12 如实标注。
  - 不改 C ABI / `Str` 布局：无发射器与结构体布局改动；`lang47_str_const.sh` 与
    `p80_layout.sh` 绿（`sizeof(Str)=16`）。
- **夹具**：新增 `test/ast/lang62_lifetime.sh`（15 passed / 0 failed）并接入
  `selfhost/check-ast.sh` gate 8。
- **文档**：`docs/memory-model.md` §5/§7.3/§11/§12/§13、`docs/language-spec.md`
  §4.9/§4.16、`docs/memory-guide.md` §10/§15/§16 更新为「`goto` 跨 `own` 已硬错，
  `borrow` 跨声明仍静默失效」；`docs/history/p88_metrics.md` `emitted_after=137036`；
  `tools/gates/lang73-census.tsv` 刷新 `Stmt.h.ct` 行数。
- **证据**：`lang62_lifetime.sh` 15/0（`.temp` 可复跑）；受影响既有夹具
  `p106_str_escape.sh`、`lang22_str_store.sh`、`lang46_iface_escape.sh`、
  `p40_errdefer_scope.sh`、`p38_probe.sh`、`p80_retain.sh`、`lang47_str_const.sh`、
  `p80_layout.sh` 全绿；`p88_metrics.sh` 9/0；
  `bash selfhost/check-seed.sh` → `OK (129 .c + 131 .h, two rebuild rounds
  byte-identical, hand-edit negative red)`（seed 150682 行）；
  `tools/check.sh ratchets/g0/g1/g2/g4/g6/g7/g8/g9/ws-scope` 全绿；
  `stmtcontrol_state_check`/`stmtdefer_state_check`/`type_cap_report --check` 绿。
- **既有红登记**：HEAD 既有 `check-all` 红（M3 默认 warn 的 p32 legal manifest/p69 fp、
  LANG-80 DG-09 等）非本任务引入，未代改；本任务触及的 seed/探针/门禁全绿。
