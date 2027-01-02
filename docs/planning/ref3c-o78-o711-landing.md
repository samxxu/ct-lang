# REF-3c O7.8–O7.11 落地记录：277 → 0、`pure` → 0、baseline 清空

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O78-O711-LANDING-1`（O7.8–O7.11 合并落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-11）**：四批 29 个 baseline unit 的 277 条未标自由函数 → **0**（加 O7.11 的 3 个 tagged-only unit，共 32 个 unit）；`pure` 26 → **0**；`ct-free-baseline.tsv` 只剩注释头 |
| 基线 | `1bf5dd640`（O7.7 收口后 HEAD；v1.7.0；277 条 / 30 unit） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 裁定](../design/ref3c-o70-rulings.md) · [O7.7 落地记录](ref3c-o77-landing.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/码、goldens 期望、版本 |
| 复现 | §6 |

> 本文件回答 O7.8–O7.11 的四项交付：①`semantics` 其余/program 9 个 unit
> 的 87 条；②`pkg` 7 个 unit 的 103 条（`ct_pkg_*` 留 `ffi`）；③
> `build` 其余/`ast`/`cli`/`lex`/`main` 13 个 unit 的 87 条；④三个
> tagged-only 单元的 26 条 `pure`。每 unit 先红后绿、独立提交，seed 同
> commit 重钉（B11）。

## 1. 结论总表

| 批次 | unit 数 | 旧 | 新 | legacy 出口 |
| --- | ---: | ---: | ---: | ---: |
| O7.8 `semantics` 其余 + `program` | 9 | 87 | 0 | 277 → 190 |
| O7.9 `pkg` | 7 | 103 | 0 | 190 → 87 |
| O7.10 `build` 其余/`ast`/`cli`/`lex`/`main` | 13 | 87 | 0 | 87 → 0 |
| O7.11 tagged-only `pure` | 3 | 26 | 0 | 0（另 26 条 `pure`） |

| 项 | 收口值 |
| --- | --- |
| `free_fn_check` | `0 legacy free function(s)`，118 tagged（`ffi` 34 / `entry` 8 / `callback` 76；`pure` 0） |
| `ct-free-baseline.tsv` | 只有 4 行注释头 + `# baseline: 1bf5dd640`，0 数据行 |
| `type_level_check` | 245 behaviour type(s)，0 pinned，0 new free instance/factory |
| `type_cap_report` | 71 pinned / 31 over-cap / 40 row-with-methods / 0 removed |
| `module_check --types` | 544 row(s)，all declared，no empty shell |
| ref1 `REF-3C` | 13 passed, 0 failed |
| 版本 / tag / push | 1.7.0 未变；无 tag、无 push |

## 2. O7.8：semantics 其余与 program（87 → 0）

| unit | 旧 | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `semantics/BuildChecks.type.ct` | 24 | 0 | `ct_BuildChecksNs` 12 + `ct_BuildChecksAbiNs` 12 |
| `program/BuildApi.h.ct` | 16 | 0 | `ct_BuildApiNs` 7 + `ct_BuildTextNs` 6 + 3 变参 `ffi` |
| `semantics/DiagApi.type.ct` | 14 | 0 | `ct_DiagWarnNs` 6 + `ct_DiagApiNs` 8 |
| `semantics/TraitSlot.type.ct` | 8 | 0 | `ct_TraitSlotNs` 8 |
| `semantics/CheckEntry.type.ct` | 7 | 0 | `ct_CheckEntryNs` 7（`ct_CheckOpts` 原方法不动） |
| `program/AbiPlan.type.ct` | 6 | 0 | `ct_AbiPlanNs` 6 |
| `semantics/TypeInitRewrite.type.ct` | 6 | 0 | `ct_TypeInitRewriteNs` 6；`tc_needs_init` 递归走 trait |
| `semantics/TypeCheck.type.ct` | 5 | 0 | `ct_TypeCheckNs` 5 |
| `program/BuildCtx.type.ct` | 1 | 0 | `ct_BuildCtxNs` 1 |

- 9 个 unit 全是 `row`/无状态壳，未给 row 加实例方法；每个 companion
  ≤12 方法，均登记 `types.tsv` 与所属 `module.toml`。
