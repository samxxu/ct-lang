# REF-1 J-1 脚本规格与 J-4 迁移面（W0 治理物）

| 项 | 值 |
| --- | --- |
| 席位 | ARCH（规格）；DEV 实现；VERIFY 复跑 |
| 性质 | **规格 + 基线重钉**，不是实现；`module_check.py` / `direct_read_check.py` 尚未存在，`fn_size.py` 已有 `--check`/`--selftest` |
| 基线 | 发布树 `2d444630f`（= HEAD `3ea2d5e85` 的代码侧；v1.3.1）；评审树 `6761f225f` 仅用于对照 |
| 依据 | [REF-1 方案 §2/§5/§8/§10](selfhost-refactor-plan.md) · [REF-1 路线 §2/§3](selfhost-refactor-roadmap.md) · [判决书](../../battle/selfhost-refactor-1/verdict.md) · [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) · [REF-1 卡](ref1-workstream.md) |
| 不占位 | 不 bump 版本；不开工 W1；工具未实现前不得把本节命令写成“已可跑” |

## 0 一页结论

- 三套工具：`module_check.py`（递归结构/类型/导出/不透明）、`direct_read_check.py`（四类直读棘轮）、
  `fn_size.py`（函数体全量 + 前缀两种模式）。
- 基线（声明口径）：**1,243** 条 import、**94** 条 namespace（17 个唯一值）、**35** 处工具路径
  （10 个 `tools/*.py`）、95 个单元、17 个二级目录 + 4 个一级目录（共 21 个目录）、`main.ct`。
- 判决 E-03 的 **1,250 / 108** 是把 7 + 14 行块注释正文计入了；材料写的 **16** 不是路径引用口径，
  同口径为 **35**。J-4 的迁移面按本节重钉，不按旧数重写。
- 四类直读：**8,746** 行（去注释后的行口径；方案写的 8,749 含 3 行注释），occurrence 口径 9,852
  只作信息，不用于棘轮。
- 函数：`fn_size.py` 口径测得 1,803 个函数，最大值 909（`lw_expr_body`）、866（`run`）、
  660（`em_expr_mcall`）；>250 行 31 个、>400 行 17 个、>800 行 2 个。评审写的 910/868/663 是
  另一种起止行口径，J-4 重钉为 909/866/660。

## 1 共同口径

1. **根**：`selfhost/ct-ast`；只扫描 `*.ct`，不扫描 `bootstrap/` 生成 C、`lib/`、`test/`、`examples/`。
2. **代码视图**：注释与字符串字面量先按 `fn_size.code_view` 的规则置空（块注释保留换行），
   再匹配；因此注释里的 `import`/`namespace`/`->sup->` 不计。扫描原始文本只用于反例核对。
3. **行 vs 处**：直读棘轮按“命中**行数**”计（一行最多给该 pattern 记 1），与方案 §5 的阈值同口径；
   occurrence 数只进 `--json` 的事实行，不参与判定。
4. **退出码**：`0` 通过；`1` 有违规（逐条 `tool: FAIL: <path>[:line]: <reason>`）；`2` 用法/IO 错。
5. **无第三方依赖**；输出按路径字典序稳定；`--json` 输出 `{"tool","baseline","items","violations"}`，
   供 VERIFY 贴原始输出。
6. **先红后绿（T-7）**：每个脚本的实现提交前必须有 `test(...): <task-id> 红` 父提交，
   红证含 `baseline: <sha>`、命令、原始输出、退出码；负例至少覆盖 §2.4 / §3.4 / §4.5 各表。

## 2 `module_check.py`（新增，R1-4/R1-5）

### 2.1 命令

```console
python3 tools/module_check.py --check --recursive
python3 tools/module_check.py --types
python3 tools/module_check.py --two-instance
python3 tools/module_check.py --limits --fields 12 --methods 12
python3 tools/module_check.py --exports --max 3
python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols
python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols
python3 tools/module_check.py --selftest
```

