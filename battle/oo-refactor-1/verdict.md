# battle/oo-refactor-1 判决书（EDITOR）

| 字段 | 值 |
| --- | --- |
| battle | oo-refactor-1（`TModule` 6 个 accessor：row-view / 对象化） |
| judge | EDITOR（独立裁判；只读仓库，不改源码） |
| 锚定 HEAD | `c57406c49fe17f019151b3b0b0679036c0f189d1`（2026-12-11，D-087 签收） |
| 争点 | A（保留只读 row-view，不对象化）vs A+（保留 row-view，但 view 必须 `const`，写者收回 `TModule`）vs B（6 个记录全部对象化，删 view） |
| 判决 | **A+**（A 的 row-view 架构保留；A+ 的 `const` 与写者回收为生效条款，并追加一条结构性门禁）；**B 驳回**；**A 原样不采纳** |
| 生效条件 | ①6 个 view 返回 `const`；②写穿 view 的 141 处归零；③`graph_has_cycle` 收回 `TModule`；④结构性门禁进 `check-all` 的验收集。四条缺一，A+ 不得宣称完成 |
| 未改动 | 本判决只写本文件；`selfhost/**`、`D-087`、`type-spec`、`audit` 均未改 |

## 0 判决摘要

1. **A+ 胜出，不是折中。** A+ 是 A 的严格加强版：保留 6 个记录与 row 读取，只把“只读”从注释变成 `const` 类型，并把写者收回到 `TModule`。仓库已有同一先例：`Lexer::view()` 返回 `const struct ct_LexView *`，写者走 `patch(const struct ct_LexView *)`（`selfhost/ct-ast/lex/Lexer.h.ct:621-628`）。A+ 不是新语法。
2. **A 的事实前提不成立。** `claim.md:6` 说“只读 `_view` 已把‘可修改’收回到 `TModule` 行为方法”。当前源码里 `_view` 函数数是 **0**，6 个 accessor 全是返回可变指针的 `tmod_*`（`TModule.h.ct:460-482`），并且有 **141 处**调用方直接经 view 写行（§9）。A 描述的是一个尚未存在的状态。
3. **B 的处方不成立，但它的诊断部分成立。** “`return &m->pools` 仍是可变引用”是事实；但把 6 个数据记录对象化违反 `D-087.md:20,51`、`oo-source-audit.md:101`、`oo-type-spec.tsv:188-192`，会把 333 个只读点改成方法调用，且因为字段公开、`TModule::get()` 仍返回可变 host，B 也给不出“外部只能通过行为访问”的类型保证，除非把字段做成 opaque——那已超出本争点，也破坏 row 可读。
4. **A+ 的 `const` 单独不够。** `const struct X *` 只冻结记录壳：本席探针证明 `const` 记录上的自增会编译失败；按此，5 处 `stats_view()->stat_*++` 会被挡住，但 136 处 `pools_view()->exprs[i].field = ...`、`... |= ...` 仍可编译（§9 探针 D）。所以 A+ 必须追加“写穿 view 计数为 0”的结构性门禁；没有门禁的 A+ 只是“公约”。
5. **迁移代价是可控且集中的。** 474 个 view 调用中 333 个是读，基本只改接收者；141 个写全部在 `TBuilder.h.ct` 一个文件（`pools` 122、`body` 11、`adt` 3、`stats` 5）。另加 1 处 verifier 的 `has_cycle` 收回。B 则要改 333 个读点并新增 6 个无不变量的对象。
6. **D-087 的决策不推翻，但需补一行与一条完成判据；type-spec 有 5 处待更新，另有 1 条 type-cap baseline 冲突。** 见 §4。

## 1 争点与档案口径

- `question.md:13-15` 只列 A / B；A+ 是反对席在质证中收窄后的实际结论（保留 view，但 `const`，写者收回 `TModule`），本判决按委托说明把它作为有效选项。
- `counter.md:9` 落纸的结论仍是 **B**（“把 6 个记录对象化，删除 view”）。这与“反对席实际结论 A+”不一致。本判决对 A+ 与 B 都作实体判定；建议结案前在 `counter.md` 补记 A+ 的收窄过程，否则档案与判决的对应关系不完整。此为本席的程序提示，不改变实体结论。
- `tools/check-battle.py oo-refactor-1` 当前报 30 项失败（`question.md` 缺 front matter 与判据行，`claim.md`/`counter.md` 缺 E1–E5，`verify.json` 缺失）。本席按委托只写 `verdict.md`，不代补；这些失败不改变实体判决，但结案前需由立卡方补齐，否则本判决无法被工具验收。
- 术语：**row** = 只有字段、无独立生命周期与不变量的数据记录；**view** = 返回记录内部地址的只读端口；**写者** = 直接改记录/行字段的调用方，不包括记录自身的方法。

