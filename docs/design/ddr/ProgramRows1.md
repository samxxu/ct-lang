# DDR — Program 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/Program.h.ct，17 项。

## Program

类型：Program
文件：selfhost/ct-ast/program/Program.h.ct
分类：row
责任：Program 是 Program 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（单元数据）。
为什么是它：Program 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：struct UnitTable unit_table; struct ImportTable imports; int build_mode; int tgraph_live[9]; int tgraph_done; int computed_live; char *outdir; char *map_path; int have_map; char *m。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Program -> Program。