- `TypeInitRewrite::tc_needs_init` 自递归：`ct_TypeInitRewriteOps` trait
  声明作前向 proto，`get()->tc_needs_init_rec` 递归，公开静态方法
  `tc_needs_init` 保持调用点不变（B8）。
- 夹具：`test/ref1/check_o78_units.py`（`LANDED` 逐 unit 增长，批末
  only-down 到 190）。

## 3. O7.9：pkg（103 → 0）

| unit | 旧 | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `pkg/PkgMeta.type.ct` | 23 | 0 | `ct_PkgMetaNs` 12 + `ct_PkgMetaIndexNs` 11 |
| `pkg/PkgStore.type.ct` | 22 | 0 | `ct_PkgShaNs` 11 + `ct_PkgStoreNs` 11（+2 个递归对象） |
| `pkg/Pkg.h.ct` | 17 | 0 | `ct_PkgCommandNs` 10 + 7 free（5 `ffi` + 2 `entry`） |
| `pkg/PkgText.h.ct` | 15 | 0 | `ct_PkgTextNs` 5 + `ct_PkgTextBufNs` 7 + 3 变参 `ffi` |
| `pkg/PkgLock.type.ct` | 12 | 0 | `ct_PkgLockNs` 12 |
| `pkg/PkgGit.type.ct` | 8 | 0 | `ct_PkgGitNs` 8 |
| `pkg/PkgIndex.type.ct` | 6 | 0 | `ct_IndexModelNs` 6 |

- 保留的 C ABI：`ct_pkg_get` / `ct_pkg_install` / `ct_pkg_update` /
  `ct_pkg_verify` / `ct_pkg_migrate` 标 `ffi`；`ct_index_verify` /
  `ct_index_refresh` 是 `ct index` 命令入口，标 `entry`。命令输出不变。
- 自递归：`sha_collect`（`ct_PkgShaNsRecOps`）与 `pkgo_copy_tree`
  （`ct_PkgStoreNsRecOps`）各落一个 0 字段递归对象 + 静态 wrapper，主
  companion 保持 ≤12 方法。
- 夹具：`test/ref1/check_o79_units.py`。

## 4. O7.10：build 其余、ast、cli、lex、main（87 → 0）

| unit | 旧 | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `build/LowerBoundary.type.ct` | 15 | 0 | `ct_LowerBoundaryNs` 11 + `ct_LowerBoundaryPlanNs` 4 |
| `build/ModuleBoundary.type.ct` | 15 | 0 | `ct_ModuleBoundaryNs` 12 + `ct_CstdScanNs` 3 |
| `build/BuiltinLayer.type.ct` | 12 | 0 | `ct_BuiltinLayerNs` 12 |
| `cli/SourceScan.type.ct` | 12 | 0 | `ct_SourceScanNs` 12 |
| `build/CheckBoundary.type.ct` | 8 | 0 | `ct_CheckBoundaryNs` 8 |
| `ast/CallTemps.type.ct` | 7 | 0 | `ct_CallTempsNs` 7 |
| `ast/StrPool.type.ct` | 5 | 0 | `ct_StrPoolNs` 5 |
| `ast/NodeRef.type.ct` | 3 | 0 | `ct_NodeRefNs` 3 |
| `cli/Driver.h.ct` | 3 | 0 | 2 `ffi` + 1 `callback`（无方法） |
| `main.ct` | 3 | 0 | `MainNs` 2（私有）+ `main` `entry` |
| `build/UnitGraph.type.ct` | 2 | 0 | `ct_UnitGraphNs` 2；`unitgraph_cache_order` 递归走 trait |
| `build/CcCommand.type.ct` | 1 | 0 | `ct_CcCommandNs` 1 |
| `lex/Lexer.type.ct` | 1 | 0 | `ct_LexerNs` 1 |

- `ct_driver_bind` / `ct_driver_run` 是 C ABI 入口（`ffi`），
  `drv_lir_body` 是 `ct_OwnHost` 的 body hook（`callback`），均保留自由
  函数。
- `main.ct` 是 strict entry（无 `.h.ct`、无 namespace）：`main` 标
  `entry`；两个 helper 落 **私有** `MainNs`（不是 `ct_MainNs`——emitter
  对 entry 单元里 `ct_` 前缀类型的 impl 方法不发射 C 体，实测见 §7）。
