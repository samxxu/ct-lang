# SH-182 · 方法解析限制：trait impl 自递归与 static-call 接收者

| 项 | 值 |
| --- | --- |
| 模块 | grammar / semantics / OO 迁移 |
| 严重度 | **P1**（阻断 OO S3-03/S4 的 facade 实例化） |
| 状态 | **open** |
| 窗口 | S3 收口后、S4 开工前插入 2–3 天修复小窗（USER 裁定方案 A，2026-12-13；绝对日期随排期再锚定落定） |
| 锚点 | `v1.7.11`，2026-12-13 |
| 来源 | S3-03b Types / S3-03c ParserApi 迁移复现 |

## 现象

### 1 trait impl 内的方法自递归不可解析

把 `ct_ExprTypesNs` 的 `ck_type_text` 并入 `impl ExprTypesOps for ct_ExprTypes` 后：

```console
$ ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/out
selfhost/ct-ast/grammar/ExprTypes.h.ct:345:1: error: no method 'ck_type_text'
  for type 'struct grammar_ct_ExprTypes'
```

`ck_type_text` 在同一个 trait impl 内调用自己（自递归）；trait 声明已存在，
但解析器不把它当作 impl 内可用的前向原型。

### 2 static-call 结果作方法接收者不可解析

`Parser::get()->ct_parse_lex_next()`：

```console
$ ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/out
selfhost/ct-ast/grammar/ParseUnit.h.ct:230:0: error: call has no resolved target [E-IR-103]
selfhost/ct-ast/grammar/ParseUnit.h.ct:230:1: error: method receiver must be a
  variable, an element, a call or a field chain
```

改成局部接收者后通过：

```ct
struct Parser *pp = grammar::Parser::get();
pp->ct_parse_lex_next();
```

## 影响

- S3-03 的 `ct_ExprTypesNs` 不能按“方法并入目标 trait impl”的方式实例化；
- `ct_ParserApiNs`/`ct_ParserCallNs` 的 21 个方法若要 instance 化，60+ 调用点需
  逐函数提升局部接收者（本仓已在 `42e0e671d` 先以 **static 并入 Parser** 方式
  删除 namespace，行为不变，instance 化留后续）；
- S4 的 facade 合并会重复遇到同一限制。

## 修复方向

1. 解析器支持 **static-call 结果作方法接收者**（`T::get()->m()`）：错误路径在
   `method receiver must be ...` 的判定处；应把 static-call 视为合法 call 接收者，
   并在 IR 降级时先物化临时接收者。
2. trait impl 内的自递归：允许用 trait 声明作为同一 impl 内的前向原型，或给出
   明确的“请抽 free function”诊断（现状是 `no method`，不易定位）。
3. 两条各补正/负例：`T::get()->m()` 正例、trait impl 自递归正例；改动需 seed
   重钉 + `check-ast` 全绿。

## 规避（当前代码）

- `ParserApiNs`/`ParserCallNs`：namespace 删除，方法先作为 **static** 并入
  `impl Parser`（`42e0e671d`），调用点 `Parser::ct_parse_*`；
- `ExprTypesNs`：暂缓实例化；递归核心需抽文件级 helper、trait 方法委托
  （本轮尝试在抽取阶段遇到索引/参数错位，已回滚，未落半成品）。

## 验收

- 上述两个最小片段均可编译；
- `bash selfhost/check-ast.sh` 0 failed；seed 两轮逐字节；
- S3-03/S4 可按“方法并入目标 host”继续，不再需要 static 规避。
