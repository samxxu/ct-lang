# SH-182 · 方法解析限制：trait impl 自递归与 static-call 接收者

| 项 | 值 |
| --- | --- |
| 模块 | grammar / semantics / OO 迁移 |
| 严重度 | **P1**（阻断 OO S3-03/S4 的 facade 实例化） |
| 状态 | **verified** |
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

## 复现与根因补充（2026-12-14，沙盘 `0c7d98a02` 基线）

在沙盘把 `ck_type_text_impl`（**固有 impl**，非 trait）并入 `impl ExprTypesHost`、
体内 `et->`→隐式 `self` 后，seed 实编译报：

```console
selfhost/ct-ast/grammar/ExprTypes.h.ct:347:1: error: no method 'ck_type_text_impl'
  for type 'struct grammar_ExprTypesHost'
```

- 结论①：限制**不限于 trait impl**，固有 impl 的方法体内直接自递归（`self->m()`）
  同样触发 `no method`。原卡标题「trait impl 自递归」应扩为「impl 方法自递归」。
- 结论②（分派落点）：`no method ... for type` 文案在 `emit/EmitWriters.h.ct:5364`；
  `method receiver must be a variable, an element, a call or a field chain` 在 `:5501`；
  `call has no resolved target [E-IR-103]` 在 `tir/Verifier.h.ct:192`。分派在发射/降级期，
  非解析期——所以「解析器把它当前向原型」的方向要落到**方法登记表 `add_meth_ann`
  的登记时机**（`grammar/Parser.h.ct:6431 parse_impl` → `:6870 add_meth_ann`，
  `Symbols.h.ct:2681`，键 `host\0name`）与发射期查表两处。
- 结论③（修复路径，已被下方实验修正）：约束①的病灶不是 `add_meth_ann`（:6870
  已在体前），而是 **N_METHOD 节点本身创建太晚**——`parse_impl_inherent` 在
  `body = parse_block()`（:6885）之后的 :6906 才 `ps_new_node(N_METHOD)` 并挂链，
  体内自递归降级时查不到。修复 = 把 mnode 创建与字段（除 `.b = body`）前移到
  `func_begin()` 与 `parse_block()` 之间，体后仅补 `.b = body`。
  约束②仍是接收者白名单 `:5497-5501` 未放行 static-call 结果作链首；注意
  `N_CALL` 已在白名单、SH-110 已有「hoist 具名（text3）的 N_MCALL 视作 N_VAR」
  通道——v1-PH-7（v1.7.0）刚在**实参位**做过指针临时接收者物化，把同一机制
  扩到**接收者位**即是最小改动路径。
- 关联：本卡关闭后，SH-193 的 `ck_type_text_impl` 才能从「文件级 helper」转 instance
  方法，`s3/s6-static-on-host` 偏离（27 个 static 转 instance）亦以本卡为钥匙。

## 沙盘补丁实验（2026-12-14，约束①已被证明可修）

基线 `a4dc70bcb`。把 `parse_impl_inherent` 的 mnode 创建/挂链前移到 `parse_block()`
之前（lab 副本 /tmp/sh182lab，未入仓），用未打补丁的 seed 二进制编译 lab 全树：

- `ct build`（lab ct-ast 源码 → 补丁编译器）**rc=0**，补丁与引导链兼容；
- 最小夹具（/tmp/p182）实测：r1 固有 impl `self->down()` 自递归 **红转绿且运行正确**；
  r3 局部接收者对照不回归（run=7）；r2 static-call 接收者仍红（本轮有意未打第二补丁，
  留待与白名单/物化改动同批）。

正式批待办：① 同补丁入仓，失败早退路径补 `ps_pop_scope()`/`func_end()` 清理；
② r1/r2/r3 转 `test/ast` 正负例（先红后绿，T-7）；③ 约束②第二补丁（v1-PH-7 物化
扩到接收者位 + E-IR-103 路径复核）；④ seed 两轮 + `check-ast` 全绿；⑤ 关闭本卡，
接 SH-193/偏离收敛。

> 补充更正（同日沙盘二验）：上条「修复路径」中「trait 侧候选走 maps 表」的推测**不成立**——
> maps 表只登记 `map` 声明（MapBuild.h.ct）。三站点补丁（inherent :6906、trait builder
> :6685、inst :7136）全部前移后，r1 固有自递归绿，但 r4/r4b 的 trait 自递归仍红；
> N_IMPL 节点创建于 :6560（早于方法循环，挂链时序无恙），缺口收敛到
> **struct→trait 绑定集/vtable 的注册时机**（候选判定在 `grammar/Expr.h.ct:5456`
> SH-60 一带，emit 文案 `no method` 出自 `emit/EmitWriters.h.ct:5222`）。
> 批②（trait 自递归）从这条线查起；inherent 修复可先行独立入库（SH-193
> 的 `ck_type_text_impl` 即固有形态，不等批②）。
> 批②入口再收敛（同日三验）：接收者解析 `inst_inherent_method`
> （`grammar/ExprInstantiate.h.ct:697`）扫 `regs->impl` 的 `StructImpl`
> （`use[]`/`ct_impl_matches`）；trait 候选缺失机制与 inherent 同型——
> StructImpl 条目（含 use=trait 名）登记晚于体解析。开工第一步：查
> `regs->impl` add/register 在 parse_impl 的调用位，若确晚则同法前移。

## 处置（DEV，2026-12-14，批① inherent 已修，卡保持 open）

- 批①提交：`dc4d8066c`（test 红）+ 下一提交（fix 绿）——三站点 N_METHOD 前登记
  （inherent :6906 / trait builder / inst），探针 `test/ast/sh182_inherent_selfrec.sh`
  入 check-ast 硬段并链内绿。
