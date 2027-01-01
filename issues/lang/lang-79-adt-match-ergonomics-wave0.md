---
id: LANG-79
title: "ADT/match 工效 Wave 0：Option/Result×match×?、tag-match 发射 C switch、主语/简写工效"
status: open
area: lang
severity: P1
opened: 2026-12-25
confirmed-by: USER（2026-12-25 "按你的推荐来落库吧"——采纳外部 proposal 四项裁定）
window: 02-25～03-10（D-132 定窗：插 M3 前，battle lang79-window-1 采 A）
---

# LANG-79 · ADT/match 工效 Wave 0（E1+E2+E3）

## 背景

外部报告 + proposal（快照 `e3d240ade`）实测：selfhost 7 个 enum 全无 payload、
75 处 match 中 84% 为合成 cast `match ((Enum){ .tag = k })`、2,784 份 `#define`
标签副本、90 条 strcmp 链。根因 = ADT/match 当前**比 C switch/else if 更啰嗦**。
中文译稿：[2026-12-25-external-adt-match-analysis-zh.md](../docs/reviews/2026-12-25-external-adt-match-analysis-zh.md)；
proposal 存档：[2026-12-25-external-adt-match-proposal-en.md](../docs/reviews/2026-12-25-external-adt-match-proposal-en.md)。

USER 裁定（D-78，2026-12-25）：E1=Option A；E3a=`.Variant`；E6=(a)（归 LANG-15）；
先 Wave 0（E1+E2+E3），E4/E5/Wave1/Wave2 缓行；排期走选项三（度量随批 SH-230 +
本卡立卡 + **02-03 锁形复核时定窗**）。

**D-79 追加（同日，USER 批"同意你的建议，落库吧"）**：Claude 版 proposal
（[zh](../docs/reviews/2026-12-25-claude-adt-adoption-proposal-zh.md) /
[en](../docs/reviews/2026-12-25-claude-adt-adoption-proposal-en.md)）与 antigravity 版
大面积重叠，裁定**合并采纳**：A1/A3/A5/A6 追加进 Wave 0（见下节），W1 与 Wave 1 试点
合并同批，NodeView/W3 挂备选窗（Wave 1 数据后启动），W4 维持缓行，
Decision D 取选项 A 的"allow"半版（正式 D-xxx 决策文本随本卡定窗批一并落）。

## 范围（Wave 0 三项）

- **E1（Option A 零 ABI 桥）**：`pat_classify`/`pat_parse_atom` 识别内建
  `Option<T>`/`Result<T,E>` 为双变体虚拟 ADT（`Option.Some(v)` 条件 `.has != 0`
  payload `.value`；`Result.Ok(v)`/`Result.Err(e)` 同理），语句 + 表达式 match
  均支持；穷尽性要求两臂或 `_`；`?` 降级零改动；**不迁移** lib/core 结构体布局；
  S6b 遮蔽优先级不变。
- **E2（tag-match 发射 C switch）**：谓词 `match_is_switchable`（无 guard 且各臂
  仅测顶层 `.tag` 或标量字面量，含 `|`）→ 发射干净 `switch (_ct_matchN.tag)`；
  穷尽 ADT match 尾臂并 `default:`（**用 `abort();` 路线，不用
  `__builtin_unreachable()`**——SH-189 严格 C99 兼容）；非 switchable 发射器
  去掉 `if (1 && (...))` 冗余。注意：改变 emitted C → seed 重 pin + SH-194
  棘轮基线重算。
- **E3（主语与简写工效）**：E3a 前导点 `.Variant` 简写（0 歧义，`.` 不开头的
  标识符）+ 0 元变体省 `()`；E3b match 主语静态类型推断修复（方法调用/解引用
  链 `match (ar->node(n)->kind)`）+ 复合字面量内 `self`→`_self` 改写
  （dogfooding §3.6）；E3c 臂内早退 = **决策挂起项**（labeled break vs
  match-表达式化，不得重载裸 `break`——与外层循环 break 冲突）。

## D-79 追加范围（Wave 0 并入四项）

- **A1 `T.from_tag` 受检视图转换**：越界 tag **trap**（诊断点名类型与值，不走强制 `_` 臂——
  静默错臂问题不消失只换位置）；`--types` lint 报手写 `(T){ .tag = k }`。闭环运行时红证：
  越界 tag 静默落末臂（Claude 实测 raw=99 返回末变体值，无诊断无陷阱）。夹具
  `test/ast/<lang>_from_tag/`：越界非零退出 + 固定消息。
