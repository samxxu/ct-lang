# ARCH 评估：P36 泛型 Drop 轴可行性（LANG-43 前置）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-11-30 |
| 席位 | ARCH |
| 对象 | LANG-43 前置子项 P0：泛型 Drop 轴（D34-8 推迟理由）可行性与风险定级 |
| 基线 | HEAD `51b8bc54`；安装版 `ct v1.2.0` 实测探针 `/tmp/p36probe/`（opt_probe.ct / opt_unwrap.ct 生成 C） |
| 结论 | **P36 = M，轴本身已不再是不确定点**：实例 Drop 胶水体已级联到载荷（实测），剩余是值-local 清理边登记与库方法语义。LANG-43 留 v1.2 B-D 现实，无需回报裁决 |

## 1 单态化层的元素胶着现状

- 实例化时字段类型已代入具体实参（`frontend/parse/ExprInstantiate.h.ct:530-541`，`ct_generic_subst_text`），
  实例行复制模板的 `uses_drop`/`has_drop_impl`（`:558-561`；`StructInst.ctype` 即实参 C 拼写，
  `frontend/sym/Symbols.h.ct:784`）。
- 每实例元素 helper `<Inst>__elem_retain/__elem_release` 由 `inst_emit_elem_helpers` 生成
  （`backend/emit/EmitShell.h.ct:1553-1593`，调用点 `:1016-1024`，计划行 `frontend/module/Module.h.ct:754-762`
  已覆盖全部实例），但**函数入口只认 Vec/Map**（`:1563-1565` 对其余模板返回 0）。三分支判定：
  协议（`elem_has_protocol:490`，元素自带 retain/release 对 → `T_release(e)`，容器句柄加 `h==0` 守卫）、
  fieldwise（`elem_field_owns:472` → `elem_emit_life_at` 按字段递归）、标量 → no-op。
- 绑定机制：模板体内 `__ct_elem_retain/__ct_elem_release` 魔性调用在实例 impl 体里绑到 `<Inst>__elem_*`
  （`backend/emit/EmitExpr.h.ct:1629-1634`，依赖 `impl_inst_bind` 的 `ginst`：`EmitShell.h.ct:1484-1525`）；
  Box 先例 `__ct_Box_payload_release → <Inst>__payload_release`（`EmitExpr.h.ct:1635-1639`，
  生成器 `EmitShell.h.ct:617-681`，源用法 `lib/core/Box.h.ct:113-131`）。
- **实测（ct v1.2.0）**：`Option<String>` 的胶水体 `Option_String_Drop_drop` 已生成，体内即
  `String_Drop_drop(&_self->value)`——Drop 胶水体循环（`backend/emit/EmitDecl.h.ct:951-1064`）
  按代入后的具体类型分类字段，载荷的 Drop 级联**已经在工作**，缺的只是调用点。
  结论：这套元素级机制可直接复用为 Option/Result 载荷 Drop，无需新轴。

## 2 容器级联先例——还差什么

- LANG-27 宿主容器字段级联（`EmitDecl.h.ct:1025-1041`，`if (f.h != 0) T_release(&f)`）只认
  `ct_is_container_type`（= `struct Vec_`/`struct Map_`，`frontend/sym/SymbolsTypeText.h.ct:423-434`）；
  Option/Result 非容器，走 `uses_drop` 的 struct 字段分支（`:1043-1060`），胶水体已发（见 §1）。
  **struct 字段胶着并不只对具型字段失效**：实例行先代入后分类，T 字段的 Drop 判定信息完整。
- 真正缺的是**值-local 的出口清理边登记**：
  - LIR 账本 `lw_own_kind`（`backend/lir/Lower.h.ct:2384-2409`）只认 String/U16String/用户 ADT owning local；
    `lw_spelling_container`（`:2877-2882`）明确把 `Option_`/`Result_` 排除——「owned by its container glue,
    `release()` 是源里的显式调用」（`:2393-2395`）；
  - AST 路径 `sb_decl`（`EmitExpr.h.ct:5468-5485`）同样只登记 String/ADT 绑定；
  - 实测：`main` 出口不调 `Option_String_Drop_drop`；`Option_String_release` 仍是 `(void)_self;`。
- P36（v0-PH-36）**已交付泛型 Drop 轴本体**：E36-1/2/4（`docs/phases/v0-PH-36/card.md:256-259`，
  含 `Str_Drop_drop(&_self->value)` 产物 grep 与 `own Option<Probe> *` + `delete` 级联），v0.36.0 完成
  （`docs/roadmap.md:53`）。D34-8 的推迟理由（`docs/phases/v0-PH-34/card.md:146`）已解除；
  `docs/language-spec.md:2668` 残余的只是**值形态**（非指针 `own`/`delete` 形态）的自动释放。

## 3 技术路线

**路线 1（推荐）：复用既有胶水体 + elem helpers，补清理边**

