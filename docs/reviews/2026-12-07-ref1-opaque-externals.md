# REF-1 · D-045 生成头外部函数收窄（DEV 交付，2026-12-07）

> 中文 · 性质：DEV 交付记录（不签收、不写「重构完成」）。
> 工作树 `wt-opaque`（分支 `issue/opaque`）；基线 `1aa88a679`；版本 **1.3.2** 不动；不 push、不 tag。
> 父提交链：`96d8b35e4`（test 红）→ `651caa4c0`（Lexer）→ `715cc57ec`（Arena）→ `9a759e0e9`（Symbols 去 Vec）→ 本提交（24 个零调用入口 static + 本记录）。

## 1 结果

| 叶子 | 上限 | 基线 `1aa88a679` | 本提交 | 判定 |
| --- | ---: | ---: | ---: | --- |
| `Lexer` | 6 | 43 | **6** | 达标 |
| `Arena` | 5 | 16 | **5** | 达标 |
| `Symbols` | 10 | 202 | **112** | **未达标，登记最小例外（§4）** |

计数口径：`python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols`，读
`bootstrap/ct-ast/<leaf>.h` 的生成头函数声明。`bootstrap/` 由 `selfhost/gen-seed.sh` 两阶段生成，
gate 13 证明它与 `build --emit-c` 逐字节相同；手改源或手改夹具都不能让计数变绿。

红证（父提交 `96d8b35e4`，实现前）：

```console
$ python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols
module_check: Lexer    externals  43 (cap 6)
module_check: Arena    externals  16 (cap 5)
module_check: Symbols  externals 202 (cap 10)
module_check: FAIL: Lexer header externals 43 > 6
module_check: FAIL: Arena header externals 16 > 5
module_check: FAIL: Symbols header externals 202 > 10
exit 1
```

## 2 Lexer 43 → 6

保留的 6 个入口：`lexer_get` / `lex_init` / `lex_next` / `lex_peek` / `lex_view` / `lex_patch`。

- 36 个字段 accessor + 5 个 token 谓词 wrapper 删除；`lex_view` 返回 `ct_LexView`
  （kind=row 的 17 字段 DTO），`lex_patch` 一次写回，`lex_read`/`lex_patch` 的 36 对
  getter/setter 不再各占一个外部符号。
- 2,787 处 `lex::lex_*` 调用点迁 `TokenStream`（`ts_peek`/`ts_tok_is`/`ts_span`/…）；
  `TokenStream` 增加 toknum/text/suffix/pos/src 与 save/load；`ParseUnit`/`Driver`/
  `MapBuild`/`TypeCheck` 各补 `stream` 会话；`ExprPure.slice_range_ahead` 与
  `StmtRangeScan.range_*` 的形参改为 `struct TokenStream *`。
- `LexOps` trait 与 `--opaque` 方法面保留（6/6），但头文件不再导出 36 个 accessor。

## 3 Arena 16 → 5

保留的 5 个入口：`arena_get` / `arena_node` / `arena_nnode` / `arena_truncate` / `arena_alloc`。

- LANG-26/LANG-41 的 `OutConv`/`ArgTemp` 表搬到 `ast/CallTemps.type.ct`（7 个入口），
  它们是 parser 重写事实，不是 arena 存储；按 unit-name 约定改名为 `ct_OutConv`/
  `ct_ArgTemp`（辅助记录前缀），消费者与 types.tsv/module.toml 同步。
- 字面量池搬到 `ast/StrPool.type.ct`（`begin/put/end/at`）；池生命期不变。
- `arena_reset(0)` 与 `arena_set_nnode(save)` 合并为 `arena_truncate(a,n)`；Driver/
  BuildChecks reset 时同时 `calltemps_reset()`。
- `ArenaOps` 只剩 `alloc`；`Arena` 结构只剩 nodes/nnode/nodecap。

## 4 Symbols 202 → 112（未达标；最小例外）

### 4.1 已做

1. **六张私有行表去 `Vec<T>`**：`FnParamSet` / `FnTable` / `VarTable` / `MethParamSet` /
   `FieldSet` / `StructTable` 改为 typed raw block（`rows/nrows/cap`）+ 每类型
   `at/push` 助手；push 走 `sym_rows_ensure` 的几何增长与零填充。
   生成头里 66 个 `ct_Vec_symbols__*` 实例方法消失，202 → 136。
2. **24 个零外部调用入口改 `static`**：`ensure_*` growers、`index_build/put` 两个
   registry、`scope_grow/fail`、`scope_var_cname`、`type_target_of` 等。它们只被本单元
   调用，`pub` 只是把存储细节放进头文件。136 → 112。
