# battle/sh219-trait-names 主张席（DEV）—— 方案 A

第 1 轮，HEAD `8ce39c4a0`。

- 共同前提（不改）：4 个名字同时是 trait 名与 struct 类型名；4 个 trait 均恰有 1 个 impl；小 trait 的方法帽拆分是历史成因；数据类型名、单元名、导入不动。
- 本席结论：**支持 A**。A 的价值不是“双栖现在造成文件冲突”（当前没有），而是它能用 6 个源码文件、12 行结构性改动，把 SH-219/SH-220 共用门禁 `trait 名 ∩ 类型名 = ∅` 变绿，同时不妨碍 D-37 折叠的处置。B 把例外永久化；C 的折叠路线在 HEAD 上没有与卡面一致的可核对落地端点（见 E1-8、J-6 表）。

## A 的四个候选新名（J-3）

| 现 trait 名 | 候选新名 | 角色名词依据 |
| --- | --- | --- |
| `EmitInvariant` | `InvariantChecker` | 实现者承担“发射前检查 lowering 不变量”的角色；成员 `invariant_check` / `invariant_edge` / `invariant_scan` / `invariant_temp_check`。 |
| `ExprBinding` | `BindingChecker` | 实现者承担“调用点绑定与实参检查”的角色；成员 `binding_convert` / `arity_check` / `argtype_check` 等。 |
| `ExprTraitInst` | `TraitInstanceParser` | 实现者承担“读取 trait 实例类型拼写”的角色；唯一成员 `parse_trait_inst_type`。 |
| `ExprTry` | `TrySuffixResolver` | 实现者承担“解析 postfix `?` 后缀及其 `Result` 形态”的角色；成员 `q_suffix_ahead` / `result_tag` / `result_cols`。 |

命名判据逐条：

1. **角色名词**：四个名字都回答“实现者承担什么角色”，不描述一组操作的打包（SH-220 裁定三第 2 条）。
2. **禁用后缀**：四个名字都不以 `Ops` / `Core` / `Aux` / `Mgr` 结尾。
3. **不撞既有 trait/type**：E1-2 实测旧名 `trait|struct` 声明 8 处，新名 0 处；新名作为任何 `.ct` 标识符也是 0 处。
4. **不碰数据类型/单元/导入**：旧名继续作为 struct 类型名存在；`import grammar::ExprBinding;` 等类型单元导入不变（E1-5）。

## E1 — 命令与原始输出

### E1-1 单实现与无独立 `.trait.ct`

```console
$ for n in EmitInvariant ExprBinding ExprTraitInst ExprTry; do printf "%s: " "$n"; git grep -c "impl $n for" -- 'selfhost/**/*.ct' | awk -F: '{s+=$2} END{print s+0}'; done
EmitInvariant: 1
ExprBinding: 1
ExprTraitInst: 1
ExprTry: 1
$ git ls-files | grep -E "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)\.trait\.ct$" | wc -l
       0
```

### E1-2 新名不撞既有 trait/type

```console
$ for n in InvariantChecker BindingChecker TraitInstanceParser TrySuffixResolver; do printf "%s: " "$n"; git grep -c -w "$n" -- '*.ct' | awk -F: '{s+=$2} END{print s+0}'; done
InvariantChecker: 0
BindingChecker: 0
TraitInstanceParser: 0
TrySuffixResolver: 0
$ git grep -nE "(trait|struct) (EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)([^A-Za-z0-9_]|$)" -- '*.ct' | wc -l
       8
$ git grep -nE "(trait|struct) (InvariantChecker|BindingChecker|TraitInstanceParser|TrySuffixResolver)([^A-Za-z0-9_]|$)" -- '*.ct' | wc -l
       0
```

（8 = 4 个 trait 声明 + 4 个同名 struct 声明。旧名作为类型名保留，所以只改 trait 位置。）

### E1-3 方法帽拆分的历史依据

