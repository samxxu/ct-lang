# REF-1 W6g 报告：R6-types 收口（13 条/8 类型 → 0）；R6-revdep 2 条边下沉；R6-2c 未做

> **本报告不写「重构完成」，也不写「G1 交付」。** 本轮交付两块：
> **R6-types** 把 13 条类型超限（8 个行为类型）拆到 `--limits --fields 12
> --methods 12` 零违规；**R6-revdep（部分）** 把 trait-slot/overload 拼写从
> `grammar` 下沉到 `semantics`，删掉 `lir → grammar`、`tir → grammar` 两条边。
> `grammar → semantics` 的 **55** 条 import 仍是 D-049 §4 的独立债；
> R6-2c 未开工，`build/module.toml` 的 deps 仍是 11，没有伪造依赖。
> 版本保持 **1.3.1**，REF-1 归 `v1-PH-3`；未 push、未 tag、未改 `CTC_VERSION`。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6g`，分支 `issue/ref1w6g` |
| 基线 | `f69d112ef`（W6f HEAD） |
| 本轮 HEAD | 产品/seed `47a693c6d`；W6g 文档为 `git log` 末笔 |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现/红证）；D-050 的 REQ/EDITOR 记录式签收在文档内 |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| D-050 | E5-7 类型门禁改为真实清单/无空壳/≤12/12 | **交付** | §1；`--types` + selftest 负例 |
| R6-types | 13 条 / 8 类型 → 0 | **交付** | §2；`--limits --fields 12 --methods 12` rc=0 |
| R6-revdep | `lir/tir → grammar` 2 → 0 | **部分交付** | §3；`grammar → semantics` 55 未做 |
| R6-2c | `build` deps → program/semantics/emit/lir | **未做（按片停）** | §4；deps 仍 11，无假依赖 |

## 1 D-050：类型门禁口径修订

[D-050](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-050.md)（REQ/EDITOR 记录式签收）撤掉两个总数硬门：

- E5-7 的 **108** 是 D-040 D1 的 `.ct` **单元**容量口径（树今天 110 个单元），
  也被模块切分写成设计级估算；它不是 `types.tsv` 的声明行数。
- D-048 B 的 **284「只降不升」** 会挡住真实拆分：把 8 个超限类型拆成子记录，
  行数必然增加。继续把 284 当硬门只剩「合并/删字段/预造空壳」三条路。

E5-7 的类型门禁改为三条：

1. **真实清单**：`types.tsv` 行集合 = 树内实际声明集合 = 14 个 `module.toml`
   的 `types` 并集（按 `(module,type)` 双向空差）。
2. **无空壳**：不得有 0 字段 0 方法的空类型，也不得为凑清单预造只含
   `int unused;` 且全树无消费者的占位类型；单元锚点（与文件同名的
   `{ int unused; }`）是既有形态，不追溯。
3. **行为类型 ≤12/12**：`--limits --fields 12 --methods 12` 对
   `value/session/host` 零违规；`kind=row` 按 D-048 §5 豁免。

**不设 108 硬门，也不设 284 只降不升硬门；总数只记录。** 真实拆分允许增行，
空壳才是失败。工具落在 `module_check.py --types`（同一命令，不新增门禁号），
selftest 增两个负例：裸 `unused` 占位、0 字段类型；旧工具对同一 shell 树
rc=0（漏报），新工具 rc=1。

```console
$ python3 tools/module_check.py --types
module_check: types.tsv: 301 row(s), all declared, no empty shell
$ python3 tools/module_check.py --selftest
module_check: selftest ok (... empty-shell negatives ...)
```

运行结果：**301 行（285 row / 10 host / 5 session / 1 value）**；相对基线 284
增 17 行，全部是拆分出的真实记录（每行都被父记录或调用面引用）。

## 2 R6-types：13 条 / 8 类型 → 0

### 2.1 逐类型结果

| 类型 | 前 fields/methods | 后 | 拆分方式 | test / impl |
| --- | --- | --- | --- | --- |
| `TokenStream` | 17 / 0 | 3 / 0 | 15 个 `mark_*` 收进 `ct_TsSnap`（row） | `48bd9642c` / `acb8c4cf3` |
| `Lexer` | 17 / 0 | 4 / 0 | 位置与 token 收进 `ct_LexCursor` / `ct_LexToken`（row，非 pub，叶子仍不透明） | `9a6045c06` / `a7f282fa0` |
| `Emitter` | 0 / 14 | 0 / 12 | `try_result_tag` / `try_result_cols` 转 `emit_try_*` free | `d0f7bcc13` / `383eac185` |
| `Memory` | 15 / 16 | 7 / 12 | `ct_OwnTable` / `ct_LeakState` + 4 个 `mem_*` free | `0c573eac0` / `f465f8c85` |
| `Expr` | 16 / 18 | 5 / 11 | `ct_ExprWire` / `ct_ExprTables` / `ct_ExprModes` + 7 个 `expr_parse_*` free | `68eb003b1` / `b15c1115c` |
| `Stmt` | 15 / 25 | 4 / 12 | `ct_StmtWire` / `ct_StmtJump` / `ct_StmtDecl` + 13 个 `stmt_ps_*` free | `fe084f9f3` / `e3d5fee47` |
| `Parser` | 20 / 23 | 5 / 12 | `ct_ParserWire` / `ct_ParserScratch` + 11 个 `parser_*` free | `809482c30` / `62f0076ec` |
| `ParseSupport` | 22 / 66 | 3 / 1 | `ct_PsWire` / `ct_PsDiag` / `ct_PsFlags` + 69 个 `ps_*` 入口 | `aac9eaa5d` / `36b6f9a53` |

```console
$ python3 tools/module_check.py --limits --fields 12 --methods 12
# rc=0，0 条 FAIL（LModule/ct_lstmt/RunOptions/Var/Unit 的 row 行只是展示豁免）
$ python3 test/ref1/check_type_caps.py
check_type_caps: ok (8 behaviour type(s) within 12/12)
```

### 2.2 红证（T-7）

每个类型一对提交：`test(ref1): R6-types <type> 红` 的**父提交**即实现前
基线；红证用该 test 提交的树复跑（`git archive <test>` 到 `.temp/redtree`），
不是用当前代码复跑。8 个类型的原始输出都是同一形状：

```console
$ python3 test/ref1/check_type_caps.py
check_type_caps: FAIL: <Type> fields N > 12
check_type_caps: FAIL: <Type> methods M > 12
rc=1
```

其中 TokenStream/Lexer/Emitter/Memory/Expr 只有字段或方法一侧（如
`Emitter methods 14 > 12`、`Lexer fields 17 > 12`）。fixture 同时拒绝把
行为类型改分类成 `kind=row` 逃逸（`check_type_caps.py` 的 kind 断言）。

### 2.3 拆分中的自伤与修正（未入库）

| 现象 | 根因 | 修正 |
| --- | --- | --- |
| `ParseSupport` 首次把方法体复制成 `sup_*` 自由函数后构建失败 | 新增 66 个自由函数让本单元函数数逼到 `MAX_FUNCS` 附近；同时旧 `ps_*` 包装仍在，函数面翻倍 | 放弃复制，改为把 66 个方法体**并入**既有 `ps_*` 包装（净减 49 个函数），只补 7 个缺失包装 |
| `Parser` 首版把 impl 提前截断 | 用简单花括号计数，字符串里的 `{` / `}` 让深度提前归零，自由函数插进 impl 中间 | 换成忽略字符串/字符/注释的括号扫描，并按签名首行 + 下一个成员定位；重做后 impl 结构正确 |
| `ParseSupport` 拆分后 `StdTable` 报 `E-IR-103` | `StdTable` 直接读 `self->map_headers`，字段已移到 `flags.map_headers` | 更新为 `self->flags.map_headers` |
| 拆分后白盒夹具/度量红 | `p86_tokens` 钉旧字段拼写、`test25_unit_expr` 用旧 `ex.arena`、`p86/p88` 度量钉旧行数/发射 C | 只同步路径与当前数字，不放宽断言（`5e80dd5c0`） |

以上被放弃的中间版本不在提交历史里；`git log` 只有 8 对红/绿提交。

## 3 R6-revdep：lir/tir → grammar 2 → 0（部分）

基线：`grammar → semantics` **55** 条 import（`Memory` 26、`TypeCheck` 23、
`TypeChk` 2、`TypeInfer` 3、`TypeInitRewrite` 1）；`lir → grammar` 1、
`tir → grammar` 1。

本轮只做后者。`ct_overload_count/pos/key_text`、`ct_trait_slot_text/suffix`、
`ct_trait_impl_slot_text` 是符号表拼写，不依赖 grammar 的 parser 状态；把它们
从 `grammar/ExprTypeText.type.ct` 下沉到 `semantics/TraitSlot.type.ct`：

- 只依赖 `symbols` 表、`ast` 节点与 `source` 池；
- 放 `semantics` 而不是 `symbols`：`layering_check` 只允许 `symbols` 依赖
  `source`，而 `lir/tir` 已经依赖 `semantics`，既断边又不新增反向边；
- `grammar/ExprSubscript`、`emit`、`tir`、`lir` 的调用改
  `semantics::ct_*`；`lir/tir` 删除 `grammar::ExprTypeText` import 与
  `module.toml` deps 里的 `grammar`。

```console
$ sh test/ref1/run.sh R6-revdep
  ok    lir/tir import grammar = 0