可选 `--root R` / `--json` / `--module <name>`，默认根为当前目录。

> `--two-instance` 与 `--exports` 已在 R6-2d（2026-12-07）实现；W2 的双实例证据仍在
> `test/ref1/w2_*.ct`（`sh test/ref1/run.sh`），见 §2.3 的 W2 注。

### 2.2 `--check --recursive` 判据

1. 一级目录**恰为** 14 个：`source lex ast grammar symbols semantics tir lir emit program build diag pkg cli`；
   根只允许 `main.ct`（另允许非 `.ct` 的既有文件 `ct.pkg`，不入目录计数）。
2. 旧目录 `frontend/ backend/ runtime/ tool/` 全部消失；出现即红（含同义嵌套路径）。
3. 每个模块目录有 `module.toml`，含四段：`owns` / `types` / `exports` / `deps`；
   `deps ⊆ 14 名`、无自依赖、依赖图无环。
4. 逐单元解析 `^import[[:space:]]+<ns>`；把 namespace 前缀映射到模块后，目标模块必须在该单元
   所属模块的 `deps` 里（同模块除外）；缺声明与反向 import 都红。
5. `--recursive` 指递归扫描模块目录下所有 `.ct`（旧行为只看一级目录）。

### 2.3 其余模式

| 模式 | 判据 | 默认阈值 |
| --- | --- | --- |
| `--types` | `types.tsv` 行集合 = 树内实际声明集合 = module.toml `types` 并集（按 `(module,type)` 双向空差）；每行 `kind ∈ {value,session,host,row}`；`module` 合法；无空壳类型 | 清单真实、无空壳；**不设总数**（D-050） |

> **W1 重钉注（2026-12-04，DEV 起草；2026-12-06 按 D-050 修订）**：`108` 是方案 §2.2 的
> **设计级目标分解**（14 主类型 + 94 附属类型）与 D-040 D1 的 **`.ct` 单元容量口径**，
> 不是 `types.tsv` 的声明行数。W1 落地时 `types.tsv` 按**当前实际声明清单**钉住：
> 14 个模块切片里每个 `struct/union/enum` 一行，(module,type) 集合与 module.toml 的 `types`
> 严格互含。`kind` 的 W1 口径：无方法的类型记 `row`（无行为，纯数据），有行为的按字段/方法
> 规模记 `value`/`session`/`host`；W2–W6 新建/改名后重新分类。
>
> **D-050（2026-12-06）**：E5-7 的类型门禁改为 ①`--types` 真实清单（与树声明和 module.toml
> 双向互含）②无空壳 ③`--limits --fields 12 --methods 12` 对 `value/session/host` 零违规；
> `kind=row` 按 [D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) §5 豁免。**不设 108 硬门，也不把 284 当
> 「只降不升」棘轮**：把超限类型拆成真实子记录会让行数增加，这是允许的；为凑数合并/预造
> 空壳才是失败。清单文件为 `selfhost/types.tsv`。
| `--two-instance` | 每个 value/session/host 类型有 `test/ast/two_instance/<type>.ct` 夹具：`TWO-INSTANCE: <Type>` 标记、两个实例/句柄声明（或构造调用）、一条不变量断言；`row` 类型免。W12 起 `Symbols`/`TmplReg`/`InstReg`/`ImplReg`/`AdtReg`/`AliasExport` 还必须是真构造夹具（`TWO-INSTANCE-REAL` + 两次 `symbols_new` + 不别名断言） | 30 行，6 个真构造 |
| `--limits` | 行为类型字段/方法数 ≤ 阈值；`kind=row` 免字段限制，方法仍受限；超限报 `path:line type: field 13 > 12` | 12/12 |
| `--exports` | 读 `module.toml exports`：条目是 facade 类型/trait、单个 `pub` 方法或 `prefix_*` 窄 `pub` 函数族，每模块 ≤3；第一条类型 facade 的方法 ≤10 | 3 / 10 |
| `--opaque` | 指定叶子的字段可见性 = 0，生成头不出现字段定义；方法面（impl + `use` trait 原型）`Lexer` ≤6 / `Arena` ≤5 / `Symbols` ≤10 | 6 / 1 / 0（W12） |
| `--externals` | 生成头自由函数声明数：cap `Lexer` 6 / `Arena` 5 / `Symbols` 10；`tools/ref1-externals-baseline.tsv` 保存只降不升基线（高于 cap/基线红；低于基线未下调也红） | 6 / 5 / 10 |

