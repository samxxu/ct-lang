# DDR — Sh 行批 1

> S0.5-02 W1；selfhost/ct-ast/source/Sh.h.ct，17 项。

## Sh

类型：Sh
文件：selfhost/ct-ast/source/Sh.h.ct
分类：row
责任：Sh 是 selfhost/ct-ast/source/Sh.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 Scratch 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 Scratch 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Scratch 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：Sh 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Scratch。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Sh -> Sh。

## Scratch

类型：Scratch
文件：selfhost/ct-ast/source/Sh.h.ct
分类：object
责任：SH-209 DG-09 第二片（D-116 A′）起，本行即原 `ScratchNs` 行（`ScratchNs` 名字退役，`## ScratchNs` 小节保留作历史）。运行期临时文本池（路径/注释/转义的 `vec` 池）及其配套 helper；`scratch_dup`/`scratch_alloc` 分配并登记块，`scratch_free_all` 在 run 结束时清空，`stable_path`/`c_string`/`comment_text`/`product_open` 供发射器与驱动拼路径与写产物。
不变量：池是实例字段 `Vec<char *> g_scratch`；每个登记的块在 `scratch_free_all` 一次释放；`get()` 只返回句柄、不复制状态。
状态归属：`struct Scratch` 实例（`g_scratch` 字段）。
生命周期：`Scratch::get()` 的进程期实例（`get()` 内 function-local static，`scratch_free_all` 清空但实例不释放）。
依赖及注入：无上游宿主；消费方（emit/grammar/program/cli/symbols/main）经 `Scratch::get()->…` 取实例。
对外接口：`get`；实例方法 `die`/`keep`（私有）、`scratch_dup`/`scratch_alloc`/`scratch_free_all`/`product_open`/`comment_text`/`c_string`/`find_sub`/`stable_path`/`comment_string`；三个变参 C 入口（`ct_text_printf`/`ct_text_fmt`/`ct_scratch_fmt`）保持自由函数。
变化点：池的内容与容量；实例方法集合（新增只在必要时，且不进 `static`）。
模式：object（singleton-instance 句柄）。
为什么是它：池本来就是有状态的运行期结构，实例化后状态归属与类型一致，命名门禁 `ns_behavior=0` 不再被绕过。
为什么不是更简单写法：保留零字段命名空间 + 文件级 `g_scratch` 是原状，状态不可见且被 H3 钉住。
为什么不是别的模式：不新增第二个 singleton 类型；不改成“静态方法 + 显式 self”（B 方案被 D-116 否决）。
结构后果：`ScratchNs` 0 字段 → `Scratch` 1 字段（`Vec<char *> g_scratch`）；`impl Scratch` 单块；除 `get()` 外无 `static` 成员（D-116：`static` 方法经 `x->m()` 调用会丢接收者，私有 `die`/`keep` 同样中招）。
测试策略：`tools/scratch_instance_check.py`（形状 + 7 例自测）、`test/ast/p209_scratch_instance.sh`（形状 / `--line` 行为 / 发射单元），接 `selfhost/check-ast.sh`；check-seed / g1 / g7 / charstr / libc / oo-gates / source-audit 绿。
C 名映射：ScratchNs -> Scratch（SH-209 DG-09 第二片：该名字退役，C 名由记录 `Scratch` 承载，方法为 `ct_source_Scratch_<method>`，`get` 为 `ct_source_Scratch_get`）。

## ScratchNs

类型：ScratchNs
文件：selfhost/ct-ast/source/Sh.h.ct
分类：namespace
责任：ScratchNs 是 selfhost/ct-ast/source/Sh.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct Scratch g_scratch;。
对外接口：die, keep, scratch_dup, scratch_alloc, scratch_free_all, product_open, comment_text, find_sub, stable_path。
变化点：保持 namespace；写者收回 Scratch；view 只读。
模式：namespace（单元数据）。
为什么是它：Scratch 的职责单一，放在 Scratch 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Scratch。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ScratchNs -> ScratchNs。

## TextNs

类型：TextNs
文件：selfhost/ct-ast/source/Sh.h.ct
分类：namespace
责任：TextNs 是 selfhost/ct-ast/source/Sh.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TextNs 注入；不反向拥有上游宿主。
对外接口：need;init;reset;cat;copy;quote;release;sh_quote。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TextNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TextNs -> TextNs。
