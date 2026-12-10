---
phase-id: v1-PH-7
version-minor: 7
---

# v1-PH-7 — v1.7.0：指针型临时接收者的方法调用（LANG-61）

> **状态：解冻（2026-12-10）；S0/S1 开工。**
> **性质**：语言行为放宽（MINOR），不是 bug fix：只放宽指针型临时接收者，值型临时量仍按原规则拒绝。
> **依据**：[LANG-61](../../../issues/lang/lang-61-method-on-temporary.md) ·
> [D-064](../../decisions/D-064.md) · [D-067](../../decisions/D-067.md) B5 ·
> [REF-3c](../../planning/ref3c-free-function-closeout.md) O7.6。
> **版本位**：`1.7.0`（`MINOR = 7`）；不改 ABI、不改值接收者规则。
> **Owner**：REQ（卡/验收）· ARCH（规则边界）· DEV（parser/AST/emit）· VERIFY（红/绿证）· REVIEW（签收）。
> **签收**：待所有者解冻后签（EDITOR/REVIEW/USER）。

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-7`（`MINOR = 7` ↔ `v1.7.0`） |
| 目标 | 只放宽“指针型临时接收者”的方法调用，使 `s->scope()->find_var(n)` 在实参/条件/链式中间节可用；值型临时量仍拒 |
| 范围 | S0–S3（§2）；只做 LANG-61 / D-064；不放宽值临时量与 `&f()` |
| 非目标 | 不做值型临时接收者放宽、不做 `f().field->m()`、不改语法/新运算符、不保留 `Symbols` facade、不改 C ABI |
| 交付物 | S0 规则/边界/红证；S1 AST 降级实现；S2 spec/夹具/负例；S3 goldens/seed/版本收口 |
| 任务清单 | §2（4 项，开卡冻结） |
| 退出判据 | E7-1–E7-6（§3，开卡冻结） |
| 依赖 | `v1.6.0` 已收口（`v1-PH-6`）；D-064 方向已定；D-067 B5 已裁；窗口由所有者解冻 |
| 规范版本 | `1.18.0` |

## 1 入口与约束

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 决策 | [D-064](../../decisions/D-064.md)：只放宽指针型临时接收者；值型临时量、`&f()`、`f().field` 仍拒 | 已签发（USER 2026-12-10 定方向） |
| 版本定性 | 语言行为放宽 → MINOR `v1.7.0`；不是 PATCH、不夹带进 REF-3c 批次 | 已定（D-064 §9） |
| 诊断 | `E-LOWER-001` 文案与码不改；只收窄触发条件（同一文案对值型临时量保留） | 冻结 |
| ABI / 值接收者 | 不改 C ABI、不改值接收者与接口接收者的 hop 规则 | 冻结 |
| 单写者 | 与 REF-3c 串行；S1 起才写 `selfhost/**` / `test/ast/**` | 冻结 |
| 解冻 | 所有者确认窗口与单写者队列后解冻；解冻前 S0 只读设计可先行 | **未解冻** |

## 2 任务

| 任务 | 目标窗口 | 交付 | 验收（verify） | effort | 状态 |
| --- | --- | --- | --- | --- | --- |
| S0 | 2026-12-18 ～ 12-19（provisional） | 规则边界定稿：允许位置、指针根、未物化副作用判定；`test/ast/p161_ptrtmp.sh` 红证（实参/条件/两级 hop） | 三条红例在当前编译器上均报 `E-LOWER-001`；记录 `baseline` sha 与原始输出；`python3 tools/gates/phase_id.py .` | S | 红证已提交（baseline `1a28bc8ef`；见 LANG-61 §7.1） |
| S1 | 2026-12-21 ～ 12-22（provisional） | AST 降级实现：指针型临时接收者 hoist 为 `T * __ct_tmpN = <receiver>;`，只求值一次；保留 `top == 0` 快速路径 | `bash test/ast/p161_ptrtmp.sh "$CT"` 三条转绿；生成 C 含 `struct Scope * __ct_tmpN = s->scope();` 且 `s->scope()` 只求值一次 | M | 已实现（p161 13/13；见 LANG-61 §7.2–§7.3） |
| S2 | 2026-12-23（provisional） | spec §4.5 增补指针型接收者条款；负例夹具；`E-LOWER-001` 触发条件收窄的文档同步 | 值型/`&f()`/`f().field`/副作用操作数负例逐字报错；`docs/diagnostics/codes.md` 与 `test/ast/errors/diag-codes.tsv` 无新增行 | M | 已完成（spec + 英文镜像；p161 负例逐字；见 LANG-61 §7.4） |
| S3 | 2026-12-24（provisional） | 收口：`CTC_VERSION "1.7.0"`、goldens/seed 重钉、卡/账本/需求池/roadmap 同步 | `bash selfhost/check-all.sh`；goldens 全绿；`bash selfhost/check-seed.sh` 两轮逐字节；`python3 test/docs/check-docs.py`；`g4-version` | M | 待开工（冻结） |

> 窗口是 provisional，不是日期承诺：上一项未收口，下一项不因日期自动开工（单写者队列规则）。
> S1 的红证是 S0 的提交，S1 实现提交必须是其子提交（格式同 LANG-59/LANG-60 §7）。

## 3 退出判据（E7-1–E7-6，二值）

| # | 判据 | 命令 / 锚点 | 通过条件 |
| --- | --- | --- | --- |
| E7-1 | 链式指针型临时量放行 | `bash test/ast/p161_ptrtmp.sh "$CT"` 三条 | 实参、`if` 条件、两级 hop 中间节均 rc=0，运行结果与本地绑定等价写法逐字一致 |
| E7-2 | 值型临时量仍拒 | `int r = g(f().m());`、`if (f().m()) { }` | 仍报 `E-LOWER-001`，rc=1 |
| E7-3 | `E-LOWER-001` 文案/码不变 | `docs/diagnostics/codes.md`、`test/ast/errors/diag-codes.tsv` | 无新增行；文案逐字不变，只收窄触发条件 |
| E7-4 | ABI / 值接收者不变 | 生成头/导出面；`a.m()->n()` 既有 hop 规则 | C ABI 无变化；值接收者、接口接收者、数组/函数指针接收者行为不变 |
| E7-5 | goldens / seed | `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh "$CT"`；`bash selfhost/check-seed.sh` | 用户可见 goldens 不变；`selfhost` 内部 hoist 行与 seed 同 commit 重钉，两轮逐字节 |
| E7-6 | O7.6 解冻条件 | `Symbols` 方法化后 1,058 处调用点；`free_fn_check --ratchet`、`type_level_check`、ref1 | 调用点源码零改动；`free_fn_check` / `type_level_check` / ref1 全绿；满足后 REF-3c O7.6 才可开窗 |

## 4 不做什么

- 不放宽值型临时接收者的位置限制；
- 不放宽 `&f()`、`f().field->m()`、`(&agg).x->m()` 等指向值临时对象的指针；
- 不为 1,058 处调用点改语法、加新运算符或新糖；
- 不保留 `Symbols` facade，不新增 `ct-free: facade`；
- 不改 C ABI、诊断码/文案、goldens 语义期望；
- 不把本卡改动夹带进 REF-3c 的批次 commit。

## 5 开卡记录

- 2026-12-10：D-067 O7.0 B5 改判：`Symbols` 方法化，1,058 处链式调用不改；语言规则转 LANG-61 / D-064。
- 2026-12-10：所有者定方向：只放宽指针型临时接收者；值型临时量仍拒。
- 2026-12-10：开 `v1-PH-7` / `v1.7.0`，状态冻结（待排期/所有者解冻）；REF-3c O7.6 继续冻结至本卡 E7-6 满足。

## 6 收口记录

- 2026-12-10 S0：规则边界按 D-064 §2–§4 定稿（允许位置/指针根/未物化副作用）；
  `test/ast/p161_ptrtmp.sh` 三条红例在 `baseline 1a28bc8ef` 上均报 `E-LOWER-001`（rc=1），
  原始输出见 [LANG-61 §7.1](../../../issues/lang/lang-61-method-on-temporary.md)。
- 2026-12-10 S1：AST `hoist_scan` 对指针型接收者（消费调用 aux 8 / 10、根是指针拼写、
  左侧无未物化副作用）在 `top == 0` 处放行并 hoist；条件路径收窄为“值型仍拒”（含
  `if (f().m())` 与 `&f()`）；LIR 条件对值型接收者回落到 AST 复核。p161 13/13，
  生成 C 每 hop 只求值一次，goldens 33/33 不变。
- 2026-12-10 S2：spec §4.5（中/英）增补指针型接收者条款与仍拒清单；
  `E-LOWER-001` 文案/码与诊断表无新增行；负例逐字断言留在 p161。
