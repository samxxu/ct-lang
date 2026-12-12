# DDR — DeclWriter 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/DeclWriter.h.ct，17 项。

## DeclWriter

类型：DeclWriter
文件：selfhost/ct-ast/emit/DeclWriter.h.ct
分类：value
责任：DeclWriter 位于 selfhost/ct-ast/emit/DeclWriter.h.ct；字段：struct WriterContext * ctx, const char * life_proto_seen[256], int nlife_proto 等 7 字段；实例方法 49、static 0。
不变量：7 个字段在 ct_EmitCfg 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ct_EmitCfg。
生命周期：随 ct_EmitCfg；会话/行按入口或池管理。
依赖及注入：由 ct_EmitCfg 注入；不反向拥有上游宿主。
对外接口：init, dfail, dfail_from, emit_life_proto_reset, emit_life_proto_once, ensure_adt_layout_state, ensure_inst_layout_state, ensure_shell_emit_state, unit_init_needed, emit_type_decl, emit_inherent_proto_one, em_decl_enum …。
变化点：保持 value；写者收回 ct_EmitCfg；view 只读。
模式：value（单元数据）。
为什么是它：DeclWriter 的职责单一，放在 ct_EmitCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitCfg。
结构后果：字段保持：struct WriterContext * ctx; const char * life_proto_seen[256]; int nlife_proto; int * adt_layout_state; int adt_layout_cap; int * inst_layout_state; int inst_layout_cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DeclWriter -> DeclWriter。
