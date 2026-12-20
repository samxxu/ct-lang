# DDR — Build/Pkg 行批 8

> S7-02（SH-180，D-099 裁定二授权先行）；selfhost/ct-ast/pkg/PkgMigrateOps.type.ct，1 项。DDR 由 DEV 照写，ARCH 复核位留在任务板 §14。

## PkgMigrateOps

类型：PkgMigrateOps
文件：selfhost/ct-ast/pkg/PkgMigrateOps.type.ct
分类：session
责任：持有 `struct Pkg *arena`，承载 SH-175 的 v2 lock 遗留 `sha256:` 行重钉（`ct migrate` 的 v2 分支）；唯一调用者是 `PkgInstall::migrate` 的 fmt==2 分支。
不变量：唯一字段 `arena` 由调用点注入；方法不写任何全局状态；失败返回非 0 且不重写 `ct.lock`。
状态归属：PkgMigrateOps。
生命周期：随命令的栈局部对象，在 `PkgInstall::migrate` 一次调用内创建与消亡；无 get()、无 singleton。
依赖及注入：arena 由 PkgInstall 注入；缓冲与目录摘要经 `pkg::PkgText`（PkgTextBufNs）与 `pkg::PkgStore`（PkgStoreNs）import 取得。
对外接口：`migrate_v2_legacy(prog)`。
变化点：SH-180/D-099 从 PkgInstall 整块拆入（PkgInstall 方法 16→15 回到 pinned 15）；不再增方法，不引入 `g_*`。
模式：session（每命令迁移会话）。
为什么是它：方法体逐行只读 `self->arena`，与 install/lock/report 状态零耦合；拆分是恢复 PkgInstall pinned 方法面的最小刀口（D-090 only-down，拒绝放宽基线）。
为什么不是更简单写法：做成文件级 free function 会新增 g1 `ct-free` 标签债（SH-193 双棘轮）；留在 `PkgInstallMainOps` trait 则方法面继续超出 pin。
为什么不是别的模式：不是 row——方法面非 0；不是 host/singleton——无进程级状态可持，新增 `g_*` 违反 S7-04 清单口径。
结构后果：`PkgInstall` methods 15 ≤ pinned 15；`PkgMigrateOps` 1 字段 / 1 方法 ≤ CAP 12；新单元进 `pkg/module.toml` 的 owns/types 与 `selfhost/types.tsv`（session）。
测试策略：`bash test/pkg/run.sh` exit 0（migrate v1/v2 夹具）；`python3 tools/type_cap_report.py --check` exit 0；`bash selfhost/check-ast.sh` 0 failed。
C 名映射：PkgMigrateOps -> PkgMigrateOps。