> **W2 注（2026-12-05，D-045；2026-12-07 更新）**：`--opaque` 的“对外方法 ≤6/≤5”是
> **G1 完整形态**；W2/P1 的机械判据只判字段可见性 = 0（生成头只有 tag）。R6-2d 已把
> `--opaque` 补成“impl 方法 + `} use <Trait>;` 原型”的计数（负例在 `--selftest`），
> `ArenaOps` 收到 5 个方法；`Lexer` 6/6、`Symbols` 9/10。**生成头外部函数**
> （`Lexer` 43 / `Arena` 16 / `Symbols` 202）仍是 D-045 §4 的 W3 规模调用点迁移债，
> 不因 `--opaque` 绿而写成“6/5 全部达成”。见 [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md)。
> **W12（2026-12-07）已结清**：`--externals` 6/5/10、`--opaque` 6/1/0，两命令同时 rc=0。
>
> **W2 注（双实例）**：R6-2d 实现了 `--two-instance`：25 个 value/session/host 类型
> 全部有夹具，检查标记、两个实例/句柄声明与不变量断言。singleton host（`lexer_get` /
> `arena_get` / `symbols_get` 等）的夹具只能取同一 process handle 的两个指针，**真正的
> 双实例构造仍是设计债**（W12 已由 `symbols_new` 结清 6 个夹具，见下注）；`TokenStream`/`Diag` 夹具是真双会话。W2 的
> `Pos`/`Span`/`LineIndex`/`SourceFile`/`NodeRef`/`TokenStream` 断言仍在
> `test/ref1/w2_*.ct`（`sh test/ref1/run.sh` 覆盖）。
>
> **W12 注（2026-12-07）**：REF-2 W10–W12 把 `--two-instance` 升到 **30** 行；其中
> `Symbols`、`TmplReg`、`InstReg`、`ImplReg`、`AdtReg`、`AliasExport` 六个夹具构造
> 两个独立 `symbols_new` host 并断言 `regs`/表不别名，命令强制要求
> `TWO-INSTANCE-REAL:` 标记。其余 singleton host 仍是 `*_get` 句柄，不扩写。
> 同时 `--externals` 改为 cap + `tools/ref1-externals-baseline.tsv` 只降不升，
> D-052 例外移除。证据见 [W12 报告](ref2-w12-report.md)。

### 2.4 负例（`--selftest` 必须可跑）

| # | 构造 | 期望 |
| --- | --- | --- |
| 1 | 少一个模块目录 / 多一个旧目录 | `--check` 红 |
| 2 | 模块 A import 模块 B，但 A 的 `deps` 无 B；或 B 反向 import A | 红 |
| 3 | `types.tsv` 少一行 / 多一行 / 声明未入清单 / 空壳类型 | 红 |
| 4 | 行为类型 13 字段、row 类型 13 字段 | 前者红、后者绿 |
| 5 | 模块 4 个对外入口；主类型 facade 11 方法 | 红 |
| 6 | `Lexer` 有 1 个 `pub` 字段；生成头含字段 | 红 |
| 7 | 行为类型缺双实例夹具 / 只有一次构造 / 无断言 | 红 |
| 8 | 叶子 `use` 的 trait 有 7 个方法（cap 6） | 红 |
| 9 | 生成头 6 条声明而 cap/baseline 为 5；或 actual 4 而 baseline 仍为 5 | 前者红；后者红（要求同提交下调基线） |
| 10 | 真构造 host（`Symbols` 等 6 类）缺 `TWO-INSTANCE-REAL` | 红 |

