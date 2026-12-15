---
id: SH-214
title: "LwStmtRec 迁 companion 后 LIR 降低报 39 处 E-IR-103（批 2/3 同形态却成功）"
status: verified
area: selfhost
severity: P3（阻断 S7-02 批 4，不影响已发布行为）
opened: 2026-12-16
confirmed-by: DEV（本会话）
---

# SH-214 · 同形态迁移在 LowerStmt 上无法通过 LIR 降低

## 现象

按批 3（`LowerTypes.h.ct` 的 `LwTypesRec` → `LwTypesStep`）**完全相同**的形态迁移
`LowerStmt.h.ct` 的 `impl LwStmtRec for LowerSession`（8 方法 / 465 行 / 142 处
`self->`）后，编译在 LIR 降低阶段失败：

```console
$ TMPDIR=/tmp/p4 /tmp/ct-seed-s202 build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/p4
selfhost/ct-ast/lir/LowerStmt.h.ct:937:0: error: call has no resolved target [E-IR-103]
...
39 个同类错误（列号均为 0）
rc=1
```

对照：批 2（`LwExprRec` 26 方法 / 1063 行）、批 3（`LwTypesRec` 8 方法）用同一
recipe 一次通过，`check-ast` 1898/0。

## 已排除

| 假设 | 试验 | 结果 |
| --- | --- | --- |
| 注入 `struct LowerSession *st` 局部 | 批 3 实际**没有** `st`（0 处），批 2 才有 | 去掉 `st` 后仍 39 错 |
| 链式接收者 `self->s->X()` 不被接受 | `LowerTypes.h.ct` 有 22 处活的 `self->s->` | 假设不成立 |
| 字段名 `s` 与参数 `s` 遮蔽 | 把宿主字段改名 `session` | 仍 39 错 |
| 括号失衡 | 每步断言 depth 不变 | 均通过 |
| 方法被吞 | 方法数断言恒为 8 | 均通过 |

## 影响

- S7-02 LowerSession 停在 **105**（批 1/2/3 已交付 160→139→113→105）；
- 批 4 目标 105→97 未达成，SH-179 收口延后；
- **不影响**已发布行为：`check-ast` 1898/0、seed 两轮逐字节都在 HEAD 上成立。

## 下一步（留给后续会话）

最小复现：把 `LowerStmt.h.ct` 的 8 个方法逐个搬到一个**只含 1 个方法**的
trait host，确认单独迁移是否能过 LIR 降低；逐步加到 8 个，定位触发阈值。
`LowerStmt` 与 `LowerTypes` 的关键差异是前者方法体里**嵌套块**
（`{ int sk = ...; }`）更多，且互相递归更密。

## 2026-12-16 补充：真实规模与卡点（实测）

**规模更正**：`impl LwStmtRec for LowerSession` 不是 8 个方法，而是 **19 个**
（`LwStmtRec` 声明了 19 条 proto；8 个是 `lw_block_*`/`lw_one_stmt`/`lw_stmt_case`/
`lw_stmt_decl`，另外 11 个是 `lw_stmt_decls`/`lw_stmt_do`/`lw_stmt_expr`/`lw_stmt_for`/
`lw_stmt_foreach`/`lw_stmt_if`/`lw_stmt_label`/`lw_stmt_loop`/`lw_stmt_ret`/
`lw_stmt_switch`/`lw_stmt_while`）。块跨 **410–1586 行**（约 1177 行 / 377 处 `self->`）。
先前"8 个方法、465 行"的记法来自把 `lw_stmt_decl` 内部的嵌套块误当作 impl 收尾。

**已达成**（一次完整的机械迁移后）：

```console
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (84 pinned type(s), ... 0 removed)
$ TMPDIR=... build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/q5
rc=0
```

即 **生成本身是通过的**，`LowerSession` 105 → 86。

**卡点**：`cc -Wall -Wextra` 阶段剩 4 个
`incompatible pointer types` / `no member named 's'`，全部形如

```
struct lir_LwTypesStep * lwtypes = ct_lir_LwTypesStep_lwtypes_step(_self->s);
```

`_self` 在该处实际是 `struct lir_LowerSession *`，不该有 `->s`。说明宿主 impl
（446–1586）里混入了**不属于宿主**的方法，或 source 行号到 C 行号的映射有偏移，
导致无法用行号定位后批量修正。

**下一步**：写一个用 `p85_inventory` 精确枚举宿主 impl 内方法归属的脚本，逐方法
判定 `self` 类型，再统一 `->s` / 裸 `self`；然后用 `check-warnings` 收口。
这条路径已验证能到 `emit rc=0` + `type-cap OK`，只差 warning 清零。

## 处置（DEV，2026-12-16）—— 已解决

**根因**：`use Trait` 要求宿主实现该 trait 的**全部**方法。`LwStmtRec` 声明了
**19** 条 proto，而先前只迁了 8 个方法，于是报
`trait method 'lw_block_finish' is not implemented for struct 'LwStmtStep'`，
后续症状（39 × E-IR-103）都是它的级联。

**规模判定**：用 `tools/p85_inventory.py` 列 `owner=LowerSession` 的方法行号，
或用「最后一个 trait 方法的闭合行 + 1」确定 impl 终点——两种方法都给出
**410-1538 / 19 方法**。此前「8 方法 / 465 行」是把 `lw_stmt_decl` 内部嵌套块
误当作 impl 收尾。

**修复**：整体迁移 19 个方法到 `impl LwStmtRec for LwStmtStep`，宿主 1 字段
`struct LowerSession *s`，宿主内 session 访问走 `self->s->`、同宿主派发走
`self->m(...)`，宿主外调用点绑 `lwstmt`。trait 声明随宿主迁到 `LowerStmt.h.ct`。

**证据**：

```console
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (84 pinned type(s), ... 0 removed)
$ bash test/gates/s702_lower_session_batch4.sh
6/6 ok, rc=0
$ cc -Wall -Wextra ...        # 零 warning 零 error
$ bash selfhost/check-seed.sh
check-seed: OK (126 .c + 128 .h, two rebuild rounds byte-identical)
```

## REV 复核（2026-12-16）

```console
$ bash test/gates/s702_lower_session_batch4.sh
ok   LwStmtRec impl left LowerSession
ok   impl LwStmtRec for LwStmtStep present
ok   LwStmtRec declaration left LowerSession.h.ct
ok   LwStmtStep host declared
ok   LowerSession methods 86 <= 86
ok   type-cap --check green
rc=0
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
$ cc -Wall -Wextra -std=c99 -I /tmp/rev-o /tmp/rev-o/*.c -o /tmp/rev-ct
cc_rc=0        # 零 warning 零 error
```

`d5a88d2ca` 路径命中 `lir/LowerStmt.h.ct`（699 行）、`lir/LowerSession.h.ct`、
`selfhost/types.tsv`、`issues/selfhost/sh214-*.md`、`s702_lower_session_batch4.sh`。

判定：`verified`。**登记缺口**：批 4 夹具与实现同提交入库，没有独立「只含测试与
红证」的 T-7 提交；39 × E-IR-103 的红态原始日志未随批留档（只有转述）。