- `Lexer::num_accumulate` 没有落在 `Lexer` 实例方法：`Lexer` 已在
  pinned 17 方法（超 12 上限），再加一条会触发 `type_cap_report` 的
  “pinned type grew”；按 §5.2 改落静态 namespace。
- `check_emit_entry` 的 `lower_boundary_*` 断言仍成立（名字以方法定义
  形式存在），本批未改 fixture 语义。

## 5. O7.11：tagged-only `pure`（26 → 0）

| unit | pure | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `build/AmalgamWriter.h.ct` | 16 | 0 | `ct_AmalgamWriterTextNs` 11 + `ct_AmalgamWriterScanNs` 5 |
| `build/Module.h.ct` | 3 | 0 | `ct_ModuleNs` 2 + 1 `callback` |
| `emit/EmitWriters.h.ct` | 7 | 0 | `ct_EmitWritersNs` 7 |

- 三个单元的主类型已超 12 方法上限（`ct_AmalgamTrim` 15、`Module` 22、
  `ct_Emit*` 14–26），按 §4.2 不再加实例方法，全部落静态 namespace。
- `Module::mod_visible_alias_reaches` 被作为 Ct 函数指针传给
  `semantics::parse_boundary_visible_aliases`（`Module.h.ct:738`），无法
  变成静态方法；保留自由函数并改标 `callback`（允许例外集合内）。
- 原 13/13/15 条 `ffi`/`callback`/`entry` 一条未动；`pure` 标签全部消失。
- 夹具：`test/ref1/check_o711_units.py`（末态检查 `pure == 0`、
  `legacy == 0`、baseline 无数据行）。

