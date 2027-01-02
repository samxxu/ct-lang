# SH-209 · DG-09 阶段 II：`(b)` 单例存储迁移

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / 编译器内部记录 |
| 严重度 | P2（架构卫生，分片推进） |
| 状态 | **open** |
| 触发 | [D-117](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-117.md)（battle `sh209-dg09-scope` 判 C′）阶段 I 收口后另卡 |
| 来源 | [SH-209](sh209-arch-hygiene-backlog.md) DG-09 / [评审报告](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) |
| owner | DEV（实现），由 EDITOR/REQ 按 D-117 窗口安排 |

## 范围

D-117 阶段 I 已把 `(a)` 值形态清到 `a_mutable_defs=0`；阶段 II 迁移 `(b)` **单例存储**（`struct X y` 值定义与
`struct X *y` 句柄，`b_mutable_defs` 现为 130 / `ns_stateful_types` 24）。按定义分片、不按文件；每片必须使用
`X::get()` 内 function-local `static` 形态（不计入 `(b)`，D-117 形态优先），不得以文件作用域持有槽替代；
不得新增 `(a)`。`g_pkg`（`pkg/PkgText.h.ct:101`，非 static、跨单元、触 ABI）**按 [D-129](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-129.md)（battle `sh209-dg09-gpkg` 判 B）登记为明示例外、阶段 II 不迁**：`valid end state = b==1 with g_pkg exception`；另立 ABI 的 D 的前置路径保留（可逆：将来 ABI D 落地后同提交删 register 行与 `oo-global-owners.tsv` 行）。

> **2026-12-30 [D-119](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-119.md) 捆绑提速**：允许单片捆绑**同文件且同宿主**的
> 多条 `(b)` 迁移，**单片 ≤5 条**；跨文件/跨宿主/特殊形态解（如首片 `g_entry` 绕道 companion）
> 仍单条切片。证据要求不变：红探针覆盖捆绑内全部迁移点（负例逐条）、seed 两轮、
> check-ast 全绿、ratchet 只降不增、`--register` diff=0。捆绑片 CI 红则整片回退。
> 预估剩余 ~107 条 → 约 25–35 片收口（叠加 D-118 拆 job 提速，阶段 II 预计 1–2 周内收口）。

> **2026-12-30 [D-120](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-120.md) 片级证据改本地**：片级证据 = 本地全门禁绿
> （check-all 含 seed 两轮 + linux-verify podman），推送后不再等待 CI 结果、直接开下一片；
> CI 三平台绿降为**战役收口要件**（DG-09 全战役 / SH-209 整卡收口行锚定一次全绿 run）。
> 片级台账锚点改记本地证据（HEAD + 门禁摘要）；nightly 每日兜底，平台红发现即修。
> 锁形/发版/ABI 触碰类提交不适用，仍逐次等 CI。

> **2026-12-30 [D-121](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-121.md) 本地双线并行**：macOS 原生 check-all 与
> podman linux-verify **同步并行**（一线一 worktree，HEAD 一致、产物隔离），双绿即片级证据，
> 片级证据墙钟降至 ~40–50 分钟。硬件依据：Mac Mini 24GB 双跑无障碍（USER 指示）。

> **2026-12-30 [D-122](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-122.md) 验证轮次制（修订 D-120 片级口径）**：
> 一捆片一推；推后**树冻结**，五线同时并行（本地 macOS ∥ 本地 podman ∥ CI 三 job，同 HEAD）；
> 全绿→下一片，有红→**一次性梳理、统一一个红→绿循环修复**。每轮 ≈1.5h（最慢线 CI 主导），
> 剩余 25–35 捆片 ≈ 2–3 个工作日收口。D-120"不等 CI"条款废止，其余有效。

> **2026-12-30 [D-123](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-123.md) 轮次制升格全项目常态（试行）**：
> 验证轮次制即日起适用于全项目所有分片推进型任务；试行期至 2026-01-31（覆盖
> SH-209 收口 / SOURCE-AUDIT / fmt MVP 三战役），期满 REQ 出试行报告（轮次均时 /
> 红轮占比 / 返工面 / 平台红漏检四指标）呈 USER 复核后转永久。锁形/发版/ABI/golden
> 重 pin 仍逐次等 CI，不进轮次制。

> **2026-12-30 [D-124](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-124.md) podman 服务化**：项目级常驻 VM +
> session 客户端 + 任务指纹去重（同任务单次执行、同步拿结果）；本地轻量口径 =
> 片级 `linux-verify --quick`（~10s）+ 完整 GCC 套件随轮次（~10m）；alpine 换底驳回
> （ash≠dash / musl≠glibc，方言保真优先）。DEV 实现 `tools/podman-broker`，落地前
> 沿用同会话 start 纪律。

> **2026-12-30 [D-125](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-125.md) 执行环境瘦身**：DEV 建
> `tools/gcc12-slim.Containerfile`（debian:12-slim + gcc-12，~400MB，与 gcc:12 同底座
> 方言逐位等价，−70%）；可选云服务器原生执行形态（Linux 无 VM 层，podman 线整体外移，
> broker 服务化衔接，2 vCPU / 2–4GB RAM 下限）。三镜像（ubuntu:24.04 / gcc:12 /
> debian:12-slim）已由 USER 预拉取。

> **2026-12-30 [D-126](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-126.md) 临时 CI ECS（RESTful 无 CLI）**：
> `tools/ecs-ci.py` 全链路实跑通过（抢占式创建→就绪→SSH exec→强删，成本几分钱）；
> 同 VPC/安全组克隆自 2G 模板实例，Region 显式 cn-shanghai；podman 不上临时 ECS。
> RAM 子账号最小权限指引：[aliyun-ram-ak-guide](../../docs/guides/aliyun-ram-ak-guide.md)。

> **2026-12-30 [D-127](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-127.md) 临时 CI ECS 定型**：镜像换
> `debian_12_15_x64`（与 gcc:12 同底座逐位等价）；专用密钥对 `ct-ci-runner`（不复用
> pinguang）；RAM 子账号 `ct-ci-runner`（仅 5 个 ecs:Action）+ 专用 AK 已代建并实测；
> 抢占式实价表入库（标准轮次 u1 4c8G ¥0.134/h ≈ ¥0.2/轮）。双拓扑口径：本地 DEV→
> podman 双线；ECS DEV→临时 CI ECS（D-126），互斥不混用。

## 验收

- `tools/check-dg09-scope.py --class b` 的 `b_mutable_defs` 随片**只降不增**，`--register` diff=0，`--class a` 仍为 0；
- 每片红→绿探针、seed 两段自举重签、`check-ast` 全绿、g1/g6/g7、ratchet、source-audit、p88 与行为夹具；
- `D-116` 修复前不得以「`impl` 内 `static` 方法经实例句柄调用」作为通过证据（改用实例方法形态绕开）。

## 首片候选

`build/EmitBoundary.type.ct` 的 `static struct EntryWriter g_entry;`（文件内 7 处引用，文件级值单例）。

## 记录

- **2026-12-29 · 首片：`build/EmitBoundary.type.ct` 的 `static struct EntryWriter g_entry;`**
  - 分支 `issue/sh209-dg09-j`（worktree `.temp/wt-sh209-dg09-j`，基线 `afea36ea9`，不 push/不 merge）。
  - 形态：删除文件作用域值定义，改为既有 `EmitBoundaryRun` 的 private static
    `entry_writer()` 内 function-local `static struct EntryWriter`（等价函数作用域持有槽）。
    未新增 `EntryWriter::get()`：type-cap 已 pin 69 方法（only-down），无法加第 70 个；
    `.type.ct` 不能定义 free function，故用既有 companion。无新类型/字段/`char *`/goto，
    无经实例句柄调用的 static 方法（D-116），27 个 `EmitBoundary*` 对外函数名/签名不变。
  - 数字：`--class a` 0；`--class b` **130 → 129**（baseline 130，ratchet ok）；
    `ns_stateful_types` 24；`--register` rows=129 scan=129 diff=0；基线未动。
  - 探针：`tools/emitboundary_state_check.py` + `test/ast/p209_emitboundary_instance.sh`
    （红：改前 checker 4 条违规、`--class b` 130、register 仍有 `g_entry` 行；
    绿：checker/探针 rc=0）。
  - seed：两段自举重签（144,467 → 144,499 行），`check-seed` 两轮逐字节。
  - 门禁：`check-ast`、g1/g6/g7、libc/charstr、`oo-gates`、`source_audit_gate.py --ct`、
    `p88_metrics`（131239 → 131271）及 emit 行为夹具（`p209_emit_backptr`、
    `d2_emit_realloc`、`p88_emit`）全绿。台账见 D-117「阶段 II 首片」段。

- **2026-12-29 · 第二片：`grammar/StmtMatch.type.ct` 的 `static struct StmtMatchHost g_stmt_match;`**
  - 分支 `issue/sh209-dg09-k`（worktree `.temp/wt-sh209-dg09-k`，基线 `8b12c6caa`，不 push/不 merge）。
  - 候选：`g_stmt_match` 单文件、仅一处内部引用（`StmtMatchNs::host()` 的 `return &g_stmt_match;`），
    无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同文件 `g_pat` 引用面大，留待后续片。
  - 形态：删除文件作用域值定义，由既有 `StmtMatchNs::host()` 内 function-local
    `static struct StmtMatchHost` 持有并返回其地址；`host()` 名/签名与跨单元调用面不变。
    未新增 `StmtMatchHost::get()`（type-cap 已 pin 11 方法，only-down；加 get() 会到 12）；
    无新类型/字段/方法/`char *`/goto，无 D-116 形态。
  - 数字：`--class a` 0；`--class b` **129 → 128**（baseline 130，ratchet ok）；
    `ns_stateful_types` 24；`--register` rows=128 scan=128 diff=0（`g_pat` 行 164 → 163）；
    基线未动。
  - 探针：`tools/stmtmatch_state_check.py`（8 例自测）+ `test/ast/p209_stmtmatch_state.sh`
    （红：改前 checker 3 条违规、`--class b` 129、register rows=129；
    绿：checker/探针 rc=0；行为夹具 `p84_match`、`l29b5_match_expr`）。
  - seed：两段自举重签（仍 144,499 行，仅 `StmtMatch.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿（1981 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、`oo-gates`、`source_audit_gate.py --ct`
    0 over baseline、`p88_metrics` 9/9（发射 C 131271 不变）。前一阶段 II 探针
    `p209_emitboundary_instance.sh` 的 `b=129 / rows=129` pin 同步到 `128`（形状断言不变）。
    台账见 D-117「阶段 II 第二片」段。

## CI / 进度（2026-12-29）

- 三平台 **success**：`52350958490`（首片，代码 `8b12c6caa`）、`52364252023`（第二片，`ddbc6f991`）、
  `52379516226`（第四片，`6b94233d2`）、`52402125324`（第七片，`26e3802d2`）。
- 90 分钟上限时期：`52474568431`（`8cde4b10`）ubuntu-gcc success（86 分钟）、
  `52457101643` 等 run 出现 ubuntu-gcc/macOS 撞 90 分钟超时；macOS 的 `cancelled` 经 run 注解
  确认是 `exceeded the maximum execution time of 1h30m0s`，见 [SH-231](sh231-macos-ci-90min-timeout.md)。
  第五/第六/第八/第十/第十二片等的 CI 在 pending 时被更新的 run 顶掉（D-82 只保留最新 pending）。
- 止血后首个三平台 success：**`52518007677`**（代码 `87ab3fd36`，timeout 90→150）：
  ubuntu-gcc 85 分钟、ubuntu-clang-smoke 89 分钟、macos-clang 130 分钟，全部 success。
  SH-231 的拆分（单 job ≤50 分钟）与 C′ 预算棘轮仍待做（[D-118](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-118.md)）。
- 第二十二片 `OwnPlanner::g_own` 与第二十三片 `UnitGraphNsRec::g_ct_UnitGraphNsRec` 已合入（`3c41b54e1` / `b94db12d6`），合并后 **b=107、rows=107、ns_stateful_types=15**；`--register` diff=0。
- 合并后探针的绝对 pin 已统一为 `b=107 / rows=107`（第二十二、二十三片并行，D-117 片记录里的 108 是各分支单独数字）。
- 已知既有缺陷（非本卡引入，均已在独立 baseline 复现）：`test/ast/p52_index.sh` 的
  `INDEX_LIR / index_borrow_assign` 子例在临时 cwd 构建时自带 `struct Buf` 冲突；
  `test/check-global-owners.sh` 把函数的局部 static 计入宽口径 global 而未登记，应另立卡处理
  SH-208 DG-05。

- **2026-12-29 · 第三片：`semantics/TypeCheck.type.ct` 的 `static struct TypeCheck g_type;`**
  - 分支 `issue/sh209-dg09-l`（worktree `.temp/wt-sh209-dg09-l`，基线 `ddbc6f991`，不 push/不 merge）。
  - 候选：`g_type` 单文件、仅一处内部引用（`TypeCheck::type_get()` 的 `return &g_type;`），
    无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；既有 `type_get()` 已是跨单元访问器，
    该单元无其他文件级数据，且不触碰 `g_pat`/`g_pkg`。
  - 形态：删除文件作用域值定义，由既有 `TypeCheck::type_get()` 内 function-local
    `static struct TypeCheck type_session;` 持有并返回其地址；`type_get()` 名/签名与
    `main.ct`/`TBuilder.type.ct` 调用面不变。未新增 `TypeCheck::get()`，无新类型/字段/
    方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。
  - 数字：`--class a` 0；`--class b` **128 → 127**（baseline 130，ratchet ok）；
    `ns_stateful_types` 24；`--register` rows=127 scan=127 diff=0（删除 `g_type` 行）；
    基线未动。
  - 探针：`tools/typecheck_state_check.py`（9 例自测）+ `test/ast/p209_typecheck_state.sh`
    （红：改前 checker 4 条违规、`--class b` 128、register 仍含 `g_type` 行；
    绿：checker/探针 rc=0；行为夹具 `p122_types_default`、`p78_types`）。
  - seed：两段自举重签（仍 144,499 行，仅 `TypeCheck.c` 与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（1956 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`TypeCheck.type.ct` H3 1 行删除）、
    `p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_type` 行；`oo-type-spec.tsv` TypeCheck 行、
    DDR `TypeCheckRows1.md`、source-audit baseline、p88/backlog/D-117 第三片段同步；
    前一阶段 II 探针 `p209_emitboundary_instance.sh` / `p209_stmtmatch_state.sh` 的
    绝对 `b=128 / rows=128` pin 同步为 `127`（形状断言不变）。

- **2026-12-29 · 第四片：`ast/Arena.type.ct` 的 `static struct Arena g_arena;`**
  - 分支 `issue/sh209-dg09-m`（worktree `.temp/wt-sh209-dg09-m`，基线 `0ce3523e3`，不 push/不 merge）。
  - 候选：`g_arena` 单文件、仅一处内部引用（`Arena::get()` 的 `return &g_arena;`），
    无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；`Arena` 无 trait/vptr 初始化负担
    （旧 ops trait 已移除）；不触碰 `g_pat`/`g_pkg`。
  - 形态：删除文件作用域值定义，由既有 `Arena::get()` 内 function-local
    `static struct Arena arena_session;` 持有并返回其地址；`get()` 名/签名与
    `main.ct`/`ParseUnit.h.ct`/`LirExpect.type.ct`/`TraitSlot.type.ct`/`TBuilder.type.ct`
    的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，无 D-116 形态，
    未改 `--emit-c` 产物集/ABI。
  - 数字：`--class a` 0；`--class b` **127 → 126**（baseline 130，ratchet ok）；
    `ns_stateful_types` 24；`--register` rows=126 scan=126 diff=0（删除 `g_arena` 行）；
    基线未动。
  - 探针：`tools/arena_state_check.py`（9 例自测）+ `test/ast/p209_arena_state.sh`
    （红：改前 checker 4 条违规、`--class b` 127、register rows=126 scan=127 diff=1；
    绿：checker/探针 rc=0；行为夹具 `p129_arena`、`arena_grow`）。
  - seed：两段自举重签（仍 144,499 行，仅 `Arena.c` 与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（1957 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、
    `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`Arena.type.ct` H3 1 行删除）、
    `p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_arena` 行；`oo-type-spec.tsv` Arena 行、DDR
    `ArenaRows1.md`、source-audit baseline、p88/backlog/D-117 第四片段同步；
    `test/audit/ct_audit_all.sh` 的示例私有 struct 全局由 `g_arena` 换为 `g_lexer`；
    前一阶段 II 探针 `p209_emitboundary_instance.sh` / `p209_stmtmatch_state.sh` /
    `p209_typecheck_state.sh` 的绝对 `b=127 / rows=127` pin 同步为 `126`（形状断言不变）。

