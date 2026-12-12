# OO 重构交接（GLM，2026-12-12）

> 交接对象：GLM（接续 DEV/REQ 角色）。
> 唯一排期：[oo-refactor-schedule.md](oo-refactor-schedule.md)；任务板：[oo-task-board.md](oo-task-board.md)。
> OO 是维护性重构：**不进 phase、不 bump 版本**。当前产品版本 `v1.7.11`。

## 1 快照

| 项 | 值 |
| --- | --- |
| HEAD | `3ed851bd6`（`docs(issue): SH-181 strict 夹具误拒`） |
| 版本 | `CTC_VERSION 1.7.11` |
| 分支 | `main`，工作树干净 |
| OO 进度 | S0 完成、S0.5 完成、S1-01–S1-04 完成 |
| issue 台账 | 481 条；`open=29` |

## 2 已完成

```text
S0-01…08     冻结/映射/DDR schema/checker/批次卡/c-name/B6b 立案/复签
S0.5-01…06   owner/c_name 清零、517/517 DDR、checker、REV PASS、收口
S1-01        6 const view + graph_has_cycle
S1-02        B1–B6 删除 6 个 ct_Tmod* facade；grep ct_Tmod=0；legacy=0
S1-03        141 写穿归零；view_writes=0 host_writes=0
S1-04        tmod_adt_add_* -> adt_view_add_* 别名归一
```

关键证据：