### 2.5 现状（W0 基线）

`selfhost/ct-ast` 当前只有 4 个一级目录 + `main.ct`，无 `module.toml`、无 `types.tsv`，因此
`--check`/`--types` **现在必然红**：这正是 R1-4/R1-5 的 T-7 红证输入，不得为了变绿先造 14 个空目录。

## 3 `direct_read_check.py`（新增，R1-5）

### 3.1 四类模式

| pattern | 含义 | 基线（行，去注释） | 方案旧值（行，含注释） |
| --- | --- | ---: | ---: |
| `self->lex->` | Lexer 字段直读 | 1,975 | 1,977 |
| `->arena->nodes[` | Arena 节点数组直读 | 3,876 | 3,876 |
| `->sup->` | 语义/所有权宿主直读 | 2,261 | 2,261 |
| `->sym->` | Symbols 字段直读 | 634 | 635 |
| **合计** | — | **8,746** | **8,749** |

`occurrence` 口径（只进 JSON）：`self->lex->` 2,752、`->arena->nodes[` 4,178、`->sup->` 2,261、
`->sym->` 661，合计 9,852。occurrence 不用于棘轮，避免“一行多处”被旧阈值误判。

### 3.2 命令

```console
python3 tools/direct_read_check.py --check --expect 0     # 终局
python3 tools/direct_read_check.py --check --max 8400     # P1
python3 tools/direct_read_check.py --check --max 7000     # P2
python3 tools/direct_read_check.py --check --max 5500     # P3
python3 tools/direct_read_check.py --check --max 3000     # P4
python3 tools/direct_read_check.py --check                 # 只报告，rc=0
python3 tools/direct_read_check.py --json
python3 tools/direct_read_check.py --selftest
```

阈值只减不增；任何上调须 EDITOR 在批次证据上签收（方案 §5）。`--expect 0` 与 `--max` 互斥。

### 3.3 判定

- 逐 pattern 统计命中行；合计 = 四者之和（同一行命中两个 pattern 时各记一次，与基线同口径）。
- 超出阈值：`direct_read_check: FAIL: <pattern> 8412 > 8400 (P1 cap)`，退出码 1。
- 只扫描 `selfhost/ct-ast/**/*.ct`；生成 C、`bootstrap/`、`test/` 不计。
- 输出 before/after 两列：`--json` 的 `baseline` 固定为 `2d444630f` 的 8,746。

### 3.4 负例

| # | 构造 | 期望 |
| --- | --- | --- |
| 1 | 代码新增 1 行 `self->lex->` 在上限之上 | 红 |
| 2 | 只在块注释里写 `->sup->` | 绿（不计） |
| 3 | 一行里两个 `->sym->` | 行口径记 1，不红 |
| 4 | `--expect 0` 且样本为 0 | 绿 |
| 5 | `--max` 与 `--expect` 同用 | rc=2 |

## 4 `fn_size.py`（现有，扩 `--all` / `--prefix`）

### 4.1 现状与新增

- 现有：`--check`（SH-127/SH-126 的跟踪表：`parse_postfix` 400、`lw_one_stmt` 500、`parse_stmt` 150、
  `parse_primary` 150、`build_main` 150 及 `pf_*/lw_stmt_*/ps_*/pp_*/br_*` 助手）、`--selftest`。
- 新增（R1-5）：`--all --max N`（全量函数体上限）与 `--prefix a,b --max N`（本次新增/改动函数前缀，
  如 `pf_,pp_,em_`）；`--json` 输出每个函数的 `{file,name,start,lines}`。
