# REF-2 W12 收口报告（v1.3.4）

| 项 | 值 |
| --- | --- |
| 波次 | REF-2 / v1.3.4：W9 ADR → W10 host/registry → W11 角色入口 → **W12 收口** |
| 日期 | 2026-12-07 |
| 工作树 | `wt-r2w12`，分支 `issue/r2w12`，W12 基线 `cb47cca17` |
| 版本 | **1.3.4**（仓库内交付；tag/push 未做，待用户显式指令） |
| 结论 | **W12 完成；REF-2 完成；全量 DoD 绿；D-052/D-053 登记例外已清偿** |
| 证据入口 | [REF-2 计划](ref2-v134-plan.md) §3.6 / §4 · [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) §10 · [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) §8 · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) §8 |

## 0 一句话

W11 把 `Symbols` 生成头外部函数收到 10 之后，W12 移除 D-052 的登记例外、把 25 行夹具的
双实例证据升级为 30 行 / 6 个真 `symbols_new` 构造夹具、补齐 `parse_record_def` 的
最后一个 250 行超限，并把版本落点、CHANGELOG、roadmap 与决策记录同步到 1.3.4。
**没有新增用户语法、没有改 C ABI / 诊断码 / `--lib` 契约面；没有 tag / push。**

## 1 交付

| 项 | 内容 |
| --- | --- |
| 例外移除 | D-052：Symbols 112→90→**10**；`--externals` rc=0；基线 10 只降不升 |
| 工具 | `tools/module_check.py`：`--externals` cap + `tools/ref1-externals-baseline.tsv`；`--two-instance` 对 6 个真构造 host 强制 `TWO-INSTANCE-REAL`；selftest 新增 cap/baseline/REAL 负例 |
| 函数 | `grammar/Parser.h.ct`：`parse_record_def` 251→227，尾段 use 子句抽成 `parser_record_use_clause`（静态自由函数，不进 `ParseOps`，避免方法数 12→13） |
| 版本 | `CTC_VERSION` 1.3.4；README / docs / dist / install.sh / AGENTS.md / test/cases banner / p39 ABI golden 同步；seed 由 `gen-seed.sh` 重生成 |
| 决策 | D-052（例外移除）、D-053（真双实例收口）、D-045（10 达成）、D-054（W12 记录） |
| 计划 | REF-2 计划 W12/E6-4/版本；REF-1 卡（例外清偿）；J-1 spec（externals/REAL/负例）；refactor roadmap；roadmap；governance J-12 |
| 新夹具 | `test/ref1/check_ref2_w12.py`；`tools/ref1-externals-baseline.tsv` |

## 2 红证与绿证（T-7）

**红证**（baseline `cb47cca17063c793331737121c2ca22056545d5a`，实现前）：

```console
$ python3 tools/fn_size.py --all --max 250
fn_size: FAIL: parse_record_def in grammar/Parser.h.ct is 251 lines (cap 250), at line 4427
fn_size: 2344 function(s) measured, cap 250, baseline 2d444630f
exit=1

$ python3 test/ref1/check_ref2_w12.py
TypeError: check_externals() takes from 2 to 3 positional arguments but 4 were given
exit=1

$ sh test/ref1/run.sh R6-fn
FAIL  all functions <=250 (full tree): fn_size: FAIL: parse_record_def ... 251 lines
test/ref1: 21 passed, 1 failed
```

**绿证**（同一命令，W12 实现后）：

```console
$ python3 tools/fn_size.py --all --max 250
fn_size: 2344 function(s) measured, cap 250, baseline 2d444630f
rc=0

$ python3 test/ref1/check_ref2_w12.py
check_ref2_w12: OK (W12: externals 6/5/10 baseline 10, two-instance 30/6 real, full DoD, v1.3.4)
rc=0

$ python3 tools/module_check.py --selftest
module_check: selftest ok (..., header externals cap/baseline, two-instance real marker)
rc=0
```

行为等价按 gate 8 的语料逐字节 + 345 诊断逐字 + 自举不动点判定；W12 的源码改动只把
`use` 子句整体搬进同文件的静态函数，诊断与生成 C 的语义不变（`test/errors/undefined_trait`
的 stderr 在新旧编译器下逐字相同）。

## 3 Full DoD（W12 判定口径）

| 项 | 命令 | 结果 |
| --- | --- | --- |
| `Symbols` 生成头 | `module_check --externals --leaves Lexer,Arena,Symbols` | Lexer 6 / Arena 5 / Symbols **10**，rc=0 |
| 只降不升 | `tools/ref1-externals-baseline.tsv` + selftest | 6/5/10；>cap / >baseline / stale 三负例红 |
| 真双实例 | `module_check --two-instance` | **30** behaviour types；6 个 `TWO-INSTANCE-REAL`（Symbols + 4 registry + AliasExport） |
| 不透明方法面 | `module_check --opaque --leaves Lexer,Arena,Symbols` | 6 / 1 / **0**，rc=0 |
| 类型清单 | `module_check --types` | **333** 行，全部声明、无空壳，rc=0 |
| 14 模块 | `module_check --tree` | 14 目录 / 14 `module.toml`，旧目录消失，rc=0 |
| 0 环 | `module_check --check --recursive` | 125 单元 / 14 声明 / 56 依赖边 / **0 cycle**，rc=0 |
| 0 反向 import | `check_revdep.py --expect 0 --no-whitelist` | 0 observed / 0 whitelisted，rc=0 |
| 类型 ≤12 | `module_check --limits --fields 12 --methods 12` | 0 违规（row 按 D-048/D-050 免字段） |
| 函数 ≤250 | `fn_size --all --max 250` | 2344 函数，**0** 超 250 |
| 直读 0 | `direct_read_check --expect 0` | `total 0`，rc=0 |
| 对外面 | `module_check --exports --max 3` | rc=0 |
| Symbols 会话面 | `sym_layout_check --check` | 10 facade，B1–B5 complete，rc=0 |