$ python3 tools/layering_check.py --reverse-deps
layering: 110 unit(s), 14 module(s), 0 forbidden edge(s)
$ python3 tools/module_check.py --check --recursive
module_check: 110 unit(s), 14 module declaration(s), 62 dep edge(s), 0 cycle(s)
```

**`grammar → semantics` 55 条没有动。** 它们不是死 import：解析器在解析期
直接驱动 `Memory` 的 own/leak 状态与 `TypeCheck`/`TypeChk` 的类型判定，
入口化需要把 5 个 semantics unit 的调用面翻成纯数据入口（与 R6-2c 同源的
依赖倒置），或把类型下沉到 grammar 能依赖的层。任何机械改名都只是把 55 条
藏到新入口后面，不改变依赖方向，故按片停。

红证：`d9cfb7802`（`test(ref1): R6-revdep lir/tir→grammar 红`），父提交
`5e80dd5c0`；红输出为两个文件
`selfhost/ct-ast/lir/LowerTypes.type.ct`、`selfhost/ct-ast/tir/TBuilder.type.ct`。
实现提交 `1a78995e0`。

## 4 R6-2c：未做，deps 仍是 11

`selfhost/ct-ast/build/module.toml` 的 `deps` 仍为

```
["source", "ast", "diag", "emit", "grammar", "lex", "lir", "program",
 "semantics", "symbols", "tir"]
