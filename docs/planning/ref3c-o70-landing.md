# REF-3c O7.0 落地记录：口径、汇总与 companion 壳登记

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O70-LANDING-1`（O7.0 落地记录；不占 phase、不 bump、不打 tag） |
| 状态 | **工具/口径/壳登记已落地（2026-12-10）；companion 源码壳本批不做（§4 阻塞）；O7.0 未整体收口** |
| 基线 | `bed998899`（O7.0 开工前 HEAD；`v1.7.0`） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 裁定](../design/ref3c-o70-rulings.md) · [阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) |
| 性质 | 只改 `test/**`、`tools/**`、`docs/**`；`selfhost/**` 零改动；1,425 条未动 |
| 复现 | §7 |

> 本文件回答 O7.0 的 9 项前置（B1/B2/B3/B4/B5/B6/B7/B9/B12）在本批**做了什么、没做什么、证据在哪**。未做项一律写“本批不做”并给归属批次，不留空。

## 1. 结论总表

| ID | 本批结论 | 本批做 | 本批不做（归属） |
| --- | --- | --- | --- |
| B1 | 判分口径切到 `tools/type_cap_report.py`：字段 `module_check.collect_types`、方法 `p85_inventory kind=method`；`type-cap-baseline.tsv` only-down | 工具 + 66 行基线 + `check_type_caps.py` / `run.sh` 消费 | 31 个既有超限类型不拆（`REQ-CAP-CONV-1`） |
| B2 | 49 条 `ps_*` 落 6 个宿主（`ct_PsSem` 9 + 5 个 `ct_Ps*` 39 + `put_json_parse` callback）；壳登记 48 方法 | 登记表 + `--emit` 骨架；`ParseSupport` 84 方法零增长 | **源码壳**（§4 阻塞；O7.1 unit commit） |
| B3 | 本轮不改 `types.tsv` 既有 kind；行为放 companion/namespace；升级须 4 条前置 | 政策复核（379 行类型、79 行为类型未变） | kind 升级（本批不做；须另裁） |
| B4 | `Emitter` 29 / `EntryWriter` 16 / `EmitBoundary` 28 落 8 个宿主；壳登记 73 方法 | 登记表 + `--emit`；28 vs fixture 27（`abi_source`）记录 | **源码壳 + fixture 同 commit**（O7.5 unit commit） |
| B5 | `Symbols` 方法化（9 accessor + `new` 10 公开方法、14 inline、6 私有、删 10 条 facade）；1,058 处不改 | 口径复核；LANG-61 / `v1-PH-7` 已收口（E7-6 满足） | `Symbols` 源码与 facade 删除（本批不做；O7.6） |
| B6 | 23 条 `pure` 归 O7.11；`pure=0` 由 O7.5 + O7.11 共同达成 | 实测修正：`pure` 38（非 33），O7.11 承接 26、O7.5 +1、O7.3 +1 | `pure` 转换（本批不做） |
| B7 | `test/**` 语义期望不动；4 个结构 fixture 可随单元形状**同 commit** 更新并写旧→新 | 规则登记；本批无单元迁移，fixture 零改动 | fixture 形状更新（随 O7.1/O7.5/O7.8/O7.10） |
| B9 | 单写者队列已含 O7.0–O7.11，O2–O6 已标已交付 | 复核，无改动 | 队列再修订（本批不做） |
| B12 | `REQ-FREE-FN-ZERO-1` 在需求池（`planned`，`block` 引 B1–B6） | 复核，无改动 | 需求池改写（本批不做） |

## 2. 工具与口径（B1 / B7 / B10）

### 2.1 落地物

| 路径 | 作用 |
| --- | --- |
| [`tools/type_cap_report.py`](../../tools/type_cap_report.py) | 唯一真实类型上限口径；`--check` / `--type` / `--write-baseline` / `--selftest` / `--json` |
| [`tools/gates/type-cap-baseline.tsv`](../../tools/gates/type-cap-baseline.tsv) | 66 行：31 个真实超限行为类型 + 35 个 `row` 带方法存量；only-down |
| [`tools/gates/ref3c_report.py`](../../tools/gates/ref3c_report.py) | free / type-level / type-cap 三轴汇总（`--check` / `--json`） |
| [`tools/ref3c_shells.py`](../../tools/ref3c_shells.py) | companion 壳登记校验与 `--emit` 骨架 |
| [`tools/ref3c-companion-shells.tsv`](../../tools/ref3c-companion-shells.tsv) | 14 宿主 / 121 方法的登记表 |
| [`test/ref1/check_type_caps.py`](../../test/ref1/check_type_caps.py) | A9 入口，消费上述报告 |
| `test/ref1/run.sh` 的 `R6-types` / `REF-3C` | 两段验收接线 |

### 2.2 判分口径（A9 定稿）

```text
基线行:      current.fields <= pinned.fields && current.methods <= pinned.methods
row 基线行:  只看 methods（fields 仍按 --limits 的 row 豁免）
基线外新类型:  fields <= 12 && methods <= 12
新 row + 方法: 红（row 不承载行为）
pin 改 kind:  红（不得用 row 逃逸，D-048 §5/D-050）
基线行消失:   允许，报告记录
```

八个 pin 的真实方法数：`TokenStream 53 / Lexer 17 / Emitter 44 / Memory 43 / Expr 71 / Stmt 34 / Parser 14 / ParseSupport 84`。`module_check --limits` 仍是 22 条**记录值**，不再承担 A9 判分（它读不到固有 impl）。

### 2.3 红/绿证据

```console
$ python3 test/ref1/check_type_caps.py        # 红提交 e44dbb24a
ModuleNotFoundError: No module named 'type_cap_report'
退出码 1

$ python3 tools/type_cap_report.py --selftest # 绿提交 655971d22
type_cap_report selftest: ok (6 negative/positive cases)
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (66 pinned type(s), 31 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)
$ python3 test/ref1/check_type_caps.py
check_type_caps: ok (8 behaviour type(s) within pinned real caps; only-down)
$ python3 tools/module_check.py --limits --fields 12 --methods 12 | grep -c 'FAIL:'
22
```

`test(tools): REF-3c O7.0 B1 红`（`e44dbb24a`，baseline `bed998899`）是 `feat` 提交 `655971d22` 的父提交，满足 T-7 的先红后绿。

## 3. 计数实测与计划偏差（B6 / B10）

O7.0 不移动 1,425。tagged 例外在 `v1.7.0` 后的实测为 **72**，与计划 §1.1 的 65 不同：

| 类别 | 计划 | 实测（`bed998899`） | 差异与归属 |
| --- | ---: | ---: | --- |
| `ffi` | 13 | 13 | 无 |
| `callback` | 14 | 14 | 无 |
| `entry` | 5 | **7** | +2 在 `emit/LirPrint.type.ct`（`ct_lir_try_body`/`ct_lir_emit`）；它们是打印内部入口，不是进程/命令入口，O7.5 须复核标签 |
| `pure` | 33 | **38** | +5：`EmitWriters` +3（THREAD-1 T3 新增）、`LirPrint` 1、`LowerExpr` 1 |
| 合计 tagged | 65 | **72** | 1,425 未变 |

`pure` 38 的归属按“所在 unit 的批次”修正，**不改变 `pure=0` 出口，也不改变 1,425**：

| unit | `pure` | 计划承接 | 实测承接 |
| --- | ---: | --- | --- |
| `build/AmalgamWriter.h.ct` | 16 | O7.11 | O7.11 |
| `build/Module.h.ct` | 3 | O7.11 | O7.11 |
| `emit/EmitWriters.h.ct` | 7 | O7.11（计划写 4） | **O7.11（26 = 16+3+7）** |
| `emit/EntryWriter.h.ct` | 10 | O7.5 | O7.5 |
| `emit/LirPrint.type.ct` | 1 | 未列 | **O7.5（11 = 10+1）** |
| `lir/LowerExpr.type.ct` | 1 | 未列 | **O7.3（+1）** |
| 合计 | 38 | — | O7.3 1 + O7.5 11 + O7.11 26 |

> 这是**实测口径修正**，不是新裁定：D-067 B6 的 23 是审计时点（`v1.6.0` 线）的数字，`v1.7.0`（LANG-61）与 THREAD-1 T3 之后 `EmitWriters` 的 `pure` 由 4 变 7。是否把“LirPrint 2 条 `entry` 改判”写成独立裁定，由 O7.5 的 unit 卡决定；本批只登记事实。

## 4. companion 壳（B2 / B4）

### 4.1 已登记

[`tools/ref3c-companion-shells.tsv`](../../tools/ref3c-companion-shells.tsv) 按 D-067 逐条登记 **14 宿主 / 121 方法**：

| 批次 | 宿主（方法数） | 合计 |
| --- | --- | ---: |
| O7.1 | `ct_PsSem` 9、`ct_PsOwnNs` 12、`ct_PsLeakNs` 9、`ct_PsProbeNs` 6、`ct_PsTyNs` 8、`ct_PsUtilNs` 4 | 48 |
| O7.5 | `ct_EmitBind` 7、`ct_EmitCfg` 12、`ct_EmitRun` 10、`ct_EntryText` 6、`ct_EntryMap` 10、`ct_EmitBoundaryCfg` 10、`ct_EmitBoundaryPlan` 9、`ct_EmitBoundaryRun` 9 | 73 |

`put_json_parse`（`FILE *` sink）保留 `ct-free: callback`，不进入壳。`tools/ref3c_shells.py --emit --unit <unit>` 可直接打印静态、0 字段、逐方法转发现有 free function 的 Ct 骨架。

### 4.2 源码壳：本批不做（实测阻塞）

**尝试与失败**：把 B2 的 5 个 companion 写进 `grammar/ParseSupport.h.ct` 并同步 `types.tsv` / `grammar/module.toml` 后，编译与 free/type-level 门禁均绿，但 `module_check --types` 报空壳：

```console
$ python3 tools/module_check.py --types
module_check: FAIL: grammar/ParseSupport.h.ct: ct_PsLeakNs is an empty shell (0 fields, 0 methods)
module_check: FAIL: grammar/ParseSupport.h.ct: ct_PsOwnNs is an empty shell (0 fields, 0 methods)
module_check: FAIL: grammar/ParseSupport.h.ct: ct_PsProbeNs is an empty shell (0 fields, 0 methods)
module_check: FAIL: grammar/ParseSupport.h.ct: ct_PsTyNs is an empty shell (0 fields, 0 methods)
module_check: FAIL: grammar/ParseSupport.h.ct: ct_PsUtilNs is an empty shell (0 fields, 0 methods)
```

根因：`--types` 的空壳判据用 `method_count`，而 `method_count` 只读 `impl Trait for T` 与 trait proto，不读固有 `impl T`（这正是 B1 的方法数失真）。D-067 B1-1 明确 **不改** `module_count`/`method_count`（`check_symbols_methods.py` 等仍在用），所以 0 字段 + 固有静态方法的壳在 `--types` 眼里永远是空壳。加 `int unused` 假字段可以骗过门禁，但违反“无空壳 / 0 字段 namespace”的裁定，不做。

**结论**：源码壳归 **O7.1 / O7.5 的 unit commit**——同一提交里改 `module_check --types` 的判据（或给 companion 真实字段/消费面）、改 `types.tsv` + `module.toml`、改结构 fixture，并按 B7 写旧→新。若要走“先改 `method_count`”的路，须另开裁定，本批不动。尝试的源码修改已全部回滚，`git status` 干净，`selfhost/**` 零改动。

## 5. 其余项（B3 / B5 / B9 / B12）

- **B3（本批不做 kind 升级）**：`types.tsv` 379 行、行为类型 79 未变；`LModule` 49 字段、`TModule` 47 自由/42 实例方法仍是“不升级”的硬证据。升级四前置（kind 口径、0 实例/0 工厂、同 commit 改 `types.tsv`、`type-level-baseline.tsv` 无数据行）一条未动。
- **B5（本批不做 `Symbols` 源码）**：O7.0 只确认前置——[LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [`v1-PH-7`](../phases/v1-PH-7/card.md) 已收口（`v1.7.0`），E7-6 满足；`type-level-exceptions.tsv` 仍 10 条 facade，`Symbols` 方法化、`symbols_new` 删除、14 inline、6 私有 `ct_SymRows`、删除 10 条例外全部留给 O7.6。本批不新增 `ct-free: facade`。
- **B9（本批不做队列再修订）**：`selfhost-writer-queue.md` 已有 REF-3c.0–REF-3c.11 行、O2–O6 标“已交付”，O7.6 冻结条件写明 LANG-61 E7-6。复核通过，无改动。
- **B12（本批不做需求池改写）**：`requirements-pool.md` 的 `REQ-FREE-FN-ZERO-1` 仍在（`planned`，`block` 引 B1–B6 与 O7.0）。本批只在计划里指向它，不改需求正文。

## 6. 未完成与停止项（不得称为 O7 完成）

1. **O7.0 未整体收口**：9 项结论与工具/登记已落地，但 companion **源码壳**未落地（§4），原因是门禁判据与裁定冲突，不是时间不够。
2. **O7.1–O7.11 未开工**：1,425 条一条未缩；`ct-free-baseline.tsv` 未改。
3. **`pure`/tagged 计划的数字已过期**：§3 的实测修正需要 REQ 在 O7.3/O7.5/O7.11 的 unit 卡里吸收；本批没有改 §2.2 的出口契约。
4. **`LirPrint` 2 条 `entry` 标签是否合法**未裁定，留给 O7.5。
5. **未打 tag、未 push、未 bump**：版本仍是 `1.7.0`。

## 7. 验证记录（`f53dfdc7c` + 本文档）

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 72 tagged exception(s))
$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (66 pinned type(s), 31 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)
$ python3 tools/gates/ref3c_report.py --check
ref3c_report: OK
$ python3 tools/ref3c_shells.py --check
ref3c_shells: OK (14 host(s), 121 method(s): O7.1 48 + O7.5 73; ...)
$ python3 tools/module_check.py --types
module_check: types.tsv: 379 row(s), all declared, no empty shell
$ python3 tools/module_check.py --limits --fields 12 --methods 12 | grep -c 'FAIL:'
22
$ sh test/ref1/run.sh REF-3C
test/ref1: 2 passed, 0 failed
$ python3 test/ref1/check_type_caps.py
check_type_caps: ok (8 behaviour type(s) within pinned real caps; only-down)
```

全量门禁在 `f53dfdc7c` 上跑过（原始日志 `.temp` 之外的独立 TMPDIR）：

```console
$ bash selfhost/check-all.sh
...
check-emit-goldens: 4/4
check-goldens-ast: 33/33
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
check-all: OK (10 hard gates green)
退出码 0

$ bash tools/check.sh g0
g0: OK (block 1.18.0, session-map present)
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 81 card(s), 81 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g2 / g4 / g5 / g6 / g7 / g8 / g9
g2: OK; g4: OK (check-docs + matrix); g5: OK; g6: OK; g7: OK (secret scan 0 + check-warnings);
g8: OK (PN-2 version coherence; 9 legacy offsets); g9: OK (spec 1.18.0)
```

`check-all` 的 10 道硬门禁含 seed（gate 13）与 goldens（gate 12）；`tools/check.sh g3` 在本仓未实现（入口只列出 g0/g1/g2/g4/g5/g6/g7/g8/g9），不是本批缺失。
> 本文档自身的最后一段文字改动只改文档；其后的 `check-docs` 若与上面不同，以交付报告为最后一道为准。

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `bed998899` | 基线 | O7.0 开工前 HEAD |
| `e44dbb24a` | `test` 红 | B1：`check_type_caps` 切到 `type_cap_report` |
| `655971d22` | `feat` 绿 | B1：`type_cap_report.py` + `type-cap-baseline.tsv` |
| `10c6a496a` | `test` 红 | 汇总：`check_ref3c_report.py` + `REF-3C` section |
| `59aeba501` | `feat` 绿 | `tools/gates/ref3c_report.py` |
| `948b00122` | `test` 红 | 壳登记：`check_ref3c_shells.py` |
| `4e691d54c` | `feat` 绿 | `tools/ref3c_shells.py` + `ref3c-companion-shells.tsv` |
| `9506a9e96` | `docs` | 本落地记录 + 计划同步（9 项结论、实测修正、壳阻塞） |
| `298c0be9b` | `test` 红 | 壳 `--emit` 重复声明已有类型、汇总 `--json --check` 非纯 JSON |
| `f53dfdc7c` | `fix` 绿 | `--emit` 跳过已有宿主；`--json --check` 的人类输出转 stderr |
| 本文档提交 | `docs` | 补 §7 全量门禁与 §8 提交清单 |

## 9. 下一步（O7.1 开工前）

1. O7.1 的 unit commit 先解决 `--types` 空壳判据：同 commit 落壳 + 登记 + fixture，或另裁 `method_count`；
2. O7.5 同时复核 `LirPrint` 2 条 `entry` 标签与 `EmitBoundary` 28 条 fixture（`abi_source` 补入 `Plan` 组）；
3. O7.3 把 `LowerExpr` 的 1 条 `pure` 纳入；O7.11 把 `EmitWriters` 由 4 扩到 7（总计 26）；
4. 本记录的 §3 数字进对应 unit 卡，不另改 1,425 出口。
