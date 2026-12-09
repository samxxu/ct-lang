---
phase-id: v1-PH-5
version-minor: 5
---

# v1-PH-5 — v1.5.0：静态方法调用统一为 `::`，Arena 试点

> **状态：冻结（S0 决策与设计已入库；待 `v1.4.1` 收口后解冻。解冻前不派工、不改源码、不 bump、不打 tag）。**
> **性质**：破坏性语言语法变更（硬切 `Type.name` → `Type::name`）+ 首个试点（Arena）。
> **依据**：[D-057](../../decisions/D-057.md)（已签发）、[ARCH 方案 §2–§6](../../design/static-method-unify.md)。
> **范围**：只做 D-057 的三项已确认决议；不并入 LANG-58 / REF-4。
> **版本位**：`1.5.0`（`MINOR = 5`），破坏性 MINOR，不升 MAJOR（先例 `v1.3.0`）。
> **Owner**：REQ（卡/验收）· ARCH（S0 契约）· DEV（S1–S4）· VERIFY（C1–C13 证据）· REVIEW（签收）。

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-5`（`MINOR = 5` ↔ `v1.5.0`） |
| 目标 | 非泛型与泛型静态方法统一为 `::`；旧点形态硬错；Arena 自由函数门面改为类型方法，C 外部面保持 5 条 |
| 范围 | S0–S5（§2）；只限 D-057 与 ARCH §2–§6 |
| 非目标 | 见 §4（不改 ADT 构造、不改 `.abi.h` 导出面、本批不改 `arena_node`、不提供 `ct migrate`、不把 Arena 方法塞进 `.abi.h`） |
| 交付物 | D-057 + ARCH；编译器 form 6/3 段分流/可见性放宽；examples/test/docs/selfhost 迁移；Arena 试点；工具与硬断言；三次 seed 再生；`v1.5.0` |
| 任务清单 | §2（17 项，开卡冻结） |
| 退出判据 | C1–C13（§3，开卡冻结；编号沿用 ARCH §6.4） |
| 依赖 | `v1.4.1` 收口（`CTC_VERSION "1.4.1"`）；与 REF-4 R4-4 串行：`v1.4.1 → v1-PH-5 → REF-4` |
| 规范版本 | `1.18.0` |

## 1 入口与约束

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 决策 | D-057：硬切 `::`、`v1.5.0` MINOR、4 个 C 符号直接改名（无仓外消费者）、保留 `arena_node`、恢复 `v1-PH-5`（PN-7 登记偏离） | **已签发**（2026-12-09） |
| 设计 | ARCH §2 语法/优先级、§3 ABI/计数、§4 Arena S0、§5 迁移清单、§6 切片/C1–C13 | 已入库 |
| 版本前件 | `v1.4.1` 只做 PATCH，明文不改语法/ABI；本卡在其收口后解冻 | 未收口 |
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
| S3a | `tools/module_check.py` 新增 `INHERENT_IMPL_RE`，固有 `impl Type {}` 的 `pub` 方法计入 `--opaque`；`--selftest` 补固有 impl 红/绿用例 | `python3 tools/module_check.py --selftest`；红证：旧逻辑下 `Arena methods 1`，新用例先红 | M | 待开工 |
| S3b | `selfhost/ct-ast/ast/Arena.h.ct` 改写为 `Arena::get/make_node/nnode/truncate`，保留 `arena_node`；`bootstrap/ct-ast/Arena.h` 恰好 5 条、无布局；5 名硬断言挂 `test/ref1/run.sh` R6-2d | C8 两条 grep；`python3 tools/module_check.py --opaque --leaves Arena` 为 5/5；`--externals --leaves Lexer,Arena,Symbols` 为 6/5/10 | M | 待开工 |
| S3c | `selfhost/**` 66 处非 node 调用迁移（23 单元）；`arena_node` 4915 处不动；`NodeRef.h.ct` 随调用面同步 | `grep -rnE '\barena_(get\|alloc\|nnode\|truncate)\s*\(' --include='*.ct' selfhost \| grep -v 'ast/Arena.h.ct'` 为 0；`bash selfhost/check-ast.sh` rc=0 | M | 待开工 |
| S3d | 夹具/探针：`test/ref1/w2_ast.ct`、`test/ast/two_instance/Arena.ct`、`test/probes/j5_leaf_overhead.sh`、`test/ref1/run.sh` 的 `fn_size` 前缀口径 | `sh test/ref1/w2_ast_run.sh` rc=0；`python3 tools/module_check.py --two-instance 2>&1 \| grep 'two_instance/Arena.ct'` 无输出 | M | 待开工 |
| S3e | seed 再生 #2（S3 编译器再生）；`bootstrap` 全量重签 | `bash selfhost/check-seed.sh`（gate 13 两轮逐字节） | S | 待开工 |
| S4a | 删除点形态（`pp_struct_static` 点分支与泛型点形态）；三条固定文案；负例 `static_dot_nongeneric/generic/qualified.ct` | `bash test/ast/static_colon.sh "$CT"` 的 C4 段：三条 rc=1 且文案逐字 | M | 待开工 |
| S4b | seed 再生 #3（S4 编译器再生） | `bash selfhost/check-seed.sh`（gate 13 两轮逐字节） | S | 待开工 |
| S5a | spec §4.51 与 UTF-16 工厂段改写、tutorial、package-guide、CHANGELOG 破坏性变更节、sed 迁移配方 | `python3 test/docs/check-docs.py`；`grep -F "Type::name(args)" docs/language-spec.md` | M | 待开工 |
| S5b | 版本落点 `CTC_VERSION "1.5.0"`、README/docs/AGENTS/install/dist；卡状态、roadmap、编号账本收口 | `grep -F 'CTC_VERSION "1.5.0"' selfhost/ct-ast/main.ct`；gate `g4-version` 四项；`python3 tools/gates/phase_id.py .` | M | 待开工 |
| S5c | 全量门禁 + C1–C13 逐条收口对照（贴原始输出） | `bash selfhost/check-all.sh`；`CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh "$CT"`；`sh test/ast/lib_contract.sh "$CT"` | M | 待开工 |

> `<点形态 P>` 指 §3 C13 给出的两条点形态调用正则。S1c/S3e/S4b 是三次 seed
> 再生，均以 gate 13 两轮逐字节为唯一通过条件；不满足即不进入下一 stage。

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
| C8 | Arena 外部面恰好 5 条且无布局 | `grep -cE 'ct_ast_(Arena_(get\|make_node\|nnode\|truncate)\|arena_node)\(' bootstrap/ct-ast/Arena.h`；`grep -c 'struct ast_Arena {' bootstrap/ct-ast/Arena.h` | 第一条 = 5；第二条 = 0 |
| C9 | Arena 运行语义 | `sh test/ref1/w2_ast_run.sh`；`python3 tools/module_check.py --two-instance 2>&1 \| grep 'two_instance/Arena.ct'` | 前者 rc=0；后者无输出（Arena 行零错误，`TWO-INSTANCE: Arena` 保留） |
| C10 | `--externals` / `--opaque` | `python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols`；`python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols` | 6/5/10；`Lexer 6/6`、`Arena 5/5`、`Symbols 0/10`；均 rc=0 |
| C11 | seed 可自举 | `bash selfhost/check-seed.sh` | 两轮逐字节一致，rc=0 |
| C12 | 全量回归 | `bash selfhost/check-all.sh`；`CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh "$CT"`；`sh test/ast/lib_contract.sh "$CT"` | `check-all: OK (10 hard gates green)`；goldens 33/33；lib 契约 27 项 |
| C13 | 迁移面清零 | `grep -rnE '\b[A-Z][A-Za-z0-9_]*(<[^<>]*>)?\s*\.\s*[a-z_][A-Za-z0-9_]*\s*\(' --include='*.ct' examples test selfhost lib`；`grep -rnE '\b([a-z_][A-Za-z0-9_]*::)+[A-Z][A-Za-z0-9_]*\s*\.\s*[a-z_][A-Za-z0-9_]*\s*\(' --include='*.ct' examples test selfhost lib` | 真实调用点 0；仅剩注释/诊断字符串（基线见 §3.1） |

**C4 的三条固定诊断文案**（逐字，不新增 `E-*` 码）：

1. 非泛型点形态：`'.' is not the static call form; write 'Type::name(...)'`
2. 泛型点形态：`generic static methods use '::'; write 'Type<Args>::name(...)'`
3. 限定点形态：`write 'ns::Type::name(...)'`

### 3.1 迁移基线（当前 HEAD `dc2c11799` 实测）

| 项 | 实测 | ARCH 旧值 | 差异 |
| --- | --- | --- | --- |
| 点形态真实调用（`examples` + `test`，`.ct`） | **51 处 / 21 文件** | 51 处 / 21 文件 | 无差异 |
| Arena 非 node 调用（`selfhost`，排除定义单元） | **66 处 / 23 单元** | 66 处 / 23 单元 | 无差异 |
| `arena_node` 调用（`selfhost`，排除定义单元） | **4915 处 / 42 单元** | 4901 处 / 44 单元 | 调用 +14（`v1.4.1` 窗口新增）；单元 42：同一脚本在 ARCH 基线 `7393010c4` 复现为 42，ARCH 的 44 按该口径不可复现 |

口径：点形态按 `\b[A-Z]\w*(<[^<>]*>)?\s*\.\s*[a-z_]\w*\s*\(` 与
`\w*::[A-Z]\w*\.\s*[a-z_]\w*\s*\(` 扫描 `examples/**/*.ct` + `test/**/*.ct`，去行尾
`//` 注释并跳过注释行；`arena_*` 按 `\b<name>\s*\(` 扫描 `selfhost/**/*.ct`，
排除 `selfhost/ct-ast/ast/Arena.h.ct`。实测与 ARCH 的差异以本表为准。

## 4 不做什么

- 不改 ADT 构造 `Type.Variant`（`adt_ctor_ahead` 与 `parse_postfix` 自成一条路径）；
- 不改 `.abi.h` 导出面；ABI 由专用 `.abi.c` 生成，`--lib` 不要求源码写自由函数；
- 本批不改 `arena_node`（保留自由函数；`a->node(i)` 留后评估）；
- 不提供 `ct migrate`，首发只给 sed 配方；
- 不把 Arena 方法塞进 `.abi.h`；
- 不新增 `E-*` 诊断码，不保留点形态 warning 兼容期；
- 不在本卡并入 LANG-58、REF-4 或 `v1.4.1` 的修复。

## 5 开卡记录

- 2026-12-05：`v1-PH-5` 撤销（REF-1 归 `v1-PH-3` 第三阶段）。
- 2026-12-09：D-057 签发，按 PN-7 登记偏离恢复 `v1-PH-5` / `v1.5.0`；本卡冻结，待 `v1.4.1` 收口后解冻。
- 历史文本：`docs/phases/v0-PH-80/card.md`、`docs/phases/v0-PH-30/card.md` 与历史提案里的点形态写法保留，不在本卡改。
