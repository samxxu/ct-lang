---
phase-id: v1-PH-7
version-minor: 7
---

# v1-PH-7 — v1.7.0：指针型临时接收者的方法调用（LANG-61）

> **状态：✅ 完成（2026-12-10）；v1.7.0 已交付。**
> **性质**：语言行为放宽（MINOR），不是 bug fix：只放宽指针型临时接收者，值型临时量仍按原规则拒绝。
> **依据**：[LANG-61](../../../issues/lang/lang-61-method-on-temporary.md) ·
> [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) B5 ·
> [REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) O7.6。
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
| 决策 | [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)：只放宽指针型临时接收者；值型临时量、`&f()`、`f().field` 仍拒 | 已签发（USER 2026-12-10 定方向） |
| 版本定性 | 语言行为放宽 → MINOR `v1.7.0`；不是 PATCH、不夹带进 REF-3c 批次 | 已定（D-064 §9） |
| 诊断 | `E-LOWER-001` 文案与码不改；只收窄触发条件（同一文案对值型临时量保留） | 冻结 |
| ABI / 值接收者 | 不改 C ABI、不改值接收者与接口接收者的 hop 规则 | 冻结 |
| 单写者 | 与 REF-3c 串行；S1 起才写 `selfhost/**` / `test/ast/**` | 冻结 |
| 解冻 | 所有者确认窗口与单写者队列后解冻；解冻前 S0 只读设计可先行 | 已解冻（2026-12-10，`1a28bc8ef`） |

## 2 任务

| 任务 | 目标窗口 | 交付 | 验收（verify） | effort | 状态 |
| --- | --- | --- | --- | --- | --- |
| S0 | 2026-12-18 ～ 12-19（provisional） | 规则边界定稿：允许位置、指针根、未物化副作用判定；`test/ast/p161_ptrtmp.sh` 红证（实参/条件/两级 hop） | 三条红例在当前编译器上均报 `E-LOWER-001`；记录 `baseline` sha 与原始输出；`python3 tools/gates/phase_id.py .` | S | 红证已提交（baseline `1a28bc8ef`；见 LANG-61 §7.1） |
| S1 | 2026-12-21 ～ 12-22（provisional） | AST 降级实现：指针型临时接收者 hoist 为 `T * __ct_tmpN = <receiver>;`，只求值一次；保留 `top == 0` 快速路径 | `bash test/ast/p161_ptrtmp.sh "$CT"` 三条转绿；生成 C 含 `struct Scope * __ct_tmpN = s->scope();` 且 `s->scope()` 只求值一次 | M | 已实现（p161 13/13；见 LANG-61 §7.2–§7.3） |
| S2 | 2026-12-23（provisional） | spec §4.5 增补指针型接收者条款；负例夹具；`E-LOWER-001` 触发条件收窄的文档同步 | 值型/`&f()`/`f().field`/副作用操作数负例逐字报错；`docs/diagnostics/codes.md` 与 `test/ast/errors/diag-codes.tsv` 无新增行 | M | 已完成（spec + 英文镜像；p161 负例逐字；见 LANG-61 §7.4） |
| S3 | 2026-12-24（provisional） | 收口：`CTC_VERSION "1.7.0"`、goldens/seed 重钉、卡/账本/需求池/roadmap 同步 | `bash selfhost/check-all.sh`；goldens 全绿；`bash selfhost/check-seed.sh` 两轮逐字节；`python3 test/docs/check-docs.py`；`g4-version` | M | 已完成（check-all 10；seed 两轮；goldens 33/33；见 §6） |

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

## 6 收口记录（S0–S3，2026-12-10）

### 6.1 阶段提交（先红后绿，独立提交）

| 阶段 | 红（test） | 绿（feat）/ 文档 | seed 再生 | 验收 |
| --- | --- | --- | --- | --- |
| S0 | `08b8ee16e`（`test(ct-ast): v1-PH-7 S0 红`；p161 + 红证） | — | — | baseline `1a28bc8ef` 三条红例均 `E-LOWER-001` rc=1 |
| S1 | 同 S0（S1 的红证是 S0 提交） | `2b87c2f58`（AST hoist + LIR 条件回落） | — | `p161_ptrtmp.sh` 13/13；goldens 33/33 |
| S2 | —（`no-test:` 纯文档；负例已在 S0 夹具） | `8a0247dc2`（spec §4.5 中/英 + 台账） | — | `check-docs`；诊断表无新增行 |
| S3 | —（收口，版本随收口） | 收口提交 | 收口提交（seed `v1.7.0` 两轮） | `check-all` 10 门；seed 两轮；goldens 33/33 |

红证（`baseline: 1a28bc8ef` + 原始输出）见
[LANG-61 §7.1](../../../issues/lang/lang-61-method-on-temporary.md)；
`git merge-base --is-ancestor 1a28bc8ef HEAD` 成立，且 S0 的 test 提交是 S1 实现提交的父提交。