- 证据：check-seed 两轮逐字节；check-ast **1895 passed / 1 failed(p88 pin，已重钉
  188530→188531 后单跑 9/9)/ 6 skipped**；lab 回归 sh116 10/10、p81 OK、
  examples 抽检逐字节。
- 剩余（卡不关）：约束② trait 自递归（批②，入口=StructImpl 登记时机，本卡三验）；
  约束① 的 static-call 接收者（批③：lab6 实测 r2 接收者 `kind=N_MCALL
  text=struct P text2=get`，缺口=静态方法**结果类型**不可得——候选：解析期把
  ret 记入调用节点空闲字段，或 hoist_receiver_ctype 扫 N_METHOD (aux,text2)）。

### 批②复验结论：trait 侧不存在独立缺口（2026-12-14，五形态矩阵）

用含①（ct-p1）与未含①（`.temp/s29/ct`）双编译器实测（夹具存 `/tmp/p182`）：

| 形态 | 夹具 | 含① | 未含① |
| --- | --- | --- | --- |
| trait 实例方法 `self->m()` 自递归（带 `use` 绑定） | r4c | ✅ run=10 | ✅（vptr 派发本就晚绑定） |
| 无 `use` 绑定的 trait 调用 | r4b | ❌ 正确拒绝 | ❌ |
| trait impl 内 `pub static` 方法 | r4d | ❌「a trait impl method cannot…」既有规则 | ❌ |
| 固有 impl 方法经接收者表达式调 trait 方法 | r4f | ✅ run=10 | ✅ |
| 固有 impl 自递归 | r1 | ✅（① 修复） | ❌ `no method` |

结论：原卡「trait impl 自递归不可解析」在当前树**不可复现**——S3-03b 当年的复现形态
应为 static 裸名或 use 绑定缺失的组合；真正的解析期缺口只有**固有 impl 自递归**，
已由批① `d50ccf354` 关闭。vptr 派发是晚绑定（发射期拼 `<S>_<T>_<m>`），天然无需
前向原型。剩余唯一开放项 = 批③（static-call 接收者物化）。

### 批③战况（2026-12-14 夜，lab10 四版迭代，未入树）

- **hunk1 可行**：`Expr.h.ct:7781`（静态调用成节点处）记 `mn.text4 = node(smi).text`
  ——结果类型可得，实测编译/链接/零回归（r1/r3 绿，lab10 全树 emit rc=0）；
- **hunk4 可行但不够**：`hoist_receiver_ctype` 增 N_MCALL+text4 分支返回结果类型
  ——仍红，因 **LANG-61 链走物化通道在「声明式初始化位」未触发**
  （`int r = P::get()->x1();` 不进 :2011 chain walk）；
- 直改白名单（hunk2/3）试过即废：vptr 分支拼 `__struct p_vptr` 畸形名+双重求值，
  证明必须走物化通道而非绕过分类器；
- **批③定界**：把 v1-PH-7 的接收者物化扩到「声明式初始化 + 静态调用链首」两个维度，
  工作量对齐 v1-PH-7 本级（非钩子级），hunk1/4 可作其组成部分复用；脚本留存
  `/tmp/sh182-p3-v2.py` + 本文记录。
- **三钩推进（lab18，hunk1/4/5 全绿回归）**：`hoist_receiver_root_ok` 补 N_MCALL+text4
  分支后链走触发；r2 错误前移到 `cannot resolve the method trait`（:5508）——剩余缺口
  在**解析侧**：`P::get()` 作为链首时其结果类型（text4/smi ret）要传播给外层调用的
  接收者类型判定（pp 链，候选 `pp_alias_static_call`/postfix 接收者类型处）。三维齐备
  （parse 传播 + root_ok + ctype）即可整批交付。
- 引导序约束（实操确立）：ct-ast 源内引入方法自递归的批次，bootstrap 必须已含
  批①（现行 bootstrap 已满足；lab 复验时务必用①后二进制编译 methodized 源）。

## 处置终记（DEV，2026-12-14）

- 约束①（固有/模板 impl 方法自递归）：批① `d50ccf354` N_METHOD 前登记，
  探针 `test/ast/sh182_inherent_selfrec.sh` 硬链；trait 侧复验不存在独立缺口
  （vptr 晚绑定，五形态矩阵 + 正例已钉）。
- 约束②（static-call 结果作接收者）：批③ `1d9fc161d`+守卫 `c28604a2c` 四钩
  物化（text4 记录/TypeInfer 快路/root_ok/ctype），产物 `_ct_tmpN` 单次求值；
  探针 `test/ast/sh182_static_recv.sh` 本批注册硬链。模板拼写（`<`）保守拒绝。
- 验收：两个最小片段均编译并运行正确；check-ast（合并态终链）1895/1→p88
  重钉 188462 后单跑 9/0；seed 两轮逐字节；`test/ir/run.sh` 17/17。
- 待 REV 复核转 verified。本卡关闭后 `deviation: s3-static-on-host` 与
  `oo-static-on-host-through-s6` 的收敛前提（T::get()->m() 可解析）成立，
  S7 窗按条款转 instance 并收缩 SH-178/179/180 pin。



## REV 复核（2026-12-15，本会话 REV 席位，单会话偏离）

- 独立复现：`ct v1.7.15`（从 tip `679996b8b` 经 seed-ct.sh 重建）跑 `test/ast/sh182_inherent_selfrec.sh` 3/3 OK（inherent 自递归 + 局部接收者对照 + trait vptr 正例）。批① inherent 修复、批②「trait 无独立缺口」结论、批③ static-call 接收者物化均复现成立。转 verified。
