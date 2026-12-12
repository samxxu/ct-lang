# DDR — StmtSwitch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/StmtSwitch.h.ct，17 项。

## ct_StmtSwitch

类型：ct_StmtSwitch
文件：selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/StmtSwitch.h.ct
分类：object
责任：StmtSwitch 位于 selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/StmtSwitch.h.ct；字段：struct Stmt * e, int switch_depth, int case_hi；实例方法 8、static 1。
不变量：3 个字段在 StmtSwitch 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtSwitch。
生命周期：随 StmtSwitch；会话/行按入口或池管理。
依赖及注入：由 StmtSwitch 注入；不反向拥有上游宿主。
对外接口：parse_switch_body, parse_case_value, parse_label, label_ahead, label_find, parse_named_label, parse_goto, map_fold_num。
变化点：保持 object；写者收回 StmtSwitch；view 只读。
模式：object（单元数据）。
为什么是它：StmtSwitch 的职责单一，放在 StmtSwitch 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtSwitch。
结构后果：字段保持：struct Stmt * e; int switch_depth; int case_hi。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtSwitch -> ct_StmtSwitch。