```console
$ git grep -n "MAX_METHODS" -- selfhost/ct-ast/grammar/ExprCore.type.ct selfhost/ct-ast/grammar/MapBuild.h.ct | head -4
selfhost/ct-ast/grammar/ExprCore.type.ct:288:/* Phase 35: `ExprOps` is at MAX_METHODS; trait-instance type reading gets the
selfhost/ct-ast/grammar/ExprCore.type.ct:295:   `ExprOps` is at MAX_METHODS. `custom_index_label` renders `Box<int>` for an
selfhost/ct-ast/grammar/ExprCore.type.ct:329:   (at MAX_METHODS) like the other small traits. The lookahead never consumes;
selfhost/ct-ast/grammar/ExprCore.type.ct:340:   sits at MAX_METHODS, and both grammars that need the gate -- the expression
$ git grep -n "MAX_METHODS 64" -- selfhost/ct-ast/grammar/MapBuild.h.ct selfhost/ct-ast/symbols/Limits.type.ct selfhost/ct-ast/symbols/Symbols.type.ct
selfhost/ct-ast/grammar/MapBuild.h.ct:12: * used here are declared here; MAX_TEXT 160, MAX_PARAMS 16 and MAX_METHODS 64
selfhost/ct-ast/grammar/MapBuild.h.ct:38:#define MAX_METHODS 64
selfhost/ct-ast/symbols/Symbols.type.ct:44:#define MAX_METHODS 64
```

### E1-4 trait 名进入生成 C 的符号

```console
$ git grep -nE "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)_vtable" -- 'bootstrap/ct-ast/*.h' | head -6
bootstrap/ct-ast/EmitInvariant.h:574:extern const struct emit_EmitInvariant_vtbl ct_emit_Emitter_emit_EmitInvariant_vtable;
bootstrap/ct-ast/ExprCallCheck.h:580:extern const struct grammar_ExprBinding_vtbl ct_grammar_ExprCallCheck_grammar_ExprBinding_vtable;
bootstrap/ct-ast/ExprOptional.h:575:extern const struct grammar_ExprTraitInst_vtbl ct_grammar_ExprOptionalHost_grammar_ExprTraitInst_vtable;
bootstrap/ct-ast/ExprTypes.h:581:extern const struct grammar_ExprTry_vtbl ct_grammar_ExprTypesHost_grammar_ExprTry_vtable;
```

trait 名不只出现在 vtable 全局名，还出现在 vptr 字段名与 impl 方法符号（例：`bootstrap/ct-ast/Emitter.c:730` 的 `.__emit_emitinvariant_vptr`、`bootstrap/ct-ast/EmitInvariant.c:968` 的 `ct_emit_Emitter_emit_EmitInvariant_vtable`）。

### E1-5 类型名导入面（J-2：A 不动）

```console
$ for n in EmitInvariant ExprBinding ExprTraitInst ExprTry; do printf "imports of type name %s: %s files\n" "$n" "$(git grep -l "import .*::${n};" -- '*.ct' | wc -l | tr -d ' ')"; done
imports of type name EmitInvariant: 3 files
imports of type name ExprBinding: 7 files
imports of type name ExprTraitInst: 11 files
imports of type name ExprTry: 9 files
```

这 30 个“文件×名字”导入都是类型单元导入，A 一律不动；trait 改名的机械落点只在 4 个 trait 的声明、impl 与 `use` 行（E1-6）。

### E1-6 存量名与测试面

```console
$ git grep -lE "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)" -- 'selfhost/*.ct' | wc -l
      18
$ git grep -cE "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)" -- 'selfhost/*.ct' | awk -F: '{s+=$2} END{print s}'
49
$ git grep -nE "EmitInvariant|ExprBinding|ExprTraitInst|ExprTry" -- test
test/ref1/check_expr_methods.py:35:    ("ct_ExprCallCheck", ["ExprCallCheck", "ExprRecvMut", "ExprBinding"]),
test/ref1/check_expr_methods.py:38:    ("ct_ExprOptional", ["ExprOptional", "ExprTraitInst"]),
test/ref1/check_expr_methods.py:40:    ("ct_ExprTypes", ["ExprTypes", "ExprTry"]),
```