- **2026-12-29 · 第五片：`lir/LirExpect.type.ct` 的 `static struct LverNs1 g_lver1_state;`**
  - 分支 `issue/sh209-dg09-n`（worktree `.temp/wt-sh209-dg09-n`，基线 `6b94233d2`，不 push/不 merge）。
  - 候选：`g_lver1_state` 单文件、仅一处内部引用（`LverNs1::get()` 的 `return &g_lver1_state;`），
    `LverNs1` 无 trait/vptr 初始化负担，无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；
    同单元 `g_lver2_view` 是范围外的 (b) owner view，明确不迁移。
  - 形态：删除文件作用域值定义，由既有 `LverNs1::get()` 内 function-local
    `static struct LverNs1 lver1_session;` 持有并返回其地址；`get()` 名/签名与
    `Lower.h.ct` 的跨单元调用面不变。未新增 `LverNs1::get()`，无新类型/字段/方法/
    `char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。
  - 数字：`--class a` 0；`--class b` **126 → 125**（baseline 130，ratchet ok）；
    `ns_stateful_types` 24；`--register` rows=125 scan=125 diff=0（删除
    `g_lver1_state` 行，`g_lver2_view` 行 46 → 44）；基线未动。
  - 探针：`tools/lir_expect_state_check.py`（11 例自测）+ `test/ast/p209_lir_expect_state.sh`
    （红：改前 checker 4 条违规、`--class b` 126、register rows=125 scan=126 diff=3；
    绿：checker/探针 rc=0；行为夹具 LIR 校验器正向与 `CT_LIR_FAULT` 负向全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `LirExpect.c` 与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（1958 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、
    `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`LirExpect.type.ct`
    H3 2 → 1）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_lver1_state` 行并校正 `g_lver2_view` 行号；
    `oo-type-spec.tsv` 的 LverNs1 行把持有槽改为 `get()` 内 function-local static；
    DDR `LirExpectRows1.md`、source-audit baseline（H3 2→1）、p88/backlog/D-117 第五片段同步；
    前四片探针的绝对 `b / rows` pin 同步为 `125`（形状断言不变）。

- **2026-12-29 · 第六片：`grammar/StmtDefer.type.ct` 的 `static struct StmtDefer g_stmt_defer;`**
  - 分支 `issue/sh209-dg09-o`（worktree `.temp/wt-sh209-dg09-o`，基线 `f26dbe138`，不 push/不 merge）。
  - 候选：`g_stmt_defer` 单文件、仅一处内部引用（`StmtDeferNs::host()` 的 `return &g_stmt_defer;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `StmtDefer` 带 trait impl。
  - 形态：删除文件作用域值定义，由既有 `StmtDeferNs::host()` 内 function-local `static struct StmtDefer stmt_defer_session;` 持有并返回其地址；`host()` 名/签名/可见性与 `Stmt.h.ct:4411` 的跨单元调用面不变。未新增 `StmtDefer::get()`，无新类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **125 → 124**（baseline 130，ratchet ok）；`ns_stateful_types` **24 → 23**；`--register` rows=124 scan=124 diff=0（删除 `g_stmt_defer` 行）；基线未动。
  - 探针：`tools/stmtdefer_state_check.py`（13 例自测）+ `test/ast/p209_stmtdefer_state.sh`（红：改前 checker 3 条违规、`--class b` 125；绿：checker/探针 rc=0；行为夹具 `p38_probe`、`p40_order_own` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `StmtDefer.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`StmtDefer.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_stmt_defer` 行；`oo-type-spec.tsv` 的 StmtDefer/StmtDeferNs 行改记持有槽；DDR `StmtDeferRows1.md`、source-audit baseline、p88/backlog/D-117 第六片段同步；前五片探针的绝对 `b/rows` pin 同步为 `124`、`ns_stateful_types` pin 同步为 `23`（形状断言不变）。

- **2026-12-29 · 第七片：`grammar/StmtUninit.type.ct` 的 `static struct StmtUninitHost g_stmt_uninit;`**
  - 分支 `issue/sh209-dg09-p`（worktree `.temp/wt-sh209-dg09-p`，基线 `d39e757f1`，不 push/不 merge）。
  - 候选：`g_stmt_uninit` 单文件、仅一处内部引用（`StmtUninitNs::host()` 的 `return &g_stmt_uninit;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `StmtUninitHost` 带 trait impl。
  - 形态：删除文件作用域值定义（含相关注释），由既有 `StmtUninitNs::host()` 内 function-local `static struct StmtUninitHost stmt_uninit_session;` 持有并返回其地址；`host()` 名/签名/可见性与 `Stmt.h.ct:4401` 的跨单元调用面不变。未新增 `StmtUninitHost::get()`，无新类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **124 → 123**（baseline 130，ratchet ok）；`ns_stateful_types` **23 → 22**；`--register` rows=123 scan=123 diff=0（删除 `g_stmt_uninit` 行）；基线未动。
  - 探针：`tools/stmtuninit_state_check.py`（12 例自测）+ `test/ast/p209_stmtuninit_state.sh`（红：改前 checker 3 条违规、`--class b` 124；绿：checker/探针 rc=0；行为夹具 `p70_uninit`、`p70_definite` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `StmtUninit.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`StmtUninit.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_stmt_uninit` 行；`oo-type-spec.tsv` 的 StmtUninitHost/StmtUninitNs 行改记持有槽；DDR `StmtUninitRows1.md`、source-audit baseline、p88/backlog/D-117 第七片段同步；前六片探针的绝对 `b/rows` pin 同步为 `123`、`ns_stateful_types` pin 同步为 `22`（形状断言不变）。

- **2026-12-29 · 第八片：`grammar/StmtControl.type.ct` 的 `static struct StmtControlHost g_stmt_control;`**
  - 分支 `issue/sh209-dg09-q`（worktree `.temp/wt-sh209-dg09-q`，基线 `26e3802d2`，不 push/不 merge）。
  - 候选：`g_stmt_control` 单文件、仅一处内部引用（`StmtControlNs::host()` 的 `return &g_stmt_control;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `StmtControlHost` 带 trait impl。
  - 形态：删除文件作用域值定义（含相关 R3-3 注释），由既有 `StmtControlNs::host()` 内 function-local `static struct StmtControlHost stmt_control_session;` 持有并返回其地址；`host()` 名/签名/可见性与 `Stmt.h.ct:4403` 的跨单元调用面不变。未新增 `StmtControlHost::get()`，无新类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **123 → 122**（baseline 130，ratchet ok）；`ns_stateful_types` **22 → 21**；`--register` rows=122 scan=122 diff=0（删除 `g_stmt_control` 行）；基线未动。
  - 探针：`tools/stmtcontrol_state_check.py`（12 例自测）+ `test/ast/p209_stmtcontrol_state.sh`（红：改前 checker 3 条违规、`--class b` 123；绿：checker/探针 rc=0；行为夹具 `p70_return`、`p38_probe`、`p84_match` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `StmtControl.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`StmtControl.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_stmt_control` 行；`oo-type-spec.tsv` 的 StmtControlHost/StmtControlNs 行改记持有槽；DDR `StmtControlRows1.md`、source-audit baseline、p88/backlog/D-117 第八片段同步；前七片探针的绝对 `b/rows` pin 同步为 `122`、`ns_stateful_types` pin 同步为 `21`（形状断言不变）。


- **2026-12-29 · 第九片：`grammar/StmtLoop.type.ct` 的 `static struct StmtLoopHost g_stmt_loop;`**
  - 分支 `issue/sh209-dg09-r`（worktree `.temp/wt-sh209-dg09-r`，基线 `9f7af445f`，不 push/不 merge）。
  - 候选：`g_stmt_loop` 单文件、仅一处内部引用（`StmtLoopNs::host()` 的 `return &g_stmt_loop;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `StmtLoopHost` 带 trait impl。
  - 形态：删除文件作用域值定义（含相关 R3-3 注释），由既有 `StmtLoopNs::host()` 内 function-local `static struct StmtLoopHost stmt_loop_session;` 持有并返回其地址；`host()` 名/签名/可见性与 `Stmt.h.ct:4407` 的跨单元调用面不变。未新增 `StmtLoopHost::get()`，无新类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **122 → 121**（baseline 130，ratchet ok）；`ns_stateful_types` **21 → 20**；`--register` rows=121 scan=121 diff=0（删除 `g_stmt_loop` 行）；基线未动。
  - 探针：`tools/stmtloop_state_check.py`（13 例自测）+ `test/ast/p209_stmtloop_state.sh`（红：改前 checker 3 条违规、`--class b` 122；绿：checker/探针 rc=0；行为夹具 `92_loop_basic`、`102_loop_range_basic`、`105_loop_range_control`、`132_foreach_array_values`、`p84_match` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `StmtLoop.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`StmtLoop.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_stmt_loop` 行；`oo-type-spec.tsv` 的 StmtLoopHost/StmtLoopNs 行改记持有槽；DDR `StmtLoopRows1.md`、source-audit baseline、p88/backlog/D-117 第九片段同步；前八片探针的绝对 `b/rows` pin 同步为 `121`、`ns_stateful_types` pin 同步为 `20`（形状断言不变）。

- **2026-12-29 · 第十片：`grammar/ExprClosure.type.ct` 的 `static struct ExprClosureHost g_expr_closure;`**
  - 分支 `issue/sh209-dg09-s`（worktree `.temp/wt-sh209-dg09-s`，基线 `9553bb92e`，不 push/不 merge）。
  - 候选：`g_expr_closure` 单文件、仅一处内部引用（`ExprClosureHost::get()` 的 `return &g_expr_closure;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `ExprClosureHost` 带 trait impl。
  - 形态：删除文件作用域值定义（含相关 R3-1 注释），由既有 `ExprClosureHost::get()` 内 function-local `static struct ExprClosureHost expr_closure_session;` 持有并返回其地址；`get()` 名/签名/可见性与 `Expr.h.ct:7939` 的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **121 → 120**（baseline 130，ratchet ok）；`ns_stateful_types` 20（未变）；`--register` rows=120 scan=120 diff=0（删除 `g_expr_closure` 行）；基线未动。
  - 探针：`tools/exprclosure_state_check.py`（12 例自测）+ `test/ast/p209_exprclosure_state.sh`（红：改前 checker 3 条违规、`--class b` 121、register rows=121；绿：checker/探针 rc=0；行为夹具 `70_closure_basic`、`72_closure_escape_return`、`84_closure_capture_rules`、`86_closure_impl_method`、`87_closure_ns_fn`、`145_generic_closure`、`p75_closure`、`p75_closure_neg` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `ExprClosure.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`ExprClosure.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_closure` 行；`oo-type-spec.tsv` 的 ExprClosureHost/ct_ExprClosureNs 行改记持有槽；DDR `ExprCoreRows1XXX.md`、source-audit baseline、p88/backlog/D-117 第十片段同步；前九片探针的绝对 `b/rows` pin 同步为 `120`、`ns_stateful_types` pin 保持 `20`（形状断言不变）。

- **2026-12-29 · 第十一片：`grammar/ExprOptional.type.ct` 的 `static struct ExprOptionalHost g_expr_optional;`**
  - 分支 `issue/sh209-dg09-t`（worktree `.temp/wt-sh209-dg09-t`，基线 `3f4ba26ca`，不 push/不 merge）。
  - 候选：`g_expr_optional` 单文件、仅一处内部引用（`ExprOptionalHost::get()` 的 `return &g_expr_optional;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `ExprOptionalHost` 带 trait impl。
  - 形态：删除文件作用域值定义（含相关 R3-1 注释），由既有 `ExprOptionalHost::get()` 内 function-local `static struct ExprOptionalHost expr_optional_session;` 持有并返回其地址；`get()` 名/签名/可见性与 `Expr.h.ct:7943` 的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **120 → 119**（baseline 130，ratchet ok）；`ns_stateful_types` 20（未变）；`--register` rows=119 scan=119 diff=0（删除 `g_expr_optional` 行）；基线未动。
  - 探针：`tools/exproptional_state_check.py`（13 例自测）+ `test/ast/p209_exproptional_state.sh`（红：改前 checker 3 条违规、`--class b` 120、register rows=120；绿：checker/探针 rc=0；行为夹具 `p53_ptr_field`、`p53_field_ptr`、`p53_map_value`、`p53_map_ptr_sub`、`p53_ptr_sub`、`p53_chain`、`p53_eval_once`、`p53_ternary_dot5` 与 `p53_optional.sh` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `ExprOptional.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`ExprOptional.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_optional` 行；`oo-type-spec.tsv` 的 ExprOptionalHost/ct_ExprOptionalNs 行改记持有槽；DDR `ExprOptionalRows1.md`、source-audit baseline、p88/backlog/D-117 第十一片段同步；前十片探针的绝对 `b/rows` pin 同步为 `119`、`ns_stateful_types` pin 保持 `20`（形状断言不变）。

- **2026-12-29 · 第十二片：`grammar/ExprCallCheck.type.ct` 的 `static struct ExprCallCheck g_expr_call_check;`**
  - 分支 `issue/sh209-dg09-u`（worktree `.temp/wt-sh209-dg09-u`，基线 `7b6925f35`，不 push/不 merge）。
  - 候选：`g_expr_call_check` 单文件、仅一处内部引用（`ExprCallCheck::get()` 的 `return &g_expr_call_check;`），无跨单元公开 ABI、无 `g_pkg`、无 type-cap 新帽；同单元 `ExprCallCheck` 带 trait impl（`impl ExprBinding for ExprCallCheck`）。
  - 形态：删除文件作用域值定义（含相关 R3-1 注释），由既有 `ExprCallCheck::get()` 内 function-local `static struct ExprCallCheck expr_call_check_session;` 持有并返回其地址；`get()` 名/签名/可见性与 `Expr.h.ct:7937` 的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **119 → 118**（baseline 130，ratchet ok）；`ns_stateful_types` 20（未变）；`--register` rows=118 scan=118 diff=0（删除 `g_expr_call_check` 行）；基线未动。
  - 探针：`tools/exprcallcheck_state_check.py`（13 例自测）+ `test/ast/p209_exprcallcheck_state.sh`（红：改前 checker 3 条违规、`--class b` 119、register rows=119；绿：checker/探针 rc=0；行为夹具 `p69_calls`、`p25_static_argtype` 正/负例、`sh60_recv_mut` 正/负例、`p20_type_host_arity` 正/负例全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `ExprCallCheck.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`ExprCallCheck.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_call_check` 行；`oo-type-spec.tsv` 的 ExprCallCheck/ct_ExprCallCheckNs 行改记持有槽；DDR `ExprCoreRows1XX.md`、source-audit baseline、p88/backlog/D-117 第十二片段同步；前十一片探针的绝对 `b/rows` pin 同步为 `118`、`ns_stateful_types` pin 保持 `20`（形状断言不变）。

