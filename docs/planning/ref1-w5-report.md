# REF-1 W5（P4）状态报告：巨函数 / 宿主拆分与 LIR 打印归位

> 中文 · 性质：**W5（P4）的状态与证据**。本文件**不签收**：W5 只写
> 「P4 交付」的依据与未完成项，VERIFY / EDITOR / REQ 的自然人补签待。
> REF-1 归 [v1-PH-3](../phases/v1-PH-3/card.md) 第三阶段维护工作流；版本保持
> **`1.3.1`**，本波**不 bump、不 tag、不 push**。
> 基线：`ff1d13a2a`（W4 记录式签收钉的 sha）；卡：[工作流](ref1-workstream.md)；
> 路线：[§3 W5](selfhost-refactor-roadmap.md)；上一波：[W4 报告](ref1-w4-report.md)。
>
> 结论先行：R5-1 / R5-2 / R5-3 **交付**；R5-4 **按片停**（未改代码，见 §5）；
> R5-5 为**本报告**（不签）。因此本文件只写 **「P4 部分交付」**，不写
> 「W5 收口」，也不写「P4 交付」的完整判定。

> **REVIEW 注（2026-12-05，[W5 REV](../reviews/2026-12-05-ref1-w5-rev.md)）**：
> 本报告 §0/§1/§7 的提交列与回滚命令是 rebase 前 `issue/ref1w5` 链的 sha；
> 新链（`issue/ref1w5rev`）的实际红/绿为 `6835a1f30`/`ee431a1dd`、
> `a0d021e66`/`2da7ea21c`、`31f78cfb7`/`9b7b03d6a`，映射见
> [ref1-w5-t7-baseline-map.tsv](ref1-w5-t7-baseline-map.tsv)（J-12 待接受）。
> REVIEW 独立复跑确认 E5-6 机械判据；因 R5-4 未做且无 D-047，**「P4 交付」不签**，
> 详见 REV §0.2/§5/§6。本注不改 DEV 原文。

## 0 任务状态

| 任务 | 内容 | 状态 | 提交（红 / 绿） |
| --- | --- | --- | --- |
| R5-1 | `lw_expr_body` 891、`em_expr_mcall` 660 拆到 ≤250 | **完成** | `e6189fea7` / `cf12f0cf3` |
| R5-2 | `Emitter` 73/65 → 12/14；`LowerSession` 36 → 6 字段 | **完成** | `199b452f0` / `ae191f412` |
| R5-3 | `lw_pw_*` 打印器归 `emit`；`g_lir_out` = 0；两个打印巨函数 ≤250 | **完成** | `cb2c2b177` / `5bf6f4114` |
| R5-4 | `OwnershipAnalyzer` 由 emit/LIR 双消费、删除重复决策 | **停止（未改代码）** | — / — |
| R5-5 | P4 证据与报告 | **本文件（不签）** | `no-test: 纯文档报告` |

配套重钉（不改产品行为）：`391f7f3c7`（p88/lang38/b4/lower 探针与
dogfood 基线）、`4cf958670`（test25 emitter 夹具）、`d9330a4ac`
（合并单元的 cap 宏去重 + seed 重生成）。

## 1 红证（T-7，先红后绿）

每片先提交「只含夹具与 harness」的红提交，再提交实现。命令与原始输出均为
红提交当时的树（实现前）：

| 片 | baseline | 红命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R5-1 | `ff1d13a2a` | `sh test/ref1/run.sh R5-1` | `em_expr_mcall is 660 lines (cap 250)`；`lw_expr_body is 891 lines (cap 250)` | 1 |
| R5-2 | `cf12f0cf3` | `sh test/ref1/run.sh R5-2` | `Emitter has 73 fields (cap 12)`；`Emitter has 65 methods (cap 15)`；`LowerSession has 36 fields (cap 12)` | 1 |
| R5-3 | `ae191f412` | `sh test/ref1/run.sh R5-3` | `g_lir_out still appears in 388 place(s)`；`ct_lir_try_body is defined in backend/lir/Lower.h.ct` | 1 |

