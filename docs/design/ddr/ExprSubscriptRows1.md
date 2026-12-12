# DDR — ExprSubscript 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprSubscript.h.ct，17 项。

## ct_ExprSubscript

类型：ct_ExprSubscript
文件：selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprSubscript.h.ct
分类：object
责任：ExprSubscript 位于 selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprSubscript.h.ct；字段：struct Expr *e, int nview, int view_vi[64] 等 7 字段；实例方法 7、static 10。
不变量：7 个字段在 ExprSubscript 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprSubscript。
生命周期：随 ExprSubscript；会话/行按入口或池管理。
依赖及注入：由 ExprSubscript 注入；不反向拥有上游宿主。
对外接口：custom_index_label_text, custom_index_label, custom_index_method, iface_index_method, custom_index_write_form, custom_index_suffix, const_key_fold。
变化点：保持 object；写者收回 ExprSubscript；view 只读。
模式：object（单元数据）。
为什么是它：ExprSubscript 的职责单一，放在 ExprSubscript 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprSubscript。
结构后果：字段保持：struct Expr *e; int nview; int view_vi[64]; int view_cvi[64]; int view_bad[64]; int niter; const char *iter[8]。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprSubscript -> ct_ExprSubscript。