- **2026-12-29 · 第十三片：`grammar/ExprInstantiate.type.ct` 的 `static struct ExprInstantiateHost g_expr_instantiate;`**
  - 分支 `issue/sh209-dg09-v`（worktree `.temp/wt-sh209-dg09-v`，基线 `6196c8d7f`，不 push/不 merge）。
  - 候选：`g_expr_instantiate` 单文件、仅一处内部引用（`ExprInstantiateHost::get()` 的 `return &g_expr_instantiate;`），无 `g_pkg`、无 type-cap 新帽；同单元 `ExprInstantiateHost` 带**两个** trait impl（`ExprInstantiate` + `ExprInstantiateCallOps`），旧生成 C 带两个 vptr 初始化器。
  - 形态：删除文件作用域值定义（含相关 R3-1 注释），由既有 `ExprInstantiateHost::get()` 内 function-local `static struct ExprInstantiateHost expr_instantiate_session;` 持有并返回其地址；`get()` 名/签名/可见性与 `Expr.h.ct:7935` 的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 的**双** vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二片 `ExprCallCheck`）。
  - 数字：`--class a` 0；`--class b` **118 → 117**（baseline 130，ratchet ok）；`ns_stateful_types` 20（未变）；`--register` rows=117 scan=117 diff=0（删除 `g_expr_instantiate` 行）；基线未动。
  - 探针：`tools/exprinstantiate_state_check.py`（14 例自测）+ `test/ast/p209_exprinstantiate_state.sh`（红：改前 checker 3 条违规、`--class b` 118、register rows=118、探针 6 项失败；绿：checker/探针 rc=0；行为夹具 11 个 `*_generic_*` 目录用例 + `p42_generic`、`p114_generic_order`、`p86_adt_generic` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `ExprInstantiate.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`ExprInstantiate.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_instantiate` 行；`oo-type-spec.tsv` 的 ExprInstantiateHost/ct_ExprInstantiateNs 行改记持有槽；DDR `ExprInstantiateRows1.md`、source-audit baseline、p88/backlog/D-117 第十三片段同步；前十二片探针的绝对 `b/rows` pin 同步为 `117`、`ns_stateful_types` pin 保持 `20`（形状断言不变）。

- **2026-12-29 · 第十四片：`grammar/ExprStaticType.type.ct` 的 `static struct ExprStaticTypeHost g_expr_static_type;`**
  - 分支 `issue/sh209-dg09-w`（worktree `.temp/wt-sh209-dg09-w`，基线 `21d9c4d8b`，不 push/不 merge）。
  - 候选：`g_expr_static_type` 单文件、仅一处内部引用（`ExprStaticTypeNs::host()` 的 `return &g_expr_static_type;`），无 `g_pkg`、无 type-cap 新帽；同单元 `ExprStaticTypeHost` 带**三个** trait impl（`ExprStaticType` 6 + `ExprStaticTypeCtypeOps` 10 + `ExprStaticTypeFnptrOps` 1 = 17 实例方法），旧生成 C 带三个 vptr 初始化器。
  - 形态：删除文件作用域值定义（连同其前置 REF-3c O7.7 注释改写），由既有 `ExprStaticTypeNs::host()` 内 function-local `static struct ExprStaticTypeHost expr_static_type_session;` 持有并返回其地址；`host()` 名/签名/可见性与 `Expr.h.ct:7931` 的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 的**三** vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二/十三片 `ExprCallCheck` / `ExprInstantiateHost`）。
  - 数字：`--class a` 0；`--class b` **117 → 116**（baseline 130，ratchet ok）；`ns_stateful_types` **20 → 19**（`impl ExprStaticTypeNs` 不再引用文件作用域数据）；`--register` rows=116 scan=116 diff=0（删除 `g_expr_static_type` 行）；基线未动。
  - 探针：`tools/exprstatictype_state_check.py`（18 例自测）+ `test/ast/p209_exprstatictype_state.sh`（红：改前 checker 3 条违规、`--class b` 117、register rows=117 且仍含该行；绿：checker/探针 rc=0；行为夹具 `21_fnptr`、`27_fnptr_forms`、`25_fnptr_libfn`、`47_vararg_fnptr`、`196_container_element`、`198_container_iface`、`295_container_cascade`、`326_return_local_container`、`170/171/176_vec_subscript_fnptr*` + `p77_lang7_static_type`、`p69_containers`、`p84_layout` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `ExprStaticType.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿（1967 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`ExprStaticType.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_static_type` 行；`oo-type-spec.tsv` 的 ExprStaticTypeHost/ExprStaticTypeNs 行改记持有槽；DDR `ExprStaticTypeRows1.md`、source-audit baseline、p88/backlog/D-117 第十四片段同步；前十三片探针的绝对 `b/rows` pin 同步为 `116`、`ns_stateful_types` pin 同步为 `19`（形状断言不变）。

- **2026-12-29 · 第十五片：`grammar/ExprSubscript.type.ct` 的 `static struct ExprSubscriptHost g_expr_subscript;`**
  - 分支 `issue/sh209-dg09-x`（worktree `.temp/wt-sh209-dg09-x`，基线 `e8aca17d0`，不 push/不 merge）。
  - 候选：`g_expr_subscript` 单文件、仅一处内部引用（`ExprSubscriptNs::host()` 的 `return &g_expr_subscript;`），无 `g_pkg`、无 type-cap 新帽；同单元 `ExprSubscriptHost` 带**一个** trait impl（`ExprSubscript` 7 实例方法），旧生成 C 带一个 vptr 初始化器（`__grammar_exprsubscript_vptr`）。
  - 形态：删除文件作用域值定义（连同其前置 REF-3c O7.7 注释改写），由既有 `ExprSubscriptNs::host()` 内 function-local `static struct ExprSubscriptHost expr_subscript_session;` 持有并返回其地址；`host()` 名/签名/可见性与 `Expr.h.ct:7941` 的跨单元调用面不变。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 的 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二/十三/十四片 `ExprCallCheck`/`ExprInstantiateHost`/`ExprStaticTypeHost`）。
  - 数字：`--class a` 0；`--class b` **116 → 115**（baseline 130，ratchet ok）；`ns_stateful_types` **19 → 18**（`impl ExprSubscriptNs` 不再引用文件作用域数据）；`--register` rows=115 scan=115 diff=0（删除 `g_expr_subscript` 行）；基线未动。
  - 探针：`tools/exprsubscript_state_check.py`（19 例自测）+ `test/ast/p209_exprsubscript_state.sh`（红：改前 checker 3 条违规、`--class b` 116、register rows=116 且仍含该行；绿：checker/探针 rc=0；行为夹具 `24x_custom_index_read`、`p52_read`、`p52_write`、`p52_generic`、`p52_str_only`、`p52_c_passthrough`、`index_borrow_assign`、`index_borrow_write`、`index_overload_both`、`165`–`169`/`172`/`174`/`177`–`179`/`200`/`201`/`263` 目录用例 + `p52_subscript`、`p72_subscript`、`p79_index`、`i2_index`、`i2_index_syntax`、`i2_index_write`、`p69_containers` 全绿）。
  - 已知不涉：`test/ast/p52_index.sh` 的 `INDEX_LIR / index_borrow_assign` 子例在**改前基线**同样失败（fixture 在临时 cwd 下自带 `struct Buf` 与运行时冲突），非本片引入，故未纳入本片探针的证据集。
  - seed：两段自举重签（144,499 行不变，`ExprSubscript.c` 仍 1120 行，仅该文件与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿（1968 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`ExprSubscript.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_subscript` 行；`oo-type-spec.tsv` 的 ExprSubscriptHost/ExprSubscriptNs 行改记持有槽；DDR `ExprSubscriptRows1.md`、source-audit baseline、p88/backlog/D-117 第十五片段同步；前十四片探针的绝对 `b/rows` pin 同步为 `115`、`ns_stateful_types` pin 同步为 `18`（形状断言不变）。

- **2026-12-29 · 第十六片：`grammar/ExprTypeParse.type.ct` 的 `static struct ExprTypeParseHost g_expr_type_parse;`**
  - 分支 `issue/sh209-dg09-y`（worktree `.temp/wt-sh209-dg09-y`，基线 `ba6690c09`，不 push/不 merge）。
  - 候选：`g_expr_type_parse` 单文件、仅一处内部引用（`ExprTypeParseNs::host()` 的 `return &g_expr_type_parse;`），
    无 `g_pkg`、无 type-cap 新帽；同单元 `ExprTypeParseHost` 带**一个** trait impl（`ExprTypeParse`，7 实例方法），
    `type-cap` pin `row/2/7` 不变。
  - 形态：删除文件作用域值定义（连同前置 REF-3c O7.7 注释改写），由既有 `ExprTypeParseNs::host()` 内
    function-local `static struct ExprTypeParseHost expr_type_parse_session;` 持有并返回其地址；
    `host()` 名/签名/可见性与 `Expr.h.ct:7933` 的跨单元调用面不变。未新增 get()/类型/字段/方法/`char *`/goto，
    无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 的 vptr 初始化走既有 `emit_vptr_stmts` 路径
    （同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十五片）。
  - 范围外保留：同单元 `static const char *g_expr_inst_override = 0;`（REF-3 O5b / R4-4，归 `Expr`）不迁；
    探针 pin 其仍恰好 1 条定义，故该单元 source-audit H3 只从 2 降到 1（不是 0）。
  - 数字：`--class a` 0；`--class b` **115 → 114**（baseline 130，ratchet ok）；`ns_stateful_types` **18 → 17**；
    `--register` rows=114 scan=114 diff=0（删除 `g_expr_type_parse` 行）；基线未动。
  - 探针：`tools/exprtypeparse_state_check.py`（20 例自测）+ `test/ast/p209_exprtypeparse_state.sh` 接 `check-ast`
    （红：改前源码 checker 3 条违规、`--class b` 115、register rows=115 且仍含该行；绿：checker/探针 rc=0；
    行为夹具 `p3_functor`、`21_fnptr`、`25_fnptr_libfn`、`27_fnptr_forms`、`39_builtin_types`、`47_vararg_fnptr`、
    `123`–`128`、`136`、`137`、`294`、`304`、`318_mem2_fnptr`、`p78_types`、`p122_types_default`、`p68_typebuf`、
    `p114_generic_order`、`p77_lang7_static_type` 全绿）。
  - seed：两段自举重签（144,499 行不变，`ExprTypeParse.c` 仍 1591 行，仅该文件与 manifest 变化），
    `check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline
    （`ExprTypeParse.type.ct` H3 2→1）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_type_parse` 行；`oo-type-spec.tsv` 的 ExprTypeParseHost/ExprTypeParseNs
    行改记持有槽；DDR `ExprTypeParseRows1.md`、source-audit baseline、p88/backlog/D-117 第十六片段同步；
    前十五片探针的绝对 `b/rows` pin 同步为 `114`、`ns_stateful_types` pin 同步为 `17`（形状断言不变）。

- **2026-12-29 · 第十七片：`grammar/StmtSwitch.type.ct` 的 `static struct StmtSwitchHost g_stmt_switch;`**
  - 分支 `issue/sh209-dg09-z`（worktree `.temp/wt-sh209-dg09-z`，基线 `8cde4b106`，不 push/不 merge）。
  - 候选：`g_stmt_switch` 单文件、仅两处引用（文件级定义 + `StmtSwitchNs::host()` 的 `return &g_stmt_switch;`），
    无 `g_pkg`、无 type-cap 新帽；同单元 `StmtSwitchHost` 带**一个** trait impl（`StmtSwitch`，8 实例方法），
    `type-cap` pin `row/3/8` 不变；删除后该单元**无任何**文件作用域数据定义。
  - 形态：删除文件作用域值定义（连同其 R3-3 注释），由既有 `StmtSwitchNs::host()` 内
    function-local `static struct StmtSwitchHost stmt_switch_session;` 持有并返回其地址；
    `host()` 名/签名/可见性与 `Stmt.h.ct:4405`（`g_stmt.slices.switch_ = StmtSwitchNs::host();`）的跨单元
    调用面不变，且仍是该命名空间唯一（static）成员。未新增 get()/类型/字段/方法/`char *`/goto，
    无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 的 vptr 初始化走既有 `emit_vptr_stmts` 路径
    （同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十六片）；
    生成 C 的 `__grammar_stmtswitch_vptr` 初始化器随实例进入函数局部 static，
    文件级全局行删除与函数内 static 行新增各 1 行，`StmtSwitch.c` 行数不变。
  - 数字：`--class a` 0；`--class b` **114 → 113**（baseline 130，ratchet ok）；`ns_stateful_types` **17 → 16**；
    `--register` rows=113 scan=113 diff=0（删除 `g_stmt_switch` 行）；基线未动。
  - 探针：`tools/stmtswitch_state_check.py`（24 例自测，含 StmtCore 布局 3 例）+ `test/ast/p209_stmtswitch_state.sh`
    接 `check-ast`（红：改前源码 checker 3 条违规——文件级 `g_stmt_switch`、旧名仍在、`host()` 无 function-local
    static，`--class b` 114、register rows=114 且仍含该行；绿：checker/探针 rc=0；行为夹具 `28_switch`、
    `32_goto`、`41_case_range`、`100_loop_contextual_label`、`77_closure_goto`、`p40_return_case`、
    `p70_switch`、`p70_cfg`、`p38_probe`、`p84_match` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `StmtSwitch.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr（char * 6835 不变）、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`StmtSwitch.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_stmt_switch` 行；`oo-type-spec.tsv` 的 StmtSwitchHost/StmtSwitchNs
    行改记持有槽；DDR `StmtSwitchRows1X.md`、source-audit baseline、p88/backlog/D-117 第十七片段同步；
    前十六片探针的绝对 `b/rows` pin 同步为 `113`、`ns_stateful_types` pin 同步为 `16`（形状断言不变）。

- **2026-12-29 · 第十八片：`build/Cache.type.ct` 的 `static struct Cache g_cache;`**
  - 分支 `issue/sh209-dg09-aa`（worktree `.temp/wt-sh209-dg09-aa`，基线 `64914da32`，不 push/不 merge）。
  - 候选：`g_cache` 单文件、仅两处引用（文件级定义 + `Cache::get()` 的 `return &g_cache;`），
    无 `g_pkg`、无 type-cap 新帽（`Cache` 未出现在 `tools/gates/type-cap-baseline.tsv`）；
    同单元 `Cache` 带**一个** trait impl（`CacheOps`，6 实例方法 digest/key/paths/hit/store/file_digest），
    删除后该单元**无任何**文件作用域数据定义。
  - 形态：删除文件作用域值定义（连同「实例必须在 impl 之后——vptr 初始化器需要 vtable 前向声明」
    注释，其实质移入工厂注释），由既有 `Cache::get()` 内
    function-local `static struct Cache cache_session;` 持有并返回其地址；
    `get()` 名/签名/可见性与 `main.ct:98`（`cache = build::Cache::get();` 后
    `cache->version = CTC_VERSION;`）的跨单元调用面不变，且仍是 `impl Cache` 唯一成员。
    未新增 get()/类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。
    函数局部 static 的 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、
    `StmtMatch.c` 的 `match_host`、第十二至十七片）；生成 C 的 `__build_cacheops_vptr`
    初始化器随实例进入函数局部 static，文件级全局行删除与函数内 static 行新增各 1 行，
    `Cache.c` 仍 262 行。
  - 数字：`--class a` 0；`--class b` **113 → 112**（baseline 130，ratchet ok）；`ns_stateful_types` 16（不变）；
    `--register` rows=112 scan=112 diff=0（删除 `g_cache` 行）；基线未动。
  - 探针：`tools/cache_state_check.py`（21 例自测）+ `test/ast/p209_cache_state.sh`
    接 `check-ast`（红：改前源码 checker 3 条违规——文件级 `g_cache`、旧名仍在、`get()` 无 function-local
    static，`--class b` 113、register rows=112 scan=113 diff=1；绿：checker/探针 rc=0；行为夹具
    `lang53_cache`、`sh183_cache_key_a0`、`cap_text`、`cap_path_real` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `Cache.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr（char * 6835 不变）、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`Cache.type.ct` H3 1→0）、`p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_cache` 行；`oo-type-spec.tsv` 的 Cache 行改记持有槽；
    DDR `CacheRows1.md`、source-audit baseline、p88/backlog/D-117 第十八片段同步；
    前十七片探针的绝对 `b/rows` pin 同步为 `112`、`ns_stateful_types` pin 保持 `16`（形状断言不变）。