```text
python3 tools/check-oo-view.py --report
const_views=6 mutable_views=0 legacy_accessors=0
view_writes=0 host_writes=0 view_method_calls=0

python3 tools/check-oo-ddr.py --check
covered=517 excluded=38 missing_ddr=0 bad_section=0

CT_C_BOUNDARY=allow bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

## 3 当前门禁的真实状态

默认 strict 下 `check-ast` **不是全绿**：

```text
1887 passed / 6 failed / 7 skipped
p64_freestanding / lang32/r2 / lang32/t
lang37/format / lang43/payload / PH-72-R1 maxcalls
```

代表错误：

```text
f.ct:3:1: error: a strict C boundary forbids a call to
undeclared function 'ct_str_stdout'
```

这是 SH-158 的 allow-list 误拒内部测试 helper；干净 `bf721e7b2` 同样复现，**不是 S1 引入**。
已立案 [SH-181](../../issues/selfhost/sh181-strict-boundary-test-helpers.md)。
**修好 SH-181 之前，S1-05 不能按默认口径验收；不要用 `CT_C_BOUNDARY=allow` 假装全绿。**

`type_cap_report --check` 仍红（S1 method face + B6b）：

```text
TModule methods 49 > pinned 1
Parser 17 > 14
LowerSession 160 > 159
PkgInstall 16 > 15
ct_AmalgamTrim fields 16 > 15
ct_OwnDecl 17 > 12
ct_OwnType 13 > 12
```

S1 收口时由 ARCH 决定 TModule 的 method-face 基线；B6b 三条按 SH-178/179/180；AmalgamTrim/OwnDecl/OwnType 按 S6/S7。禁止 `--write-baseline` 掩盖。

## 4 剩余排期（按顺序）

| 顺序 | 任务 | 验收 |
| --- | --- | --- |
| 1 | **SH-181**：修 strict 误拒 | 默认 `check-ast` 0 failed |
| 2 | **S1-05**：S1 编译 green | `bash selfhost/check-ast.sh` 0 failed |
| 3 | **S1-06**：S1 复核 | REV 单批可 revert；S1 收口 |
| 4 | **S2-01…04**：CallTemps | DDR + 7 实例方法 + 109 调用点 + check-ast 0 |
| 5 | **S3-01…04**：facade 批 1 | TIR/TGraph 2 + Expr/grammar 8 facade 删除 |
| 6 | **S4-01…04**：facade 批 2 | LIR 4 + semantics/ownership 3 + source/build 3 |
| 7 | **S5-01…04**：accessor/global | 98 accessor、140 `g_*` owner、写穿 0 |
| 8 | **S5.5-01…04**：c_name | parser/emitter、37 raw 名、ABI baseline、4 负例 |
| 9 | **S6-01…04**：命名 | `ct_[a-z]`/`ct_[A-Z]` → Pascal；B6a |
| 10 | **S7-01…04**：门禁/收口 | naming/oo checker 接 CI、B6b 0、check-all 全绿、回滚 |

依赖：`S1-05 → S1-06 → S2 → S3 → S4 → S5 → S5.5 → S6 → S7`。上一项未绿，下一项不开工。

## 5 open issue（29，按严重度）

| ID | 严重度 | 文件 |
| --- | --- | --- |
| CI-22 | P1 | `issues/ci/ci-22-release-pipeline.md` |
| CI-23 | P1 | `issues/ci/ci-23-installer-seed-manifest.md` |
| SH-154 | P1 | `issues/selfhost/sh154-shell-command-injection-audit.md` |
| SH-161 | High | `issues/selfhost/sh161-lib-abi-surface-leak.md` |
| SH-165 | High | `issues/selfhost/sh165-runtime-format-string.md` |
| SH-166 | High | `issues/selfhost/sh166-charstr-capacity-oob.md` |
| SH-167 | High | `issues/selfhost/sh167-mct-macro-abi-hash.md` |
| SH-170 | P1 | `issues/selfhost/sh170-tir-recursion-depth.md` |
| SH-171 | P1 | `issues/selfhost/sh171-typeinfer-chain-dos.md` |
| SH-178 | P1 | `issues/selfhost/sh178-parser-type-cap.md` |
| SH-179 | P1 | `issues/selfhost/sh179-lowersession-type-cap.md` |
| SH-180 | P1 | `issues/selfhost/sh180-pkginstall-type-cap.md` |
| SH-181 | P1 | `issues/selfhost/sh181-strict-boundary-test-helpers.md` |
| SH-159 | High | `issues/selfhost/sh159-baseline-write-integrity.md` |
| SH-160 | High | `issues/selfhost/sh160-scanner-blind-spots.md` |
| SH-162 | Med-High | `issues/selfhost/sh162-gate-fail-open.md` |
| SH-163 | Medium | `issues/selfhost/sh163-c-boundary-env-override.md` |
| SH-155 | P2 | `issues/selfhost/sh155-oom-policy.md` |
| SH-172 | P2 | `issues/selfhost/sh172-pointer-star-memory.md` |
| SH-173 | P2 | `issues/selfhost/sh173-leak-decl-quadratic.md` |
| SH-174 | P2 | `issues/selfhost/sh174-nonregular-file-read.md` |
| SH-177 | P2 | `issues/selfhost/sh177-sha-collect-exclusions.md` |
| CI-21 | Medium | `issues/ci/ci-21-secret-scan-all-text.md` |
| TEST-34 | P2 | `issues/testing/test34-tsan-thread-negative.md` |
| LANG-62 | P2 | `issues/lang/lang-62-lifetime-diagnostics.md` |
| LANG-64 | P2 | `issues/lang/lang-64-generated-c-line-mapping.md` |
| LANG-65 | P2 | `issues/lang/lang-65-dollar-identifiers-portability.md` |
| LANG-66 | P2 | `issues/lang/lang-66-typeid-graph.md` |
| LANG-69 | P2 | `issues/lang/lang-69-dx-tooling.md` |

排序原则：P0/P1 安全 → 门禁 → 供应链 → DoS → P2；OO S1–S7 优先于 issue 台账，除非用户指定。

## 6 外部阻塞（不要硬做）

| 项 | 原因 |
| --- | --- |
| HW-1 / HW-2 / TEST-22 T22-H | 无真板 |
| JSON-P4 | 外部 JSON 仓/Jason 组 |
| CI-22/23 的最终 publish | release environment/signing；代码/workflow 可改 |

## 7 工作约束（必须遵守）

1. **源改动后必须重钉 seed**：`TMPDIR=<仓外> bash selfhost/gen-seed.sh`，再 `bash selfhost/check-seed.sh`；不得手改 `bootstrap/**`。
2. **TMPDIR 放仓外**（`/tmp/...`）；放仓内会让 c-boundary 把临时 fixture 当 repo 语料，造成假红。
3. `check-all` 目前需 `CT_C_BOUNDARY=allow`，原因是 SH-181；修好 SH-181 后必须默认跑，不得长期依赖 allow。
4. 不 push / 不 tag / 不 bump，除非用户明确指令；每个任务独立提交，提交信息含 task id。
5. 一提交一事；红/绿分开（适用时）；不混入无关格式化。
6. 改 TSV/DDR 后跑 `python3 tools/check-oo-ddr.py --check` 与 `check-docs`。
7. 失败即停当前任务并记录证据，不进入下一项。

## 8 建议的第一批

```text
1. 复现 SH-181 的 6 个 strict 失败；
2. 判断每项是夹具问题还是 allow-list 误伤；
3. 修夹具或规则（不放宽 allow-list 的总体保护）；
4. 默认 check-ast 0 failed；
5. 提交 -> S1-05 -> S1-06 -> 再开 S2。
```