## 6. 复现

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (20 unit(s), 0 legacy free function(s), 118 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (245 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (71 pinned type(s), 31 over-cap behaviour type(s), 40 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 544 row(s), all declared, no empty shell

$ sh test/ref1/run.sh REF-3C
test/ref1: 13 passed, 0 failed

$ awk -F'\t' '!/^#/ && NF==2 {n++} END {print n+0}' tools/gates/ct-free-baseline.tsv
0

$ grep -E '^#define CTC_VERSION' selfhost/ct-ast/main.ct
#define CTC_VERSION "1.7.0"
```

全量门禁（`check-all` 10 道、seed 两轮、goldens、g0/g1/g6/g8、docs）
见 [收口报告](../reviews/2026-12-11-ref3c-closeout.md) §2；本文件 §6 只列
本批直接判据。

## 7. 偏差与未完成

1. **`extra` 三个偏离**（均记录在 §4/§5）：
   - `main.ct` 的 namespace 用私有 `MainNs` 而非 `ct_MainNs`：entry 单元
     无 C header，emitter 不发射 `ct_` 前缀类型的 impl 方法体（实测
     `bootstrap/ct-ast/main.c` 只有调用、没有定义）；改私有 `MainNs`
     后定义正常发射。
   - `Lexer::num_accumulate` 落 `ct_LexerNs` 而非固有方法：`Lexer` 已在
     pinned 17 方法，新增会破 cap 的 only-down 基线。
   - `Module::mod_visible_alias_reaches` 保留自由函数并标 `callback`：
     它是 Ct 函数指针值，不能方法化。
2. **`ct_index_*` 标 `entry`**：`ct index` 命令入口不是 `ct_pkg_*` 面，
   按 §2.3 “命令入口”归类；两条都在 `pkg/Pkg.h.ct` 的 C ABI 原型中保留。
3. **`pure`/`factory` 未新增**：最终 `pure = 0`、`factory = 0`；tagged
   集合是 `ffi`/`entry`/`callback` 的子集（118 条）。
6. **6 条变参 helper 保留自由函数并标 `ffi`**：`pkg_pathf` /
   `pkg_text_printf` / `pkg_text_setf` / `prog_fmt` / `prog_text_fmt` /
   `prog_text_printf`。方法化后 Ct 对“变参方法调用”发出
   `... arguments ... passed through unchecked` 警告，dogfood/seed 编译
   会新增诊断；REF-3c 不改诊断，故这 6 条留在 C 链接面（`pub` 单元 API
   不变），其余 271 条全部方法化。
4. **`test/ref1/check_emit_entry.py` 的既有红**：`Module.h.ct` 注释里
   出现一次 `import symbols::SymbolsTypeText`，被 fixture 的
   `\bsymbols::` 计数命中（ceiling 0）。该行在基线 `1bf5dd640` 就存在
   （`git show 1bf5dd640:selfhost/ct-ast/build/Module.h.ct | grep -c
   'symbols::'` = 1），不是本批引入；本批未改该注释。
5. **未 push / 未 bump / 无 tag**：版本仍 1.7.0；未改 `CTC_VERSION`、
   roadmap 版本行或 tag。
6. **形状遗留：`ast/NodeRef.type.ct`（2026-12-22 登记）**。O7.10 把它的
   3 条归到 `ct_NodeRefNs`，计数上已绿（`legacy = 0`），但**形状没收口**，
   与 §4 表里"宿主（方法数）"那行给人的印象不同：
   - selfhost 编译单元内 **0 调用**；`bootstrap/ct-ast` 中 **0 符号**
     （`grep noderef_ bootstrap` = 0）。唯一真实使用方是
     [test/ref1/w2_ast.ct](../../test/ref1/w2_ast.ct#L25-L29) 的 3 行夹具，
     且仍用老语法 `ast::noderef_new(...)`。
   - 形态反模式：空 `NodeRefNs`（0 字段）挂全部方法；3 个方法拆成 3 个碎
     `struct NodeRefNs; impl NodeRefNs {...}` 块；`noderef_kind` 反向拿
     `r.arena->node(r.index)` 查池（语义上是 `Arena::node(i)->kind`，越权）；
     [types.tsv](../../selfhost/types.tsv#L47-L50) 把 `NodeRefNs` 误标
     `host`（实为 namespace）；[module.toml](../../selfhost/ct-ast/ast/module.toml#L4-L5)
     仍把 `NodeRefNs` 列进 types、`NodeRef` 列进 exports；文件名
     `NodeRef.type.ct` 与 module.toml owns 的 `NodeRef.h.ct` 不一致。
   - **这是 REF-3c 计数口径下绿、形状口径下红的标本**，与 `CallTemps` 同类。
   - 未来小任务（不在 REF-3c 出口内，需所有者另开裁定）：二选一——
     **(A) 当死测试桩删**：删 `NodeRefNs` + 3 函数 + module.toml 条目 +
     `check_o710_units.py` 的 3 行断言，w2 夹具改用 `a->node(i)->kind`；
     或 **(B) 当值类型方法化**：`NodeRef::new(a,i)` 静态工厂 +
     `r->index()`/`r->kind()` 实例方法，合并单一 `impl NodeRef` 块，删
     `NodeRefNs`。倾向 (A)：生产路径无引用。
   - **归属**：本条属"形状收口"类遗留；字符串类型拼写（`char *` → `CharStr`/`Str`/`String`）不在此收，归
     [SH-227](../../issues/selfhost/sh227-charstr-ratchet.md) 棘轮（迁移随 SH-195 D 域批清）。

## 8. 提交形状（T-7）

每个 unit 两个相邻提交：`test(ref1): REF-3c <batch> <unit> 形状红` 在
前，实现提交在后；红证含 `baseline: <实现前 sha>` 与夹具原始输出。四批
共 71 个 unit/夹具/修复提交 + 1 个收口文档提交（`1bf5dd640..HEAD` 共 72），逐 unit 可独立 `git revert`；seed 与
`bootstrap/MANIFEST.sha256` 随每个实现提交重钉（B11）。

| 批次 | 首 unit 提交 | 末 unit 提交 |
| --- | --- | --- |
| O7.8 | `5f80b79dc`（BuildCtx 红） | `641370244`（BuildChecks 绿） |
| O7.9 | `83996e220`（夹具注册；首 unit 红 `PkgIndex`） | `d302d935b`（PkgMeta 绿） |
| O7.10 | `8a7b38287`（夹具注册；首 unit 红 `Lexer`） | `51e9fac91`（Main 绿） |
| O7.11 | `b950d38e9`（夹具注册；首 unit 红 `AmalgamWriter`） | `39a91c945`（EmitWriters 绿） |