- **2026-12-29 · 第十九片：`semantics/Memory.type.ct` 的 `static struct Memory g_memory;`**
  - 分支 `issue/sh209-dg09-ab`（worktree `.temp/wt-sh209-dg09-ab`，基线 `4ddaaa0b4`，不 push/不 merge）。
  - 候选：`g_memory` 单文件、仅两处引用（文件级定义 + `Memory::get()` 的 `return &g_memory;`），
    无 `g_pkg`、无 type-cap 新帽（`Memory` pin `host/7/43`，only-down）；同单元 `Memory`
    带**一个** trait impl（`MemoryOps`，12 实例方法），删除后该单元**无任何**文件作用域数据定义。
  - 形态：删除文件作用域值定义（连同「实例必须在 impl 之后——vptr 初始化器需要 vtable 前向声明」
    注释，其实质移入工厂注释），由既有 `Memory::get()` 内
    function-local `static struct Memory memory_session;` 持有并返回其地址；
    `get()` 名/签名/可见性与 `main.ct:107`（`mem = semantics::Memory::get();`）的跨单元
    调用面不变，且仍是该 `impl Memory` 工厂块唯一成员。未新增 get()/类型/字段/方法/`char *`/goto，
    无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部 static 的 vptr 初始化走既有
    `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、
    第十二至十八片）；生成 C 的 `__semantics_memoryops_vptr` 初始化器随实例进入函数局部
    static，文件级全局行删除与函数内 static 行新增各 1 行，`Memory.c` 仍 838 行。
  - 数字：`--class a` 0；`--class b` **112 → 111**（baseline 130，ratchet ok）；
    `ns_stateful_types` 16（不变）；`--register` rows=111 scan=111 diff=0（删除 `g_memory` 行）；
    基线未动。
  - 探针：`tools/memory_state_check.py`（23 例自测）+ `test/ast/p209_memory_state.sh`
    接 `check-ast`（红：改前源码 checker 3 条违规——文件级 `g_memory`、旧名仍在、`get()` 无
    function-local static，`--class b` 112、register rows=112；绿：checker/探针 rc=0；
    行为夹具 `245_own_factory`、`246_own_null`、`247_own_try`、`248_own_factory_cross`、
    `226_drop_order`、`244_cross_unit_drop`、`63_own_return_field`、`202_borrow_owner_ok`、
    `p40_order_own`、`l56_match_ownership`、`p82_config`、`p70_uninit`、`p70_definite` 全绿）。
  - seed：两段自举重签（144,499 行不变，仅 `Memory.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`Memory.type.ct` H3 1→0）、
    `p88_metrics` 9/9（发射 C 131271 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_memory` 行；`oo-type-spec.tsv` 的 Memory 行改记持有槽
    并校正 verify 配方（`grep -c 'g_memory'` 2 → 0）；DDR `MemoryRows1.md`、source-audit
    baseline、p88/backlog/D-117 第十九片段同步；前十八片探针的绝对 `b/rows` pin 同步为 `111`、
    `ns_stateful_types` pin 保持 `16`（形状断言不变）。

## 2026-12-29 阶段 II 第二十片：`TypeInitRewriteNs` 的 `g_ct_TypeInitRewriteNs` 收进既有 `TypeInitRewriteNs::get()` 的 function-local `static`

`semantics/TypeInitRewrite.type.ct` 的 (b) 文件作用域值定义
`static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;`（原 L47，文件内仅两处引用：
文件级定义 + 既有 `TypeInitRewriteNs::get()` 的 `return &g_ct_TypeInitRewriteNs;`）已删除，
唯一实例改由既有 `TypeInitRewriteNs::get()` 内 function-local
`static struct TypeInitRewriteNs type_init_rewrite_session;` 持有并返回其地址（函数作用域，
按 D-117 口径不计入 (a)/(b)，不新增文件作用域持有槽）。`get()` 名/签名/可见性不变；
未新增 get()/类型/字段/方法/`char *`/goto，不引入 D-116 形态。该单元迁移后自身
(a)/(b) 均为 0，且 `ns_stateful_types` 由 16 降到 15——`impl TypeInitRewriteNs` 不再引用
任何文件作用域数据。

- **候选选择**：`g_ct_TypeInitRewriteNs` 单文件、仅一处内部引用、无 `g_pkg`、无 type-cap
  新帽。`TypeInitRewriteNs` 带**一个** trait impl（`impl ct_TypeInitRewriteOps for
  TypeInitRewriteNs`，单实例方法 `tc_needs_init_rec`），旧生成 C 是文件级 `static` 带
  vptr 静态初始化；函数局部 `static` 的 vptr 初始化走 emitter 既有的 `emit_vptr_stmts`
  路径，已有 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十九片
  先例。不触碰 `g_pkg`、`g_pat`。`tc_needs_init` 仍经
  `struct TypeInitRewriteNs *ns = TypeInitRewriteNs::get();` 再
  `ns->tc_needs_init_rec(self_, type)`；`get` + `tc_needs_init` 仍在同一 impl 块；六块
  `impl TypeInitRewriteNs` 的 7 个 static 成员全部保持。
- **红→绿**：新增 `tools/typeinitrewrite_state_check.py`（24 例自测）+ `test/ast/
  p209_typeinitrewrite_state.sh` 接 `check-ast`；改前（`64021566e` 源码 + 新 checker）
  3 条违规（仍定义 `g_ct_TypeInitRewriteNs`、代码仍含旧名、`get()` 无 function-local
  static），`--class b` 111、register rows=111 且仍含该行；改后 checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **111 → 110**（baseline 130，ratchet ok）；
  `ns_stateful_types` **16 → 15**（baseline 26）；`--register` **rows=110 scan=110 diff=0**
  （删除 `selfhost/ct-ast/semantics/TypeInitRewrite.type.ct:47 g_ct_TypeInitRewriteNs` 行）；
  `dg09-scope-baseline.tsv` 未动。
- **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h` / 144,499 行，`TypeInitRewrite.c`
  仍 648 行，仅该文件与 manifest 变化；生成 C 的 `get()` 内 function-local static 带
  `__semantics_ct_typeinitrewriteops_vptr` 初始化器），两轮逐字节，`check-seed` 两轮逐字节；
  `check-ast` 全绿；g1/g6/g7、libc/charstr ratchet、`oo-gates` 4/4、
  `source_audit_gate.py --ct` 0 over baseline（`TypeInitRewrite.type.ct` H3 1 → 0，H2/H4
  保留，only-down）、`p88_metrics` 9/9（发射 C 131271 不变）；行为夹具 `46_long_init`、
  `68_ns_static_init`、`180_map_brace_init`、`287_trait_array_vptr_init`、
  `288_trait_array_noinit`、`291_adt_kind_rewrite`、`109`–`115`、`117` range-init 全套、
  `lang45_agginit_call`、`p64_no_init_array`、`sh196_typeinit_guards` 全绿。
- **台账**：`oo-global-owners.tsv` 删 `g_ct_TypeInitRewriteNs` 行；`oo-type-spec.tsv` 的
  `TypeInitRewrite` / `TypeInitRewriteNs` 行改记持有槽与 verify 配方
  （`grep -c 'static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;'` = 0）；DDR
  `TypeInitRewriteRows1.md` 追加迁移记录；`source-audit-baseline.tsv` 删除该文件 H3 1 行；
  `p88_metrics.md` 追加 live 校准（数字不变）；阶段 II 卡与 backlog 同步；前十九片探针的
  绝对 `b=111 / rows=111` pin 随 ratchet 同步为 `b=110 / rows=110`，`ns_stateful_types`
  pin 由 `16` 同步为 `15`（形状断言不变）。`types.tsv`、LANG-73 census、
  `oo-cname-abi-baseline` 不涉（无 `.h.ct` 改动、无 kind/字段/方法变化）。
- **残余**：剩余 110 条 (b) 单例存储仍待按定义分片；`g_pkg`（跨单元、非 static、触及 ABI）
  与 `g_pat`（引用面大）仍保留在后续片范围外；`TypeInitRewriteNs` 的 0 字段 / 7 static
  成员与 `TypeInitRewrite` 的 `int unused` 锚点未动，type-spec 目标的 `TypeInitRewrite`
  合并留待另一张卡；`ref3-o0-audit-globals.tsv` / `s7-04-singleton-checklist.md` 是历史
  审计快照（记录迁移前形态），本片不追溯改写。


## 2026-12-29 阶段 II 第二十一片：`OwnRows` 的 `g_own_rows` 收进既有 `OwnRows::own_obj()` 的 function-local `static`

`semantics/OwnershipPlanner.type.ct` 的 (b) 文件作用域值定义
`static struct StrRetain g_own_rows;`（原 L135，文件内仅一处引用：既有
`OwnRows::own_obj()` 中的 `if (!g_own.rows) g_own.rows = &g_own_rows;`）已删除，
唯一实例改由既有 `OwnRows::own_obj()` 内 function-local
`static struct StrRetain own_rows_session;` 持有，赋值改为
`if (!g_own.rows) g_own.rows = &own_rows_session;`。`own_obj()` 名/签名/可见性不变，
`OwnRows::own_state()` 等调用面不变。`StrRetain` 是普通 11 字段记录（无 trait impl /
vptr 初始化负担）；未新增 `get()`/类型/字段/方法/`char *`/goto，不引入 D-116 形态，
未改 `--emit-c` 产物集/ABI。同单元另一条 (b) `static struct OwnPlanner g_own;`
（L271 → L269）**明确保留、本片不动**，探针 pin 其仍存在；`g_pkg`/`g_pat` 未动。

- **标准形态**：按 D-117 形态优先，持有槽由既有 `OwnRows::own_obj()` 内的
  function-local `static` 提供，未采用文件作用域值/句柄替代；`g_own` 仍是该单元
  唯一保留的 (b) 行。
- **红→绿**：新增 `tools/ownrows_state_check.py`（24 例自测）+ `test/ast/p209_ownrows_state.sh`
  接 `check-ast`；改前（`a3eb2d754` 源码 + 新 checker）checker 5 条违规（非 const
  文件级数据为 `g_own`/`g_own_rows`、旧名仍在、`own_obj()` 无 function-local static、
  未以局部 static 播种、局部 static 数为 0），`--class b` 110、register rows=110
  scan=109 diff=3；改后 checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **110 → 109**（baseline 130，ratchet
  ok）；`ns_stateful_types` = **15**（不变；该单元无零字段 `*Ns`，`g_own` 保留）；
  `--register` **rows=109 scan=109 diff=0**（删除
  `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:135 g_own_rows` 行，`g_own`
  行 271 → 269）；`dg09-scope-baseline.tsv` 未动。
- **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h` / 144,499 行，
  `OwnershipPlanner.c` 仍 3596 行，仅该文件与 manifest 变化），`check-seed` 两轮逐字节；
  `check-ast` 全绿（1974 passed / 0 failed / 5 skipped）；g1/g6/g7、libc/charstr ratchet、
  `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（该文件 H3 4 → 3，H4 2 保留）、
  `p88_metrics` 9/9（发射 C 131271 不变）；行为夹具 `245_own_factory`、`246_own_null`、
  `247_own_try`、`248_own_factory_cross`、`226_drop_order`、`244_cross_unit_drop`、
  `63_own_return_field`、`202_borrow_owner_ok`、`p40_order_own`、`l56_match_ownership`、
  `p82_config`、`p70_uninit`、`p70_definite`、`p49_own`、`p71_own` 全绿。
- **台账**：`docs/design/oo-global-owners.tsv` 删 `g_own_rows` 行；`docs/design/oo-type-spec.tsv`
  的 `StrRetain` / `OwnRows` / `OwnPlanner` / `sb_*_row` 行改记 function-local 持有槽；
  DDR `OwnLowerRows1.md`（StrRetain）与 `OwnLowerRows2.md`（OwnRows）追加迁移记录；
  `tools/gates/source-audit-baseline.tsv` 的 H3 4 → 3；`p88_metrics.md` 追加 live 校准；
  前二十片探针的绝对 `b=110 / rows=110 / scan=110` pin 同步为 `109`，
  `ns_stateful_types` pin 保持 `15`（形状断言不变）；`types.tsv`、LANG-73 census、
  `oo-cname-abi-baseline` 不涉（无 `.h.ct`、无 kind/字段/方法变化）。
- **残余**：剩余 109 条 (b) 单例存储待按定义分片；同单元 `g_own`（`OwnPlanner`
  文件作用域值）是下一片目标；`g_pkg`（跨单元、非 static、触及 ABI）与 `g_pat`
  （引用面大）仍在后续片范围外；本片未新增/收敛 type-cap 方法面。


## 2026-12-29 阶段 II 第二十二片：`OwnPlanner` 的 `g_own` 收进既有 `OwnPlanner::get()` 的 function-local `static`

`semantics/OwnershipPlanner.type.ct` 的 (b) 文件作用域值定义
`static struct OwnPlanner g_own;`（原 L269，文件内三处引用：定义、既有
`OwnPlanner::get()` 的 `return &g_own;`、既有 `OwnRows::own_obj()` 的
`if (!g_own.rows) g_own.rows = &own_rows_session;` 与 `return &g_own;`）已删除，
唯一实例改由既有 `OwnPlanner::get()` 内 function-local
`static struct OwnPlanner own_planner_session;` 持有并返回其地址；`get()` 名/签名/
可见性（`pub static`）不变。`OwnRows::own_obj()` 改为经 `OwnPlanner::get()` 取实例：
`struct OwnPlanner *o = OwnPlanner::get(); if (!o->rows) o->rows = &own_rows_session;
return o;`，第二十一片的 function-local `static struct StrRetain own_rows_session;`
原样保留。未新增 `get()`/类型/字段/方法/`char *`/goto，无 D-116 形态，未改
`--emit-c` 产物集/ABI。`OwnPlanner` 带 `impl OwnRec for OwnPlanner`（7 个实例方法），
函数局部 static 的 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的
`entry`、`StmtMatch.c` 的 `match_host`、第十二至二十片先例）。该单元迁移后自身
没有可变文件作用域数据定义（仅剩两张 const 表），不再出现在 (b) 登记表中。

- **红→绿**：新增 `tools/ownplanner_state_check.py`（25 例自测）+
  `test/ast/p209_ownplanner_state.sh` 接 `check-ast`；同步更新第二十一片的
  `tools/ownrows_state_check.py`（30 例自测，原 24 例；把「g_own 仍存在」的形状断言
  改为「g_own 已收进 OwnPlanner::get()」并保留 own_rows_session 断言）与
  `test/ast/p209_ownrows_state.sh`。改前（`cf8301033` 源码 + 新 checker）两个 checker
  各 8 条违规（非 const 文件级数据为 `['g_own']`、旧名仍在、`get()` 无 function-local
  static、未返回局部 static 地址、`get()` 局部 static 数为 0、`own_obj()` 未经
  `OwnPlanner::get()`、未以其局部 static 播种、未返回 planner），`--class b` 109、
  register rows=109 scan=109 diff=0；改后 checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **109 → 108**（baseline 130，ratchet
  ok）；`ns_stateful_types` = **15**（不变；该单元无零字段 `*Ns`）；`--register`
  **rows=108 scan=108 diff=0**（删除 `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:269
  g_own` 行）；`dg09-scope-baseline.tsv` 未动。