绿提交后的同一夹具：

```console
$ sh test/ref1/run.sh R5-1   → 1 passed, 0 failed
$ sh test/ref1/run.sh R5-2   → 1 passed, 0 failed
$ sh test/ref1/run.sh R5-3   → 1 passed, 0 failed
$ sh test/ref1/run.sh all    → 101 passed, 0 failed
```

## 2 度量（before → after）

| 指标 | 口径 | before | after |
| --- | --- | ---: | ---: |
| `lw_expr_body` | `fn_size` 行数 | 891 | **106** |
| `em_expr_mcall` | `fn_size` 行数 | 660 | **27** |
| `lw_pw_expr` | `fn_size` 行数 | 647 | **71**（`lw_pws_expr_0..13`，最大 93） |
| `lw_pw_stmt` | `fn_size` 行数 | 541 | **54**（`lw_pws_stmt_0..10`，最大 93） |
| `Emitter` | `module_check` 字段/方法 | 73 / 65 | **12 / 14** |
| `LowerSession` | `module_check` 字段 | 36 | **6** |
| 新拆记录 | 最大字段数 | — | **10**（12 个 `Emit*` + 6 个 `Lower*`） |
| `g_lir_out` | `grep -rn` 命中 | 388 | **0** |
| 直读棘轮 | `direct_read_check --max 3000` | 2,261 | **2,261**（未增长） |
| 类型清单 | `module_check --types` | 266 | **282**（+12 Emit*、+6 Lower*、+EmitWriters、−4 旧 writer 标记、+LirPrint） |
| 单元数 | `module_check --check --recursive` | 110 | **108**（合并 4 个 writer 单元、新增 2 个） |

拆法（一句话各记一条）：

- **R5-1**：`lw_expr_body` 按 `TExprKind` 抽 24 个 `lw_eb_*`，CALL/INTRINSIC 再按
  调用形态抽 `lw_eb_call_{closure,virtual,indirect,generic}` 与
  `lw_eb_emit_mcall`；`em_expr_mcall` 抽 `em_mc_own_args`、六个
  `em_mc_aux*` 与 `em_mc_tail`。只搬函数体。
- **R5-2**：`LowerSession` 的 36 字段按角色拆 6 个 `Lower*` 记录；
  `Emitter` 的 73 字段拆 12 个 `Emit*` 记录、65 方法只留 14（`EmitOps`/
  `EmitShell`/`EmitterTryOps`/`EmitInvariant`），其余 51 个 writer 方法改为
  显式 `struct Emitter *self` 的自由函数。expr/hoist/init/ownbind 互递归，
  自由函数分居原单元会形成 import 环，故合成 `EmitWriters.h.ct`；
  `EmitDecl`/`EmitHeader` 仍是独立 writer。
- **R5-3**：新增 `emit/LirPrint.h.ct`，`lw_pw_*`/`ct_lir_emit`/
  `ct_lir_try_body` 整体迁入；sink 从全局 `g_lir_out` 改为
  `LowerSession.cursor.out`（`lw_ind` 与三个 cond 助手显式收 `FILE *out`）；
  两个打印 switch 按 kind 拆到 `lw_pws_{expr,stmt}_N`。

## 3 门禁与证据（W5 终态，截至本文件）

