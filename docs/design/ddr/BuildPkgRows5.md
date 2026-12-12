# DDR — Build/Pkg/Diag/Lex 行批 5

> S0.5-02 W1，17 项。

## ct_ModuleLoad

类型：ct_ModuleLoad
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleLoad 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleLoad 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleLoad -> ct_ModuleLoad。

## ct_ModuleNs

类型：ct_ModuleNs
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleNs 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ModuleNs 下有效 id；写者唯一。
状态归属：ModuleNs。
生命周期：随 ModuleNs；会话/行按入口或池管理。
依赖及注入：由 ModuleNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ModuleNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 ModuleNs；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleNs 的职责单一，放在 ModuleNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleNs -> ct_ModuleNs。

## ct_ModuleOptions

类型：ct_ModuleOptions
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleOptions 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleOptions 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleOptions -> ct_ModuleOptions。

## ct_ModulePaths

类型：ct_ModulePaths
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModulePaths 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModulePaths 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m; char * cwd; char * core; char * builtin。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModulePaths -> ct_ModulePaths。

## ct_ModuleScan

类型：ct_ModuleScan
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleScan 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleScan 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m; int env_warned; int path_warned。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleScan -> ct_ModuleScan。

## ct_ModuleSlices

类型：ct_ModuleSlices
文件：selfhost/ct-ast/build/Module.h.ct
分类：row
责任：ModuleSlices 是 Module.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（子系统数据）。
为什么是它：ModuleSlices 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：struct ct_ModulePaths * paths; struct ct_ModuleScan * scan; struct ct_ModuleLayout * layout; struct ct_ModuleUnits * units; struct ct_ModuleCc * cc; struct ct_ModuleOptions * options; struct ct_Module。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleSlices -> ct_ModuleSlices。

## ct_ModuleUnits

类型：ct_ModuleUnits
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleUnits 是 Module.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Module 下有效 id；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 Module 方法；无新 get/singleton。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleUnits 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m; struct Unit * units。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleUnits -> ct_ModuleUnits。

## ct_PkgShaNs

类型：ct_PkgShaNs
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgShaNs 是 PkgStore.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgShaNs 下有效 id；写者唯一。
状态归属：PkgShaNs。
生命周期：随 PkgShaNs；会话/行按入口或池管理。
依赖及注入：由 PkgShaNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 PkgShaNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 PkgShaNs；view 只读。
模式：object（子系统数据）。
为什么是它：PkgShaNs 的职责单一，放在 PkgShaNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgShaNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgShaNs -> ct_PkgShaNs。
