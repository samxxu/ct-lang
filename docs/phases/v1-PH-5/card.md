---
phase-id: v1-PH-5
version-minor: 5
---

# v1-PH-5 — v1.5.0：静态方法调用统一为 `::`，Arena 试点

> **状态：✅ 完成（2026-12-09）；v1.5.0 已发布（tag `v1.5.0` → `ca225dc25`）。**
> **性质**：破坏性语言语法变更（硬切 `Type.name` → `Type::name`）+ 首个试点（Arena）。
> **依据**：[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md)（已签发）、[ARCH 方案 §2–§6](https://github.com/samxxu/ct-governance/blob/main/docs/design/static-method-unify.md)。
> **范围**：只做 D-057 的已确认决议（Q1–Q4）；不并入 LANG-58 / REF-4。
> **版本位**：`1.5.0`（`MINOR = 5`），破坏性 MINOR，不升 MAJOR（先例 `v1.3.0`）。
> **Owner**：REQ（卡/验收）· ARCH（S0 契约）· DEV（S1–S4）· VERIFY（C1–C13 证据）· REVIEW（签收）。

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-5`（`MINOR = 5` ↔ `v1.5.0`） |
| 目标 | 非泛型与泛型静态方法统一为 `::`；旧点形态硬错；Arena 5 个自由函数全部改为类型方法（含 `arena_node` → `a->node(i)`），删除 `ArenaOps`，C 外部面保持 5 条且全部 `ct_ast_Arena_*` |
| 范围 | S0–S5（§2）；只限 D-057 与 ARCH §2–§6 |
| 非目标 | 见 §4（不改 ADT 构造、不改 `.abi.h` 导出面、不提供 `ct migrate`、不把 Arena 方法塞进 `.abi.h`） |
| 交付物 | D-057 + ARCH；编译器 form 6/3 段分流/可见性放宽；examples/test/docs/selfhost 迁移；Arena 5 方法 + 删除 `ArenaOps`；工具与硬断言；三次 seed 再生；`v1.5.0` |
| 任务清单 | §2（17 项，开卡冻结） |
| 退出判据 | C1–C13（§3，开卡冻结；编号沿用 ARCH §6.4） |
| 依赖 | Phase 4 S5 REVIEW 签收；`v1.4.2` 收口（tag + `CTC_VERSION "1.4.2"`）；与 REF-4 R4-4 串行：`Phase 4 S5 → v1.4.2 → v1-PH-5 → REF-4` |
| 规范版本 | `1.18.0` |

## 1 入口与约束

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 决策 | D-057：硬切 `::`、`v1.5.0` MINOR、5 个 C 符号全部改为 `ct_ast_Arena_*`（无仓外消费者）、删除 `ArenaOps`、恢复 `v1-PH-5`（PN-7 登记偏离） | **已签发**（2026-12-09） |
| 设计 | ARCH §2 语法/优先级、§3 ABI/计数、§4 Arena S0、§5 迁移清单、§6 切片/C1–C13 | 已入库 |
| Arena 面 | 删除 `pub trait ArenaOps`、`use ArenaOps`、`impl ArenaOps for Arena`；`impl Arena` 5 个 `pub` 方法（`get/make_node/nnode/truncate/node`）；头 5 条全 `ct_ast_Arena_*`；cap 5 不变 | 冻结 |
| 版本前件 | Phase 4 S5 签收；`v1.4.2` 只做 PATCH，明文不改语法/ABI；本卡在 v1.4.2 tag 收口后解冻 | 未收口 |
| 自举约束 | S1 用旧 seed 构建；S2 不再生；S3/S4 各再生一次；三次再生见 S1c/S3e/S4b | 冻结 |
| 单写者 | 与 REF-4 R4-4 同改 `Expr.h.ct` / `Arena.h.ct` / `EntryWriter.h.ct`，必须串行 | 冻结 |
| ABI | `--lib` 出口由专用 `.abi.h` + `.abi.c` 生成（D-055）；源码统一不受影响 | 冻结 |

## 2 任务

| 任务 | 交付 | 验收（verify） | effort | 状态 |
| --- | --- | --- | --- | --- |
| S0a | D-057 + ARCH §2–§6 入库：语法/优先级/诊断、ABI 边界、Arena S0 证据、迁移清单、C1–C13 | `python3 tools/gates/phase_id.py .`；`python3 test/docs/check-docs.py` | S | 已完成（2026-12-09） |
| S1a | `pp_static_call` 抽取；form 6（非泛型 `Type::name`）；2 段“类型方法优先、`ns::name` 逃生”；3 段按 `ns_host`/`type_host` 分流；正例夹具 `test/ast/330_static_colon/` | `bash test/ast/static_colon.sh "$CT"` 的 C1/C2/C3/C7 段；`bash selfhost/check-ast.sh 2>&1 \| grep -F "ok    ns_qual"` | M | 待开工（解冻后） |
| S1b | 私有 struct `pub` 方法放宽：Parser 声明（B1）、跨单元放行（B2）、EntryWriter/DeclWriter 原型（B3），只允许 `struct X *` | `bash test/ast/static_colon.sh "$CT"` 的 opaque 段；`python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols` 仍 6/1/0 | M | 待开工（解冻后） |
| S1c | seed 再生 #1：旧 seed 构建 S1 编译器后 `CT_BOOTSTRAP_CT=<新编译器> bash selfhost/gen-seed.sh`；`bootstrap/` 与 `MANIFEST.sha256` 同步 | `bash selfhost/check-seed.sh`（gate 13 两轮逐字节） | S | 待开工（解冻后） |
| S2a | `examples/**` 5 文件 10 处迁移；`examples/55_c_boundary_shim/README.md` | `grep -rnE '<点形态 P>' --include='*.ct' examples` 为 0；`bash selfhost/check-ast.sh 2>&1 \| grep -F "examples/55_c_boundary_shim"` | S | 待开工 |
| S2b | `test/**` 16 文件 41 处迁移（含 `p80_methods` 17 处、`261`、`p34`、`p80_literal`、`p80_retain`、`p106`、`map_unit*`、`p25_*`、`posix-socket`、`229`、`ns_static_unknown_type`） | `grep -rnE '<点形态 P>' --include='*.ct' test` 为 0；`sh test/ast/p80_methods.sh "$CT"`；`bash selfhost/check-ast.sh 2>&1 \| grep -F "ok    p34_inherent"` | M | 待开工 |
| S2c | `docs/**`、`lib/core/README(.en).md`、`docs/glossary.md` 的示例与教程同步；冻结卡 `v0-PH-80`/`v0-PH-30` 与历史提案正文不改，只加注记 | `python3 test/docs/check-docs.py`；`grep -rnE 'U16String\.(from_utf8\|from_utf16)\|String\.from_utf16' docs lib/core/README.md lib/core/README.en.md` 仅剩冻结卡/注记 | M | 待开工 |
| S3a | `tools/module_check.py` 新增 `INHERENT_IMPL_RE`，固有 `impl Type {}` 的 `pub` 方法计入 `--opaque`；`--selftest` 补固有 impl 红/绿用例。**必须与 S3b 同批落地**：只删 `ArenaOps` 不改工具会读成 0，只改工具不删 trait 会读成 1，两者都是盲区 | `python3 tools/module_check.py --selftest`；红证：旧逻辑下 `Arena methods 1`，新用例先红；同批后 `--opaque` 为 5/5 | M | 待开工 |
| S3b | `selfhost/ct-ast/ast/Arena.type.ct`：删除 `pub trait ArenaOps`、`use ArenaOps`、`impl ArenaOps for Arena`、`arena_alloc` 包装；`impl Arena` 提供 5 个 `pub` 方法 `get` / `make_node` / `nnode` / `truncate` / `node`，`make_node` 承载原 `alloc` 逻辑；`bootstrap/ct-ast/Arena.h` 5 条全 `ct_ast_Arena_*`，无 `ct_ast_arena_node`、无 `ArenaOps_iface`/`ArenaOps_vtbl`、无布局；5 名硬断言挂 `test/ref1/run.sh` R6-2d | C8 两条命令；`python3 tools/module_check.py --opaque --leaves Arena` 为 5/5；`--externals --leaves Lexer,Arena,Symbols` 为 `Lexer 6` / `Arena 5` / `Symbols 10`；`grep -rn "ArenaOps" selfhost bootstrap test tools` 为 0（历史记录只允许在 `docs/**`），`grep -rn -- "->alloc(" selfhost` 与 `grep -rn "arena_alloc" selfhost test` 为 0 | M | 待开工 |
| S3c | `selfhost/**` 迁移 **4915 处 `arena_node` + 66 处非 node = 4981 处 / 44 单元**；迁移模式：`ast::arena_node(R,I)` → `R->node(I)`、`(*ast::arena_node(R,I)).F` → `R->node(I)->F`、`&(*ast::arena_node(R,I))` → `R->node(I)`；接收者例外按 ARCH §5.2（当前 0 处，全部是标识符或字段链）；`NodeRef.h.ct` 同步改 `r.arena->node(r.index)` | `grep -rnE '\barena_(get\|alloc\|nnode\|truncate)\s*\(' --include='*.ct' selfhost \| grep -v 'ast/Arena.type.ct'` 为 0；`grep -rn 'ast::arena_node' --include='*.ct' examples test selfhost lib` 为 0；`bash selfhost/check-ast.sh` rc=0 | M | 待开工 |
| S3d | 夹具/探针：`test/ref1/w2_ast.ct`、`test/ast/two_instance/Arena.ct`、`test/probes/j5_leaf_overhead.sh`、`test/ref1/run.sh` 全部改用 `a->node` / `ct_ast_Arena_node`；删除 `pub struct Node *arena_node` 的 grep 期望，改为断言 5 条 `ct_ast_Arena_*`；`fn_size` 前缀纳入 `get/make_node/nnode/truncate/node` | `sh test/ref1/w2_ast_run.sh` rc=0；`grep -c 'pub struct Node \*arena_node' test/ref1/run.sh` 为 0 且 `grep -c 'ct_ast_Arena_node' test/ref1/run.sh` ≥ 1；`python3 tools/module_check.py --two-instance 2>&1 \| grep 'two_instance/Arena.ct'` 无输出 | M | 待开工 |
| S3e | seed 再生 #2（S3 编译器再生）；`bootstrap` 全量重签 | `bash selfhost/check-seed.sh`（gate 13 两轮逐字节） | S | 待开工 |
| S4a | 删除点形态（`pp_struct_static` 点分支与泛型点形态）；三条固定文案；负例 `static_dot_nongeneric/generic/qualified.ct` | `bash test/ast/static_colon.sh "$CT"` 的 C4 段：三条 rc=1 且文案逐字 | M | 待开工 |
| S4b | seed 再生 #3（S4 编译器再生） | `bash selfhost/check-seed.sh`（gate 13 两轮逐字节） | S | 待开工 |
| S5a | spec §4.51 与 UTF-16 工厂段改写、tutorial、package-guide、CHANGELOG 破坏性变更节、sed 迁移配方 | `python3 test/docs/check-docs.py`；`grep -F "Type::name(args)" docs/language-spec.md` | M | 待开工 |
| S5b | 版本落点 `CTC_VERSION "1.5.0"`、README/docs/AGENTS/install/dist；卡状态、roadmap、编号账本收口 | `grep -F 'CTC_VERSION "1.5.0"' selfhost/ct-ast/main.ct`；gate `g4-version` 四项；`python3 tools/gates/phase_id.py .` | M | 待开工 |
| S5c | 全量门禁 + C1–C13 逐条收口对照（贴原始输出） | `bash selfhost/check-all.sh`；`CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh "$CT"`；`sh test/ast/lib_contract.sh "$CT"` | M | 待开工 |

> `<点形态 P>` 指 §3 C13 给出的两条点形态调用正则。S1c/S3e/S4b 是三次 seed
> 再生，均以 gate 13 两轮逐字节为唯一通过条件；不满足即不进入下一 stage。
> **S3a + S3b 是一个原子批次**：`INHERENT_IMPL_RE` 与删除 `ArenaOps` 必须同次提交，
> 中间态会把 `--opaque` 读成 0（trait 已删、固有方法未计），不得作为任何证据。

## 3 退出判据（C1–C13，二值）

| # | 判据 | 命令（仓库根） | 通过条件 |
| --- | --- | --- | --- |
| C1 | 非泛型 `Type::name` 同/跨单元可用 | `bash test/ast/static_colon.sh "$CT"` 的 C1 段：`test/ast/330_static_colon/prog.ct` + `test/ast/330_static_colon/lib/lib.h.ct`（`Box::make(3)`、`lib::Box::make(3)`） | rc=0，stdout 逐字等于夹具期望 |
| C2 | 泛型 `Type<Args>::name` 零回归 | C2 段：`test/ast/330_static_colon/generic.ct`（`Vec<int>::from`）；`bash selfhost/check-ast.sh 2>&1 \| grep -F "ok    192_empty_handles"` | 两处 rc=0，输出不变 |
| C3 | 限定 `ns::Type::name` 可用 | C3 段：`test/ast/330_static_colon/app/app.h.ct`（`app::Point::stat(2)`） | rc=0，stdout 逐字等于夹具期望 |
| C4 | 点形态全部硬错且文案可迁移 | C4 段：`test/ast/errors/static_dot_nongeneric.ct`、`static_dot_generic.ct`、`static_dot_qualified.ct` | 三条 rc=1；文案按下方三句逐字匹配 |
| C5 | `Type::Member` 零回归 | `bash test/ast/p72_qualified.sh "$CT"`；`bash selfhost/check-ast.sh 2>&1 \| grep -E "ok +(271_qualified_enum\|272_qualified_enum_xunit\|273_qualified_type)"` | rc=0，三处 `ok` |
| C6 | form 5 / form 4 零回归 | `bash selfhost/check-ast.sh 2>&1 \| grep -E "ok +(p20_qual_arity\|p25_static_argtype\|p25_static_closure)"` | 三条 `ok` |
| C7 | 3 段宿主按宿主种类分流 | C7 段：`test/modules/p25_static_argtype/q3.ct`（`probe::Q::g(42)` 落 `ct_probe_g(42)`）；`test/modules/p20_qual_arity/ok.ct`（`a::ALen::len(s)` 仍是 form 5） | 两条同时绿；`q3` 不再报 `arity mismatch` |
| C8 | Arena 外部面恰好 5 条且无布局 | `grep -oE 'ct_ast_Arena_[a-z_]+' bootstrap/ct-ast/Arena.h \| sort -u`；`grep -cE 'ct_ast_arena_node\|ArenaOps_iface\|ArenaOps_vtbl\|struct ast_Arena \{' bootstrap/ct-ast/Arena.h bootstrap/ct-ast/Arena.c` | 第一条恰好 5 行：`ct_ast_Arena_get`、`ct_ast_Arena_make_node`、`ct_ast_Arena_nnode`、`ct_ast_Arena_truncate`、`ct_ast_Arena_node`；第二条每个文件的计数均为 0 |
| C9 | Arena 运行语义 | `sh test/ref1/w2_ast_run.sh`（夹具改用 `a->node`）；`python3 tools/module_check.py --two-instance 2>&1 \| grep 'two_instance/Arena.ct'` | 前者 rc=0，同一指针与越界返回 0 的断言保留；后者无输出（`TWO-INSTANCE: Arena` 保留） |
| C10 | `--externals` / `--opaque` | `python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols`；`python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols` | `--externals` 为 `Lexer 6` / `Arena 5` / `Symbols 10`（5/6/10 不变）；`--opaque` 为 `Arena 5 (cap 5)`、`Lexer 6/6`、`Symbols 0/10`；均 rc=0 |
| C11 | seed 可自举 | `bash selfhost/check-seed.sh` | 两轮逐字节一致，rc=0 |
| C12 | 全量回归 | `bash selfhost/check-all.sh`；`CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh "$CT"`；`sh test/ast/lib_contract.sh "$CT"` | `check-all: OK (10 hard gates green)`；goldens 33/33；lib 契约 27 项 |
| C13 | 迁移面清零 | 两条点形态正则（同下）扫 `examples test selfhost lib`；`grep -rn 'ast::arena_node' --include='*.ct' examples test selfhost lib` | 点形态真实调用 0；`ast::arena_node` 调用 0（**不再给 `arena_node` 豁免**）；仅剩注释/历史文档（基线见 §3.1） |

**C13 的两条点形态正则**（`grep -rnE ... --include='*.ct' examples test selfhost lib`）：

1. `\b[A-Z][A-Za-z0-9_]*(<[^<>]*>)?\s*\.\s*[a-z_][A-Za-z0-9_]*\s*\(`
2. `\b([a-z_][A-Za-z0-9_]*::)+[A-Z][A-Za-z0-9_]*\s*\.\s*[a-z_][A-Za-z0-9_]*\s*\(`

**C4 的三条固定诊断文案**（逐字，不新增 `E-*` 码）：

1. 非泛型点形态：`'.' is not the static call form; write 'Type::name(...)'`
2. 泛型点形态：`generic static methods use '::'; write 'Type<Args>::name(...)'`
3. 限定点形态：`write 'ns::Type::name(...)'`

### 3.1 迁移基线（当前 HEAD `dc2c11799` 实测）

| 项 | 实测 | ARCH 旧值 | 差异 |
| --- | --- | --- | --- |
| 点形态真实调用（`examples` + `test`，`.ct`） | **51 处 / 21 文件** | 51 处 / 21 文件 | 无差异 |
| Arena 非 node 调用（`selfhost`，排除定义单元） | **66 处 / 23 单元** | 66 处 / 23 单元 | 无差异 |
| `arena_node` 调用（`selfhost`，排除定义单元） | **4915 处 / 42 单元（全部迁移，不保留）** | 4901 处 / 44 单元 | 调用 +14（`v1.4.1` 窗口新增）；单元 42：同一脚本在 ARCH 基线 `7393010c4` 复现为 42，ARCH 的 44 按该口径不可复现 |
| Arena 迁移合计 | **4981 处 / 44 单元** | — | 非 node 66 + `arena_node` 4915；44 是两组单元的并集（`main.ct` 与 `semantics/TypeCheck.type.ct` 只在非 node 组） |

口径：点形态按 `\b[A-Z]\w*(<[^<>]*>)?\s*\.\s*[a-z_]\w*\s*\(` 与
`\w*::[A-Z]\w*\.\s*[a-z_]\w*\s*\(` 扫描 `examples/**/*.ct` + `test/**/*.ct`，去行尾
`//` 注释并跳过注释行；`arena_*` 按 `\b<name>\s*\(` 扫描 `selfhost/**/*.ct`，
排除 `selfhost/ct-ast/ast/Arena.type.ct`。实测与 ARCH 的差异以本表为准；
`arena_node` 4915 处全部迁移为 `a->node(i)`，不再是保留项。

## 4 不做什么

- 不改 ADT 构造 `Type.Variant`（`adt_ctor_ahead` 与 `parse_postfix` 自成一条路径）；
- 不改 `.abi.h` 导出面；ABI 由专用 `.abi.c` 生成，`--lib` 不要求源码写自由函数；
- 不提供 `ct migrate`，首发只给 sed 配方；
- 不把 Arena 方法塞进 `.abi.h`；
- 不新增 `E-*` 诊断码，不保留点形态 warning 兼容期；
- 不在本卡并入 LANG-58、REF-4 或 `v1.4.1` 的修复。

## 5 开卡记录

- 2026-12-05：`v1-PH-5` 撤销（REF-1 归 `v1-PH-3` 第三阶段）。
- 2026-12-09：D-057 签发，按 PN-7 登记偏离恢复 `v1-PH-5` / `v1.5.0`；本卡冻结。
- 2026-12-09：所有者确认：Phase 4 S5 是最后一项；S5 REVIEW 签收后仍需等 `v1.4.2` 收口（tag + `CTC_VERSION 1.4.2`），再解冻本卡，避免 `1.4.2` 落在 `1.5.0` 之后。
- 2026-12-09：所有者改判 `arena_node` 不保留（改为 `a->node(i)`，4915 处全部迁移），并确认删除 `pub trait ArenaOps`（`alloc` 并入 `make_node`）；本卡按改判同步。
- 历史文本：`docs/phases/v0-PH-80/card.md`、`docs/phases/v0-PH-30/card.md` 与历史提案里的点形态写法保留，不在本卡改。

## 6 S4–S5 交付记录（2026-12-09）

| stage | 提交 | 交付 / 证据 |
| --- | --- | --- |
| S4a 红 | `a59a9f3ce` | 三条负例夹具 + `static_colon.sh` C4 段 + `diag-codes.tsv` 三行；红证见提交正文（`baseline: 4da5490ac`） |
| S4a 绿 | `dd1777910` | `pp_struct_static` 点分支删除、`static_call_ahead` 返回 2、`expr_dot_call_ahead` 限定点前瞻；三条固定文案 |
| S4b | `e927dc8cd` | S4 编译器再生 #3；`bootstrap/` + `MANIFEST.sha256`；`check-seed` 两轮逐字节 |
| S5a | `1a35cfcea` | spec §4.51/§4.70、tutorial §10.11、package-guide §5、CHANGELOG v1.5.0 破坏性变更节与 sed 配方（中英镜像同步） |
| S5b | `6c17e26e5` | `CTC_VERSION "1.5.0"` 与全部版本落点；README/docs/AGENTS/install/dist；roadmap 两行；seed 以 1.5.0 重签 |
| S5c 修 | `91e1d1d2e` | 脚本内遗漏的点形态夹具迁移、`p80/p81/p82` 版本正则、`p88_metrics` 复测 |
| S5c 收口 | `6d98a69ac` | §6/§7 对照表与 C1–C13 原始输出；`check-all` 首轮全绿 |
| S5c 修（g1） | `2e653517f` | 3 个自由函数补 `ct-free:` 标注（`expr_get` / `expr_borrow_root` / `ct_parse_io_call_line`），g1 转绿；注释改变 `#line`，按同版本重发射 seed（仍 1.5.0，行为不变） |

S1–S3 的提交见 `git log --oneline v1.4.2..HEAD`：S1a `78863c34d/49710197d`、
S1b `8e98fda0f/94b3b627d`、S1c `395687e4c`、S2a `6bcf2104d/f0747eba4`、
S2b `a97e29d34/486cfac69`、S2c `9a5a1567a/ee92c22e8`（+ `4da5490ac`）、
S3a+S3b `00fe91f04/bc00287b5`、S3c `d5ba954fc/b6c62d309`、
S3d `a2139f320/3bfff3bf2`（+ `1465cd56e`）、S3e `a5f6dd923`，
以及 S3 后的两处修 `5cff98449`（LIR seam）与 `5ca3e22c3`（C8 断言）。

### 6.1 g1 的修复

`tools/check.sh g1` 的 free-function ratchet 在开工前已有 2 条红
（`expr_borrow_root`、`ct_parse_io_call_line`），S3 又新增 `expr_get`；S5c 收口时
补了三条 `ct-free:` 注释（`factory` / `pure` / `entry`），g1 由此转绿：

```console
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 79 card(s), 79 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
free_fn_check: OK (105 unit(s), 1813 legacy free function(s), 70 tagged exception(s))
rc=0
```

注释会改变 `#line` 行号，所以 seed 按同版本重发射一次；`check-seed` 两轮逐字节仍绿
（`2e653517f`）。

## 7 收口对照（C1–C13）

`$CT` = `.temp/build/ct-150`，由冻结 seed `bootstrap/ct-ast`（1.5.0，S4b 再生 #3）
构建；`check-all.sh` 用同一 seed 自行构建被测编译器。

| # | 判据 | 命令 | 原始输出 / 结论 |
| --- | --- | --- | --- |
| C1 | 非泛型 `Type::name` 同/跨单元 | `bash test/ast/static_colon.sh "$CT"` | `ok C1`；`OK static_colon (C1/C2/C3/C4/C7 + opaque)` rc=0 |
| C2 | 泛型 `Type<Args>::name` 零回归 | 同上 C2 段；`bash selfhost/check-ast.sh` | `ok static_colon/C2`；`ok 192_empty_handles` |
| C3 | 限定 `ns::Type::name` | 同上 C3 段 | `ok static_colon/C3` |
| C4 | 点形态硬错 + 三条文案 | 同上 C4 段 | `ok C4_nongeneric` / `C4_generic` / `C4_qualified`；三条 rc=1 |
| C5 | `Type::Member` 零回归 | `bash test/ast/p72_qualified.sh "$CT"`；check-ast | `OK p72/qualified (type + value positions)`；`ok 271_qualified_enum` / `272_qualified_enum_xunit` / `273_qualified_type` |
| C6 | form 5 / form 4 零回归 | `bash selfhost/check-ast.sh` | `ok p20_qual_arity_ok` / `_more`；`ok p25_static_argtype_{ok,aux6,q3,q4,q5}`；`ok p25_static_closure_*` |
| C7 | 3 段宿主分流 | `static_colon.sh` C7 段 | `ok C7_ns_host` / `C7_ns_host_type` / `C7_form5` |
| C8 | Arena 外部面 5 条、无布局 | 见 §7.1 | `Arena.h` 恰好 5 条 `ct_ast_Arena_*`；禁用名 0；`Arena.c` 的私有定义见说明 |
| C9 | Arena 运行语义 | `sh test/ref1/w2_ast_run.sh`；`module_check --two-instance` | `rc=0`；`two_instance/Arena.ct` 无输出 |
| C10 | `--externals` / `--opaque` | `python3 tools/module_check.py …` | `Lexer 6 / Arena 5 / Symbols 10`；`Arena 5 (cap 5)`、`Lexer 6/6`、`Symbols 0/10`；rc=0 |
| C11 | seed 可自举 | `bash selfhost/check-seed.sh` | `OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)` rc=0 |
| C12 | 全量回归 | `bash selfhost/check-all.sh`；goldens；lib | `check-all: OK (10 hard gates green)` rc=0；`check-goldens-ast: 33/33`、`check-emit-goldens: 4/4`；`lib-contract: OK (27 checks)` |
| C13 | 迁移面清零 | `tools/migration_scan.py --dot/--arena --scope all`；`grep -rn 'ast::arena_node' …` | `migration_scan: clean (all)` 两条 rc=0；`ast::arena_node` 0 命中 |

### 7.1 C8 的卡片缺陷（记录，不改冻结判据）

卡 §3 C8 第二条要求 `bootstrap/ct-ast/Arena.c` 的 `struct ast_Arena {` 计数也为 0，
与 ARCH §3.3「无布局」的导出头边界不一致：私有 struct 的布局必须落在定义单元的
`.c`（v1.4.2 基线同样是 1）。S3e 的 seed 提交已记录同一结论。本卡退出判据冻结，
C8 以「`Arena.h` 0 / `Arena.c` 1（私有定义，不导出）」判定通过。

### 7.2 迁移面的工具边界

`check-all` 首轮暴露 `S2b/S2c` 漏掉的运行时夹具（`core_str_factories.sh` 等
heredoc 字符串）：`tools/migration_scan.py` 只扫磁盘 `.ct`，扫不到脚本生成的夹具。
`91e1d1d2e` 已逐项迁移并复跑；不新增门禁，边界记录在此。