| 步 | 改动 | 文件 | 规模 |
| --- | --- | --- | --- |
| R1a | 库方法变真：`release()`/`clear()` 走 `__ct_elem_release(&self.value)`（Result 含 err 侧）并置零载荷；`set()` 先释放旧载荷；`unwrap()` 返回 `__ct_elem_retain` 副本 | `lib/core/Option.h.ct`、`lib/core/Result.h.ct` | S（~40 行） |
| R1b | `inst_emit_elem_helpers` 门放开到 Option（elem=`ctype[0]`）/ Result（`ctype[0]`/`ctype[1]` 两个 helper） | `EmitShell.h.ct:1553-1593` | S（~20 行） |
| R1c | 值-local 出口登记：`lw_own_kind` 增 kind 4（`Option_*`/`Result_*` 且 `uses_drop`）→ 清理 = `<Inst>_Drop_drop(&v)`；AST 路径 `sb_decl`/`autodrop_append`（`frontend/parse/StmtDefer.h.ct:51`）同构；复用 `drop_visible` 守卫（`EmitExpr.h.ct:3495`） | `Lower.h.ct:2384+`、`EmitExpr.h.ct:5468+`、`StmtDefer.h.ct` | M（~80-140 行，两路字节一致） |
| R1d | 夹具 `test/ast/lang43_payload_drop.sh`（live 探针）+ goldens/seed/p85/p88 重钉 + spec:2668 与 `Option.h.ct:12-13/17`、`Result.h.ct:12-13` 注释口径 | `test/**`、`docs/language-spec.md` | M（机械） |

合计 **M**（编译器 ~150-200 行 + 库 + 门禁重钉）。

**路线 2（否决）：Option/Result 特例内置**——仿 Box 的 LPS_BOXHELP 行在发射器硬编码前缀分支。
违背「Option/Result 是普通泛型 struct，编译器没有专门分支」的既定口径（`lib/core/Option.h.ct:5-6`、
D34-5、spec:2661），且与路线 1 机制重复。规模 L，收益为负。

## 4 风险逐条裁决

| # | 冲突面 | 裁决 |
| --- | --- | --- |
| 1 | 显式 `impl Drop` 叠加 | **无冲突**。胶水体循环已整体豁免显式 impl 宿主（`EmitDecl.h.ct:966/:974`）；出口清理调 `<Inst>_Drop_drop`，显式 impl 实例上即用户本体，天然只有一份（J3 直接成立） |
| 2 | `release()`/`clear()` 双释放 | **可控**。前提是置零纪律：实测 `String_release`/`String_Drop_drop` 释放后置 `ptr=0`，容器 release 置 `h=0`；`none()` 零载荷守卫（`Option.h.ct:33-35`）已是既有不变量。R1a 的 release/clear 置零载荷后，出口胶体第二次调用即 no-op（J2 成立）。用户 ADT 载荷不置零者受同一不变量约束，spec 需写明 |
| 3 | `unwrap()` 浅拷贝别名 | **主要风险，须同批修**。实测 `String s = o.unwrap();` 是浅拷贝（两句柄共享 refs=1），s 作为局部 String 已被 SH-102 账本出口释放；宿主再自动释放即 double-free。修法：unwrap 改 `__ct_elem_retain` 副本（与 `Vec.get`/`foreach` 元素协议一致）。retain 属可观测语义变化，须与 R1a 同批写入 spec |
| 4 | SH-102「泛型实例里 T 位置只按容器 glue 显式协议处理」（sh102 卡 :509） | **无冲突**。该口径约束实例方法体内 T 位置局部的账本豁免；LANG-43 改的是 Option/Result 胶体协议本身（T 位置走 `__ct_elem_*` 显式协议）与宿主作用域对 Option 值的清理登记，均不给 T 位置新增 string-handle 账本 |
| 5 | LANG-36 §7.6.3「Option.release() 仍是 no-op」（lang-36 卡 :299-301） | **预期推翻，非冲突**。那是 D34-8 档3 的现状口径，LANG-43 的定性对象就是移除它；容器内部路径（`Vec<Option<String>>` 的 fieldwise 元素胶体）不经 `Option.release()`，不受影响（`test/ast/lang36/vec_opt_str.ct:13/22` 的手工 `value.release()` 因置零纪律仍安全） |
| 6 | 两路字节一致 + 全量门禁重钉 | **机械风险**。R1c 须 AST/LIR 同实现且产物一致；p85/p88/goldens/seed 随 B-D 统一重钉（与 LANG-41..44 同口径） |

## 5 裁决建议

- **P36 = M**（非 L）。泛型 Drop 轴的不确定性已实测解除：实例胶水体已级联载荷，
  elem helpers、魔性绑定、AutoDrop 账本、LANG-27 级联全部有先例；剩余是清理边接线、
  unwrap 别名口径与门禁重钉，无未知机制。J4 满足「可行且风险 ≤ M」，**无需回报所有者裁决**。
- **LANG-43 留 v1.2 B-D：现实**。判据 J1–J5 均可经路线 1 达成；R1c 与 LANG-44（同批）共用
  值-local 账本扩展，建议两卡合并设计一条登记边，避免各做半套。
- **最小替代面**（若 B-D 窗口吃紧）：R1a+R1b+文档口径——`release()`/`clear()` 从 no-op 变真释放
  （置零载荷）+ `unwrap()` retain，不做作用域自动（R1c 并入 LANG-44 机制批）。
  满足卡的定性目标（no-op 注释 removal）与 J2/J3，但 **J1（作用域出口 live=0）不满足**，
  需把口径降为「显式 `release()`」并知会所有者。
- **保留面**：R1c/R1d 完整面；spec:2668 改写、`Option.h.ct:12-13/17` 与 `Result.h.ct:12-13`
  注释 removal 与 R1a 同批，不留半截口径。