```

目标 4 个（`program semantics emit lir`）一个都没删。**没有为了让门禁变绿而
伪造 deps**，`module_check --check --recursive` 仍按真实 import 解析。

原因与 W6f 相同：`build/Module.h.ct` 仍是解析器/符号表/发射器宿主，S1
`ParseEntry` 要把 unit 装载 + `Lexer`/`Parser`/`ParseSupport` 收进一个入口，
S2 再把 `TypeCheck`/`Memory` 收进检查入口；任一片都不是改 import 一行。
本轮把时间用在把类型门禁做实（13 条 → 0），R6-2c 按片停，方案仍为
[ref1-r6-2c-project.md](ref1-r6-2c-project.md)。

## 5 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | check-all 内 gate 8 | **1845 passed, 0 failed, 6 skipped** |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（107 .c + 109 .h，两轮逐字节，手改负例红）** |
| goldens | `check-goldens-ast.sh` / `check-emit-goldens` | **25/25 · 4/4** |
| pkg | `bash test/pkg/run.sh` | **165 passed, 0 failed** |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks，无 sanitizer 报告）** |
| REF-1 | `sh test/ref1/run.sh` | **141 passed, 0 failed** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3** |
| docs | `python3 test/docs/check-docs.py` | **OK（v1.3.1，10 hard gates）** |

### 5.1 check-all

```console
$ bash selfhost/check-all.sh
== summary: 1845 passed, 0 failed, 6 skipped          # gate 8 check-ast
== summary: 165 passed, 0 failed                      # gate 7 pkg
security probes: 10 PASS, 0 EXPECTED-FAIL             # gate 14
check-all: OK (10 hard gates green)
```

第一次 check-all 在 gate 8 抓到 dogfood ratchet：TraitSlot 从 grammar 搬到
semantics 后，`grammar intern 536->533`、`semantics fixed_buf 1->3`、
`semantics array_field 5->7`。这是**域间平移**，全树总量不变
（fixed_buf 156、array_field 192、intern 926、switch 51、snprintf 270），
按 `dogfood_metrics --write-baseline` 的既定机制重钉各域 pin
（`29b221712`），不放宽总量；重跑后 10 道全绿。

### 5.2 sanitizer / J-7

```console
$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (711 checks, no sanitizer report)
$ sh test/ref1/j7_baseline.sh <bin>
PASS  J-7 diagnostics verbatim (342 manifest rows, exit+stderr sha256)
PASS  J-7 --types cases (58 passed, 0 failed)
PASS  J-7 generated C (check-emit-goldens: 4/4)
j7_baseline: 3 passed, 0 failed
```

## 6 回滚

| 片 | 回滚 | 影响面 |
| --- | --- | --- |
| 单个类型 | 成对 `git revert <test> <impl>` | 该类型回原字段/方法数，其余类型不动 |
| R6-types 全部 | revert 8 对提交 + seed 提交 + 夹具提交 | 源码/seed 回 W6f |
| D-050 | revert 文档提交 + `--types` 工具提交 | 门禁回到 D-048 B 的写法 |
| R6-revdep | revert `1a78995e0` + seed | `TraitSlot` 回 grammar，lir/tir 重新 import grammar |
| R6-2c | 未改动，无需回滚 | — |

seed 提交只由 `gen-seed.sh` 生成，回滚时最后回滚。

## 7 版本与边界

- 版本 **1.3.1** 不动；未 push、未 tag、未改 `CTC_VERSION`；未写「1.5.0」
  「v1-PH-5」「重构完成」「G1 交付」。
- E5-7 **仍未全绿**：类型 ≤12/12 已结清，但 `grammar → semantics` 55 条、
  R6-2c 的 deps 4、14 个一级目录迁移都未完成，不能写「G1 交付」。
- `bootstrap/` 全部由 `gen-seed.sh` 生成，未手改；`check-seed` 两轮逐字节。

## 8 本轮提交

| 提交 | 内容 |
| --- | --- |
| `c46964620` | docs：D-050 + E5-7 口径 + `--types` 真实清单/空壳 |
| `48bd9642c` / `acb8c4cf3` | TokenStream 红 / 绿 |
| `9a6045c06` / `a7f282fa0` | Lexer 红 / 绿 |
| `d0f7bcc13` / `383eac185` | Emitter 红 / 绿 |
| `0c573eac0` / `f465f8c85` | Memory 红 / 绿 |
| `68eb003b1` / `b15c1115c` | Expr 红 / 绿 |
| `fe084f9f3` / `e3d5fee47` | Stmt 红 / 绿 |
| `809482c30` / `62f0076ec` | Parser 红 / 绿 |
| `aac9eaa5d` / `36b6f9a53` | ParseSupport 红 / 绿 |
| `642e748dd` | R6-types 后重新生成 seed |
| `5e80dd5c0` | 白盒夹具/度量同步（p86/test25/p88） |
| `d9cfb7802` / `1a78995e0` | R6-revdep 红 / 绿（2 条边下沉） |
| `47a693c6d` | R6-revdep 后重新生成 seed |
| `1ac0593c9` | Parser/Expr/Stmt split fixture 同步 |
| `29b221712` | R6-revdep 后按域重钉 dogfood baseline（总量不变） |
| `e835a9d2f` | R6-types 全局 ≤12/12 断言 |
| `dac15d726` | W6g 报告、工作流记录与 types.tsv 计数 |
