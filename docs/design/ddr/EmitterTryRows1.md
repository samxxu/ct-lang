# DDR — EmitterTry 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/EmitInvariant.h.ct,selfhost/ct-ast/emit/EmitWriters.h.ct,selfhost/ct-ast/emit/Emitter.h.ct,selfhost/ct-ast/emit/EmitterCore.h.ct,selfhost/ct-ast/emit/EmitterTry.h.ct，17 项。

## Emitter

类型：Emitter
文件：selfhost/ct-ast/emit/EmitInvariant.h.ct,selfhost/ct-ast/emit/EmitWriters.h.ct,selfhost/ct-ast/emit/Emitter.h.ct,selfhost/ct-ast/emit/EmitterCore.h.ct,selfhost/ct-ast/emit/EmitterTry.h.ct
分类：object
责任：Emitter 位于 selfhost/ct-ast/emit/EmitInvariant.h.ct,selfhost/ct-ast/emit/EmitWriters.h.ct,selfhost/ct-ast/emit/Emitter.h.ct,selfhost/ct-ast/emit/EmitterCore.h.ct,selfhost/ct-ast/emit/EmitterTry.h.ct；字段：struct EmitEnv env, struct EmitUnitView view, struct EmitModes modes 等 12 字段；实例方法 44、static 0。
不变量：12 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话/行按入口或池管理。
依赖及注入：由 Emitter 注入；不反向拥有上游宿主。
对外接口：adoption_default_only, emit_proto, emit_vtable_fwd, emit_struct_fwd, header_guard, emit_json_str, write_model, write_map, write_abi_header, write_abi_source, write_header, writers_init …。
变化点：保持 object；写者收回 Emitter；view 只读。
模式：object（单元数据）。
为什么是它：Emitter 的职责单一，放在 Emitter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：struct EmitEnv env; struct EmitUnitView view; struct EmitModes modes; struct EmitAlloc alloc; struct EmitAbi abi; struct EmitParseScratch parse; struct EmitHoistScratch hoist; struct EmitIntoScratch into; struct EmitFail fails; struct EmitGeneric gen; struct EmitClosure closure; struct EmitMapScratch maps。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Emitter -> Emitter。
