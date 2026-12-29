# DDR — StmtSwitch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtSwitch.type.ct，17 项。

## StmtSwitchHost

类型：StmtSwitchHost
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtSwitch.type.ct
分类：object
责任：StmtSwitch 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtSwitch.type.ct；字段：struct Stmt * e, int switch_depth, int case_hi。
不变量：3 个字段由 StmtSwitch 方法写；外部只读。
状态归属：StmtSwitch。
生命周期：随 StmtSwitch；会话/行按入口或池管理。唯一实例是
`StmtSwitchNs::host()` 内的 function-local `static struct StmtSwitchHost stmt_switch_session`
（进程期，不计入 DG-09 (a)/(b)；SH-209 DG-09 阶段 II 第十七片 2026-12-29，
文件作用域 `g_stmt_switch` 已删除）。
依赖及注入：由 StmtSwitch 注入；不反向拥有上游宿主。
对外接口：parse_switch_body, parse_case_value, parse_label, label_ahead, label_find, parse_named_label, parse_goto, map_fold_num。
变化点：保持 object；写者收回 StmtSwitch；view 只读。
模式：object（单元数据）。
为什么是它：StmtSwitch 的职责单一，放在 StmtSwitch 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtSwitch。
持有槽：`StmtSwitchNs::host()` 内 function-local static；唯一的 trait-impl vptr 静态初始化
（`StmtSwitch` → `__grammar_stmtswitch_vptr`）仍由 emitter 的 `emit_vptr_stmts`
写进该函数局部 static 的初始化器，产物集/ABI 不变。
结构后果：字段保持：struct Stmt * e; int switch_depth; int case_hi。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
测试策略（本片）：check-ast 0 failed；type_cap StmtSwitchHost row/3/8（3 字段 / 8 实例方法，only-down）；
`tools/stmtswitch_state_check.py` + `test/ast/p209_stmtswitch_state.sh`。
C 名映射：StmtSwitchHost -> StmtSwitchHost。
