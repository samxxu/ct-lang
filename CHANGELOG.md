# 变更日志 / Changelog

> 本文件记录已打 tag 的版本；中文为准，命令与标识符保持原样。

## v1.2.5（2026-12-03，架构批）

本批为 `v1.2.x` hotfix 架构批次。除 **LANG-47 的 `Str.ptr` const 契约**外，不含用户可见
语言/诊断变更；该契约是源码/头文件级不兼容、布局不变、需全量重编。`v1-PH-3`（v1.3）已取消，
Q-7 随本批交付。

### 语言 / ABI

- **LANG-47 / CQ-11（源码级不兼容，需重编）**：`Str.ptr` 由 `char *` 改为 `const char *`，
  `String.ptr` 保持 `char *`（所有者写入/`free`）；`String -> Str` 的每个视图经
  `ct_str_view(const char *, int)` 显式收窄；只读 `Str` 参数/返回值在生成 C 中同为 `const`；
  `Str` 字面量不再发射 `(char *)` cast。**结构布局与调用约定不变**（`sizeof(Str)` /
  偏移在 LP64 仍为 16 字节），但函数原型带 `const`，旧头文件编译的 TU **必须全量重编**，
  旧 `.o` / 预编译库 / dist 产物在重编前不得声称兼容。生成 C 的 `-Wcast-qual` 与
  `-Wdiscarded-qualifiers` 在 15 语料降为 0；goldens（`--emit-c` 多文件与 `=single`）、
  seed、codegen baseline 已重生成。审计与迁移表见
  [LANG-47](issues/lang/lang-47-str-const-ptr-abi.md)。

### 架构

- **Q-7 / D-033**：ABI 头、ADT 生命周期与 map prologue 的拼写文本迁入 `LModulePlan`
  的 `LSpellRow` 行表；三条路径零 `Symbols` 读取，生成 C / map / model 与 baseline
  `c66e6c67` 逐字节相同。S1–S4 = `356071f6` / `c3b6f5ef` / `f540c803` / `663230cf`；
  REV 复核通过（[报告](docs/reviews/2026-12-03-q7-rev.md)）。
- **SH-127**：`parse_postfix` 1,653 → 136 行（≤400），`Lower::lw_one_stmt` 1,016 → 67 行，
  17 个 `lw_stmt_*` 切片最长 291 行（≤500）；LIR/emitter 镜像谓词新增 8 件 AST/LIR
  对拍夹具，2 件在基线红、HEAD 绿；1,254 语料 + 82 模块入口 + 自举树 0 differences。
  REV 复核通过（[报告](docs/reviews/2026-12-03-sh127-rev.md)）。
- **SH-128**：新增 W-MEM-007 直接成环容量窗口诊断（>256 行 / >64 出边不再静默，
  `ct check` / `leaks = error` 升 error）；4,097 条 `own`/`borrow` 超限给可操作错误；
  分层棘轮 `frontend→backend` 40 → 38 行、`parse→Memory` 28 → 26 单元，
  `backend→frontend` 178 行不变。REV 复核通过
  （[报告](docs/reviews/2026-12-03-sh128-rev.md)）。
- **SH-126 B1–B4**：`Pkg` 去命名空间 trait + 6 组件；`Diag` / `ParseSupport` / `Driver` /
  `TypeCheck` 四单元两段拆分；`Symbols` 四组窄入口（`sym_type_*` / `sym_fn_*` /
  `sym_scope_*` / `sym_adt_*`）+ `SymbolOps` 私有化；`Lower` 拆五单元、
  `EmitExpr` 抽 `OwnershipPlanner`、`g_sb` 在 `backend/emit/**` 清零；`parse_primary`
  与 `build_main` 分派化。
- **S10**：`Lower` 两条判别路径改穷尽 `match`；`OwnershipPlanner` 改为有状态对象，
  15 个定长行数组 → 4 个 `Vec<行记录>`；`own_decide` 单一决策入口（RETURN）。
- **S11**：新增 `tools/dogfood_metrics.py` 与 18 域基线，C 风格信号只降、L2 特征只升；
  `backend/emit` 的 `array_field` 23 → 13、导出的 `global_state` 3 → 0、
  `vec` 14 → 18、`match` 8 → 9（对首次基线）。B4e / O3 复核通过
  （[报告](docs/reviews/2026-12-03-sh126-b4e-rev.md)）。

### 已知边界

