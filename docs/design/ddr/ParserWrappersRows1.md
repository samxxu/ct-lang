# DDR — grammar Parser 包装批 2

> SH-178 / S7-02 拆分执行批 2（battle `s702-parser-batch2` 裁定 B）；
> selfhost/ct-ast/grammar/Parser.h.ct，无新类型。ARCH 定标 `679996b8b`。

## Parser ct_parse_* 包装删除

类型：Parser（既有，host）
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：host（不变）
责任：`Parser` 保留 17 个实例方法（`get` + 16 个解析主干）。原先承载 16 个
`ct_parse_*` 透传包装的 88 行 `impl Parser` 块整块删除，调用点直接到达
转发目标。
不变量：`Parser` 仍是唯一解析宿主；字段集 6 个不变；不新增方法、不新增字段、
不新增 `g_*`。
状态归属：无变化——包装不持状态，只是 `wire.sup` / `wire.ex` 的一次 hop。
生命周期：无变化。
依赖及注入：删块后 `cli/Driver.h.ct` 新增 `import grammar::ParseSupport;`，
因为 `ct_parse_set_path` 的转发目标是 `PsUtilNs::set_path`（声明在
`grammar/ParseSupport.h.ct`）。`grammar/ParseUnit.h.ct` 已导入该单元。
对外接口：删 16 个 `ct_parse_*` 包装；保留两个既有的文件级自由函数
`ct_parse_bind`、`ct_parse_io_call_line`（本来就不计入方法面）。
变化点：不再增删方法；后续 Parser 收缩走 S7-02 的 companion 路线。
模式：host（不变）。
为什么是它：16 个包装全是单行转发或常量边界检查，调用点全部是
`struct Parser *p = Parser::get()` 局部变量；删 hop 即可，零语义变化。
为什么不是更简单写法：把 16 个包装搬去 companion 仍要 17 个方法留在 Parser
之外，且新增单元/字段/DDR，改动面远大于删除。
为什么不是别的模式：不重新钉 pin（D-090 只降不升，禁 `--write-baseline`）；
pin 保持 33，实测 17，`delta=-16`。
结构后果：`grammar Parser host 6 33` pin 不变，实测 methods 33 → 17（≤20 达标）；
type-cap `--check` 仍绿；无新单元，发射量略降（-16 个方法）。
测试策略：`bash test/gates/s702_parser_wrappers.sh`（3 断言）＋ 全量
`check-ast` ＋ `check-seed` 两轮逐字节。
C 名映射：16 个 `ct_grammar_Parser_ct_parse_*` 符号消失（bootstrap 内部 ABI，
非发布 ABI，S6-03② 先例）；`Parser` 其余符号不变。
