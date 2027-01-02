# LANG-69 · DX 工具链：LSP/fmt/test/tree-sitter

| 项 | 值 |
| --- | --- |
| 模块 | tooling / DX |
| 严重度 | P2（采用率） |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 触发 | deferred（[D-089](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-089.md) 触发条件 + 最小起步；**`ct fmt` MVP 定形已提前**：[D-34](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)/[D-35](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) 2026-12-17 USER 方案 A + 冲突修正——本窗内完成 MVP 定形（不含锁形）；首次全量锁形重锚 **03-06 迁移批收口**（源码线独占）；06-01～06-19 M3 后最终复核锁形） |
| 窗口 | **tools 线 01-22～01-28**（D-24 2026-12-16 USER 批准 + D-34 扩容：SH-177/194/208 提前后腾空的窗；tools 线不占 selfhost 单写者；窗内仅 fmt MVP 定形，锁形另锚 03-06） |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

`editors/` 只有 README/LICENSE；无内置：

- LSP；
- `ct fmt`；
- `ct test`；
- `ct doc`；
- Tree-sitter grammar。

## 目标

- 最小 LSP：诊断、跳转、补全；
- `ct fmt`：稳定格式化；
- `ct test`：测试发现/运行；
- Tree-sitter/编辑器语法；
- 复用 `--diagnostics=json`/`--emit-model`。

## 验收

- VS Code/Neovim 至少一个客户端可用；
- 格式化幂等；
- 测试运行器零依赖；
- 不改变编译器语义；
- **终版 formatter 以 Ct 实现**（2026-12-25 D-76，USER 确认；**D-77 提前**）：复用 selfhost
  编译器自己的 lexer/parser（单一语法事实源，parser 改动 formatter 自动跟上，
  永不漂移），交付形态 = `ct fmt` 子命令；**实施窗提前至 02-04～02-08**（D-77，USER 批
  "可以尽快提前吧"——锁形后第一窗，先于 LANG-74 迁移，使 966 块迁移重命名后直接
  `ct fmt` 自归一化）；03-19～03-30 终锁窗复核其对 methods/unsafe 新语法面的覆盖；
  Python 版 `ct_fmt.py` 在 Ct 版可用后降级为门禁 `--check` 薄封装或退役（裁判层薄封装
  可保留 Python——自举顺序约束，裁判不得依赖选手；语法感知本体必须是 Ct）。

## 优先级

先 LSP + fmt，再 test/tree-sitter。

## fmt MVP 定形记录（2026-12-20）

- 交付 tools-only `tools/ct_fmt.py`；只做行尾/EOF 的保守规范化：CRLF/CR→LF、去每行尾随空格/制表符、去尾部空行并保留一个结尾 LF；不改缩进、注释、字面量和 token 文本。
- 命令形态：`python3 tools/ct_fmt.py FILE...` 输出到 stdout；`--write` 原地写；`--check` 有需要格式化时退出 1。
- **可用性时间表（2026-12-25 D-76，USER 问"什么时候可以使用 ct fmt"；D-77 加速）**：
  ①**现在即可用**——MVP 层（行尾/EOF 规范化）`python3 tools/ct_fmt.py --write/--check`，
  selfhost 131 文件已全量通过 check；②**01-22～01-28** MVP 规则定形（缩进/断行/括号
  口径冻结成文；✅ 2026-12-31 FMT-MVP 提前完成，见下节）；③**01-28～02-03** 首次全量锁形（MVP 层全量固化 + 棘轮挂上）；
  ④**02-04～02-08** **`ct fmt` 子命令（Ct 语法感知版）交付**（D-77 提前，原 03-16～27）——
  "作为编译器原生子命令"的可用时点，先于 LANG-74 迁移；⑤03-19～03-30 终锁窗复核
  新语法面覆盖 + 最终锁形。
- `test/ast/lang69_fmt.sh`：红证（tool 缺失）→ 转绿 5/5；幂等、--check 拒绝/接受。
- 明确限制：本 MVP 不重排/重缩进源布局；首次全量锁形及后续 `ct fmt` CLI 集成仍需单独窗口/任务，不在本次工具产品范围内。

### 首次全量锁形（2026-12-20）

- 使用 `tools/ct_fmt.py` 对 `selfhost` 全部 `.ct` 源做第一次锁形：64 个文件、仅行尾/EOF 规范化（无缩进/注释/token 改动）。
- 重生成 seed，`check-seed` 两轮逐字节；刷新 `lang73-census.tsv` 行数；将 p88 历史指标中的当前 `Emitter.h.ct` 行数 re-pin 为 1846。
- `selfhost/check-all.sh` 16 硬门禁全绿（日志 `.temp/m2/check-all-fmtlockb.log`）。

### FMT-MVP 规则定形（2026-12-31，提前于原窗 01-22～28）