3. `tools/dogfood_baseline.json` 的 `symbols.vec/vec_op` 按设计下降刷新
   （26→19 / 28→0）；`tools/sym_layout_check.py` 增加 `INTERNAL` 集合，保留路由/直接调用
   检查，只取消这 24 个的 `pub` 原型期望；`s10_no_helper` 负例改为覆盖全部出现（grower
   现有前向声明，旧负例只改第一处会假绿），selftest 通过。
4. `docs/history/p88_metrics.md` 的 `emitted_after` 随生成 C 行数刷新（150499）。

### 4.2 仍超限的组成（112）

| 组 | 数 | 说明 |
| --- | ---: | --- |
| SH-126 B3 角色入口（scope/type/fn/adt/alias） | 74 | 2,014 处外部调用，43 个单元 |
| `ct_*` 全局 ADT/模板/实例 registry | 22 | `ct_adts`/`ct_tmpls`/`ct_inst_*`/`ct_impl_*` 等 |
| 记录方法（MethodSig/StructDef/StructTmpl） | 6 | `type_at`/`field_at` 等 |
| 表访问器（`sym_*_of`）+ `symbols_get` | 10 | 9 个表指针 + 单例 |

`--opaque` 的方法面仍是 9/10（`Lexer` 6/6、`Arena` 1/5、`Symbols` 9/10），说明
**方法面**已达上限；超的是生成头的自由函数面。

### 4.3 为什么不在本片硬收

- 74 个角色入口是 SH-126 B3 的窄入口设计：`tools/sym_layout_check.py` 要求每个
  `SymbolOps` 方法有且只有一个 `pub` 入口，并禁止消费者直接 `sym->method(...)`。
  收窄到 10 必须先替换这套设计（记录表方法/会话），再迁移 **2,014 处调用点**；
  CT 的“方法调用不能落在临时量上”规则意味着大量调用点要先引入表指针局部变量，
  属 D-045 §4 所述的 **W3 规模 API 迁移**。
- 22 个 `ct_*` 是进程级全局 registry（`g_adts`/`g_tmpls`/…），把它们搬出 `Symbols`
  是一个独立的两实例设计任务，不属于“把叶子头收窄”的可回滚片。
- 因此本片按“做不完按片停”停在 112，**未删功能、未改名藏边、未手改 bootstrap**。
  最小例外 = 上述 112 个外部函数；证据见 §4.2 与 `--externals` 原始输出。

## 5 门禁与证据

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| 结构 | `python3 tools/module_check.py --types` / `--limits --fields 12 --methods 12` / `--check --recursive` / `--exports` / `--two-instance` | 全 0 |
| 不透明 | `python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols` | `Lexer 6/6`、`Arena 1/5`、`Symbols 9/10`，rc=0 |
| 外部函数 | `python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols` | Lexer 6/6、Arena 5/5 绿；**Symbols 112 > 10 红** |
| seed | `bash selfhost/check-seed.sh` | rc=0，122 `.c` + 124 `.h`，两轮逐字节，零警告 |
| AST | `bash selfhost/check-ast.sh` | 1845 passed / 0 failed / 6 skipped |
| goldens | `bash selfhost/check-goldens-ast.sh <wrapper>` | 25/25 + emit 4/4 + manifest 46 |
| J-7 | `bash test/ref1/j7_baseline.sh <wrapper>` | 3/3（诊断 342 行、types 58/0、生成 C 4/4） |
| pkg | `bash test/pkg/run.sh` | 166 passed / 0 failed |
| security | `bash test/security/run.sh` | 10 PASS / 0 EXPECTED-FAIL |
| sanitizer | `bash selfhost/check-sanitizers.sh` | 711 checks, no sanitizer report |
| REF-1 | `sh test/ref1/run.sh` | 154/1（唯一红为 `generated-header externals … Symbols 112 > 10`） |
| dogfood | `python3 tools/dogfood_metrics.py --check` | OK（16 domains） |
| sym layout | `python3 tools/sym_layout_check.py --check` / `--selftest` | 0 / 0 |

版本落点未动：`selfhost/ct-ast/main.ct` 的 `CTC_VERSION` 仍为 `1.3.2`；未 bump、未 tag、未 push。
`bootstrap/` 只由 `gen-seed.sh` 生成，未手改。

## 6 未完成 / 下一步

1. Symbols 112 → 10：需要一份替代 SH-126 B3 的窄会话设计（表方法或每表一个会话），
   迁移 2,014 处角色入口调用，并处置 22 个 `ct_*` 全局 registry；建议单独立 phase/decision。
2. 若 EDITOR/REQ 判定 112 可作为 D-045 的**签收例外**，把 §4.2 的组成与证据写进
   D-045 的修订，并把 `--externals` 的 Symbols 上限改为例外值；在此之前该夹具保持红。
3. `ArenaOps` 的 1 个方法与 `--opaque` 的 6/1/9 是方法面证据，不是生成头函数；两者不要混读。