## 4 全量门禁（W12 收口复跑）

验收树 = W12 绿提交 `a6e8967f6` + 本报告的版本/文档/seed 收口批。原始输出：

```console
$ bash selfhost/check-all.sh
test/run: 4 passed, 0 failed
pkg: 166 passed, 0 failed
check-ast: 1845 passed, 0 failed, 6 skipped
check-warnings: 738 ok, 0 failed
check-semantics: OK (24 assertions)
check-docs: OK (5811 relative links in 621 files, ..., v1.3.4, 10 hard gates, ...)
archive-manifest: OK (46 files)
check-emit-goldens: 4/4
check-goldens-ast: 25/25
check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)
check-codegen-quality: OK (15 corpus)
check-emit-size: OK (37 checks)
security probes: 10 PASS, 0 EXPECTED-FAIL
lib-contract: OK (27 checks)
check-all: OK (10 hard gates green)

$ sh test/ref1/j7_baseline.sh /tmp/wt-r2w12.Te1eeb/ct-134
PASS  J-7 diagnostics verbatim (342 manifest rows, exit+stderr sha256)
PASS  J-7 --types cases (58 passed, 0 failed)
PASS  J-7 generated C (check-emit-goldens: 4/4)
j7_baseline: 3 passed, 0 failed

$ sh test/ref1/run.sh all
test/ref1: 166 passed, 0 failed

$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (711 checks, no sanitizer report)

$ bash tools/check.sh g0
g0: OK (block 1.18.0, session-map present)
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 12 active phase cards ...)
$ bash tools/check.sh g4
check-docs: OK (v1.3.4, 10 hard gates, ...); matrix: OK
$ bash tools/check.sh g6
g6: OK (410 issues; verified=387 rejected=14 deferred=6 superseded=3)
$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)
$ bash tools/check.sh g9
g9: OK (spec 1.18.0, sha256 27a6456db1b1…, in-repo full copy)
```

> `g0` 的 `sync-agents.sh` 在当前环境不可用，按门禁规则只 skip 块体逐字（块头/副本
> sha 仍校验）；与 W11 的基线一致，不把 skip 写成已比对。

## 5 D-040 D1–D4 / E5-7 / E5-8

| 项 | 判定 |
| --- | --- |
| D1 `108 × 800` | **只记录、不作门禁**（D1.3）：实测 125 `.ct` 单元 / 93,768 代码行 / 单单元最大 7,682 行；D-050 已撤掉 108 总数硬门。W12 不按行数硬切，R6-5 另行评估。 |
| D2 14 模块 / G1 | 14 目录 + 14 `module.toml`；`--tree` / `--check --recursive` 绿；G1 交付已于 2026-12-06 记录。 |
| D3 三个叶子 | `Lexer`/`Arena`/`Symbols` 字段可见性 0；对外面 6/5/10、方法面 6/1/0；生成头 10 facade。 |
| D4 P2 范围 | `grammar`/`semantics` 边界与 J-7 三件套按 W3/W4 记录；W12 不改 emit/LIR 行为，只搬 Parser 单元内的 use 子句。 |
| E5-7 | 六项命令列 + 反向 import 0 全绿；类型/函数/直读各项见 §3。 |
| E5-8 | 已移出并重编为 E6-1…E6-4；W12 判定 E6-4 通过，REF-2 全部四波完成。 |

## 6 版本与发布

- 版本落点：`selfhost/ct-ast/main.ct` 的 `CTC_VERSION` = `1.3.4`；README / README.en /
  `docs/README*` / `docs/dist*` / `install.sh` / `AGENTS.md` / test/cases banner /
  `test/modules/p39_lib/lib.expected.abi.h` 同步；`bootstrap/` 由 `gen-seed.sh` 生成。
- CHANGELOG 新增 `v1.3.4` 段，标题标注“仓库内交付；tag 待用户执行”。
- **未做**：tag、push。按项目规则须用户显式指令；本次只提交到 `issue/r2w12`。

## 7 回滚

- 一表/一 host/一函数一提交的 W10/W11 批次仍可单独 `git revert`。
- W12 的工具/基线/文档批可整体回退；回退后 W11 的 10 仍在，D-052 例外文本恢复。
- `parse_record_def` 的拆分是单一提交，回退恢复原内联块；行为等价由 gate 8 复核。
- seed 只由 `gen-seed.sh` 生成；回退版本时重新 `gen-seed.sh`，不手改 `bootstrap/`。

## 8 未完成 / 边界

- **tag / push**：未做，等待用户指令；发布到远端仍需另行授权。
- **D1 容量**：125 单元 / 93,768 代码行 / 单单元 7,682 行超出 `108 × 800` 参考值，
  按 D1.3 只记录；文件大小是否入闸由 R6-5 另行裁定。
- **其余 host 双实例**：真构造证据只覆盖 `Symbols` + 4 registry + `AliasExport`；
  `Lexer`/`Expr`/`Parser`/`Emitter` 等仍是 `*_get` singleton 句柄，不扩写。
- **用户/自然人补签**：单会话 `self-review`，J-12 的 REVIEW 自然人复核待补。