## 2 判据矩阵

| 判据 | A | A+ | B | 主要证据 |
| --- | --- | --- | --- | --- |
| J-1 保留 row，不强行对象化 | 通过 | 通过 | **失败** | `D-087.md:20,51`；`oo-source-audit.md:88,101`；`oo-type-spec.tsv:188-192` |
| J-2 只读可执行（OO-5） | **失败**：可变返回，141 处写 | **部分通过**：`const` 挡 5 处，余 136 处需门禁 | **失败**：对象化不解决字段公开/`get()` 可变 | `oo-refactor-playbook.md:112`；§9 探针 A/D/F/G |
| J-3 写者收回 owner | **未成立**：`claim.md:6` 与源码相反 | 通过为合约，需 141 处重写 | 名义上通过，实际仍可 `get()->pools.` 直写 | `TModule.h.ct:251,269,423-430`；`TBuilder.h.ct` |
| J-4 迁移成本 | 最低，但以“已只读”为前提，前提为假 | 中：141 写点集中在一个文件 + 1 处 verifier | **高**：333 读点 + 6 个对象 + 身份/生命周期 | §5；§9 计数 |
| J-5 记录间一致性/生命周期 | 通过 | 通过 | **失败**：id 交叉引用被拆成对象后需身份映射 | `TModuleTypes.h.ct:373-430`；`oo-source-audit.md:56-60` |
| J-6 语言/先例 | 通过 | 通过：`const struct *` 已有先例 | 需字段私有（ct 无此机制） | `Lexer.h.ct:621-628`；`TModule.h.ct:460-482` |
| J-7 与已签收决定一致 | 表面一致，实现未达 | 一致，补实现判据 | **冲突** | `D-087.md:29`；`oo-type-spec.tsv:186,188-192` |

## 3 理由

### 3.1 A+ 胜出：它把 A 的架构变成可验收的只读

- A+ 保留 A 的全部结构结论：6 个记录仍是 `TModule` 的嵌入字段（`TModuleTypes.h.ct:423-430`），不新增 6 个对象、不建 6 个单例、不拆 id 交叉引用。
- A+ 只加两条：返回类型加 `const`；写者不得经 view 改行。前者有仓库内先例（`Lexer::view()`），后者与 `oo-source-audit.md:100-102` 已写的“若调用方需要修改，必须调用 `TModule` 的行为方法，不得直接改 view”完全一致。A+ 不是新方案，是把审计已写的规则变成判据。
- A+ 的弱点（`const` 只冻结壳）可以被一条机械门禁补上；A 的弱点（“已经只读”是假的）无法用任何门禁补，因为 A 不承认要改 141 处写点。

### 3.2 为什么不是 A 原样

`claim.md` 的 5 条论据中，1、2、3、5 成立；第 4 条“只读 `_view` 已把‘可修改’收回到 `TModule` 行为方法”与源码相反：

- `TModule.h.ct:460-482` 的 6 个 accessor 全部返回 `struct Tir* *` / `struct TGraph *`，没有一个 `const`；
- 全仓 `_view` 函数数为 0（6 个 facade 仍在，`grep -cE '^impl ct_Tmod' = 6`）；
- `TBuilder.h.ct` 经这 6 个 accessor 直接写行 **141 处**（§9），其中 5 处是 `stats` 计数自增，136 处是 `pools/body/adt` 行字段赋值或 `|=`。

所以 A 不是“现状已经满足、只需维持”，而是“现状违反它自己引用的审计规则”。按 A 原样收口，`OO-5`（不返回内部可变引用）仍红，`oo-source-audit.md:100-102` 仍被 141 处违反。A 的架构可以保留，A 的“已只读”结论不能保留。

### 3.3 为什么不是 B