| 门禁/度量 | 命令 | 结果 |
| --- | --- | --- |
| REF-1 全套 | `sh test/ref1/run.sh all` | **101 passed / 0 failed** |
| J-7 | `bash test/ref1/j7_baseline.sh .temp/build/ct-E` | **3/3**（342 诊断逐字、`--types` 58、emit goldens 4/4） |
| LIR seam | `CT_IR_SELFHOST=0 bash test/ir/run.sh .temp/build/ct-E` | **OK**：87 语料逐字节 0 差异；1,477/1,511 body 由 LIR 打印；4 TIR 负例 + 6 LIR 负例；15 checks |
| seed | `bash selfhost/check-seed.sh` | **OK**（105 `.c` + 107 `.h`，两轮逐字节，手改负例红） |
| 函数上限 | `python3 tools/fn_size.py --all --max 250` | R5-1/R5-3 目标与全部拆出助手 ≤250；其余存量 >250 不属本波清单（见 §6） |
| 宿主上限 | `python3 tools/module_check.py --limits --fields 12 --methods 15 --type Emitter --type LowerSession` | 绿（12/14、6/0） |
| 模块声明 | `python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv` | 绿（108 单元 / 19 声明 / 1 基线环） |
| 类型清单 | `python3 tools/module_check.py --types --expect 282` | 绿 |
| unit-name | `sh selfhost/unit-name-lint.sh --recursive --baseline tools/ref1-unit-name-baseline.tsv selfhost/ct-ast lib/core` | 绿（30 baselined） |
| 直读 | `python3 tools/direct_read_check.py --check --max 3000` | 绿（2,261/3,000） |
| check-all（10 硬门禁） | `bash selfhost/check-all.sh` | **OK**（`check-all: OK (10 hard gates green)`） |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK**（711 checks，无 sanitizer 报告） |

生成 C 对照：R5-2/R5-3 都以「新旧编译器对同一源码发射逐字节相同」为前提；
R5-3 的 `test/ir/run.sh` 同时覆盖 **AST 与 LIR 两条路径**的 87 语料逐字节对照，
并在 `--ir=on` 下打印 1,477 个 body，是本波最强的行为回归证据。

## 4 check-all / sanitizer 终态

- **sanitizer**：`bash selfhost/check-sanitizers.sh` → 退出码 0，
  `check-sanitizers: OK (711 checks, no sanitizer report)`。ASAN/UBSAN 下
  重跑 seed 构建、L0、AST prog/errors 与 70 单元构建，无报告。
- **check-all**：R5-2/R5-3 移动文件后，既有探针按新位置重钉（`p88_emit`、
  `p88_metrics`、`lang38_concat`、`b4/lower_layout_check`、`test25`），
  `dogfood_baseline.json` 按设计只刷新 emit/lir 两域；重钉后
  `bash selfhost/check-all.sh` 退出码 **0**。

### 4.1 check-all 终态输出

```console
$ bash selfhost/check-all.sh        # TMPDIR=.temp/tmpx（避免夹具把 /tmp 当绝对源路径）
...
check-warnings: 721 ok, 0 failed
check-semantics: OK (24 assertions)
check-docs: OK (5457 relative links in 593 files, ...)
check-emit-goldens: 4/4
check-goldens-ast: 25/25
check-seed: OK (105 .c + 107 .h, two rebuild rounds byte-identical,
              hand-edit negative red)
security probes: 10 PASS, 0 EXPECTED-FAIL
security probes: OK
== summary: 20 pass, 0 new, 0 pending, 0 regression ==
check-all: OK (10 hard gates green)
退出码: 0
```

> 注：`TMPDIR` 放在仓内 `.temp/tmpx`；`sh130_emit_modes.sh` 的
> 「不得写绝对源路径」会按字面拒绝 `/tmp/`，若把 TMPDIR 设为
> `.temp/tmp`，生成物的相对路径里恰好含 `/tmp/` 子串，会误报两条。
> 该现象在 baseline 编译器上同样出现，与本波代码无关。

### 4.2 重钉说明（只改探针/基线，不改产品行为）

R5-2/R5-3 是**文件位置**变化：

- `EmitExpr.h.ct`/`EmitHoist.h.ct`/`EmitInit.h.ct`/`OwnBind.h.ct` 合并进
  `EmitWriters.h.ct`；`lw_pw_*` 从 `lir/Lower.h.ct` 迁到
  `emit/LirPrint.h.ct`。
- 依赖这些文件的探针与布局工具改指新路径，判定口径不变；lower 的形状检查
  接受 R5-2 的记录访问（`w->cursor.*` / `w->tables.*` / `w->hooks.*`）。