18 个 `.ct` 文件 / 49 行含旧名，但其中多数是类型名或注释；严格结构性落点见 E4 的 6 文件 / 12 行清单。测试面是 1 文件 3 行（`test/ref1/check_expr_methods.py` 把 trait 名当字符串锚点）。

### E1-7 seed 与文档面

```console
$ git grep -lE "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)" -- bootstrap | wc -l
      35
$ git grep -cE "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)" -- bootstrap | awk -F: '{s+=$2} END{print s}'
160
$ git grep -lE "(EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)" -- docs | wc -l
      45
```

`bootstrap/` 共 259 个文件（含 `bootstrap/MANIFEST.sha256`）；其中 35 个文件的 160 行含旧名。seed 需按 `selfhost/gen-seed.sh` 重生成并由 `selfhost/check-seed.sh` 两轮逐字节校验。

### E1-8 计划窗口锚点（用于 C 的回应）

```console
$ grep -o "折叠方案（trait→固有映射、命名清理、分域批次）入 \*\*01-27～02-06 ARCH 设计窗" docs/planning/task-dispatch-2026-12-13.md
折叠方案（trait→固有映射、命名清理、分域批次）入 **01-27～02-06 ARCH 设计窗
$ grep -o "折叠（D-37）维持其后" docs/planning/task-dispatch-2026-12-13.md
折叠（D-37）维持其后
$ grep -o "改挂 LANG-69 起步窗 01-22～28" docs/planning/task-dispatch-2026-12-13.md
改挂 LANG-69 起步窗 01-22～28
$ grep -o "SH-209 提前至 01-19～23" docs/planning/master-schedule.md
SH-209 提前至 01-19～23
$ grep -o "跟随 D-37 的折叠批次（SH-209 窗 04-27～05-08）" issues/selfhost/sh219-trait-type-name-collision.md
跟随 D-37 的折叠批次（SH-209 窗 04-27～05-08）
```

## E2 — file:line 锚点（含不利于己方）

支持 A：

- 4 个 trait 各恰 1 个 impl：`selfhost/ct-ast/emit/EmitInvariant.type.ct:149`、`selfhost/ct-ast/grammar/ExprCallCheck.type.ct:244`、`selfhost/ct-ast/grammar/ExprOptional.type.ct:374`、`selfhost/ct-ast/grammar/ExprTypes.h.ct:897`。
- trait 声明与 `use`：`selfhost/ct-ast/emit/EmitterCore.type.ct:135`、`:321`；`selfhost/ct-ast/grammar/ExprCore.type.ct:290`、`:378`、`:393`、`:452`、`:511`、`:548`。
- 方法帽注释仍在：`selfhost/ct-ast/grammar/ExprCore.type.ct:288`；帽值 `selfhost/ct-ast/grammar/MapBuild.h.ct:38`。
- trait 名进生成 C 的 vtable：`bootstrap/ct-ast/ExprCallCheck.h:580`、`bootstrap/ct-ast/ExprOptional.h:575`、`bootstrap/ct-ast/ExprTypes.h:581`、`bootstrap/ct-ast/EmitInvariant.h:574`。
- SH-219/SH-220 共用门禁的源文本：`issues/selfhost/sh219-trait-type-name-collision.md:89`（“trait 名与类型名的交集，非空即红”）、`issues/selfhost/sh220-trait-ops-naming.md:84`、`:93`（`trait 名 ∩ 类型名 = ∅`）。
- 规范已有“单一实现 trait 可留在 `.type.ct`”的现成依据：`docs/language-spec.md:226`。

不利于 A（同时是 B/C 的支点）：