1. **与已签收决定冲突。** `D-087.md:20` 明写“数据记录保持 row”，`:51` 明写“不把 row/DTO 强行对象化”；`oo-source-audit.md:88` 明写 6 个 accessor“不对象化”，`:101` 明写“不得把 `TirStats`/`TirFiles`/`TirPools`/`TirBody`/`TirAdt`/`TGraph` 对象化”。B 要推翻的是已签收的 D-087 与审计，不是一条待定意见。
2. **它抹平项目已有的分类。** `oo-type-spec.tsv:185` 把 `TGraph` 定为 `keep-instance`（5 个方法：`reset/dispose/node/edge/has_cycle`），因为图有生命周期、边/节点不变量与真实行为；`:188-192` 把 5 个 `Tir*` 定为 `keep-row`，因为它们只是指针/计数/容量三元组，没有自身不变量。B 把两者一起对象化，等于把“按责任分类”退化成“按形状分类”，正是 `oo-refactor-playbook.md:31` 与 `D-087.md:51` 禁止的。
3. **收益不成立。** B 说“外部只能通过行为访问”，但 ct 的 `pub struct` 字段没有私有性，`TModule::get()` 仍返回可变 `struct TModule *`；本席探针 G 证明 `get()->r.n = 3` 直接编译通过。对象化后调用方仍可写 `m->pools.nunits`。要真正封住，必须把 `TModule` 与 6 个记录做成 opaque（字段不可见），这会破坏 verifier/emitter 的 333 个读点，也超出“6 个 accessor”的争点。B 的处方不能兑现它自己的承诺。
4. **成本更高。** 333 个读点要从字段访问改成方法调用；6 个对象要各自定义“行为”，但 5 个 `Tir*` 没有不变量可维护，最后只会得到 5 个贫血对象（`TirStats` 的计数器甚至没有非负不变量）。这正是 `claim.md:7` 的批评，B 没有回答它。
5. **B 的诊断只支持“可变引用要收”，不支持“记录要对象化”。** `counter.md:3-5` 的三条现象（`return &m->pools`、调用方绕过、只读不能靠 C 强制）都成立；但三条都指向“把可变引用收回到 owner + 把只读做成可验收”，不指向“把 row 变成对象”。A+ 正面处理了这三条；B 换了对象，却没有解决字段公开与 `get()` 可变。

### 3.4 A+ 的边界：`const` 不是访问控制

- **能挡什么**：`p->nunits = ...`、`p->stat_void_expr++`、`p->exprs = ...` 这类对记录壳的写；以及 `p->has_cycle(...)` 这类对 const 记录的方法调用。ct 前端直接报 `no method '...' for type 'const struct X *'`（§9 探针 F）。
- **挡不住什么**：`p->exprs[i].field = ...`、`p->stmts[i].flags |= ...`。`const struct TirPools *` 的 `exprs` 字段值类型仍是 `struct ct_texpr *`，取下标后是可写行；本席探针 D 编译通过（exit 0）。当前 141 处写里 **136 处属于这一类**。
- **不要用“把 row 指针字段也改成 `const`”来补**：那会冻结 `TModule` 自己的写者，迫使 `const_cast` 或双类型；记录仍应是可写的存储，只冻结对外 view 的壳，写者纪律由门禁守。
- **也挡不住直接 host 字段**：`TModule::get()->pools.nunits = 1` 编译通过（探针 G）。所以“写者收回 `TModule`”必须是**结构门禁**判据，不能写成“`const` 已保证”。
- **结论**：A+ 的四条生效条件中，②（141 处写穿 view 归零）和④（门禁）是实质条款；①（`const`）是纵深防御；③（graph 查询）是 `const` 带来的必要迁移。

## 4 对 D-087 / type-spec 的影响

### 4.1 D-087（决策不推翻，补一行、一条完成判据与一处状态）

| 位置 | 现状 | A+ 要求 | 性质 |
| --- | --- | --- | --- |
| `D-087.md:29` TModule view 行 | “6 个 accessor 改 `*_view`，只读，不对象化” | 改为“6 个 accessor 改 `*_view`，返回 `const struct X *`；写者收回 `TModule`；不对象化” | 把“只读”写成可执行判据；不改变决策方向 |
| `D-087.md:34-44` 完成定义 | 3 `check-ast` 绿、4 `check-docs` 绿 | 追加一项：写穿 view 计数为 0、6 个 view 均 `const`、`graph_has_cycle` 存在；否则“TModule 完成”不成立 | 新增完成判据；建议挂 `check-ast` 的同批结构检查 |
| `D-087.md:62` 当前状态 | “`TModule`：规则已定，迁移未 green” | 保持；补记“当前 0 个 `_view`、141 处写穿 view，A+ 的写者回收是 S1 工作内容” | 状态更新，不改变结论 |