- **A3 表达式 match 臂类型统一**：整数字面量臂沿用已确立类型、ternary 臂可推断
  （现红：`match arm yields 'int', but an earlier arm yields 'long'` /
  `cannot determine the type yielded by this match arm`）。
- **A5 通配 lint `match-wildcard-over-kind`**：≥8 变体 ADT 上的 `_` 告警，
  `/* ct: wildcard-ok <reason> */` 豁免；用户 opt-in，**selfhost 先 report mode**
  （check-all 报告不失败），计数以 `wildcard_kind`（降）入棘轮（可并入 SH-230 口径）。
- **A6 switch 发射实验并入 E2 验收**：以 selfhost 自编译时长为准（5 次取中位），
  **≥3% 更快且 C 可读才采纳**，否则记"not adopted"+数据归档。

**备选窗（不定本卡范围）**：NodeView/Arena.view typed-view（W3a–d，覆盖 semantics/emit/
grammar/lir 四域，约 7–8 个 M 切片）——以 Wave 1 六试点的 LOC/编译时数据为启动条件，
不与 Wave 1 并行全开；W1（Texpr 调用目标）与 Wave 1 试点合并同批；W4 维持缓行
（与 D-78 Wave 2 同口径）。G-1…G-8 终态目标（G-3 视图 match 63→0 等）作为方向值，
Wave 1 数据落地后再锁死阈值。

## D-80 修订（2026-12-25，antigravity 深挖分析后 USER 三项裁定 2/3 + 3/3）

依据 [D-104](../decisions/D-104.md)（Path 2 正式化）与 antigravity 深挖分析
（[zh](../docs/reviews/2026-12-25-antigravity-data-model-adt-deep-dive-zh.md) /
[en](../docs/reviews/2026-12-25-antigravity-data-model-adt-deep-dive-en.md)，快照 `d844ae0b0`）：

- **单体 84 变体按值 `NodeView`（上文 D-79 备选窗）撤销**：实测每读 ~64 B 拷贝 +
  双 84 路分派、写侧 0 保护，ROI 弱。替换为三件套——①M6 类型化 `NodeKind` tag
  （E6a/LANG-15 联动，零布局改动灭 1,357 份 `#define N_*` + 29 合成 cast）；
  ②类型化 `Arena` builder（top ~15 kind，保护写侧）；③窄视图（4–12 变体，按需）。
- **M2–M5（TIR/LIR 内嵌载荷 ADT，原 W4/Wave 2 缓行）提前**：Lblock.term → Lstmt.body
  （旗舰：248 B → 136/96 B，−45~61%）→ Lexpr.body → TIR 三行（兑现 spec §4.75）。
  依据 = 0 下游写（写一次 IR）+ 零拷贝指针 match 已支持 + `adt_owns==0` 零 extern。
  每行一切片、可独立回退；与 Wave 1 衔接窗随 02-03 复核统一定，本卡不锁。
- **M7 闸门**：AST 全量 ADT 化（子 arena）严格闸在退役 legacy `EmitWriters` 上，挂 v2.0 班车。
- **E2 验收追加**：`match_is_switchable` 处理指针 ADT 主语
  （`match (&s->body)` → `switch (_ct_match0->tag)`）。

## 缓行项（本卡不实施，试点后另卡）

- **E4 字符串字面量模式**（P2）：`const char *` NULL 安全 strcmp 降级 + `Str`
  先比 len 再 memcmp；与 SH-194 libc 棘轮协同（Wave 1 试点后）；
- **E5 借用绑定 + 严格 C99 表达式 match**（P2）：**并入 [LANG-56](lang-56-match-binding-ownership.md)**
  （`ref x`/`&x` 命名归 LANG-56 统一裁定），不另立设计；
- **Wave 1 试点**：6 个小结构体转真 payload ADT（Warn/Lrawc/Lcleanup/Tcleanup/
  LowerConfig/Tedge）+ Option/Result 狗粮 + 34 条 tag else-if 链清理（E1–E3
  落地 + seed 重引导后执行）；
- **Wave 2 结构清理**：Lstmt 42 字段拆分（净行数 +20~40，收益在 RSS −50~65%
  与跨变体字段误用编译期拦截）——Wave 1 验证后评估。