- **当前没有文件级冲突**：4 个名字都没有独立 `.trait.ct`（E1-1 为 0）；SH-219 卡自己也写迁移“不碰这 4 个名字——它们按现状内联进 `.type.ct`”，`issues/selfhost/sh219-trait-type-name-collision.md:113`。按现状不改名不会产生同基名文件。
- **A 不是零代价**：trait 名已进生成的 C 符号（E1-4），35 个 seed 文件需重签；测试 `test/ref1/check_expr_methods.py:35`、`:38`、`:40` 也以字符串锚定这些 trait 名。
- **权威文档明说“不需要单独修”**：`issues/selfhost/sh219-trait-type-name-collision.md:110` “跟随 D-37 的折叠批次（SH-209 窗 04-27～05-08）一并解决”；这条直接支持 C。
- **这 4 个名字本来就不带 `Ops`**：`issues/selfhost/sh219-trait-type-name-collision.md:82`；SH-220 的大规模 `Ops` 改名不会覆盖它们，所以 A 的收益只在“trait∩type”门禁，不在 `Ops` 风格。
- **“方法帽”在当前 HEAD 不再是紧约束**（J-1 复核边界）：`selfhost/ct-ast/emit/EmitterCore.type.ct:101` 的 `EmitOps` 现只有 5 个成员；`selfhost/ct-ast/grammar/ExprCore.type.ct:28-31` 明写旧 `ExprOps` 已拆成五个窄 trait。故“因帽而保留”以历史注释/历史原因为准，本席不把“当前帽仍满”当额外论据；单实现事实与折叠去向不受影响。

## E3 — 可证伪预测

若 A 成立（实施后一次性验证）：

1. 旧名 trait 声明归零：`git grep -nE "trait (EmitInvariant|ExprBinding|ExprTraitInst|ExprTry)([^A-Za-z0-9_]|$)" -- '*.ct'` 输出为空；新名 trait 声明恰为 4 行。
2. 旧名 `impl <旧名> for` 归零；新名 `impl <新名> for` 每条恰 1 处。
3. 4 个 struct 声明仍在（旧名作为类型名保留），`git diff` 中数据类型/单元/`import` 行为零。
4. 重新生成 seed 后，`bootstrap/ct-ast/ExprCallCheck.c` 的 vtable 全局名由 `ct_grammar_ExprCallCheck_grammar_ExprBinding_vtable` 变为 `ct_grammar_ExprCallCheck_grammar_BindingChecker_vtable`；`bootstrap/ct-ast/ExprTypes.h` 的 `ct_grammar_ExprTypesHost_grammar_ExprTry_vtable` 变为 `ct_grammar_ExprTypesHost_grammar_TrySuffixResolver_vtable`。
5. `bash selfhost/check-seed.sh` 退出 0，且连续两次 `bash selfhost/gen-seed.sh` 的 `bootstrap/ct-ast/**` 逐字节一致；`bash selfhost/check-all.sh` 绿。
6. 无新增 `.trait.ct` 文件；结构性源码 diff 为 6 个 `.ct` 文件、12 行（清单见 E4）。

若 C 成立，则应能在 HEAD 上指出并机械核对一个覆盖这 4 个 trait 的折叠映射及其落地窗，且该窗不与 `docs/planning/task-dispatch-2026-12-13.md:84`（设计窗 01-27～02-06）与 D-41（折叠在 01-22～28 晋升之后）冲突。按 E1-8，当前没有这样的窗口与映射：实现窗 01-19～23 早于设计窗 01-27～02-06，SH-219 卡又仍写 04-27～05-08。因此 C 的“等”在 HEAD 上不可一次性验证；要成立须先改 D-37/D-41/D-64 或 SH-219 卡的窗口文本之一。

## E4 — 代价量化

### A 的改动账

| 项 | 数量 | 明细 |
| --- | --- | --- |
| 源码文件 / 行 | 6 文件 / 12 行 | `EmitterCore.type.ct:135,321`（2）；`EmitInvariant.type.ct:149`（1）；`ExprCore.type.ct:290,378,393,452,511,548`（6）；`ExprCallCheck.type.ct:244`（1）；`ExprOptional.type.ct:374`（1）；`ExprTypes.h.ct:897`（1）。每处只换 trait 名。 |
| 测试 | 1 文件 / 3 行 | `test/ref1/check_expr_methods.py:35,38,40`（A 实施卡需同步；本战斗禁止触碰 test）。 |
| seed | 35 文件 / 160 个旧名出现行（含 `bootstrap/MANIFEST.sha256`） | `selfhost/gen-seed.sh` 重生成；`check-seed.sh` 两轮逐字节。生成 C 的 vtable/`vptr`/impl 符号名变化，数据 struct 的 C 名与文件名不变。 |
| 文档 | 45 文件含旧名字符串（多数同时是类型名） | 是否同步由文档线决定；非编译/门禁必需，不作为本卡强制 churn。 |