`D-087` 的 §4“不把 row/DTO 强行对象化”不需要改，它是驳回 B 的直接依据。

### 4.2 type-spec（5 处待更新 + 1 条 baseline 冲突）

| 位置 | 现状 | 应改为 |
| --- | --- | --- |
| `oo-type-spec.tsv:186` `instance_methods` | 仍写 6 个旧名 `tmod_stats/.../tmod_graph` | 换成 `stats_view;files_view;pools_view;body_view;adt_view;graph_view`，并加 `graph_has_cycle`；不得同时保留旧名 |
| `oo-type-spec.tsv:186` 方法面/`acceptance` | 写“43 instance + 4 static pure + 6 view accessors”，会重复计数；`callsites=729` 已过期 | 43 个实例方法**已含** 6 个 view；总数 = 43 + 4 pure + `get` = **48**；`ct_Tmod` 引用实测 `.ct` **724**、含 `module.toml`/`types.tsv` 共 **731**；验收写“6 const views / 0 mutable views / 141→0 写穿 / 48 methods” |
| `oo-type-spec.tsv:188-192` `review_note` | 仍说“accessors are `ct_Tmod*` free functions”“writers are `ct_TmodBody` free functions”“counters are written directly by `TBuilder`” | 合并后都改为 `TModule` 的行为方法；`TirStats` 那条“written directly by TBuilder”正是 141 处违规的来源，必须改成“只由 `TModule` 行为方法写” |
| `oo-type-spec.tsv:185` `TGraph` | `has_cycle` 在 `instance_methods`；callsites 只记 `LowerEntry` 的 `builtin_live`，不记 verifier 的 `has_cycle` | 保留 `has_cycle` 为 `TGraph` 方法，但由 `TModule::graph_has_cycle` 调用；补 callsite `Verifier.h.ct:249`（现为 `g->has_cycle`），并注明经 `graph_view` 不可达 |
| `oo-type-spec.tsv:185,188-192` `acceptance` | 写 `bash test/ir/run.sh` 退出 0 | 该脚本第 30 行要求 `<ct-ast>` 参数；改为 `bash test/ir/run.sh <ct-ast>`（可用 `CT_IR_SELFHOST=0`），否则命令不可执行 |
| `tools/gates/type-cap-baseline.tsv:74` | `tir TModule row 6 1` | 迁移后 `TModule` 是 host、48 methods；`type_cap_report --check` 会报“pinned kind changed”与“methods > pinned”；`--write-baseline` 明确拒绝改 kind/加 methods。需一条由 ARCH/REQ 签字的基线更新决定，不得静默改基线 |

补充：`type_cap_report.py --check` 在当前 HEAD 已有 3 条与本争点无关的红（`ct_AmalgamTrim` fields、`LowerSession` methods、`ct_OwnDecl` methods），所以它今天不能充当“全绿验收”；本判决只把它当作 `TModule` 的计数/冲突证据，不作为 A+ 的单独通过条件。

## 5 迁移后果