- **全量模式**是终局判据（W6 `--all --max 250`）；**前缀模式**是过程判据（新增函数 ≤200，
  路线 §2.1），两者都不得改变现有跟踪表的语义。

### 4.2 度量定义

- 函数行数 = **签名行到闭合花括号行（含）**；注释与字符串按 `code_view` 置空后再数花括号。
- 只测**单行声明符**（自由函数列 0；trait impl 方法列 4 空格）；多行声明符跳过并在报告里记
  `unmeasured`，不猜行数。
- `--selftest` 必须覆盖：超限红、边界绿、注释里花括号不计数、多行声明符不误测。

### 4.3 命令与阈值

```console
python3 tools/fn_size.py --check                          # 现有跟踪表（回归）
python3 tools/fn_size.py --all --max 600 --json           # W1
python3 tools/fn_size.py --all --max 500                  # W2
python3 tools/fn_size.py --all --max 400                  # W3
python3 tools/fn_size.py --all --max 300                  # W4
python3 tools/fn_size.py --all --max 250                  # W5/W6（终局）
python3 tools/fn_size.py --prefix em_,pf_,pp_ --max 200   # 新增函数
```

### 4.4 基线（`fn_size.py` 口径，发布树）

| 项 | 值 |
| --- | ---: |
| 被测量函数总数 | 1,803 |
| 最大函数 | 909 `lw_expr_body`（`backend/lir/LowerExpr.type.ct:528`） |
| 第 2/3 大 | 866 `run`（`tool/driver/Driver.h.ct:421`）、660 `em_expr_mcall`（`backend/emit/EmitExpr.h.ct:1946`） |
| >800 / >500 / >400 / >300 / >250 / >200 | 2 / 8 / 17 / 23 / 31 / 48 |

### 4.5 负例

| # | 构造 | 期望 |
| --- | --- | --- |
| 1 | 251 行函数配 `--all --max 250` | 红 |
| 2 | 250 行函数配 `--all --max 250` | 绿 |
| 3 | 块注释里出现 `}` 与 `{` | 不影响行数 |
| 4 | 多行声明符 | 记 `unmeasured`，不猜 |
| 5 | 现有跟踪表函数被删 | 红（`was not found`） |

## 5 基线复算与 J-4 迁移面

### 5.1 基线命令（全部可复算）

```console
grep -rhE '^import[[:space:]]+' selfhost/ct-ast --include='*.ct' | wc -l                    # 1243
grep -rhE '^namespace[[:space:]]' selfhost/ct-ast --include='*.ct' | wc -l                 # 94
grep -rhE '^namespace[[:space:]]' selfhost/ct-ast --include='*.ct' | sed 's/^namespace[[:space:]]*//' | sort -u | wc -l  # 17
git grep -h 'selfhost/ct-ast' -- 'tools/*.py' 'tools/*.sh' | wc -l                         # 35
git grep -l 'selfhost/ct-ast' -- 'tools/*.py' 'tools/*.sh' | wc -l                         # 10
find selfhost/ct-ast -name '*.ct' | wc -l                                                  # 95
find selfhost/ct-ast -mindepth 1 -maxdepth 2 -type d | wc -l                               # 21
find selfhost/ct-ast -name '*.ct' -exec cat {} + | wc -l                                   # 97944 总行
find selfhost/ct-ast -name '*.ct' -exec cat {} + | grep -vE '^\s*$' | grep -vE '^\s*(//|/\*|\*)' | wc -l  # 86477 代码行（方案口径）
```

**反例（旧判决口径，只用于解释差异，不得作基数）**：

```console
grep -rhE '^\s*import\s+' selfhost/ct-ast --include='*.ct' | wc -l        # 1250
grep -rhE '^\s*namespace\b' selfhost/ct-ast --include='*.ct' | wc -l      # 108
```

