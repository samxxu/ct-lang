# DDR — grammar ParseUtilOps 行批 1

> SH-178 / M0 窗方案 A，S7-02 拆分执行批 1；selfhost/ct-ast/grammar/ParseUtilOps.type.ct，1 项。ARCH 定标 `679996b8b`（USER 授权），执行由 DEV 落。

## ParseUtilOps

类型：ParseUtilOps
文件：selfhost/ct-ast/grammar/ParseUtilOps.type.ct
分类：namespace
责任：ParseUtilOps 是 selfhost/ct-ast/grammar/ParseUtilOps.type.ct 的 0 字段静态命名空间，承载 Parser 迁出的 5 个零 `self->` 依赖 `pub static` 工具方法；无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 Parser.h.ct 内 7 个调用点直接调用（`ParseUtilOps::` 前缀）；不反向拥有 Parser 宿主。
对外接口：struct_name_text; pp_is; tmpl_raw_receiver; private_type_by_value; trait_default_edges。
变化点：保持无状态；不新增字段/get/singleton；批 2/批 3 若继续收缩 Parser，本命名空间不承接 parse 主干方法。
模式：0 字段静态命名空间/占位行。
为什么是它：ParseUtilOps 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，也不改 parse 核心；这是 M0 方案 A 里最小、可单批 revert 的一刀。
结构后果：0 字段（空结构体/占位）；Parser 方法面 38 → 33（type-cap only-down，pin 同批收紧）。
测试策略：`python3 tools/type_cap_report.py --check` 0（grammar/Parser 33≤33、ParseUtilOps 新行 5 静态≤12）；`check-oo-ddr --check` covered=508；`bash selfhost/check-ast.sh` 0 failed；`bash test/ir/run.sh` 17/17；C 名 `ct_grammar_ParseUtilOps_*` 属 bootstrap 内部 ABI（S6-03② 先例），非发布 ABI。
C 名映射：ParseUtilOps -> ParseUtilOps。

## 备料事实更正（相对 s7-02-capacity-prep §1，随本批入账）

- `trait_default_edges` 实测 **24 行**（L654–678），非 4053 行：4053 是 span
  启发式把 L679 之后的非方法头跨距误计入该方法的**误测**。批 1 首刀范围据实
  修正为「5 个零 self 静态」整迁，而非切单个巨型方法。
- `parser_out_*`（5）与 `check_*`/`borrow_struct_of`（6）的 owner 实为
  **ParseBody / ParseGeneric**（同文件不同 host），不在 Parser 38 之列，故
  批 1 不涉及它们。
- 38→≤20 的终目标需批 2/批 3 迁 6 个 parse trait 块（ParseOps/Params/Record/
  Typedef/ImplDecl/ImplInst），本批只落第一刀，余量登记任务板滚动窗。