1. **方法合并**：删除 6 个 `ct_Tmod*` facade；`TModule` 得到 43 个实例方法（其中 6 个改名为 `*_view`，37 个为原有写/查方法）+ 4 个 static pure（`tir_reserve`、`tir_free_param`、`tir_type_kind`、`tmod_spelling_free`）+ `get` = **48** 个方法；`TModule::get()` 仍 4 处调用；`.ct` 内 `ct_Tmod` 引用 724 处。
2. **读点**：474 个 view 调用中 333 个是读。改成 `m->pools_view()` 后，`p->exprs[i].type` 这类行读仍合法（`const` 不传播到行指针所指对象），所以 333 个读点基本只改接收者/名字，不需要 getter。
3. **写点（真正的成本）**：141 处写全部在 `TBuilder.h.ct`：`pools` 122、`body` 11、`adt` 3、`stats` 5；其中 5 处是记录壳写（`const` 会直接编译失败），136 处是行内写（`const` 不拦，必须由门禁/改写消灭）。建议按行语义归并为 `TModule` 行为方法（例如 set-target / set-literal / set-decl-flag / stats-bump），不要为 40 个不同字段（42 个“view × 字段”写目标）机械生成 setter；但门禁只验“写穿 view = 0”，方法粒度由 DDR 决定。
4. **graph 查询**：`Verifier.h.ct:246-249` 的 `struct TGraph *g = tmod_graph(m); g->has_cycle(...)` 在 `graph_view` 变 `const` 后不可编译（ct 报 `no method ... for type 'const struct TGraph *'`）；新增 `TModule::graph_has_cycle(int kind)`（内部 `self->graph.has_cycle(kind)`），verifier 改为调用它。`TGraph` 的 5 个方法不删除、不搬到 view 上。
5. **单例**：`g_tir` 仍是唯存储（`TModule.h.ct:251`），`get()` 仍返回 `&g_tir`；不新建第二个单例，不新增 `g_*`。
6. **生成 C**：`const` 会改变编译器自身生成的 C 签名；`check-ast` 的自举不动点必须仍成立，语料 fixture 的输出/诊断不变。不能以“fixture 的 C 逐字节不变”作为判据（编译器源码的签名本来就会变），应以 `check-ast` 全绿 + 自举不动点 + 语料行为不变为准。
7. **门禁冲突**：type-cap baseline 的 `row/1 method` 与迁移后的 `host/48 methods` 冲突；这是 A/A+/B 都绕不开的既有基线问题，必须在迁移决定里一并处理。否则 `type_cap_report --check` 会红，或被错误地 `--write-baseline` 掩盖。
8. **回滚**：改动应落在一个可回滚提交（`TModule.h.ct`、`TModuleTypes.h.ct`、`TBuilder.h.ct`、`Verifier.h.ct` + type-spec/D-087 文档），`git revert <sha>` 后 `check-ast` 仍绿；不 bump 版本、不打 tag（维护工作，`D-087.md:9`）。
9. **风险**：136 处行写大量使用 `exprs[eid - 1]`、`stmts[sid - 1]` 下标，改写时错位是静默的；按 S1 分 stage 先红后绿，每 stage 跑 `test/ir/run.sh` 与 TIR fault 探针，不得一次批量替换后只跑总门禁。

## 6 验收命令

以下命令以迁移后的工作树为准；阈值是本判决的通过条件。

```console
# 1) 编译器行为门禁：exit 0，summary 必须出现 "0 failed"
$ bash selfhost/check-ast.sh
...
== summary: <N> passed, 0 failed, <M> skipped ==

# 2) 全部硬门禁：exit 0，末行 "check-all: OK"
$ bash selfhost/check-all.sh
...
check-all: OK (<N> hard gates green)

# 3) 文档门禁：exit 0
$ python3 test/docs/check-docs.py
check-docs: OK (...)
```

```console
# 4) TIR/LIR 影子：exit 0（必须先有 ct-ast 可执行文件）
$ bash test/ir/run.sh /path/to/ct-ast
# 或跳过自举段：CT_IR_SELFHOST=0 bash test/ir/run.sh /path/to/ct-ast

# 5) 6 个 view 必须 const；旧可变 accessor 必须为 0；facade 必须为 0
$ grep -cE 'pub const struct (TirStats|TirFiles|TirPools|TirBody|TirAdt|TGraph) \*(stats|files|pools|body|adt|graph)_view' selfhost/ct-ast/tir/TModule.h.ct
6
$ grep -cE 'pub (static )?struct (TirStats|TirFiles|TirPools|TirBody|TirAdt|TGraph) \*(stats|files|pools|body|adt|graph)_view' selfhost/ct-ast/tir/TModule.h.ct
0
$ grep -cE '^impl ct_Tmod' selfhost/ct-ast/tir/TModule.h.ct
0
$ grep -c 'static struct TModule g_tir;' selfhost/ct-ast/tir/TModule.h.ct
1

# 6) graph 查询必须收回 TModule，不得经 const view 调方法
$ grep -c 'pub int graph_has_cycle' selfhost/ct-ast/tir/TModule.h.ct
1
$ grep -rn 'graph_view()->has_cycle' selfhost --include='*.ct' | wc -l
0
```

```console
# 7) 写穿 view / 直接 host 字段写：必须为 0（新增 tools/check-oo-view.py --check）
$ python3 tools/check-oo-view.py --check
oo-view: OK const_views=6 mutable_views=0 view_writes=0 host_writes=0
$ echo $?
0
```