差异逐条：`import` 多出的 7 行是块注释正文（`Symbols.h.ct:1117`、`:2994`、`Module.h.ct:2752`、
`Expr.h.ct:4625`、`Parser.h.ct:194`、`LowerSession.h.ct:148`、`Pkg.h.ct:889`）；`namespace` 多出的
14 行同样是块注释（`Symbols.h.ct:3050`、`Module.h.ct:3539`、`ExprTypeParse.h.ct:647`、`:656`、
`Expr.h.ct:3565`、`:3612`、`:4242`、`MapBuild.h.ct:566`、`:846`、`:862`、`Parser.h.ct:995`、`:2411`、
`ExprCore.h.ct:622`、`Emitter.h.ct:500`）。它们不是声明，不构成迁移面。

### 5.2 逐模块迁移面（声明口径）

| 现行目录 | 单元 | import | namespace | 目标波次（方案 §3 归属） |
| --- | ---: | ---: | ---: | --- |
| `frontend/parse` | 34 | 636 | 34 | P2（grammar/semantics 边界）→ P3（调用形） |
| `backend/emit` | 15 | 281 | 15 | P4 |
| `backend/lir` | 8 | 103 | 8 | P4 |
| `backend/tir` | 4 | 59 | 4 | P3 |
| `frontend/module` | 8 | 48 | 8 | P0（program）+ P5（build） |
| `frontend/type` | 3 | 27 | 3 | P2（semantics） |
| `tool/pkg` | 8 | 23 | 8 | P5 |
| `tool/driver` | 2 | 18 | 2 | P5（cli） |
| `backend/verify` | 1 | 19 | 1 | P2–P3（并入 semantics/diag，波内定） |
| `backend/mem` | 1 | 5 | 1 | P2（semantics） |
| `frontend/sym` | 3 | 5 | 3 | P3（symbols） |
| `tool/diag` | 2 | 2 | 2 | P3 |
| `runtime/arena` | 1 | 1 | 1 | P1/P2（ast/grammar 错位类型） |
| `tool/cache` | 1 | 1 | 1 | P5（build） |
| `frontend/lex` | 1 | 0 | 1 | P1 |
| `runtime/text` | 1 | 0 | 1 | P1/P2 |
| `tool/sh` | 1 | 0 | 1 | P5（build/cli，波内定） |
| `main.ct` | 1 | 15 | 0 | P5（cli） |
| **合计** | **95** | **1,243** | **94** | — |

### 5.3 17 个 namespace（声明唯一值）

`frontend::parse` 34、`backend::emit` 15、`tool::pkg` 8、`frontend::module` 8、`backend::lir` 8、
`backend::tir` 4、`frontend::type` 3、`frontend::sym` 3、`tool::driver` 2、`tool::diag` 2、
`tool::sh` / `tool::cache` / `runtime::text` / `runtime::arena` / `frontend::lex` /
`backend::verify` / `backend::mem` 各 1。

### 5.4 工具路径引用（35 处 / 10 文件）

| 文件 | 处 | 文件 | 处 |
| --- | ---: | --- | ---: |
| `tools/lower_layout_check.py` | 12 | `tools/dogfood_metrics.py` | 9 |
| `tools/sh94_slice_audit.py` | 3 | `tools/p85_inventory.py` | 3 |
| `tools/lower_kind_check.py` | 2 | `tools/limits_sync.py` | 2 |
| `tools/unit_layout_check.py` | 1 | `tools/sh94_split_check.py` | 1 |
| `tools/layering_check.py` | 1 | `tools/check-battle.py` | 1 |

- `tools/*.sh` 当前 0 处；`selfhost/*.sh` 另有 18 处（`check-ast.sh` 7、`gen-seed.sh` 3、
  `check-seed.sh` 3、`check-install.sh` 2、`check-dist-install.sh` 2、`seed-ct.sh` 1），
  迁移时必须同步，否则 `check-all` 会先红。
