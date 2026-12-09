# LANG-59 实施计划：`import ... as` 支持所有可导入类型/静态映射名

| 项 | 值 |
| --- | --- |
| 状态 | **设计立项（2026-12-09）；实现等 `v1.6.0` 开卡** |
| 性质 | 新语法能力（MINOR），不是 1.5.x patch |
| 来源 | [LANG-59](../../issues/lang/lang-59-import-alias-namespace-host.md) |
| 目标 | `import std::io::Stdout as out; out.puts("hi")`；所有可导入类型名均可 `as` |
| 非目标 | 不把 trait 当类型；不支持 namespace/unit 别名 |

## 1 任务

| 任务 | 日期 | 交付 | 验收 |
| --- | --- | --- | --- |
| D0 | 12-10 ～ 12-11 | 设计：alias 行存全名/种类；使用点还原；路径探测 | ARCH/REQ 签收 |
| D1 | 12-12 ～ 12-13 | 修误导诊断：非类型目标固定文案 | 不再报 `cannot resolve import 'std/io'` |
| D2 | 12-14 ～ 12-17 | parser/resolver：静态 trait/namespace host alias | `out.puts` 编译/运行 |
| D3 | 12-18 ～ 12-19 | 测试/文档/goldens | 正负例、ABI 不变 |

> D1 是 bug 修复，可先独立提交；D2 是新语法，必须随 `v1.6.0` MINOR 收口，不进 1.5.x patch。

## 2 设计点

- `Stdout` 是 map trait/namespace host，不是类型；
- alias 只存 `local -> target_source_full + kind`；使用点还原全名，复用现有解析；
- 别名目标覆盖：struct/union/enum/typedef/trait/static trait/mapping host/mapping type；
- 别名绑定后 `out.puts` 先还原为 `std::io::Stdout.puts`，再走现有 static trait 解析；
- 类型别名 `import ... as Type` 路径不改；
- 别名为本地引用名，不产生新类型；
- 冲突规则：别名不能覆盖类型/变量/trait；
- 未导出/目标不存在/目标类型不符给固定诊断；
- 不产生 iface/vtable，不改生成 C。

## 3 验收

- `import std::io::Stdout as out; out.puts("hi")` 通过；
- `import app::model::Point as P; P p;` 不回归；
- `import core::CharStr as cs; cs s = "x";`（LANG-60 后）通过；
- `std::io::Stdout.puts("hi")` 不回归；
- 类型别名不回归；
- 冲突/未导出/目标类别不符负例；
- unit/namespace 别名不在本卡；
- `check-ast`/goldens/seed 绿。

## 4 版本

- 候选 `v1.6.0`（MINOR）；
- 不占用 1.5.x PATCH；
- 开卡前不改代码。