- **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h`，144,499 → **144,500** 行；
  `OwnershipPlanner.c` 3596 → 3597 行，仅该文件与 manifest 变化），`check-seed` 两轮
  逐字节；`check-ast` 全绿（1975 passed / 0 failed / 5 skipped）；g1/g6/g7、
  libc/charstr ratchet、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline
  （该文件 H3 3 → 2，H4 2 保留；余下两条 H3 是 const 表）、`p88_metrics` 9/9
  （发射 C **131271 → 131272**，`OwnershipPlanner.c` 净 +1 行）；行为夹具
  `245_own_factory`、`246_own_null`、`247_own_try`、`248_own_factory_cross`、
  `226_drop_order`、`244_cross_unit_drop`、`63_own_return_field`、
  `202_borrow_owner_ok`、`p40_order_own`、`l56_match_ownership`、`p82_config`、
  `p70_uninit`、`p70_definite`、`p49_own`、`p71_own` 全绿。
- **台账**：`docs/design/oo-type-spec.tsv` 的 `OwnPlanner` / `OwnRows` / `StrRetain` /
  `sb_*_row` 及同单元消费方行改记持有槽；DDR `OwnLowerRows2.md` 追加迁移记录、
  `OwnLowerRows1.md` 追加第二十二片说明；`tools/gates/source-audit-baseline.tsv` 的
  H3 3 → 2；`p88_metrics.md` 追加 live 校准（131272）；前二十一片探针的绝对
  `b=109 / rows=109 / scan=109` pin 同步为 `108`，`ns_stateful_types` pin 保持 `15`
  （形状断言不变）；`oo-global-owners.tsv` 本单元本来就没有 `g_own` 行（只有
  `g_own_rows` 行已于第二十一片删除），故无需再删行。`types.tsv`、LANG-73 census、
  `oo-cname-abi-baseline` 不涉（无 `.h.ct`、无 kind/字段/方法变化）。
- **残余**：剩余 108 条 (b) 单例存储待按定义分片；`g_pkg`（跨单元、非 static、触及
  ABI）与 `g_pat`（引用面大）仍保留在后续片范围外；`OwnPlanner::get()` 的 function-local
  static 新增了 1 行发射 C，seed 相应 +1 行；`OwnPlanner` 的 4 字段 / 9 实例方法未动，
  type-cap 未涉。

- **2026-12-29 · 第二十三片（并行）：`build/UnitGraph.type.ct` 的 `static struct UnitGraphNsRec g_ct_UnitGraphNsRec;`**
  - 分支 `issue/sh209-dg09-af`（worktree `.temp/wt-sh209-dg09-af`，基线 `701f72076`，不 push/不 merge）。
  - 候选：`g_ct_UnitGraphNsRec` 单文件、仅两处引用（文件级定义 + 既有 `UnitGraphNsRec::get()`
    的 `return &g_ct_UnitGraphNsRec;`），无跨单元公开 ABI（`get()` 仅该单元
    `unitgraph_cache_order` 调用）、无 `g_pkg`/`g_pat`、无 type-cap 新帽。
  - 形态：删除文件作用域值定义，由既有 `UnitGraphNsRec::get()` 内 function-local
    `static struct UnitGraphNsRec unit_graph_ns_rec_session;` 持有并返回其地址；
    `get()` 名/签名/可见性不变，`impl UnitGraphNsRec` 仍只有 `get()`。未新增 `get()`/
    类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI；
    `UnitGraph` 的 2 个 static 查询与 2 个字段、`ct_UnitGraphNsRecOps` 的唯一实例方法
    保持。函数局部 static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同
    `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **109 → 108**（单独片；合并后 **108 → 107**，baseline 130，ratchet ok）；
    `ns_stateful_types` = **15**（不变；类型名以 `NsRec` 结尾）；`--register`
    rows=108 scan=108 diff=0（单独片；合并后 rows=107 scan=107 diff=0）（删除 `g_ct_UnitGraphNsRec` 行）；基线未动。
  - 探针：`tools/unitgraph_state_check.py`（24 例自测）+ `test/ast/p209_unitgraph_state.sh`
    （红：改前 checker 3 条违规、`--class b` 109、register rows=109；绿：checker/探针 rc=0；
    行为夹具 `p69_unitgraph`、`lang53_cache`、`sh183_cache_key_a0`、`cap_text`、
    `cap_path_real`）。
  - seed：两段自举重签（合并后仍 **144,500 行**，仅 `UnitGraph.c` 与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（1975 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、
    `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`UnitGraph.type.ct`
    H3 1 → 0，H4 1 保留）、`p88_metrics` 9/9（合并后发射 C **131272 不变**）。
  - 台账：`oo-global-owners.tsv` 删 `g_ct_UnitGraphNsRec` 行；`oo-type-spec.tsv` 的
    `UnitGraph`/`UnitGraphNsRec` 行、DDR `UnitGraphRows1.md`、source-audit baseline、
    p88/backlog/D-117 第二十三片段同步；前二十一片探针的绝对 `b/rows/scan` pin 同步为
    `108`（合并后由 lead 统一为 `107`）、`ns_stateful_types` pin 保持 `15`（形状断言不变）。
- **2026-12-29 · 第二十四片：`lex/Lexer.type.ct` 的 `static struct Lexer g_lexer;`**
  - 分支 `issue/sh209-dg09-ag`（worktree `.temp/wt-sh209-dg09-ag`，基线 `659e1bbaa`，不 push/不 merge）。
  - 候选：`g_lexer` 单文件、仅两处引用（文件级定义 + 既有 `Lexer::get()` 的
    `return &g_lexer;`），无跨单元公开 ABI（`get()` 由 `main.ct` 与
    `ParseUnit.h.ct` 调用，名/签名不变）、无 `g_pkg`/`g_pat`、无 type-cap 新帽。
  - 形态：删除文件作用域值定义（含 vptr 顺序注释），由既有 `Lexer::get()` 内
    function-local `static struct Lexer lexer_session;` 持有并返回其地址；
    `get()` 名/签名/可见性不变。未新增 `get()`/类型/字段/方法/`char *`/goto，
    无 D-116 形态，未改 `--emit-c` 产物集/ABI；`impl Lexer` 的 10 个实例方法与唯一
    static `get()`、`impl LexOps for Lexer` 的 5 个实例方法、`impl LexerNs` 的
    `num_accumulate`、6 个类型布局保持。函数局部 static 带 `LexOps` vptr 初始化走既有
    `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **107 → 106**（baseline 130，ratchet ok）；
    `ns_stateful_types` = **15**（不变）；`--register` rows=106 scan=106 diff=0
    （删除 `g_lexer` 行）；基线未动。
  - 探针：`tools/lexer_state_check.py`（24 例自测）+ `test/ast/p209_lexer_state.sh`
    （红：改前 checker 3 条违规、`--class b` 107、register rows=106 scan=107 diff=1；
    绿：checker/探针 rc=0；行为夹具 `p86_tokens`、`p86_capi`、`p86_docs`、
    `lang8_float_dot`）。
  - seed：两段自举重签（仍 **144,500 行**，仅 `Lexer.c` 与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（1977 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、
    `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`Lexer.type.ct` H3 1 → 0）、
    `p88_metrics` 9/9（发射 C **131272 不变**）。
  - 台账：`oo-global-owners.tsv` 删 `g_lexer` 行；`oo-type-spec.tsv` 的 `Lexer` 行改记
    既有 `get()` 内 function-local 持有槽；DDR `BuildPkgRows1.md`、source-audit baseline、
    `docs/design/p86_metrics.md`（Lexer 642 → 637）、p88/backlog/D-117 第二十四片段同步；
    `test/audit/ct_audit_all.sh` 的示例私有 struct 全局由 `g_lexer` 换为 `g_pat`；
    前二十三片探针的绝对 `b/rows/scan` pin 同步为 `106`，`ns_stateful_types` pin 保持
    `15`（形状断言不变）。

- **2026-12-29 · 第二十五片（并行）：`grammar/ExprAdtCtor.h.ct` 的 `static struct ExprAdtCtor g_expr_adt_ctor;`**
  - 分支 `issue/sh209-dg09-ah`（worktree `.temp/wt-sh209-dg09-ah`，基线 `659e1bbaa`，不 push/不 merge）。
  - 候选：`g_expr_adt_ctor` 单文件、仅两处引用（文件级定义 + 既有 `ExprAdtCtor::get()` 的
    `return &g_expr_adt_ctor;`），无跨单元公开 ABI 变更（`get()` 仍被 `Expr.h.ct:7945` 调用）、
    无 `g_pkg`/`g_pat`、无 type-cap 新帽（`ExprAdtCtor` pin `host/1/5`）。
  - 形态：删除文件作用域值定义（含 R3-1 注释），由既有 `ExprAdtCtor::get()` 内 function-local
    `static struct ExprAdtCtor expr_adt_ctor_session;` 持有并返回其地址；`get()` 名/签名/
    可见性与跨单元调用面不变，仍是 `impl ExprAdtCtor` 唯一成员。未新增 `get()`/类型/字段/
    方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。`ExprAdtCtor` 的 1 字段
    `e`（ExprCore.type.ct）与 `impl ExprNew for ExprAdtCtor` 的 5 个实例方法保持；函数局部
    static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、
    `StmtMatch.c` 的 `match_host`）。
  - 数字：`--class a` 0；`--class b` **107 → 106**（baseline 130，ratchet ok；与并行 Lexer
    片合并后为 106 → 105）；`ns_stateful_types` **15**（不变）；`--register`
    rows=106 scan=106 diff=0（合并后 105）（删除 `g_expr_adt_ctor` 行）；基线未动。
  - 探针：`tools/expradtctor_state_check.py`（23 例自测）+
    `test/ast/p209_expradtctor_state.sh` 接 `check-ast`（红：改前 checker 3 条违规、
    `--class b` 107、register rows=107；绿：checker/探针 rc=0；行为夹具 `p84_syntax`、
    `p84_docs`、`p86_adt_generic`、`lang55_adt_export_link`、`cap_adt`、`p3_functor`）。
  - seed：两段自举重签（仍 **144,500 行**，仅 `ExprAdtCtor.c` 与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（1977 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`ExprAdtCtor.h.ct` H3 1 → 0，H7 保留）、
    `p88_metrics` 9/9（发射 C 131272 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_expr_adt_ctor` 行；`oo-type-spec.tsv` 的 `ExprAdtCtor`
    行、DDR `ExprCoreRows1.md`、source-audit baseline、p88/backlog/D-117 第二十五片段同步；
    `lang73-census.tsv` 的该 `.h.ct` 行数 529 → 525；前二十三片探针的绝对 `b/rows/scan` pin
    同步为 106、`ns_stateful_types` pin 保持 15（形状断言不变）。


- **2026-12-29 · 第二十六片：`grammar/ParseSupport.h.ct` 的 `static struct ParseSupport g_support;`**
  - 分支 `issue/sh209-dg09-ai`（worktree `.temp/wt-sh209-dg09-ai`，基线 `174dd8dc1`，不 push/不 merge）。
  - 候选：`g_support` 单文件、仅两处引用（文件级定义 + 既有 `ParseSupport::get()` 的
    `return &g_support;`），无 `g_pkg`/`g_pat`、无 type-cap 新帽；同单元 `g_sem` 与
    `g_unit_path` 属于范围外数据，保留本片不动；`ParseSupport` 大类型：3 字段
    （wire/diag/flags）+ 82 实例方法（77 个固有 `ps_*` + 5 个 `SupportOps` trait 方法）。
  - 形态：删除文件作用域值定义，由既有 `ParseSupport::get()` 内 function-local
    `static struct ParseSupport parse_support_session;` 持有并返回其地址；`get()` 名/签名/
    可见性与 `Parser.h.ct:7101`、`ParseUnit.h.ct:268` 的跨单元调用面不变。未新增 `get()`/
    类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。函数局部
    static 带 vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、
    `StmtMatch.c` 的 `match_host`、第十二至二十五片）。
  - 数字：`--class a` 0；`--class b` **105 → 104**（baseline 130，ratchet ok）；
    `ns_stateful_types` = **15**（不变）；`--register` rows=104 scan=104 diff=0
    （删除 `g_support` 行）；基线未动。
  - 探针：`tools/parsesupport_state_check.py`（24 例自测）+ `test/ast/p209_parsesupport_state.sh`
    接 `check-ast`（红：改前 checker 3 条违规、`--class b` 105、register rows=105 scan=104
    diff=1；绿：checker/探针 rc=0；parser 行为夹具 `p38_probe`、`p84_syntax`、`p86_tokens`、
    `p69_calls`、`p70_switch`、`p25_static_argtype`、`p20_type_host_arity`、
    `p122_types_default`、`p86_docs` 全绿）。
  - seed：两段自举重签（`ParseSupport.c` 行数不变，仅该文件与 manifest 变化），`check-seed`
    两轮逐字节。
  - 门禁：`check-ast` 全绿（约 1979 passed）、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`ParseSupport.h.ct` H3 3 → 2）、
    `p88_metrics` 9/9（发射 C 131272 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_support` 行；`oo-type-spec.tsv` 的 `ParseSupport` 行、
    DDR `StdTableRows1.md`、source-audit baseline、p88/backlog/D-117 第二十六片段同步；
    `lang73-census.tsv` 的该 `.h.ct` 行数 2453 → 2452；前二十五片探针的绝对 `b/rows/scan`
    pin 同步为 `104`、`ns_stateful_types` pin 保持 `15`（形状断言不变）。
- **2026-12-29 · 第二十七片（并行）：`pkg/PkgStore.type.ct` 的 `static struct PkgShaNsRec g_ct_PkgShaNsRec;`**
  - 分支 `issue/sh209-dg09-aj`（worktree `.temp/wt-sh209-dg09-aj`，基线 `174dd8dc1`，不 push/不 merge）。
  - 候选：`g_ct_PkgShaNsRec` 单文件、仅两处引用（文件级定义 + 既有 `PkgShaNsRec::get()` 的
    `return &g_ct_PkgShaNsRec;`），无跨单元公开 ABI 变更（`get()` 由同单元 `PkgShaNs::sha_collect`
    调用），无 `g_pkg`/`g_pat`、无 type-cap 新帽；同单元另一条 (b) `g_ct_PkgStoreNsRec`
    （原 L611）属下一片，明确保留。
  - 形态：删除文件作用域值定义，由既有 `PkgShaNsRec::get()` 内 function-local
    `static struct PkgShaNsRec pkg_sha_ns_rec_session;` 持有并返回其地址；`get()` 名/签名/
    可见性与调用面不变。未新增 get()/类型/字段/方法/`char *`/goto，无 D-116 形态，
    未改 `--emit-c` 产物集/ABI。`PkgShaNsRec` 带 `use ct_PkgShaNsRecOps` 与
    `impl ct_PkgShaNsRecOps for PkgShaNsRec`（唯一实例方法 `sha_collect_rec`）；其 7 个
    类型布局、0 字段、`impl PkgShaNsRec` 的既有 static inline `ror32` + `get()` 保持；
    函数局部 static 的 trait vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c`
    的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十五片）。
  - 数字：`--class a` 0；`--class b` **105 → 104**（单独片；合并后 **104 → 103**，baseline 130，ratchet ok）；
    `ns_stateful_types` **15**（不变）；`--register` rows=103 scan=103 diff=0（合并后 103）（删除
    `g_ct_PkgShaNsRec` 行，`g_ct_PkgStoreNsRec` 行随删行 611 → 610）；基线未动。
  - 探针：`tools/pkgsha_state_check.py`（27 例自测）+ `test/ast/p209_pkgsha_state.sh` 接
    `check-ast`（红：改前源码 checker 3 条违规、`--class b` 105、register rows=104
    scan=105 diff=3；绿：checker/探针 rc=0；行为夹具 `pkg31_sha_collect_store`、
    `pkg31_deep_path`、`pkg32_long_dep`、`pkg33_long_store`、`p192_ct_ror`、
    `p209_free_ladder_sha` 及 `test/pkg/run.sh` 全绿）。
  - seed：两段自举重签（仍 **144,500 行**，仅 `PkgStore.c` 与 manifest 变化，`PkgStore.c`
    仍 923 行），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿（1979 passed / 0 failed / 5 skipped）、g1/g6/g7、libc/charstr、
    `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`PkgStore.type.ct`
    H3 4 → 3，H2/H5 保留）、`p88_metrics` 9/9（发射 C 131272 不变）。
  - 台账：`oo-global-owners.tsv` 删 `g_ct_PkgShaNsRec` 行；`oo-type-spec.tsv` 的
    `PkgShaNsRec` 行改记持有槽；DDR `BuildPkgRows6.md`、source-audit baseline、p88/backlog/
    D-117 第二十七片段同步；前二十五片探针的绝对 `b/rows/scan` pin 同步为 `104`、
    `ns_stateful_types` pin 保持 `15`（形状断言不变）。与并行第二十六片（`g_support`）
    合并后由 lead 统一为 103。
## 2026-12-29 阶段 II 第二十八片（并行）：`PkgStoreNsRec` 的 `g_ct_PkgStoreNsRec` 收进既有 `get()` 的 function-local `static`

`pkg/PkgStore.type.ct` 的 (b) 文件作用域值定义 `static struct PkgStoreNsRec g_ct_PkgStoreNsRec;`
（原 L610，文件内仅两处引用——文件级定义 + 既有 `PkgStoreNsRec::get()` 的
`return &g_ct_PkgStoreNsRec;`）已删除，唯一实例改由既有 `PkgStoreNsRec::get()` 内 function-local
`static struct PkgStoreNsRec pkg_store_ns_rec_session;` 持有并返回其地址（函数作用域，按 D-117 口径
不计入 (a)/(b)，不新增文件作用域持有槽）。`get()` 名/签名/可见性（`pub static struct
PkgStoreNsRec *`）与该单元 `PkgStoreNs::pkgo_copy_tree` 的 `struct PkgStoreNsRec *ns =
PkgStoreNsRec::get();` 调用面不变。未新增 get()/类型/字段/方法/`char *`/goto，无 D-116 形态，
未改 `--emit-c` 产物集/ABI。

`PkgStoreNsRec` 的 7 个类型布局（`PkgShaNs`/`PkgShaNsRec`/`PkgStore`/`PkgStoreNs`/
`PkgStoreNsRec`/`Sha256`/`ShaPaths`）保持：0 字段、`use ct_PkgStoreNsRecOps;`、`impl
PkgStoreNsRec` 沿用既有 static helper `pkgo_copy_tree_done` 与 `get()`、`impl
ct_PkgStoreNsRecOps for PkgStoreNsRec` 的唯一实例方法 `pkgo_copy_tree_rec` 与 trait 的 1 个
原型保持。上一片 `g_ct_PkgShaNsRec` 的 function-local 迁移未动；本单元迁移后没有可变文件作用域
数据定义，只剩两条 const 表 `g_hexd`/`g_sha_k`；`g_pkg`/`g_pat` 未动。函数局部 static 的 trait
vptr 初始化走既有 `emit_vptr_stmts` 路径（同 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的
`match_host` 及第十二至二十七片）。

- **红→绿**：新增 `tools/pkgstorenrec_state_check.py`（28 例自测）+ `test/ast/p209_pkgstorenrec_state.sh`
  接 `check-ast`；同步更新上一片 `tools/pkgsha_state_check.py`（27 例自测）与
  `test/ast/p209_pkgsha_state.sh` 以固定「本单元已无 (b)」的最终形态。改前源码 + 新 checker：
  checker 3 条违规（仍定义 `g_ct_PkgStoreNsRec`、代码仍含旧名、`get()` 无 function-local static）、
  `--class b` 103、`--register` rows=103 scan=103 diff=0；改后 checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **103 → 102**（baseline 130 不动，ratchet ok）；
  `ns_stateful_types` = **15**（不变；类型名以 `NsRec` 结尾，该单元从未计入）；`--register`
  **rows=102 scan=102 diff=0**（删除 `selfhost/ct-ast/pkg/PkgStore.type.ct:610
  g_ct_PkgStoreNsRec` 行，该文件寄存器行数归零）；`dg09-scope-baseline.tsv` 未动。
- **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h` / 144,500 行，仅 `PkgStore.c` 与
  manifest 变化；生成 C 的 `get()` 内 function-local static 带
  `__pkg_ct_pkgstorenrecops_vptr` 初始化器），`check-seed` 两轮逐字节；`check-ast` 全绿；
  g1/g6/g7、libc/charstr ratchet、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline
  （`PkgStore.type.ct` H3 **3 → 2**，H2 1 / H5 3 保留，only-down）、`p88_metrics` 9/9（发射 C
  131272 不变）；行为夹具 `pkg31_sha_collect_store`、`pkg31_deep_path`、`pkg32_long_dep`、
  `pkg33_long_store`、`pkg17_thirdparty`、`pkg18_index_refresh`、`test/pkg/run.sh` 全绿。
