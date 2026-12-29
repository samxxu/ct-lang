# DDR — Cache 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/Cache.type.ct，17 项。

## Cache

类型：Cache
文件：selfhost/ct-ast/build/Cache.type.ct
分类：value
责任：Cache 位于 selfhost/ct-ast/build/Cache.type.ct；字段：const char * version。
不变量：1 个字段由 Cache 方法写；外部只读。
状态归属：Cache。
生命周期：随 Cache；会话/行按入口或池管理。唯一实例是 `Cache::get()` 内的
function-local `static struct Cache cache_session`（进程期，不计入 DG-09 (a)/(b)；
SH-209 DG-09 阶段 II 第十八片 2026-12-29，文件作用域 `g_cache` 已删除）。
依赖及注入：由 Cache 注入；不反向拥有上游宿主。
对外接口：digest, key, paths, hit, store, file_digest。
变化点：保持 value；写者收回 Cache；view 只读。
模式：value（单元数据）。
为什么是它：Cache 的职责单一，放在 Cache 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 `Cache::get()` 内的 function-local static。
持有槽：`Cache::get()` 内 function-local static；唯一的 trait-impl vptr 静态初始化
（`CacheOps` → `__build_cacheops_vptr`）仍由 emitter 的 `emit_vptr_stmts`
写进该函数局部 static 的初始化器，`--emit-c` 产物集/ABI 不变。
结构后果：字段保持：const char * version。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
测试策略（本片）：check-ast 0 failed；`tools/cache_state_check.py` +
`test/ast/p209_cache_state.sh`（形态 / 审计事实 / dg09 a·b·register / 增量缓存行为
`lang53_cache`、`sh183_cache_key_a0`、`cap_text`、`cap_path_real`）。
C 名映射：Cache -> Cache。