## 验收

- A1：E1——内建 Option/Result 语句 + 表达式 match 可用，`?` 不破坏；owning
  payload ASan 0 错；存量 golden 逐字节不变（新夹具 `test/ast/adt_builtin_opt_res/`）。
- A2：E2——switchable match 发射 C switch（`if (1 &&` 在 switchable 上归零）；
  穷尽 ADT match 在 `-Wall -Wextra -Werror=return-type` 下无死尾 return；
  seed 两轮逐字节重 pin 后 check-all 绿。
- A3：E3——`.Variant`/0 元省略/方法调用主语/复合字面量 self 正负例
  （`test/ast/adt_shorthand_subj/`）。
- A4：度量——SH-230 五信号挂上后本卡落地时 `synthetic_match_cast` 与
  `if (1 &&` 计数只降不升。
- A5：D-79 追加——A1 `from_tag` 越界陷阱夹具红→绿（固定消息）；A5 lint report-mode
  报告出现在 check-all 输出；A6 实验出结论（采纳或 not adopted）并附数据归档。

## D4b 语义债 carrier

- SH-195 D4b（`synthetic_match_cast` 63→0、`payload_adt_enums≥6`、
  `payload_match_arms≥50`）的单一 carrier = [LANG-80](lang-80-d4b-payload-adt-match.md)；
  与本卡 Wave 1/2/E6a、D-104 M2–M5 对齐；不并入 D2 的 18 处挂账。
- SH-230 pin 保持 `63/32/2156/0/0`，本卡不重钉。

## 窗口

**02-03 锁形复核时定窗**（D-78 选项三）。候选：LANG-76 后（02-20 前插 5–8 天，
M3 顺延）或 M3 后（03 月下旬，主排期 +1~2 周）。定窗权重：若在 LANG-74 迁移
（02-12）之前落地 E6a/E2/E3，迁移批直接产出干净形态——但 E6a 归 LANG-15 需
先行。SH-195 收口进度为决策输入。

## 处置（DEV，2027-01-01）

实施提交：本轮 `feat(lang79)`（红提交 `e2e0a4525 test(lang79): A3 表达式 match
臂类型统一 红`、`a58a6e439 test(lang79): Wave0 E1/E2/E3/A1/A5 红`，
`baseline: 95d15fa66`）。

- **E1（内建 Option/Result 虚拟 ADT 桥）**：`StmtMatchNs::bridge_adt` 把
  `Option<T>` / `Result<T, E>` 实例（含源拼写经 `ct_inst_resolve` 解析）建/取为
  `bridge=1/2` 的虚拟 ADT 行；`Symbols.type.ct` 的 `adt_from_type` 跳过桥行，
  普通 struct 布局、`?` 与 S6b 遮蔽优先级不变。语句与表达式 `match` 都能
  识别 `Option.None()/Some(v)`、`Result.Err(e)/Ok(v)`（指针主语 `.has`/`.ok`），
  穷尽性要求两臂或 `_`。
- **E2（tag-match 发射 C switch）**：`EmitWriters.h.ct` 新增
  `match_is_switchable`，对无 guard、臂条件仅顶层 `.tag`/标量字面量（含 `or`）、
  臂内无 `break`/`continue` 的 match 发射 `switch (_ct_matchN.tag)`（指针主语
  `->_`），穷尽 ADT 尾接 `default: { extern void abort(void); abort(); }`；
  非 switchable 路径去掉冗余 `if (1 && (...))`。`test/goldens/ast/30_adt_match.c`
  按新发射重签；`docs/history/p88_metrics.md` `emitted_after` 重签
  133711→136440。
- **E3（主语与简写）**：`pat_parse_atom`/`ppa_variant` 支持前导 `.Variant`
  与零字段变体省略 `()`；`parse_match`/`parse_match_expr` 沿用方法调用/解引用链
  的静态类型推断；`EmitterCore.type.ct` 与 `lir/LowerExpr.type.ct` 把方法体内
  复合字面量/初始化器的 `self` 改写为 `_self`。
- **A1（`from_tag` 受检视图）**：`Expr.h.ct` 解析 `T::from_tag(k)` /
  `T.from_tag(k)` 为受检 ADT 构造；`EmitWriters.h.ct` 发射边界检查，越界时向
  stderr 打印类型与值并 `abort()`；`--types` 对手写 `(T){ .tag = ... }` 报
  `hand-written ADT view ... use ...::from_tag(...)`。