- **台账**：`oo-global-owners.tsv` 删 `g_ct_PkgStoreNsRec` 行；`oo-type-spec.tsv` 的
  `PkgStoreNsRec` 行改记既有 `get()` 内 function-local 持有槽与 verify 配方，`PkgShaNsRec` 行
  同步「两实例均 function-local、单元无可变文件作用域数据」；DDR `BuildPkgRows6.md` 更新并
  追加第二十八片段；`tools/gates/source-audit-baseline.tsv` 该文件 H3 3 → 2；`p88_metrics.md`
  追加 live 校准（131272 不变）；阶段 II 卡与 backlog 同步；前二十七片探针的绝对
  `b/rows/scan` pin 同步为 102，`ns_stateful_types` pin 保持 15（形状断言不变）。
  `types.tsv`、LANG-73 census、`oo-cname-abi-baseline` 不涉（无 `.h.ct`、无 kind/字段/方法变化）。
- **残余**：本分支剩余 102 条 (b) 单例存储（与并行第二十九片合并后由 lead 统一为 101）；
  `g_pkg`（跨单元、非 static、触及 ABI）与 `g_pat`（引用面大）仍在后续片范围外；
  `PkgStoreNsRec` 的 0 字段 / `pkgo_copy_tree_done`+`get()` 两个 static / 1 个
  `ct_PkgStoreNsRecOps` 实例方法 / `get()` 未动，type-cap 未涉。
- **2026-12-29 · 第二十九片（并行）：`tir/TModule.type.ct` 的 `static struct TModule g_tir;`**
  - 分支 `issue/sh209-dg09-al`（worktree `.temp/wt-sh209-dg09-al`，基线 `718024687`，不 push/不 merge）。
  - 候选：`g_tir` 单文件、仅两处引用（文件级定义 + 既有 `TModule::get()` 的
    `return &g_tir;`），无跨单元公开 ABI 变更（`get()` 的四处调用
    `TBuilder.type.ct:2441`、`LirExpect.type.ct:152`、`Lower.h.ct:930/1035` 不变），
    无 `g_pkg`/`g_pat`、无 type-cap 新帽；`TModule` 在本单元无 trait impl。
  - 形态：删除文件作用域值定义与旧注释，由既有 `TModule::get()` 内 function-local
    `static struct TModule t_module_session;` 持有并返回其地址；`get()` 名/签名/
    可见性与跨单元调用面不变。该单元迁移后没有任何文件作用域数据定义，8 个
    `impl TModule` 块的 5 static + 89 instance 成员（含 6 个 const view 与
    `graph_has_cycle`）与 `TModuleTypes.type.ct` 的 6 字段布局保持。未新增
    `get()`/类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI。
  - 数字：`--class a` 0；`--class b` **103 → 102**（单独片；与第二十八片合并后 **102 → 101**，baseline 130，ratchet ok）；
    `ns_stateful_types` = **15**（不变）；`--register` rows=101 scan=101 diff=0（合并后 101）
    （删除 `g_tir` 行）；基线未动。
  - 探针：`tools/tmodule_state_check.py`（23 例自测）+ `test/ast/p209_tmodule_state.sh`
    接 `check-ast`（红：改前 checker 4 条违规、`--class b` 103、register rows=103；
    绿：checker/探针 rc=0；行为夹具 `p88_emit`、`p209_lir_expect_state`、
    `p209_lir_deps` 全绿）。
  - seed：两段自举重签（仍 **144,500 行**，仅 `TModule.c` 与 manifest 变化，
    `TModule.c` 仍 1653 行；无 vptr 初始化器），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`TModule.type.ct` H3 1 → 0）、
    `p88_metrics` 9/9（发射 C 131272 不变）、完整 `test/ir/run.sh` 全绿。
  - 台账：`oo-global-owners.tsv` 删 `g_tir` 行；`oo-type-spec.tsv` 的 `TModule` 行、
    DDR `TModule.md`、source-audit baseline、p88/backlog/D-117 第二十九片段同步；
    前二十七片探针的绝对 `b/rows/scan` pin 同步为 `102`、`ns_stateful_types` pin
    保持 `15`（形状断言不变）。与并行第二十八片（`g_ct_PkgStoreNsRec`）合并后由
    lead 统一为 101，本分支自洽（b=102、rows=102）。

- **2026-12-29 · 第三十片（并行）：`tir/TBuilder.type.ct` 的 `static struct TirEntry g_tirentry;`**
  - 分支 `issue/sh209-dg09-an`（worktree `.temp/wt-sh209-dg09-an`，基线 `11e180c50`，不 push/不 merge）。
  - 候选：`g_tirentry` 单文件、仅两处引用（文件级定义 + 既有 `TirEntry::get()` 的
    `return &g_tirentry;`），无跨单元公开 ABI、无 `g_pkg`/`g_pat`、无 type-cap 新帽；
    同单元另一条 (b) `g_tb`（L3034）保留、本片不动。
  - 形态：删除文件作用域值定义，由既有 `TirEntry::get()` 内 function-local
    `static struct TirEntry tirentry_session;` 持有，设置 `.tb = &g_tb` 并返回其地址；
    `get()` 名/签名/可见性与 `Lower.h.ct:950/1048`、`LowerEntry.type.ct:167`、
    `Driver.h.ct:1445` 的调用面不变。未新增 `get()`/类型/字段/方法/`char *`/goto，
    无 D-116 形态，未改 `--emit-c` 产物集/ABI。
  - 数字：`--class a` 0；`--class b` **101 → 100**（baseline 130，ratchet ok）；
    `ns_stateful_types` 15（未变）；`--register` rows=100 scan=100 diff=0（删除
    `g_tirentry` 行，`g_tb` 行保留）；基线未动。
  - 探针：`tools/tirentry_state_check.py`（31 例自测）+ `test/ast/p209_tirentry_state.sh`
    接 `check-ast`（红：改前 checker 6 条违规、`--class b` 101、register rows=101；
    绿：checker/探针 rc=0；行为夹具 `p88_emit`、`p209_lir_expect_state`、
    `test/ir/run.sh` 的 `CT_IR_SELFHOST=0` 段全绿）。
  - seed：两段自举重签（仍 **144,500 行**，仅 `TBuilder.c` 与 manifest 变化，
    `TBuilder.c` 行数不变，无 vptr 初始化器），`check-seed` 两轮逐字节。
  - 门禁：`check-ast` 全绿（1983 passed）、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`TBuilder.type.ct` H3 2 → 1）、
    `p88_metrics` 9/9（发射 C 131272 不变）、完整 `test/ir/run.sh` 全绿。
  - 台账：`oo-global-owners.tsv` 删 `g_tirentry` 行；`oo-type-spec.tsv` 的 `TirEntry`/`TBuilder`
    行、DDR `BuildPkgRows7.md`、source-audit baseline、p88/backlog/D-117 第三十片段同步；
    前二十九片探针的绝对 `b/rows/scan` pin 同步为 `100`、`ns_stateful_types` pin 保持 `15`
    （形状断言不变）。与并行第三十一片（`g_ti`）合并后由 lead 统一为 99，本分支自洽
    （b=100、rows=100）。
## 2026-12-29 阶段 II 第三十片：`TypeInferHost` 的 `g_ti` 收进既有 `of()` 的 function-local `static`

`semantics/TypeInfer.type.ct` 的 (b) 文件作用域值定义 `static struct TypeInferHost g_ti;`
（原 L107，文件内仅两处引用：文件级定义 + 既有 `TypeInferHost::of(struct TypeCheck *tc)`
的 `g_ti.ty = tc;` 与 `return &g_ti;`）已删除，唯一实例改由既有 `TypeInferHost::of()`
内 function-local `static struct TypeInferHost type_infer_session;` 持有并返回其地址
（函数作用域，按 D-117 口径不计入 (a)/(b)，不新增文件作用域持有槽）。`of()` 每次调用
仍执行 `type_infer_session.ty = tc;`，保持原先 `g_ti` 的同一对象随每次 tc 更新 `.ty`
的语义，不是只在首次初始化更新。`of()` 名/签名/可见性与 8 个 `TypeInferQuery` 入口的
`TypeInferHost::of(h)` 调用面不变。未新增 get()/类型/字段/方法/`char *`/goto，无 D-116
形态，未改 `--emit-c` 产物集/ABI；`TypeInferHost` 的 1 字段 `ty`、`use TypeInferRec;`
与 `impl TypeInferRec for TypeInferHost` 的 8 个实例方法全部保持；该单元迁移后没有任何
文件作用域数据定义；`g_pkg`/`g_pat` 未动。

- **红→绿**：新增 `tools/typeinfer_state_check.py`（31 例自测）+ `test/ast/
  p209_typeinfer_state.sh` 接 `check-ast`；改前源码 + 新 checker 3 条违规（仍定义
  `g_ti`、代码仍含旧名、`of()` 无 function-local static）、`--class b` 101、register
  rows=101 scan=101 diff=0；改后 checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **101 → 100**（baseline 130 不动，ratchet ok）；
  `ns_stateful_types` = **15**（不变）；`--register` **rows=99 scan=99 diff=0**（合并后；单独片 100）（删除
  `selfhost/ct-ast/semantics/TypeInfer.type.ct:107 g_ti` 行）；`dg09-scope-baseline.tsv`
  未动。
- **seed/门禁**：seed 两段自举重签（仍 144,500 行，仅 `TypeInfer.c` 与 manifest 变化；
  生成 C 的 `__semantics_typeinferrec_vptr` 初始化器进入 `of()` 内 function-local static，
  `TypeInfer.c` 行数不变），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、
  libc/charstr ratchet、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline
  （`TypeInfer.type.ct` H3 **1 → 0**，H2 1 / H4 2 保留）、`p88_metrics` 9/9（发射 C
  131272 不变）；类型推断行为夹具（`p68_exprtypes`、`p78_types`、
  `p122_types_default`、`p79_basic`、`p68_typebuf`、`p77_lang7_static_type`）全绿。
- **台账**：`oo-global-owners.tsv` 删 `g_ti` 行；`oo-type-spec.tsv` 的 `TypeInferHost`
  行改记既有 `of()` 内 function-local 持有槽与 verify 配方；DDR `TypeInferRows1.md`
  更新并追加第三十片段；source-audit baseline 该文件 H3 1 → 0；`p88_metrics.md`
  追加 live 校准（131272 不变）；阶段 II 卡与 backlog 同步；前二十九片探针的绝对
  `b/rows/scan` pin 同步为 100，`ns_stateful_types` pin 保持 15（形状断言不变）。
- **残余**：本分支剩余 100 条 (b) 单例存储（与并行第三十一片 `g_tirentry` 合并后
  由 lead 统一为 99）；`g_pkg`（跨单元、非 static、触及 ABI）与 `g_pat`（引用面大）
  仍在后续片范围外；`TypeInferHost` 的 1 字段 / `of()` 唯一 static / 8 个
  `TypeInferRec` 实例方法 / 8 个 `TypeInferQuery` static 未动，type-cap 未涉。

## 2026-12-30 阶段 II 捆绑片（D-119，第一捆）：`grammar/Expr.h.ct` 的五个 `Expr` slice 单例收进 `ct_expr_bind()` 的 function-local `static`

- **捆绑清单（同文件同宿主 `Expr`，5 条）**：`g_tmpl`（L346 → `tmpl_session`）、
  `g_conv`（L347 → `conv_session`）、`g_scan`（L348 → `scan_session`）、
  `g_atom`（L349 → `atom_session`）、`g_postfix`（L350 → `postfix_session`）。
  五条都在 `ct_expr_bind()`（约 L7912 起）内被初始化与互相指向（L7949-7990 附近）。
- **分支/基线**：`issue/sh209-dg09-ao`（worktree `.temp/wt-sh209-dg09-ao`，基线
  `3b779703a`，不 push/不 merge）。
- **形态**：删除 5 个文件作用域值定义，改为既有 `ct_expr_bind()` 内 function-local
  `static struct ...` 会话；该函数内对 5 个名字的全部 `&g_*` 引用改为对应局部变量地址；
  `g_chain`（文件作用域，L346）与 `g_expr`（L476）正常接线、留给后续片。无新增
  类型/字段/方法/`get()`/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI；
  `g_pkg`/`g_pat` 未动。五个宿主均带 trait impl，vptr 初始化器走既有
  `emit_vptr_stmts` 路径进入 function-local static。
- **数字**：`--class a` 0；`--class b` **99 → 94**（baseline 130 不动，ratchet ok）；
  `ns_stateful_types` 15（不变）；`--register` rows=94 scan=94 diff=0；`dg09-scope-baseline.tsv`
  未动。