- **交付**：
  - [ct-fmt-mvp-rules.md](../../docs/planning/ct-fmt-mvp-rules.md)——冻结 Ct formatter 规则：
    §2 MVP 层 M1～M8（行尾/EOF/内容原样/命令形态/退出码与原子性/幂等）；
    §3 布局层缩进 I1～I5、断行 L1～L6、括号 B1～B5（供 Ct 版 `ct fmt` 实施）；
    §3.4 非目标（不折行/不重排/不增删花括号）。
  - `tools/ct_fmt.py`：M6 加固——先读全部输入再写，I/O 错误退出 2、stderr 干净报错
    （无 traceback）、`--write` 不产生部分改写；MVP 规范化逻辑不变。
  - `test/ast/lang69_fmt.sh`：扩到 19 项（EOF/空白/CR-only/保留缩进注释字面量/
    `--check` 不写/原子写/缺失输入退出码/规则文档要件）。
- **红→绿证**（`.temp/FMT-MVP/red.out` / `green.out`）：
  - `baseline: d67255acb`
  - red：`bash test/ast/lang69_fmt.sh` → `rc=1`，`lang69_fmt: 10 passed, 9 failed`
    （`--write validates all inputs before writing: rc=1 Traceback...`、规则文档缺失）；
  - green：`rc=0`，`lang69_fmt: 19 passed, 0 failed`。
- **事实注记**：当前树 `selfhost/**/*.ct` 131 文件中 2 个（`grammar/Stmt.h.ct`、
  `grammar/MapBuild.h.ct`）在 5f93fe3b4 之后出现行尾空白漂移；属源码线，FMT-MVP
  不改写，留待 `LOCK-SHAPE1` 锁形统一归一化。
- **范围边界**：本任务只动 `tools/`、`docs/planning/`、`test/ast/` 与卡面/台账，
  不碰 `selfhost/**`；缩进/断行/括号布局由 02-04～08 `FMT-CT` 实施，不改变现有源码布局。

### 首次全量锁形 · LOCK-SHAPE1（2026-12-31，FMT-MVP 规则冻结后）

- **全量固化**：对仓库全部 tracked `.ct`（1956 个）跑 `python3 tools/ct_fmt.py --write`，
  锁定 13 个漂移文件（仅 M1～M3 字节规范化：行尾空白/CR/EOF；不改缩进、注释、字面量、token）：
  `selfhost/ct-ast/grammar/{MapBuild,Stmt}.h.ct`、3 个 `examples/**`、7 个 `test/**`、
  `docs/design/oo-pilot-artifacts/ExprCallCheck.h.ct`；`--check` 零漂移。
- **棘轮挂上**：新增 `tools/gates/fmt_lock_check.py`（正/负 selftest）与
  `tools/check.sh fmt-lock`（selftest + `lang69_fmt.sh` + 全树 `--check`）；接入
  `selfhost/check-all.sh` 13k（不增加 `run_gate` 计数）与 13f 接线负例
  `test/gates/lang69_fmt_wiring.sh`（删接线即红）。
- **棘轮基线重 pin**：`tools/gates/lang73-census.tsv` 2 行（`MapBuild.h.ct` 1191→1190、
  `Stmt.h.ct` 4418→4417）；`Emitter.h.ct` 未变，p88 指标不需改。
- **seed**：`bootstrap/ct-ast` 重签后 `check-seed.sh` 两轮逐字节（round 1 + round 2 fixpoint）。
- **红→绿证**（`.temp/LOCK-SHAPE1/red.out` / `green.out`）：
  - `baseline: 692d086dd`
  - red：`python3 tools/ct_fmt.py --check $(git ls-files '*.ct')` → `rc=1`，
    `13/1956 .ct files need formatting`；
  - green：`rc=0`，`fmt-lock: OK (1956 .ct files canonical)`；
  - `bash test/ast/lang69_fmt.sh` → `19 passed, 0 failed`；
  - `bash tools/check.sh fmt-lock` → OK；`bash test/gates/lang69_fmt_wiring.sh` → OK。
- **门禁**：`tools/check.sh g1`（含 lang73 census）绿；`selfhost/check-all.sh` 全绿；
  seed 两轮逐字节（`.temp/LOCK-SHAPE1/seed.log`）。
- **范围**：仅格式化漂移、夹具/门禁与台账；不改任何编译器语义，无版本号移动。

### Ct 版 `ct fmt` 子命令 · FMT-CT（2026-12-31，D-76/D-77）