- **A3（表达式 match 臂类型统一）**：整数字面量臂沿用已确立的整数类型，
  ternary 分支与整数字面量可统一推断；真实冲突诊断保持原样。
- **A5（通配 lint + 度量化）**：`--types` 对 ≥8 变体 ADT 上的 `_` 臂报
  `match-wildcard-over-kind`，本行或上一行 `/* ct: wildcard-ok <reason> */`
  豁免；`tools/dogfood_metrics.py` / `dogfood_adt_check.py` 新增第六信号
  `wildcard_kind`（down-only，pin=50），`tools/check.sh ratchets` 报告
  `[match-wildcard-over-kind report: wildcard_kind=50]`。
- **A6（switch 自编译度量）**：见下节数据表。
- **门禁 / seed / 文档**：`tools/gates/lang73-census.tsv` 重签（Expr/ExprAdtCtor/
  EmitWriters 等行数）；`docs/language-spec.md` 新增 LANG-79 Wave 0 工效节与目录
  锚点；`bootstrap/ct-ast` + `bootstrap/MANIFEST.sha256` 重签（129 `.c` + 131 `.h`，
  149839 行），`bash selfhost/check-seed.sh` OK（两轮逐字节 + hand-edit 负例红）；
  `test/ast/lang79_wave0.sh`、`test/ast/lang79_a3_arm_types.sh` 接入
  `selfhost/check-ast.sh`。

**红→绿证**（`.temp/LANG-79/`）：

- `baseline: 95d15fa66`（红提交 `e2e0a4525` + `a58a6e439`）
- red：`bash test/ast/lang79_wave0.sh .temp/ct-seed` → `rc=1`，
  `2 passed, 10 failed`（E1 `match arm names 'Result', which is not an ADT` /
  E2 `expected a pattern` / E3 `expected a pattern` / A1
  `no function of that name in that namespace` / A3
  `match arm yields 'int', but an earlier arm yields 'long'` /
  A5 `>=8-variant wildcard was not reported`）；
  `bash test/ast/lang79_a3_arm_types.sh .temp/ct-seed` → `rc=1`，
  `1 passed, 1 failed`。
- green：`bash test/ast/lang79_wave0.sh .temp/ct-l79new` → `rc=0`，
  `13 passed, 0 failed`；`bash test/ast/lang79_a3_arm_types.sh .temp/ct-l79new` →
  `rc=0`，`2 passed, 0 failed`；关联夹具 `p84_match`、`p84_errors`、
  `p84_layout`（26/0）、`l29b5_match_expr`、`l29b1_recursive`、`l29b3_glue`、
  `l56_match_ownership`、`p86_adt_generic`（14/0）全绿。

### A6 自编译度量（5 次取中位）

统一命令（同一源码树，`ct build --emit-c -I selfhost/ct-ast
selfhost/ct-ast/main.ct`，每次写全新输出目录）：

- baseline（旧发射，`.temp/ct-seed`）：316s / 307s / 462s / 462s / 461s →
  **中位 461s**；
- switch 发射（新编译器 `.temp/ct-l79new`）：285s / 306s / 462s / 461s / 460s →
  **中位 460s**（差 +0.2%，未达 ≥3% 门槛）。

**结论：not adopted（未达 ≥3% 门槛）**；数据归档于本节与
`.temp/LANG-79/a6-*.log`（`old{A,B,C,D}` / `new{A,B,C,D}` 原始输出）。E2 的 switch
发射按 A2 功能验收保留（switchable 判定与 C 可读性测试通过），不把它宣称为性能优化。

### 收口补丁（G7 修复）

- 标量 match 的 `switch` 条件发射为 `(int)_ct_matchN`，消除 `-Wswitch-bool`
  （`test/ast/303_adt_literal_pattern` 的 bool 主语警告）；
- 三个 LANG-79 夹具（`adt_builtin_opt_res`、`adt_shorthand_subj`、
  `lang79_from_tag`）登记 `test/c-boundary-allow.tsv`（stdio/stdlib C 互操作）；
- seed/manifest 按修复后发射重签；`tools/check.sh g7` 绿
  （secret scan 0 hits + seed lock matches + check-warnings green）。
