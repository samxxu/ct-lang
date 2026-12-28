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

## 记录

- **2026-12-29 · 首片：`build/EmitBoundary.type.ct` 的 `static struct EntryWriter g_entry;`**
  - 分支 `issue/sh209-dg09-j`（worktree `.temp/wt-sh209-dg09-j`，基线 `afea36ea9`，不 push/不 merge）。
  - 形态：删除文件作用域值定义，改为既有 `EmitBoundaryRun` 的 private static
    `entry_writer()` 内 function-local `static struct EntryWriter`（等价函数作用域持有槽）。
    未新增 `EntryWriter::get()`：type-cap 已 pin 69 方法（only-down），无法加第 70 个；
    `.type.ct` 不能定义 free function，故用既有 companion。无新类型/字段/`char *`/goto，
    无经实例句柄调用的 static 方法（D-116），27 个 `EmitBoundary*` 对外函数名/签名不变。
  - 数字：`--class a` 0；`--class b` **130 → 129**（baseline 130，ratchet ok）；
    `ns_stateful_types` 24；`--register` rows=129 scan=129 diff=0；基线未动。
  - 探针：`tools/emitboundary_state_check.py` + `test/ast/p209_emitboundary_instance.sh`
    （红：改前 checker 4 条违规、`--class b` 130、register 仍有 `g_entry` 行；
    绿：checker/探针 rc=0）。
  - seed：两段自举重签（144,467 → 144,499 行），`check-seed` 两轮逐字节。
  - 门禁：`check-ast`、g1/g6/g7、libc/charstr、`oo-gates`、`source_audit_gate.py --ct`、
    `p88_metrics`（131239 → 131271）及 emit 行为夹具（`p209_emit_backptr`、
    `d2_emit_realloc`、`p88_emit`）全绿。台账见 D-117「阶段 II 首片」段。
