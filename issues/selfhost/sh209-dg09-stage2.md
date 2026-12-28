# SH-209 · DG-09 阶段 II：`(b)` 单例存储迁移

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / 编译器内部记录 |
| 严重度 | P2（架构卫生，分片推进） |
| 状态 | **open** |
| 触发 | [D-117](../../docs/decisions/D-117.md)（battle `sh209-dg09-scope` 判 C′）阶段 I 收口后另卡 |
| 来源 | [SH-209](sh209-arch-hygiene-backlog.md) DG-09 / [评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) |
| owner | DEV（实现），由 EDITOR/REQ 按 D-117 窗口安排 |

## 范围

D-117 阶段 I 已把 `(a)` 值形态清到 `a_mutable_defs=0`；阶段 II 迁移 `(b)` **单例存储**（`struct X y` 值定义与
`struct X *y` 句柄，`b_mutable_defs` 现为 130 / `ns_stateful_types` 24）。按定义分片、不按文件；每片必须使用
`X::get()` 内 function-local `static` 形态（不计入 `(b)`，D-117 形态优先），不得以文件作用域持有槽替代；
不得新增 `(a)`。`g_pkg`（`pkg/PkgText.h.ct`，非 static、跨单元）须另立触及 ABI 的 D，本卡不动。

## 验收

- `tools/check-dg09-scope.py --class b` 的 `b_mutable_defs` 随片**只降不增**，`--register` diff=0，`--class a` 仍为 0；
- 每片红→绿探针、seed 两段自举重签、`check-ast` 全绿、g1/g6/g7、ratchet、source-audit、p88 与行为夹具；
- `D-116` 修复前不得以「`impl` 内 `static` 方法经实例句柄调用」作为通过证据（改用实例方法形态绕开）。

## 首片候选

`build/EmitBoundary.type.ct` 的 `static struct EntryWriter g_entry;`（文件内 7 处引用，文件级值单例）。