- `own_decide` 目前只覆盖 RETURN；DECL / ASSIGN / JUMP 仍走既有 `sb_*` 入口，不做半搬。
- `FldSnap` 仍是 128 行的 if-merge 快照（既有契约），不是未完成的行表。
- `parse_primary` / `Module::build_main` 只评估、未拆；CLI 选项组合没有独立逐字节 oracle。
- 容量表未动态化：>256 行仍只分析前 256 行，但会明确报告“未分析”，不再静默。
- `backend→frontend` 178 行未减（shared 层下移与 `ParseContext` 留后续片）；
  Q-7 的 S1 盘点表未作为独立书面交付物入库。
- SH-126/127/128 已按 REV 报告转 `verified`；剩余边界分别登记在三条 issue 的收口节。

### 说明

- 版本落点：`selfhost/ct-ast/main.ct`、`install.sh` 默认 ref、README/README.en、
  docs/README/docs/README.en、`docs/dist.md`/`docs/dist.en.md`、`AGENTS.md` 当前版本、
  p39 ABI banner、p80/p81/p82 版本断言。
- **tag 由所有者按收口流程执行**；本提交不创建、不推送 tag。

## v1.2.4（2026-12-02，质量门禁与文档批）

### 门禁与测试

- **TEST-28 / FR-03**：`test/security/run.sh` 从“只报告”转为第 9 道硬门禁；任一探针失败
  （含 EXPECTED-FAIL 仍复现）或套件缺失都会让 `check-all.sh` 非零。nightly 新增
  `perf-sec08` 作业，固定 12.5k / 25k / 50k 三档并记录中位与倍率。
- **TEST-29**：`perf-sec08` 的两个倍率上限由 2.5× 收紧到 2.2×；v1.2.3 基线上 t25/t12.5
  为 1.85–1.91×、t50/t25 为 1.90–2.00×（本地 10 轮），收紧后连续多轮绿。
- **TEST-30**：新增 `selfhost/check-codegen-quality.sh`、`test/codegen-baseline.tsv` 与
  3 个生成 C golden。G1-T1（`-std=c11 -Wall -Wextra -Wpedantic`）在 15 个语料上硬零；
  T2 扩展集按（语料、编译器、类别）ratchet；G3 同机两次发射路径归一后逐字节一致；
  G2/G4 记录基线。`check-all.sh` 以 `--soft` 接入，macOS CI 另跑一次硬门禁。

### 文档与发布

- **DOC-117**：`E-PARSE-020` 拆分出 `E-PARSE-023`（range bound 越界）；`E-LOWER-002`
  退役后不再被源码引用；码表总数与分域计数、中英文码集合由 `check-docs` 断言；
  `lang-21/24/37` 的旧状态表述改为历史记录；`tour` 计数订正为 18 簇 80 样；
  tutorial/guide 的 4 个重复 C 代码块收敛到 language-spec 单一来源。
- **PKG-17 / FR-22**：dist tarball 增加 `LICENSE` 与 `LICENSE.EXCEPTION`；
  `docs/dist.md` 的内置层计数订正为 13，`p83_dist.sh` 与 `check-dist-install.sh`
  断言两个许可文件存在且非空。

### 说明

- 本版本同步创建 GitHub Release（`PUBLISH_TAGS` 含 `v1.2.4`）。

## v1.2.3（2026-12-02，仅 tag，不出 GitHub Release）

### 破坏性变更

- **`ct get` 不再按名字解析外部包**：本构建删除了内置官方 pin 表。
  - 裸名（如 `ct get std`）一律硬错，诊断会提示改用 git URL、本地目录或显式索引行；
  - `<publisher>/<name>`（如 `ct get ct/std@0.20.0`）必须提供 `--index <file>` 或 `CT_INDEX`；
  - `ct update` 不再把旧 `std/std` 锁行自动迁移为 `ct/std`，改为明确诊断；
  - 可用替代：`ct get https://github.com/ct-pkg/std`、`ct get ./path-to-std`、
    `ct get --index <file> ct/std@0.20.0`。

### 修复

- LANG-48：ADT 构造 payload 接受字符串字面量（`Msg.Text("hi")`），与普通调用和声明初始化一致；
  `CT_BINDING_CONVERSION=0` 仍恢复旧的 `expected/got` 硬错。
- LANG-49：`U16String.from_utf8("abc")` 端到端可用；生成的 C 直接传 immortal `struct Str`，
  消除“`ct check` 绿、`ct build` 红”；`U16String x = "abc"` 仍硬错。

### 说明

- 本版本只打 tag，不创建 GitHub Release（`PUBLISH_TAGS` 不含 `v1.2.3`）。