```console
# 8) 回滚演练：revert 后 check-ast 仍 exit 0
$ git revert --no-edit <migration-sha>
$ bash selfhost/check-ast.sh
$ git revert --no-edit HEAD   # 恢复演练现场（或切回原分支）
```

门禁 7 的脚本是迁移交付物，判据必须覆盖：`_view()` 结果上的 `= / += / -= / *= / /= / %= / |= / &= / ^= / <<= / >>= / ++ / --`，以及 `TModule::get()->(pools|body|adt|files|graph|stats).` / `m->(pools|body|adt|files|graph|stats).` 的直接字段写；只允许 `impl TModule` 内部的 `self-><record>.` 写。脚本必须按 G8 带负例（见 §7），且先以 warn 接入、再转红；未接入前不得声称 A+ 完成。

## 7 负例

以下负例都应在 `/tmp` 或临时分支上构造，期望**变红**；恢复后必须回绿。前三条同时证明“`const` 不是足够判据”。

| # | 构造 | 期望 | 说明 |
| --- | --- | --- | --- |
| N-1 | 6 个 view 中任一去掉 `const`（如 `pools_view` 返回 `struct TirPools *`） | `tools/check-oo-view.py` exit 1，`mutable_views=1`；`m->pools_view()->nunits = 1;` 在 C 层可编译 | 记录壳的只读丢失 |
| N-2 | 在 `TBuilder` 写 `m->pools_view()->exprs[0].type = 0;` | C 编译 **通过**（本席探针 D），但门禁 exit 1，`view_writes=1` | 证明 `const` 挡不住行内写，门禁不可省 |
| N-3 | 在 `TBuilder` 写 `m->pools_view()->stmts[0].flags |= 1;` | C 编译通过，门禁 exit 1（`|=` 必须被计入，不能只扫 `=`） | 8 处 `\|=` 是当前 141 写的一部分 |
| N-4 | 写 `TModule::get()->pools.nunits = 1;` 或 `m->stats.stat_ms = 0;` | C 编译 **通过**（本席探针 G），门禁 exit 1，`host_writes=1` | 绕过 view 的直写；证明字段公开下“外部只能行为访问”需要门禁 |
| N-5 | verifier 写 `m->graph_view()->has_cycle(TE_INSTANTIATE)` | `ct build` exit 1：`no method 'has_cycle' for type 'const struct TGraph *'`（本席探针 F） | 迫使 `graph_has_cycle` 收回 `TModule` |
| N-6 | 给 `TirPools` 加一个 `impl` 方法（如 `pub int count(void) { return self->nunits; }`） | `python3 tools/type_cap_report.py --type TirPools` 报 `methods=1`；`--check` 对新 row 带方法判红 | B 的“对象化”必须被类型契约拦住 |
| N-7 | 恢复 `tmod_pools` 可变静态 accessor、删除 `pools_view` | `const_views=0`、`mutable_views=6`、门禁 exit 1 | A 原样（未迁移）的红例 |
| N-8 | 在 `TBuilder` 保留 141 处写但只把返回类型改 `const` | `check-ast` 会在 5 处 `stats` 自增处失败；其余 136 处仍绿，门禁 exit 1 | 证明“只加 `const` 不加门禁”会得到假绿 |

## 8 未采纳主张