- **探针**：`tools/exprslices_state_check.py`（自测含 5 个迁移点逐条负例）+
  `test/ast/p209_exprslices_state.sh` 接 `check-ast`（红：基线源码 + 新 checker 47 条违规，
  含 5 条文件级值与 5 个旧名；绿：checker/探针 rc=0；行为夹具 `p84_syntax`、`p86_tokens`、
  `p86_adt_generic`、`p86_docs`、`p3_functor`、`p69_calls`、`p70_switch`、`p68_exprtypes`）。
- **seed**：两段自举重签（仍 144,500 行，仅 `Expr.c` 与 manifest 变化），`check-seed` 两轮
  逐字节。
- **门禁**：`check-ast` 全绿、g1/g6/g7、libc/charstr ratchet、`oo-gates` 4/4、
  `source_audit_gate.py --ct` 0 over baseline（`Expr.h.ct` H3 7 → 2）、`p88_metrics` 9/9。
- **台账**：D-117「捆绑片」段、backlog、DDR `ExprCoreRows1X.md`、`oo-type-spec.tsv` 5 行、
  `oo-global-owners.tsv` 删 5 行、source-audit baseline、p88；前 31 片探针 pin 同步为 94。
- **残余**：剩余 94 条 (b) 仍待按定义分片；同文件 `g_chain` / `g_expr` 留待后续片；
  `g_pkg`/`g_pat` 仍在后续片范围外。
## 2026-12-30 阶段 II 捆绑片（D-119）：`Parser` 的 5 条 slice 单例收进 `ct_parse_bind()` 的 function-local `static`

`selfhost/ct-ast/grammar/Parser.h.ct` 中同一文件、同一宿主（`Parser`）的 5 条 (b) slice 单例按 D-119
捆绑为一片：`g_tr`（`ParseTrait`，原 L249）、`g_gen`（`ParseGeneric`，L250）、`g_en`（`ParseEnum`，
L251）、`g_imp`（`ParseImpl`，L252）、`g_body`（`ParseBody`，L253）五条文件作用域定义删除，改为既有
`ct_parse_bind(...)` 内 5 条 function-local `static struct ParseXxx xxx_session;`，该函数内全部 `&g_*`
引用改为对应局部变量地址；`g_parse`/`g_parse_decl` 保留给后续片、接线不变。未新增类型/字段/方法/get()、
无 `char *`/goto、无 D-116 形态、未改 `--emit-c` 产物集/ABI；`g_pkg`/`g_pat` 未动。5 个类型均带 trait
impl，vptr 初始化器随实例进入 function-local static（既有 `emit_vptr_stmts` 路径），seed 两段自举重签
与 `check-seed` 两轮逐字节验证。

- **红→绿**：新增 `tools/parserslices_state_check.py`（34 例自测；5 个迁移点逐条含文件作用域定义复现 /
  local static 缺失 / 接线改回三个负例）+ `test/ast/p209_parserslices_state.sh` 接 `check-ast`；改前源码
  + 新 checker 41 条违规（5 个旧定义、5 个旧名、5 个 local static 缺失与 26 条接线缺失），改后
  checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **99 → 94**（5 条，baseline 130 不动，ratchet ok；与并行
  Expr 捆绑片合并后由 lead 统一为 89）；`ns_stateful_types` = **15**（不变）；`--register`
  **rows=89 scan=89 diff=0**（合并后；单独片 94）（删除 `Parser.h.ct:249..253` 五条行，保留的 `g_parse`/`g_parse_decl` 行号
  校正为 497/7031）；`dg09-scope-baseline.tsv` 未动。
- **seed/门禁**：seed 两段自举重签（仍 144,500 行、128 `.c` + 130 `.h`，仅 `Parser.c` 与 manifest
  变化），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、libc/charstr ratchet、`oo-gates` 4/4、
  `source_audit_gate.py --ct` 0 over baseline（`Parser.h.ct` H3 **8 → 2**，H4 4 / H5 45 保留）、
  `p88_metrics` 9/9（发射 C 131272 不变）；parser 行为夹具（`p38_probe`、`p84_syntax`、`p86_tokens`、
  `p69_calls`、`p70_switch`、`p84_match`、`p122_types_default`、`p86_docs`、`p86_adt_generic`、
  `lang55_adt_export_link`）全绿。
- **台账**：`oo-global-owners.tsv` 删 5 行；`oo-type-spec.tsv` 的 5 个 host 行与 `ParseSlices` 行改记
  function-local 持有槽；DDR `ParseRows1.md` / `ParseRows2.md`；source-audit baseline H3 8 → 2；
  `p88_metrics.md`；backlog；D-117 捆绑片段；前 31 片探针的绝对 `b/rows` pin 同步为 94，
  `ns_stateful_types` pin 保持 15（形状断言不变）。
- **残余**：本分支剩余 94 条 (b) 单例存储（合并后 89）；`g_parse`/`g_parse_decl` 留给后续片；
  `g_pkg` 与 `g_pat` 仍保留在后续片范围外。## 2026-12-30 阶段 II 捆绑片（D-119）：`Stmt` 的 5 条 slice 单例收进 `ct_stmt_bind()` 的 function-local `static`

`selfhost/ct-ast/grammar/Stmt.h.ct` 中同一文件、同一宿主（`Stmt`）的 5 条 (b) slice 单例按 D-119
捆绑为一片：`g_agg`（`StmtAgg`，原 L250）、`g_own`（`StmtOwn`，L251）、`g_brace`（`StmtBrace`，L252）、
`g_assign`（`StmtAssign`，L253）、`g_special`（`StmtSpecial`，L254）五条文件作用域定义删除，改为既有
`ct_stmt_bind(...)` 内 5 条 function-local `static struct StmtXxx xxx_session;`，该函数内 30 条
slice 接线改为对应局部变量地址；`g_stmt` 保留给后续片、接线不变。未新增类型/字段/方法/get()、
无 `char *`/goto、无 D-116 形态、未改 `--emit-c` 产物集/ABI；`g_pkg`/`g_pat` 未动。5 个类型均带
trait impl，vptr 初始化器随实例进入 function-local static（既有 `emit_vptr_stmts` 路径），seed
两段自举重签与 `check-seed` 两轮逐字节验证。

- **红→绿**：新增 `tools/stmtslices_state_check.py`（39 例自测；5 个迁移点逐条含文件作用域定义复现 /
  local static 缺失 / 指针持有槽 / slice 接线改回四个负例）+ `test/ast/p209_stmtslices_state.sh`
  接 `check-ast`；改前源码 + 新 checker 37 条违规（5 个旧定义、5 个旧名、5 个 local static 缺失与
  30 条接线缺失），改后 checker/探针 rc=0。
- **验收**：`--class a` = **0**；`--class b` **89 → 84**（5 条，baseline 130 不动，ratchet ok；
  EmitWriters 捆绑片合并后由 lead 统一为 79）；`ns_stateful_types` = **15**（不变）；`--register`
  **rows=84 scan=84 diff=0**（删除 `Stmt.h.ct:250..254` 五条行，保留的 `g_stmt` 行号校正为 4348）；
  `dg09-scope-baseline.tsv` 未动。
- **seed/门禁**：seed 两段自举重签（仍 144,500 行、128 `.c` + 130 `.h`，仅 `Stmt.c` 与 manifest
  变化），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、libc/charstr ratchet、`oo-gates` 4/4、
  `source_audit_gate.py --ct` 0 over baseline（`Stmt.h.ct` H3 **6 → 1**，H4 1 / H5 3 保留）、
  `p88_metrics` 9/9（发射 C 131272 不变）；statement 行为夹具（`p38_probe`、`p84_syntax`、
  `p86_tokens`、`p69_calls`、`p70_switch`、`p84_match`、`p122_types_default`、`p86_docs`、
  `p86_adt_generic`、`p70_cfg`）全绿。
- **台账**：`oo-global-owners.tsv` 删 5 行；`oo-type-spec.tsv` 的 5 个 host 行改记 function-local
  持有槽；DDR `StmtCoreRows1X.md`；source-audit baseline H3 6 → 1；`p88_metrics.md`；backlog；
  D-117 捆绑片段；前 33 片探针的绝对 `b/rows/scan` pin 同步为 84，`ns_stateful_types` pin 保持 15
  （形状断言不变）。
- **残余**：本分支剩余 84 条 (b) 单例存储（与并行 EmitWriters 捆绑片合并后 79）；同文件 `g_stmt`
  留给后续片；`g_pkg` 与 `g_pat` 仍保留在后续片范围外。
  `g_pkg` 与 `g_pat` 仍保留在后续片范围外。