**影响门禁**：`check-all`（g6）、`check-seed`（gate 13，两轮）、`test/ref1/check_expr_methods.py` 的 family→trait 映射；同时使 SH-219 卡 `:89` / SH-220 卡 `:84,:93` 的 `trait∩type=∅` 门禁可落地为“非空即红”（A 实施后 4 个旧名消失）。

**回退步骤**：A 提交后整体 `git revert <A-sha>`；或按上表反向替换 12 行源码后执行 `bash selfhost/gen-seed.sh && bash selfhost/check-seed.sh`。只回退源码、不回退 seed 时，`check-seed` 会因 seed 与源码不一致而红。

### B / C 的对照账

- **B**：源码 0 行、seed 0 重签；要改 `docs/language-spec.md` §1 与 SH-219 卡，并把 `trait∩type=∅` 门禁改成带 4 名白名单的门禁。回退只需撤规范/卡两处文本，但例外永久存在；当这 4 个 trait 中任何一个出现第二实现（D-39“trait 随第二实现诞生”）时，必须新建 `Foo.trait.ct`，而 `Foo.type.ct` 已存在，同基名互斥会重新挡住它。
- **C**：当前源码/seed 0 改动；要把 SH-219 卡“后续”窗口同步到 D-64 并解决 E1-8 的窗口倒置，否则 J-6 的“SH-209 窗与 SH-219 卡「后续」段”不一致。若折叠真的落地，其自身会做一次覆盖 174 个单实现 trait 的大规模 seed 重签；A 只是在它之前多付一次小规模重签。等待期间 `trait∩type=∅` 门禁仍为红，要跑它就必须给 4 名白名单——等于 B 的例外以非规范形式存在。

## E5 — 对 B / C 最强论点的 steelman 回应

### B 最强

> “保留双栖名字并把它登记为命名锚定的显式例外（因为它们是方法帽拆出的小 trait、没有独立 `.trait.ct` 文件，故不会与 `Foo.type.ct` 同基名并存）”（`battle/sh219-trait-names/question.md` 方案 B 原文）

**回应**：B 的“当前无文件冲突”完全成立，而且规范 §1 已有现成依据（`docs/language-spec.md:226`：单一实现 trait 可随宿主留在 `.type.ct`）。但这恰恰意味着 B 新增的不是“修复文件命名锚定”，而是给 SH-219/SH-220 约定的 `trait∩type=∅` 门禁开一个永久白名单：`issues/selfhost/sh219-trait-type-name-collision.md:89` 要求“交集非空即红”，`issues/selfhost/sh220-trait-ops-naming.md:93` 还建议两边合并成同一条门禁。A 是一次性 12 行 + 一次 seed 重签；B 是永久例外，且在这个例外覆盖的那天（第二实现出现、D-39 要求晋升为真 trait）无法覆盖自己：晋升需要 `Foo.trait.ct`，而 `Foo.type.ct` 已在，同基名互斥（`docs/language-spec.md:223-224`）。所以 B 只是把同一冲突后移并制度化；若只能二选一，B 比永久不处理诚实，但不如 A。

### C 最强

> “本窗口不改名字、不写例外；按 D-37「单实现接缝 trait 折叠为固有 impl」批次（D-64 后 SH-209 窗 01-19～23；D-41 顺序：DiagnosticSink/PkgFetcher 晋升先行、折叠在后）处理——trait 折叠消失后双栖冲突自然消失。”（`battle/sh219-trait-names/question.md` 方案 C 原文）

**回应**：C 的强处是避免“A 现在改一次、折叠时再重签一次 seed”的双重 churn，这一点本席承认。但“直接等”在 HEAD 上没有可核对的端点：