| 主张 | 处置 | 理由 |
| --- | --- | --- |
| A：保留 6 个只读 row-view，记录不对象化 | **采纳架构，不采纳“已经只读”的现状判断** | 记录保持 row 是对的；但 `claim.md:6` 与源码相反（0 个 `_view`、141 处写），A 原样收口会把 `OO-5` 留在红 |
| A：`_view` 已把可修改收回到 `TModule` 行为方法 | **驳回** | `TModule.h.ct:460-482` 全是可变返回；141 处写穿 view 全在 `TBuilder.h.ct` |
| A：禁止 setter，禁止在 view 上挂行为 | **采纳** | A+ 的 view 是 data-only；`TGraph` 的 5 个方法是记录自身行为，不在 view 上 |
| A：外部消费者 verifier/emitter 需要读行 | **采纳** | 333 个读点保留字段访问；但 verifier 的 `has_cycle` 要改走 `TModule::graph_has_cycle` |
| A+：view 必须 `const` | **采纳** | 有 `Lexer::view()` 先例；可挡住 5 处壳写 |
| A+：`const` 足以让调用方不能改表 | **不采纳** | 136 处行内写与 `get()->pools.` 直写仍编译；必须加结构性门禁 |
| A+：写者收回 `TModule` | **采纳为合约，不采纳为“自动完成”** | 141 处写需要重写；5 处由编译器强制，136 处靠门禁与行为方法 |
| B：`return &m->pools` 仍是 Tell, Don't Ask | **部分采纳（诊断）** | 可变引用确实该收；但 row 是数据，不是行为对象；处方应是 A+ 的 const + writer，而非对象化 |
| B：调用方可以绕过 `TModule` 直接改表 | **事实成立，处方驳回** | 141 处经 view 写 + `get()->pools.` 可直写；B 的对象化不封字段，也不改 `get()`，同样可绕过 |
| B：只读无法由 C 类型系统强制 | **部分成立** | `const` 能挡壳写与方法调用，挡不住行内写；B 的结论（对象化）不成立 |
| B：换存储会让调用方绑定布局 | **风险成立，不构成现在对象化的理由** | 当前无存储替换计划；`_view` 正是替换点，阅读仍只读字段；对象化会把 333 读点绑到 6 个新接口上 |
| B：真正 OO 应让 `TModule` 提供行为，记录不暴露 | **驳回** | 违反 `D-087.md:20,51`、`oo-source-audit.md:88,101`、`oo-type-spec.tsv:188-192`；5 个 `Tir*` 无不变量的对象化是贫血对象；`TGraph` 已证明“按责任对象化”而非“按记录对象化” |
| B：6 个记录全部对象化，删除 view | **驳回** | 与已签收决定冲突；成本 333 读点 + 6 对象；收益（访问控制）不成立 |

## 9 证据基线（本席实际执行）

环境：Darwin arm64，HEAD `c57406c49`，`ct v1.6.0`（安装版，仅用于 `/tmp` 探针）；未修改仓库源码。

```console
$ grep -c '_view' selfhost/ct-ast/tir/TModule.h.ct
0
$ grep -cE '^impl ct_Tmod' selfhost/ct-ast/tir/TModule.h.ct
6
$ grep -c 'static struct TModule g_tir;' selfhost/ct-ast/tir/TModule.h.ct
1
$ grep -rn 'TModule::get()' selfhost lib --include='*.ct' | wc -l
4
$ grep -rn 'ct_Tmod' selfhost lib --include='*.ct' | wc -l
724          # 含 selfhost/ct-ast/tir/module.toml 与 selfhost/types.tsv 时 731；type-spec 的 729 已过期
```

view 调用计数（`selfhost/**/*.ct`，排除 `TModule.h.ct`；正则含全部复合赋值）：

```text
calls=474  writes=141  shell=5  nested=136  reads=333
per-view writes: pools=122  body=11  adt=3  stats=5  files=0  graph=0
所有 141 处写均在 selfhost/ct-ast/tir/TBuilder.h.ct
```

`const` 探针（`/tmp/constprobe/`，`ct build`）：

```text
A. view()->n = 1;                    -> cc error: cannot assign to return value because function 'ct_view' returns a const value (exit 1)
D. view()->items[0].x = 7;           -> exit 0（编译通过；const 不冻结行内写）
F. view()->peek();                   -> ct error: no method 'peek' for type 'const struct G *' (exit 1)
G. get()->r.n = 3;                   -> exit 0（直接 host 字段写绕过 view）
```

其他基线：

```console
$ python3 test/docs/check-docs.py
check-docs: OK (... 6692 relative links ...)
$ python3 tools/type_cap_report.py --type TModule --type TGraph
TModule fields=6 methods=1 baseline=1 delta=+0
TGraph fields=6 methods=6 baseline=6 delta=+0
$ python3 tools/type_cap_report.py --check
type_cap_report: FAIL (3 violation(s), 71 pinned type(s))   # 3 条均与本争点无关
$ bash test/ir/run.sh
test/ir/run.sh: line 30: 1: usage: run.sh <ct-ast>          # exit 1；type-spec 的验收命令缺参数
```

本席**未重跑完整** `bash selfhost/check-ast.sh`（耗时门禁，且本判决不依赖它当前绿）；§6 把它列为迁移收口的必跑命令，并明确阈值。判决所依据的源码事实均可用上列只读计数与 `/tmp` 探针复跑。