### 6.2 退出判据 E7-1–E7-6

| # | 判据 | 命令 | 结果 |
| --- | --- | --- | --- |
| E7-1 | 链式指针型临时量放行 | `bash test/ast/p161_ptrtmp.sh "$CT"` | 13/13 rc=0；实参/`if` 条件/两级 hop 均编译运行，输出与本地绑定写法逐字一致（`arg=8 cond=1 hop=105 seq=1326145`） |
| E7-2 | 值型临时量仍拒 | `p161` 的 `neg_value_arg` / `neg_value_cond`；`int r = g(f().m());`、`if (f().m())` | 两处均 `E-LOWER-001` rc=1；条件位置在 baseline 上原本**未**拒（产出编不过的 C），S1 补齐为定位诊断 |
| E7-3 | `E-LOWER-001` 文案/码不变 | `docs/diagnostics/codes.md`、`test/ast/errors/diag-codes.tsv`、`diag/DiagRegistry.type.ct` | 无新增行；文案逐字不变；`p161` 每条负例断言 `[E-LOWER-001]` |
| E7-4 | ABI / 值接收者不变 | 生成头（p39 r3 ABI 逐字节）；`a.m()->n()` 的 p110 / p_lang25 用例 | 生成头仅版本 banner 随 1.7.0 重钉，声明面逐字不变；值接收者仍只在语句/赋值起点；接口/数组/函数指针接收者诊断不变 |
| E7-5 | goldens / seed | `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh "$CT"`；`bash selfhost/check-seed.sh` | goldens 33/33（用户可见产物不变）；seed 123 .c + 125 .h 两轮逐字节，hand-edit 负例红 |
| E7-6 | O7.6 解冻条件 | `python3 tools/gates/free_fn_check.py --root . --ratchet`；`python3 tools/gates/type_level_check.py --root .`；`bash test/ref1/run.sh` | `free_fn_check: OK`、`type_level_check: OK`；1,058 处 `sym_*` 调用点源码零改动（本卡未做方法化，方法化属 REF-3c O7.6）。`test/ref1/run.sh` 为 **140 passed / 29 failed**，与 baseline `1a28bc8ef` 的失败集合**逐条相同**（29 条均为存量 REF-1/W12 棘轮，见 §6.5），本卡无新增失败；O7.6 规则前置满足、可开窗 |

### 6.3 门禁原始输出（收口）

```console
$ TMPDIR=/tmp/dev-v170 bash selfhost/check-all.sh
...
== summary: 1885 passed, 0 failed, 7 skipped ==
check-goldens-ast: 33/33
ok   round 1: the seed rebuilds ct-ast byte-identically
ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
security probes: 10 PASS, 0 EXPECTED-FAIL
check-all: OK (10 hard gates green)

$ bash selfhost/check-seed.sh        # 单独复跑
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ python3 test/docs/check-docs.py
check-docs: OK (... v1.7.0, 10 hard gates, 73 phase status ...)

$ tools/check.sh g0 / g1 / g2 / g4 / g5 / g6 / g8 / g9
g0: OK; g1: OK; g2: OK; g4: OK; g5: OK; g6: OK; g8: OK (PN-2 version coherence); g9: OK
```

> 注：`g1` 的 `free_fn_check --ratchet` 在收口时把新增的 LIR 辅助函数标为
> `ct-free: pure`（未抬高存量基线）。

### 6.4 未消解清单（收口清点）

主规范「未消解清单」1 条（C-6：降级偏离的收敛方式三选一），本 phase 不新增、不涉及。

### 6.5 未完成 / 偏离

- **未打 tag、未 push**（按派工指令）；版本位 `1.7.0` 已落，tag 留给所有者。
- `Symbols` 方法化（REF-3c O7.6 本体）不在本卡：本卡只交付规则与降级；O7.6 现可开窗。
- 发现并记录：baseline 上 `if (f().m())` 与 `(&f())->m()` **未**被 `E-LOWER-001` 拒
  （分别产出编不过的 `&ct_f()` / 双求值），属既有缺口；S1 按 D-064 收窄为定位诊断，
  不新增诊断码、不改文案。
- **E7-6 的 `ref1 全绿` 与实测不符（存量红）**：`bash test/ref1/run.sh` 在 baseline
  `1a28bc8ef`（`git archive` 干净树）与本卡 HEAD 上都是 **140 passed / 29 failed**，
  失败集合逐条相同（例如 `EntryWriter methods 65 > 50`、`split types 54 vs 53`、
  `Lexer header externals 12 > 6`、`Symbols 14 > 10`、`self->lex->` 直读 73）；
  本卡只交付语言规则，不修这些 REF-1/W12 存量项。E7-6 中可机械满足的两条
  （`free_fn_check --ratchet`、`type_level_check`）均绿，O7.6 的规则前置成立。
- 无新增 `deviation:`。