1. **设计窗晚于实施窗**：D-37 把折叠方案（trait→固有映射、命名清理、分域批次）放在 **01-27～02-06 ARCH 设计窗**（`docs/planning/task-dispatch-2026-12-13.md:84`），D-64 把 SH-209 实施窗提前到 **01-19～23**（`docs/planning/master-schedule.md:96`）。按这两个文本，实施窗开始时折叠映射还不存在。
2. **晋升先行进一步推到窗后**：D-41 写“DiagnosticSink……改挂 LANG-69 起步窗 01-22～28”且“折叠（D-37）维持其后”（`docs/planning/task-dispatch-2026-12-13.md:80`）。SH-209 的 01-19～23 既在 01-22～28 之前结束，又要求折叠排在其后。
3. **卡面自身不一致**：SH-219 卡仍写折叠批次在 **04-27～05-08**（`issues/selfhost/sh219-trait-type-name-collision.md:110`），与 D-64 的 01-19～23 不一致。C 若成立，J-6 要求同步这张卡——C 并不是“零改动”。
4. **“不写例外”不成立**：等待期间 `trait∩type∅` 仍红；要运行 SH-219/SH-220 那条“非空即红”的门禁，就必须为 4 个名字开白名单，这实质上是 B 的例外，只是没有落到规范文本。
5. **D-39 的时间炸弹**：D-39 规定“trait 随第二实现诞生”。在这 4 个 trait 折叠前若出现第二实现，晋升为真 trait 就需要 `Foo.trait.ct`，与现有的 `Foo.type.ct` 同基名互斥（`docs/language-spec.md:223-224`），会被迫在更差的时点紧急改名。A 现在改名，正是把这个未来阻塞提前清掉。

**A 不妨碍折叠**：D-37 的折叠映射是“trait 方法 → 宿主固有 impl”，与 trait 的显示名无关；折叠落地时这四个 trait 名会一起消失，A 不会增加折叠的实现复杂度。A 唯一的额外成本是折叠前多一次 12 行 + 35 seed 文件的重签；C 用无限期的门禁红灯和窗口不一致来换这一次重签，不划算。C 的路线是“决定”，还不是“排期”；在 D-37 设计窗、D-41 顺序、SH-219 卡窗口三者对齐之前，不能作为本卡的直接处置。

## 判据对照（J-1～J-6）

| 判据 | A 的满足方式 |
| --- | --- |
| J-1 | 4 个 trait 均恰 1 impl（E1-1）；方法帽成因有历史注释（E1-3）；当前帽值已不紧作为证据边界如实记录（E2）。 |
| J-2 | 只改 trait 名；4 个数据类型名、单元名、30 个“文件×名字”类型导入均不动（E1-5）。 |
| J-3 | 4 个角色名词，无禁用后缀；新名 trait/struct 声明 0、任意 `.ct` 标识符 0（E1-2）。 |
| J-4 | 结构性 churn 6 文件 12 行；seed 重签与两轮校验写进 E3 预测、E4 清单；这是 A 实施后的机械核对项。 |
| J-5 | 不适用（本席不主张 B）。 |
| J-6 | 对 C：折叠覆盖 4 个单实现 trait 为真，但实现窗 01-19～23 早于设计窗 01-27～02-06，也不在 D-41 要求的晋升后折叠时点（晋升窗 01-22～28）之后，且 SH-219 卡仍写 04-27～05-08，故当前不满足“窗口与卡面一致”的机械核对；冲突可在折叠后消失，但日期与映射均未钉死。 |

## 结论

**支持 A**：把 4 个 trait 改为 `InvariantChecker` / `BindingChecker` / `TraitInstanceParser` / `TrySuffixResolver`，数据类型名、单元名、导入不动。A 用 6 个源码文件、12 行结构性改动和一次可机械重签的 seed 变化，关闭 SH-219/SH-220 共用门禁的唯一已知红灯，且与 D-37 折叠相容（折叠时名字消失，不阻碍折叠）。B 把例外永久化并让未来的 D-39 晋升无法命名；C 的折叠承诺在 HEAD 上尚无与 D-37 设计窗、D-41 顺序、SH-219 卡面一致的落地端点，等待期间仍需 B 式白名单，故 C 只能作为 A 之后的后续路线，不能替代本窗口的处置。