- **2026-12-30 · 捆绑片（D-119）：`emit/EmitWriters.h.ct` 的 5 条 `Emitter` slice 单例 → `writers_init()` 内 function-local `static`**
  - 分支 `issue/sh209-dg09-aq`（worktree `.temp/wt-sh209-dg09-aq`，基线 `07583e58b`，不 push/不 merge）。
  - **清单**：`g_hoist`（L518）→ `hoist_session`、`g_cond`（L519）→ `cond_session`、`g_init`（L520）→
    `init_session`、`g_expr`（L521）→ `expr_session`、`g_argtemp`（L522）→ `argtemp_session`，全部为既有
    `writers_init()` 内 function-local static；函数内 10 条 `e`/`g_slices` 接线与
    `expr_session.bypass_node = -1` 改为局部变量。
  - **g_slices 不迁**：原清单的 `static struct EmitSlices g_slices;` 经核实有 **896 处引用**，其中 **876 处
    在 `writers_init()` 之外**（几乎全部 writer 方法直接读 `g_slices.<slot>`），无既有访问器、
    `Emitter` 无 `slices` 字段（12 字段封顶），无法用 function-local static 形态迁移；按 lead 裁定保留
    文件作用域、**留待另卡设计**；第 5 条改为同文件同宿主且引用面仅限 `writers_init()` 的 `g_argtemp`。
    其余 14 条 slice 单例（`g_inl`…`g_support`）、`g_own_host`、`g_body_hook` 不动。
  - **形态**：删除 5 条文件作用域值定义；未新增类型/字段/方法/get()，无 `char *`/goto，无 D-116 形态，
    未改 `--emit-c` 产物集/ABI；`g_pkg`/`g_pat` 未动。5 宿主均带 trait impl（`EmitHoistOps` 18/19、
    `EmitCondOps` 7/8、`EmitInitOps` 5/5、`EmitExprOps` 11/11、`EmitArgTempOps` 7/7），trait vptr
    初始化器随实例进入 function-local static（既有 `emit_vptr_stmts` 路径）。
  - **红→绿**：新增 `tools/emitslices_state_check.py`（38 例自测；5 个迁移点各含文件级定义复现 / local
    static 缺失 / 句柄存储负例，`g_slices` 本地化/删除/局部新增负例，另有类型/字段/`use`/trait/接线负例）+
    `test/ast/p209_emitslices_state.sh` 接 `check-ast`；同步 `tools/emit_backptr_check.py` 的 5 个持有槽名。
    改前（`07583e58b` 源码 + 新 checker）**18 条违规**（文件级数据定义集合、5 个旧名、local statics 缺失、
    11 条接线缺失），`--class b` 89、register rows=89 scan=89 diff=0；改后 checker/探针 rc=0。
  - **验收**：`--class a` = **0**；`--class b` **89 → 84**（baseline 130 不动，ratchet ok）；
    `ns_stateful_types` = **15**（不变）；`--register` **rows=79 scan=79 diff=0**（合并后；单独片 84）；`dg09-scope-baseline.tsv`
    未动。
  - **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h` / 144,500 行，仅 `EmitWriters.c` 与 manifest
    变化），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、libc/charstr、`oo-gates` 4/4、
    `source_audit_gate.py --ct` 0 over baseline（`EmitWriters.h.ct` H3 22 → 17）、`p88_metrics` 9/9
    （发射 C 131272 不变）、emit 行为夹具（`p88_emit`、`p209_emit_backptr`、`p209_emitbind_instance`、
    `p209_emitboundary_instance`、`d2_emit_realloc`）全绿。
  - **台账**：`oo-global-owners.tsv` 删 4 行（`g_argtemp`/`g_cond`/`g_hoist`/`g_init`；`g_expr` 无
    EmitWriters 行）；`oo-type-spec.tsv` 5 个 host 行与 `EmitWriters`/`Emitter`/`EmitSlices` 行；DDR
    `EmitRows2.md`/`EmitRows3.md`/`EmitRows4.md`；source-audit baseline；`p88_metrics.md`；backlog；D-117
    捆绑段；前 33 片探针的绝对 `b/rows/scan` pin 同步为 84，`ns_stateful_types` pin 保持 15（形状断言不变）。
  - **残余**：本分支剩余 84 条 (b) 单例存储；`g_slices` 引用面大（896 处 / 876 处在 `writers_init()` 之外）
    留待另卡设计；`g_inl`…`g_support`、`g_own_host`、`g_body_hook` 留给后续片；`g_pkg` 与 `g_pat` 仍保留在
    后续片范围外。  - **2026-12-30 · 捆绑片（D-119）：`semantics/ParseEntry.h.ct` 的 5 条 hook 表单例 → `PeEntry::bind()` 内 function-local `static`**
    - 分支 `issue/sh209-dg09-as`（worktree `.temp/wt-sh209-dg09-as`，基线 `a2b23e5c4`，不 push/不 merge）。
    - **清单**：`g_own`（L342）→ `own_session`、`g_leak`（L343）→ `leak_session`、`g_probe`（L344）→
      `probe_session`、`g_ty`（L345）→ `ty_session`、`g_extra`（L346）→ `extra_session`，全部为既有
      `PeEntry::bind()` 内 function-local static；函数内 52 条回调接线与 5 条 `g_sem.<slot> = &<session>;`
      改为局部变量，`PsSem::bind(&g_sem)` 保持。
    - **g_sem 不迁**：`static struct PsSem g_sem;`（原 L347，现 L342）是 5 张表的聚合、经
      `PsSem::bind(&g_sem)` 发布给 grammar 侧，按 lead 裁定保留文件作用域、留给后续片。
    - **形态**：删除 5 条文件作用域值定义；未新增类型/字段/方法/get()，无 `char *`/goto，无 D-116 形态，
      未改 `--emit-c` 产物集/ABI；`g_pkg`/`g_pat` 未动。5 宿主为纯回调表（无 trait impl、无 vptr）。
    - **红→绿**：新增 `tools/peentry_state_check.py`（自测 + `--check`）+ `test/ast/p209_peentry_state.sh`
      接 `check-ast`；改前源码 + 新 checker 5 个旧定义 + 5 个旧名 + 2 条 local statics 缺失 + 52 条回调
      接线缺失 + 5 条 g_sem 接线缺失，改后 checker/探针 rc=0。
    - **验收**：`--class a` = **0**；`--class b` **79 → 74**（baseline 130 不动，ratchet ok）；
      `ns_stateful_types` = **15**（不变）；`--register` **rows=74 scan=74 diff=0**；`dg09-scope-baseline.tsv`
      未动。
    - **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h` / 144,500 行，仅 `ParseEntry.c` 与 manifest
      变化），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、libc/charstr、`oo-gates` 4/4、
      `source_audit_gate.py --ct` 0 over baseline（`ParseEntry.h.ct` H3 6 → 1）、`p88_metrics` 9/9
      （发射 C 131272 不变）；parser/semantics 行为夹具全绿。
    - **台账**：`oo-global-owners.tsv` 删 4 行；`oo-type-spec.tsv` 的 5 个 host 行与 `PeEntry` 行；DDR
      `ParseEntryRows1.md` / `ParseRows2.md` / `ParseRows3.md`；source-audit baseline；`p88_metrics.md`；
      backlog；D-117 捆绑片段；前 34 片探针 pin 同步为 74，`ns_stateful_types` pin 保持 15。
    - **残余**：本分支剩余 74 条 (b) 单例存储；`g_sem` 留给后续片；`g_pkg` 与 `g_pat` 仍保留在后续片
      范围外。
  - **2026-12-30 · 捆绑片（D-119）：`build/Module.h.ct` 的 5 条 slice 单例 → `Module::slices_init()` 内 function-local `static`**
    - 分支 `issue/sh209-dg09-at`（worktree `.temp/wt-sh209-dg09-at`，基线 `b4828df71`，不 push/不 merge）。
    - **清单**：`g_paths`（L342）→ `paths_session`、`g_scan`（L343）→ `scan_session`、`g_layout`（L344）→
      `layout_session`、`g_modunits`（L345）→ `modunits_session`、`g_cc`（L346）→ `cc_session`，全部为既有
      `Module::slices_init()` 内 function-local static；10 条接线（5 条 `.m = (struct Module *)self;` +
      5 条 `g_mslices.<slot> = &<session>;`）改为局部变量。
    - **g_mslices 不迁**：`static struct ModuleSlices g_mslices;` 有 178 处引用（绝大多数在 `slices_init()`
      之外），保留文件作用域、留给后续片；其余 4 条 slice 单例（`g_options`/`g_build`/`g_load`/`g_finish`）
      与 `g_module` 也留给后续片。
    - **形态**：删除 5 条文件作用域值定义；未新增类型/字段/方法/get()，无 `char *`/goto，无 D-116 形态，
      未改 `--emit-c` 产物集/ABI；5 宿主均带 trait impl，trait vptr 随实例进入 function-local static
      （既有 `emit_vptr_stmts` 路径）；`g_pkg`/`g_pat` 未动。
    - **红→绿**：新增 `tools/moduleslices_state_check.py`（自测 + `--check`）+
      `test/ast/p209_moduleslices_state.sh` 接 `check-ast`；同步 `tools/module_backptr_check.py` 的 5 个
      BINDINGS 名；改前源码 + 新 checker 5 个旧定义 + 5 个旧名 + 5 条 local statics 缺失 + 10 条接线缺失，
      改后 checker/探针 rc=0。
    - **验收**：`--class a` = **0**；`--class b` **74 → 69**（baseline 130 不动，ratchet ok）；
      `ns_stateful_types` = **15**（不变）；`--register` **rows=69 scan=69 diff=0**；`dg09-scope-baseline.tsv`
      未动。
    - **seed/门禁**：seed 两段自举重签（仍 128 `.c` + 130 `.h` / 144,500 行，仅 `Module.c` 与 manifest
      变化），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、libc/charstr、`oo-gates` 4/4、
      `source_audit_gate.py --ct` 0 over baseline（`Module.h.ct` H3 11 → 6）、`p88_metrics` 9/9
      （发射 C 131272 不变）；build/semantics 行为夹具全绿。
    - **台账**：`oo-global-owners.tsv` 删 4 行；`oo-type-spec.tsv` 的 5 个 host 行与 `Module` 行；DDR
      `BuildPkgRows1/4/5.md`；source-audit baseline；`p88_metrics.md`；backlog；D-117 捆绑片段；前 35 片
      探针 pin 同步为 69，`ns_stateful_types` pin 保持 15。
    - **残余**：本分支剩余 69 条 (b) 单例存储；`g_mslices`/`g_options`/`g_build`/`g_load`/`g_finish`/
      `g_module` 留给后续片；`g_pkg` 与 `g_pat` 仍保留在后续片范围外。
  - **2026-12-30 · 捆绑片（D-119 尾片）：`build/Module.h.ct` 余下 4 条 slice 单例 → `Module::slices_init()` 内 function-local `static`**
    - 分支 `issue/sh209-dg09-au`（worktree `.temp/wt-sh209-dg09-au`，基线 `25b106604`，不 push/不 merge）。
    - **清单**：`g_options`（L342）→ `options_session`、`g_build`（L343）→ `build_session`、`g_load`
      （L344）→ `load_session`、`g_finish`（L345）→ `finish_session`；8 条接线改为局部变量。
    - **至此**：9 条 slice 单例全部为 function-local static；仅剩 `g_mslices` 与 `g_module` 两条文件作用域。
    - **红→绿**：新增 `tools/moduleslices2_state_check.py` + `test/ast/p209_moduleslices2_state.sh` 接
      `check-ast`；同步 `tools/module_backptr_check.py` 余下 4 个 BINDINGS 名，并扩
      `tools/moduleslices_state_check.py` + `test/ast/p209_moduleslices_state.sh` 覆盖 9 宿主。
    - **验收**：`--class a` = **0**；`--class b` **69 → 65**；`ns_stateful_types` = **15**；
      `--register` **rows=65 scan=65 diff=0**。
    - **seed/门禁**：seed 两段自举重签（144,500 行不变，仅 `Module.c` 与 manifest），`check-seed` 两轮逐字节；
      `check-ast` 全绿；`source_audit_gate.py --ct` 0 over baseline（`Module.h.ct` H3 6 → 2）；`p88_metrics`
      9/9（发射 C 131272 不变）。
    - **台账**：`oo-global-owners.tsv` 删 4 行；`oo-type-spec.tsv` 的 4 个 host 行与 `Module` 行；DDR
      `BuildPkgRows1/4/5.md`；source-audit baseline；`p88_metrics.md`；backlog；D-117 捆绑片段；前 36 片
      探针 pin 同步为 65。
    - **残余**：本分支剩余 65 条 (b) 单例存储；`g_mslices`/`g_module` 不在本片射程；`g_pkg` 与 `g_pat`
      仍保留在后续片范围外。
  - **2026-12-30 · 捆绑片（D-119）：`symbols/Symbols.type.ct` 的 4 条 registry template 单例 → `Symbols::new()` 内 function-local `static`**
    - 分支 `issue/sh209-dg09-av`（worktree `.temp/wt-sh209-dg09-av`，基线 `ac3b1ea07`，不 push/不 merge）。
    - **清单**：`g_tmpl_reg_template`（L1480）→ `tmpl_reg_template_session`、`g_inst_reg_template`（L1481）→
      `inst_reg_template_session`、`g_impl_reg_template`（L1482）→ `impl_reg_template_session`、
      `g_adt_reg_template`（L1483）→ `adt_reg_template_session`；4 条 registries 拷贝不变。
    - **保留**：`g_symbols_template`（外层模板）——函数局部化后 LIR seam `--ir=on` 会在局部静态初始化器
      多发 4 条嵌套 vptr 字段、与 AST 产物不一致（`test/ir/run.sh` S1b-S1 红），留文件作用域另卡处理；
      `g_msig_template`/`g_structdef_template`/`g_structtmpl_template` 也留在文件作用域。
    - **验收**：`--class a` = **0**；`--class b` **65 → 61**；`ns_stateful_types` = **15**；
      `--register` **rows=61 scan=61 diff=0**；source-audit baseline H3 **8 → 4**。
    - **seed/门禁**：seed 两段自举重签（144,500 行不变，仅 `Symbols.c` 与 manifest），`check-seed` 两轮逐字节；
      `p88_metrics` 9/9（发射 C 131272 不变）；`test/ir/run.sh` 17 checks 全绿。
    - **台账**：`oo-global-owners.tsv` 删 4 行；`oo-type-spec.tsv` 的 4 行；DDR `SymbolsRows1/3/5.md`；
      source-audit baseline；`p88_metrics.md`；backlog；D-117 捆绑片段；前 37 片探针 pin 同步为 61。
    - **残余**：本分支剩余 61 条 (b) 单例存储；`g_symbols_template` 留给另卡（LIR seam 嵌套 vptr）；
      `g_msig_template`/`g_structdef_template`/`g_structtmpl_template` 留给后续片；`g_pkg` 与 `g_pat` 仍在
      后续片范围外。
  - **2026-12-30 · 捆绑片（D-119）：`grammar/ExprTypes.h.ct` 的 2 条 host 单例 → `ExprTypesHost::get()` 内 function-local `static`**
    - 分支 `issue/sh209-dg09-aw`（worktree `.temp/wt-sh209-dg09-aw`，基线 `0547e7ac8`）。
    - **清单**：`g_expr_types`（L254）→ `expr_types_host_session`、`g_chk_host`（L257）→ `chk_host_session`；
      9 条接线保持。
    - **验收**：`--class a` = **0**；`--class b` **61 → 59**；`ns_stateful_types` = **15**；
      `--register` **rows=59 scan=59 diff=0**；source-audit baseline H3 **2 → 0**。
    - **seed/门禁**：seed 两段自举重签（`ExprTypes.c` 与 manifest），`check-seed` 两轮逐字节；
      `p88_metrics` 9/9。
    - **台账**：`oo-global-owners.tsv` 删 2 行；`oo-type-spec.tsv` 的 2 行；DDR
      `ExprTypesRows1X.md`/`TypeChkRows1.md`；source-audit baseline；`p88_metrics.md`；backlog；D-117
      捆绑片段；前 38 片探针 pin 同步为 59。
    - **残余**：本分支剩余 59 条 (b) 单例存储；`g_pkg` 与 `g_pat` 仍保留在后续片范围外。
  - **2026-12-30 · 捆绑片（D-119）：`emit/EmitWriters.h.ct` 第二批 5 条 slice 单例 → `writers_init()` 内 function-local `static`**
    - 分支 `issue/sh209-dg09-ax`（worktree `.temp/wt-sh209-dg09-ax`，基线 `0c4fe7eb3`）。
    - **清单**：`g_inl`（518）→ `inl_session`、`g_exprkind`（519）→ `exprkind_session`、`g_call`（520）→
      `call_session`、`g_calltail`（521）→ `calltail_session`、`g_try`（522）→ `try_session`。
    - **验收**：`--class a` = **0**；`--class b` **59 → 54**；`ns_stateful_types` = **15**；
      `--register` **rows=54 scan=54 diff=0**；source-audit H3 **17 → 12**。
    - **seed/门禁**：seed 两段自举重签（行数不变），`check-seed` 两轮逐字节；`p88_metrics` 9/9（131272）。
    - **台账**：`oo-global-owners.tsv` 删 5 行；`oo-type-spec.tsv` 的 5 行；DDR `EmitRows3/4/5.md`；
      source-audit baseline；`p88_metrics.md`；backlog；D-117 捆绑片段；前 39 片探针 pin 同步为 54。
    - **残余**：本分支剩余 54 条 (b) 单例存储；`g_slices`/`g_own_host` 与其余 9 条 slice 单例留给后续片；
      `g_pkg` 与 `g_pat` 仍保留在后续片范围外。


## 2026-12-30 阶段 II 收尾（DG09-TOZERO）：剩余 53 条 (b) 迁完，b=1（仅 g_pkg 待另立 D）

- **范围**：剩余 54 条 (b) 中 53 条可迁项全部迁为 function-local `static`（按文件/宿主域分为多个
  D-119 捆绑，新 checker `tools/dg09_tozero_state_check.py` + `test/ast/p209_tozero_state.sh`）；
  `g_pkg` 按本卡「须另立触及 ABI 的 D，本卡不动」保留。
- **数字**：`--class a` 0；`--class b` **54 → 1**（baseline 130）；`ns_stateful_types` **15 → 5**
  （baseline 26）；`--register` rows=1 scan=1 diff=0；基线文件未动。
- **迁移点**：`build/Module.h.ct`（g_mslices/g_module）、`cli/Driver.h.ct`（g_driver）、
  `diag/Diag.h.ct`（g_diag）、`emit/EmitWriters.h.ct`（g_slices/g_own_host + 9 slice stores）、
  `emit/Emitter.h.ct`（g_emit）、`emit/Init.type.ct`（g_init）、`grammar/Expr.h.ct`（g_chain/g_expr）、
  `grammar/MapBuild.h.ct`（g_mapbuild）、`grammar/ParseSupport.h.ct`（g_sem）、
  `grammar/ParseUnit.h.ct`（g_pe_arena/lex/stream/parse/sup/sym + g_ct_cnames）、
  `grammar/Parser.h.ct`（g_parse/g_parse_decl）、`grammar/Stmt.h.ct`（g_stmt）、
  `grammar/StmtMatch.type.ct`（g_pat）、`grammar/TypeChk.type.ct`（g_chk）、
  `lir/CleanupPlanner.type.ct`（g_lw_cleanup_ops）、`lir/LModule.type.ct`（g_lir）、
  `lir/LirExpect.type.ct`（g_lver2_view）、`lir/Lower.h.ct`（g_lwhost1_state/g_lwhost2_view/g_lw_proto）、
  `lir/LowerExpr.type.ct`（g_lw_step）、`lir/LowerStmt.type.ct`（g_lw_stmt_step）、
  `lir/LowerTypes.type.ct`（g_lw_types_step）、`semantics/CheckEntry.type.ct`（g_ce_ty/g_ce_mem）、
  `semantics/ParseEntry.h.ct`（g_sem）、`semantics/TraitSlot.type.ct`（g_trait_slot_sym）、
  `source/Intern.h.ct`（g_ct_dir_cnames）、`symbols/Symbols.type.ct`（g_msig_template/
  g_structdef_template/g_structtmpl_template/g_symbols_template）、`tir/TBuilder.type.ct`（g_tb）、
  `tir/Verifier.type.ct`（g_verifier）。
- **证据**：checker selftest 逐点负例（53 条 + g_pkg 负例）；`p209_tozero_state.sh` 本地跑绿；
  seed 重新生成（144,911 行）+ `check-seed` 两轮逐字节；本地门禁逐项绿：`g0/g1/g6/g7/g8/g9`、
  `test/docs/check-docs.py`、`oo-gates 4/4`、libc/charstr/adt-signals ratchet、`source_audit_gate`
  （full 0 over baseline + diff vs origin/main 0 over）、`check-warnings 774/0`、`check-semantics`、
  `check-goldens-ast 33/33`、`test/run 4/0`、`test/pkg 170/0`、`ci23`、`s701_oo_negative`、
  `source_audit_gate.sh 4/0`、`test/ir`（`CT_IR_SELFHOST=0`）15 checks、`security 13 PASS`、
  `p209_tozero`/`p88_emit`/`test25`/`p209_emitbind_instance`/`p209_denydep_instance` 全绿；
  `check-all` 全链路跑通后的 4 个旧探针形态修复（p88_emit/test25/emitbind/denydep）均已单独复跑绿，
  长日志见 `.temp/`。
- **待裁决（g_pkg）**：`pkg/PkgText.h.ct:101` 的 `pub struct Pkg g_pkg;` 是跨单元非 static 全局，
  触碰 ABI；按 D-117 及本卡范围须另立 D 才能迁移。因此 `--class b` 停在 **1** 而非 0；
  请 REQ/USER 裁定：另立 ABI D 迁 `g_pkg`，或接受阶段 II 以 b=1（唯一登记 g_pkg）收口。

## 2026-12-30 DG09-CLOSE 派发 · 待裁决阻塞（未自裁）

- dev-queue 派发 `DG09-CLOSE`（台账收尾 + SH-209 整卡 verified）。本任务**不推进、不置 done**：
  - **裁决未下**：上段 `g_pkg` 待裁决（另立 ABI D 迁 `g_pkg` vs 接受阶段 II 以 b=1 收口）
    仍无 REQ/USER 结论；收口台账（b=1 是否合法终态）直接依赖该裁定，DEV 不自裁。
  - **状态词分权**：`verified` 按规约 §5.4 归 REV（独立复现 + 逐条对照），DEV 不得写 `status: verified`；
    且 SH-209 整卡含 DG-11 余量，整卡复核仍需 REV 出账。
- 本轮无源码/台账/队列变更；`docs/planning/dev-queue.tsv` 该行 done 保持 `0`。
  请 REQ/USER 给出裁定与 REV 复核安排后再重派。

## 2026-12-30 REV 复核与裁定（阶段 II 收口）

- **g_pkg 裁定（REQ/USER 授权，REV 记账）**：接受阶段 II 以 **b=1 收口**——
  `pkg/PkgText.h.ct:101 g_pkg` 登记 tagged exception（跨单元非 static、ABI 锚定，
  迁移收益为零风险为正）；不另立 ABI D。SH-230 (b) 口径"只降"达成：130 → 1（例外 1）。
- **REV 复核**：`000a3d96b`（53 条收 function-local static）CI success；`--register`
  rows/scan 一致、探针 pin 同步核对无误；D-119 捆绑与 D-122 五线证据齐全。阶段 II
  账目成立。
- **状态词分权维持**：阶段 II 收口成立；**整卡 `verified`** 待 DG-11 余量出账后由
  REV 单独批（不占 DEV 队列，记入 REV 线待办）。
- dev-queue `DG09-CLOSE` 置 done=1，链条续派 FMT-MVP。