- `test/docs/check-docs.py` 有 71 处路径/豁免字符串，`test/**` 共 1,053 处，`bootstrap/**` 生成 C
  含 2,523 处（当前树实测；生成物，随 seed 重钉，不手改）。这三类不进“35 处工具路径”的计数，
  但进迁移检查清单（见 §5.6）。

### 5.5 与材料 1,243 / 94 / 16 的对账

| 材料数 | 本表 | 结论 |
| --- | --- | --- |
| 1,243 import | 1,243 | 一致（材料是声明口径） |
| 94 namespace | 94 | 一致（同上） |
| 16 工具路径 | 35 处 / 10 文件 | **不一致**：16 无法用任何“`selfhost/ct-ast` 字符串引用”口径复现；同口径最小集是 35 处。按 35 重钉 |
| — | 21 目录 → 14 模块 | 21 = 4 一级 + 17 二级；`ct.pkg` 是文件、不计模块；与判决“21 个目录收成 14”一致 |

### 5.6 J-4 迁移面清单（按波拆分，重钉版）

| 波 | 要动的面 | 命令/证据 | 禁止 |
| --- | --- | --- | --- |
| W1 P0 | `program` 抽出；`emit` 去 `frontend::module` | 见 [方案 §4 P0](selfhost-refactor-plan.md) 的 6 条命令 | 先搬目录后拆类型 |
| W2 P1 | `source`/`lex`/`ast` 四类型 + 三入口；叶子字段私有 | J-5 三件 + `direct_read_check --max 8400` | 把 198 组位置参数一次性全换 |
| W3 P2 | `grammar`/`semantics` 边界；`chk_*`/`memory` 拔出 | J-7 三件；`git diff` 不含 `backend/(emit\|lir)` | 扩散到 emit/LIR |
| W4 P3 | `symbols`/`tir`/`diag`；调用形落位 | `--max 5500`；`check-seed` 两轮 | 改 seed |
| W5 P4 | `emit`/`lir` 打印器归位、`g_lir_out` 归零 | `--max 3000`；golden 逐条签收 | 一次改两类产物 |
| W6 P5 | `build`/`cli`/`pkg`；全量 DoD | `--expect 0`；`--all --max 250` | 为收口放宽阈值 |

## 6 命令汇总（按波引用）

```console
python3 tools/module_check.py --check --recursive
python3 tools/module_check.py --types
python3 tools/direct_read_check.py --check --max 8400
python3 tools/fn_size.py --all --max 500 --json
python3 tools/fn_size.py --prefix em_,pf_,pp_ --max 200
python3 tools/fn_size.py --check && python3 tools/fn_size.py --selftest
```

## 7 未决与前置

- `module_check.py` / `direct_read_check.py` / `fn_size.py --all --prefix --json` 已由 R1-5 实现；
  R6-2d（2026-12-07）补齐 `--opaque` 方法计数、`--exports` 的 facade/函数族口径与
  `--two-instance`。W12（2026-12-07）再补 `--externals` 的 cap + 只降不升基线，
  并把 `--two-instance` 升到 30 行 / 6 个真构造夹具；D-052 例外移除。
  其余 singleton host（`Lexer`/`Expr`/`Parser`/`Emitter` 等）仍只能取两个 `*_get` 句柄，
  真双实例的范围只按 §2.3 的 W12 注（6 个夹具）判定。
- `types.tsv` 与 14 个 `module.toml` 是 W1 的交付物，不由本 spec 预造。
- 代码行 86,477 是发布树口径；D1 的 86,422 已过时，J-4 重钉后由 VERIFY 复算并在 W1 报告里贴原值。
- REF-1 归 `v1-PH-3` 第三阶段；REF-2 收口版本为 **1.3.4**（维护工作流，不占 phase，不涉及
  1.4.0/1.5.0），见 [REF-2 计划](ref2-v134-plan.md) 与 [W12 报告](ref2-w12-report.md)。