- **交付**：
  - `selfhost/ct-ast/cli/Fmt.type.ct`：Ct 语法感知 formatter，复用 `lex::Lexer`
    （单一语法事实源；注释与预处理行（含 `\` 续行）从 token 间隙原样还原）；
    实施规则文档 §2 MVP 层 + §3 布局层（缩进 I1～I5、断行 L1～L6、括号 B1～B4）；
    无 libc 字符串/分配直调、无 `char *` 拼写；工作状态拆为 `FmtWork` 数据行 +
    `FmtText/FmtLex/FmtEmit/FmtFlow` 四个 ≤12 方法助手（D-067 B1-6 type-cap）。
  - `selfhost/ct-ast/main.ct`：`ct fmt [--write|--check] FILE...` 子命令分派；
    `--write` 未变化不写、`--check` 退出 1、用法/IO 错误退出 2；先读全部输入再写
    （无部分改写）。
  - `test/ast/lang69_fmt_ct.sh`（14 项：布局/幂等/MVP/注释字面量预处理保留/
    `--check`/`--write`/原子性/缺失输入/冲突模式/多行嵌套初始化器/语义不变）接线 `selfhost/check-ast.sh`
    gate 8；接线负例扩 `test/gates/lang69_fmt_wiring.sh`（删接线即红）；
    `selfhost/types.tsv` 加 `cli Fmt*` 行、`cli/module.toml` owns/types 同步。
- **红→绿证**（`.temp/FMT-CT/red.out` / `green.out`）：
  - `baseline: 230437878`（红提交 `553dd6485 test(ast): FMT-CT 红`）
  - red：`bash test/ast/lang69_fmt_ct.sh /tmp/ct-seed` → `rc=1`，
    `lang69_fmt_ct: 3 passed, 10 failed`（`ct fmt` 子命令尚不存在）
  - green：`bash test/ast/lang69_fmt_ct.sh /tmp/seedbin2` → `rc=0`，
    `lang69_fmt_ct: 14 passed, 0 failed`
  - 复核轮 2（Checker 打回 B3/L2 嵌套多行初始化器）：
    `baseline: 79917fec4`（红提交 `6d5c9dc52 test(ast): FMT-CT 多行嵌套初始化器红`）→
    red2 `.temp/FMT-CT/red2.out` `rc=1, 13 passed, 1 failed`；
    fix 后 green `.temp/FMT-CT/green.out` `rc=0, 14 passed, 0 failed`
  - 全仓 1957 tracked `.ct` 逐文件幂等检查 0 fail；selfhost 132 文件 token 流
    逐序列相同；格式化后的 selfhost 全量 `--emit-c` 编译通过。
- **seed**：`bash selfhost/gen-seed.sh` 重签（129 `.c` + 131 `.h`，146458 行）；
  `bash selfhost/check-seed.sh` 两轮逐字节（`.temp/FMT-CT/check-seed.log`）；
  `docs/history/p88_metrics.md` `emitted_after` 131622→133077（新增 fmt 单元）。
- **门禁**：`tools/check.sh g0/g1/g4/g6/g7/g8/g9`、`fmt-lock`、`libc-ratchet`、
  `charstr-ratchet`、`adt-signals`、`trait-names`、`oo-gates` 全绿；
  `selfhost/check-seed.sh` 绿（见上）。
- **范围**：不改变任何编译器语义（token 序列不变）；本任务不重排现有源码树，
  `ct fmt` 作为 LANG-74 迁移自归一化入口，终锁窗（03-19～03-30）再全量锁纯 methods 形态。

## REV 核对 · fmt MVP 产物（2026-12-31，计划线席位；D-128 REV 待办闭环）

对 PI 12-30 自判 done 的 `FMT-MVP` 及后续 LOCK-SHAPE1 / `FMT-CT` 做产物级核对（D-76 验收逐条 + golden 固化判据）。**结论：验收全绿，"主体未做"不成立——实质违规是 done 置位先于交付落库**（交付实际落库于 `692d086dd`，与 D-130 修复捆绑同提交；试行报告 §3 第 4 行已按本节证据修正）。

| 核对项 | 证据 | 结果 |
| --- | --- | --- |
| 规则文档定形（D-34） | [ct-fmt-mvp-rules.md](../../docs/planning/ct-fmt-mvp-rules.md) 91 行（§2 M1～M8 + §3 布局层 I/L/B + §3.4 非目标），`692d086dd` 落库 | ✅ |
| 工具 M1～M8 | `tools/ct_fmt.py` 实读核对：LF/行尾空白/EOF、幂等、M6 先读全量再写（无部分改写）、退出码 0/1/2 | ✅ |
| MVP 夹具 | `test/ast/lang69_fmt.sh` 本日实跑 **19 passed, 0 failed**（含规则文档要件检查） | ✅ |
| 锁形真固化 | `fmt_lock_check.py` 为**全树重推导式门禁**（`git ls-files '*.ct'` 全量 × `format_bytes` 逐文件比对 + 正/负 selftest），非快照 golden；本日 HEAD 实跑 `tools/check.sh fmt-lock` → **OK（1959 .ct canonical）**——LANG-74 全库迁移与 CI-HEAD-FIX 之后锁仍成立（1956→1959 为迁移新增文件） | ✅ |
| 锁形验收（D-35） | 全量固化 1956 + 棘轮重 pin（lang73-census 2 行）+ seed 两轮逐字节，卡面与提交 `230437878` 在案 | ✅ |
| `FMT-CT`（D-76 终局形态） | `79917fec4`：复用 `lex::Lexer` + §3 布局层 + 14 项夹具接 check-ast gate 8 + seed 重签两轮逐字节；checker 二轮打回（多行嵌套初始化器）红2→绿2 在案 | ✅ |
| 接线防掩蔽 | `test/gates/lang69_fmt_wiring.sh` 本日实跑 OK（删接线即红、夹具调用不被 `|| true` 掩蔽） | ✅ |

**机制发现（记试行账，不阻塞 DEV）**：
1. PI 在交付落库前置队列 done=1——队列约定"PI 完成任务后必须把 done 置 1 **随台账推送**"被违反；D-128 判据措辞修正为"**交付提交推送后**方可置 done=1"（随批入任务书，与 USER 待批两项一并）；
2. `692d086dd` 将 `FMT-MVP` 交付与 D-130 dev-loop 修复捆绑同一提交（跨任务、原子性差）——与试行报告 §3 第 8 行 sweep 捆绑同类，按"迁移级禁单提交 sweep"纪律一并约束。

`FMT-CT` 夹具需编译产物参数，经 check-ast gate 8 于 check-all/CI 执行；本核对以接线负例验证其不被掩蔽。

### 最终复核锁形 · FMT-LOCK2（2027-01-01，纯 methods + Wave0/M3 新语法面）

- **覆盖复核**：对全树 1962 个 tracked `.ct` 用 `ct fmt` 逐文件跑两遍：
  0 个 I/O/解析错误、0 个非幂等；methods 普通/泛型块（`methods<T> Box<T>`）、
  M3 `unsafe` 函数与空/嵌套块、Wave0 前导点 `.Variant`、`match` `|`/表达式臂、
  `?` 均可格式化且幂等；来源已无固有 `impl X {`（仅夹具负例保留）。
- **发现并修复缺陷**（红→绿）：
  - `Fmt.type.ct::space_rule` 把前导点一律当成员访问贴紧，导致
    `= .A(1)`→`=.A(1)`、`return .A(v)`→`return.A(v)`、`, .B()`→`,.B()`、
    `{ .a = 1, .b = 2 }`→`{.a = 1,.b = 2 }`。修复：仅表达式结尾
    （非关键字标识符/数字/字符串/`)`/`]`）后的 `.` 紧贴，其余补一个空格。
  - 纯 methods 复核顺带修复 LANG-80-MERGE 窄豁免路径匹配：由 `lib/core/...`
    前缀改为 `core/...`、`std/...` 片段，重命名层（`CT_CORE_DIR=.../share/ct/core`）
    的 sh125/f2 由红转绿。
  - `red: baseline 08aadccd1`（红提交 `6df8750b9 test(ast): FMT-LOCK2 新语法面 fmt 红`）：
    `bash test/ast/lang69_fmt_ct.sh /tmp/ct-lock2` → `rc=1, 15 passed, 1 failed`
    （`.temp/FMT-LOCK2/red.out`）。
  - green 实现提交 `5de51e209`：`lang69_fmt_ct.sh` → `16 passed, 0 failed`
    （`.temp/FMT-LOCK2/green.out`）；`sh125_f2.sh` → OK（`.temp/FMT-LOCK2/sh125_new.log`）。
- **锁形/seed/棘轮**：
  - `bash tools/check.sh fmt-lock` → `fmt-lock: OK (1962 .ct files canonical)`
    （MVP 层全量已 canonical，锁形检查器全树重推导零漂移，无新增 pin 变动）。
  - `bash selfhost/check-seed.sh` → OK（129 `.c` + 131 `.h`，两轮逐字节；
    `.temp/FMT-LOCK2/check-seed-final.log`）；seed 重签 150666 行。
  - `p88_metrics`：`emitted_after` 137003→137020 已同步，9 passed / 0 failed。
  - `bash tools/check.sh ratchets` → 全 OK（charstr 6821、libc 各计数与 ADT/
    trait-name 均未动，无棘轮重 pin 需求）；`g0/g1/g4/g6/g7/g8/g9`、`ws-scope`、
    `lang69_fmt_wiring` 全 OK。
  - 说明：HEAD 既有 `check-all` 红（M3 默认 warn 的 p32 legal manifest/p69 fp、
    LANG-80 DG-09 等）非本任务引入，未代改，已在卡面如实登记。