- `dogfood_baseline.json` 只刷新 `backend/emit` 与 `backend/lir`：
  打印器整段迁入 emit 后 `switch` 1→31（含打印 switch 的 14+11 个
  kind 切片）、`snprintf` 13→25、`fixed_buf` 13→31，lir 对应下降；
  这是 R5-3 的搬迁与 R5-1 的切片形态，不是新逻辑。
- 历史 review 文档中指向已搬迁文件的行锚点改为文件链接（只改链接，不改
  证据文字）；`check-docs` 5457 链接 / 1077 文件全绿。

## 5 R5-4 停止说明（未改代码）

R5-4 要求「`OwnershipAnalyzer` 由 emit/LIR 双消费，删除重复决策」。现状：

- 语义切片的所有权入口是 `semantics::OwnershipPlanner`：
  `own_decide(op, node, ctx)` 只服务于 **return 处置**，依赖
  `ct_OwnHost` 的 14 个回调、`cur_ret` 与 lowering 后维护的 live/field/local
  行表；这些行是由 emitter 的 `sb_*` 会话在打印期维护的。
- LIR 侧的「是否留在 AST」「owning struct place」判断是
  `lw_ret_unsafe_place` / `lw_owning_struct_place` / `lw_struct_has_owning_field`
  等**结构谓词**，作用在 TIR 行上，不依赖 live 行；两者回答的不是同一问题。
- 要让 LIR 消费同一分析器，必须先把 `ct_OwnHost` 绑定到 lowering 会话、
  在 lowering 期维护 live 行，并证明 1,477 个已打印 body 的逐字节不变；
  这已超出一个可独立回滚的任务片，且与 W5 的「先红后绿」成本不匹配。

按用户「做不完按片停」的口径，R5-4 **停在这里**：没有做「把重复判断换个名字」
的假拆分，也没有为了凑门禁改语义。下一步需要单独开卡，先定
`own_decide` 对 LIR 的输入契约（哪些行表在 lowering 期可用），再决定是抽
`OwnershipAnalyzer` 的 LIR 视图还是把 return 判断上移。

## 6 未完成 / 余量

| 项 | 状态 | 说明 |
| --- | --- | --- |
| R5-4 | **未做** | 见 §5；不计入「P4 交付」 |
| R5-5 签收 | **未签** | 本报告只记录证据；VERIFY/EDITOR/REQ 补签待 |
| 全树 >250 函数 | 余量 | `fn_size --all --max 250` 仍有本波清单外的存量（`emit_impls` 532、`load_unit` 448、`Driver::run` 866 等）；W5 只要求 R5-1/打印器对象，W6 才做全量 250 |
| 版本/tag/push | 未动 | 保持 `1.3.1`；不 push、不 tag |
| bootstrap | 已重生成 | 每个源码提交都随 `selfhost/gen-seed.sh` 重生成，未手改 |

## 7 回滚

每片是「红提交 + 绿提交」一对，可单批 `git revert`：

- R5-1：`git revert --no-commit e6189fea7..cf12f0cf3`；
- R5-2：`git revert --no-commit 199b452f0..ae191f412`（会恢复
  `EmitExpr/EmitHoist/EmitInit/OwnBind` 四单元与旧 `Emitter` 布局）；
- R5-3：`git revert --no-commit cb2c2b177..5bf6f4114`（会恢复
  `g_lir_out` 与旧 `Lower.h.ct` 打印尾部）。

三者都含 `bootstrap/` 差异，回滚后需重跑 `selfhost/check-seed.sh`；R5-2 与
R5-3 有文件删除/合并，建议按 R5-3 → R5-2 → R5-1 的逆序回滚并各自复跑
`test/ref1/run.sh R5-*`。

## 8 不做什么（本报告边界）

- 不写「W5 收口」「P4 交付」或「重构完成」；R5-4 未做，R5-5 未签。
- 不改版本、不打 tag、不 push。
- 不把 R5-4 的停止写成「已交付」；不把 R5-2 的自由函数拆分写成「每个 writer
  一个单元」（expr/hoist/init/ownbind 因互递归合并在 `EmitWriters`）。
