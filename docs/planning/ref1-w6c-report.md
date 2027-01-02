# REF-1 W6c 报告：类型口径审计、断环 1→0，G1 交付仍未达成

> **本报告不写「重构完成」，也不写「G1 交付」。** 本轮交付类型口径审计（含
> [D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) 提案）与 R6-cycle 断环；E5-7 仍有三项未成立：
> 14 个一级目录的物理迁移（19 个 `module.toml` / `--tree` 红）、13 条类型超限、
> 21 个函数 >250；R6-2c 的 build 依赖收口未开工。版本保持 **1.3.1**，REF-1 归
> `v1-PH-3`，不 push、不 tag、不改 `CTC_VERSION`、不手改 `bootstrap/`。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6c`，分支 `issue/ref1w6c` |
| 基线 | `f95d90c32`（本轮开工前的 W6 HEAD） |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现与红证）；VERIFY/EDITOR/REQ 记录式待签 |
| 依据 | [REF-1 卡 E5-7](ref1-workstream.md) · [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) · [J-1](ref1-j1-spec.md) · [模块切分](../design/2026-12-04-selfhost-module-map.md) |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-types | `--limits` 只约束 value/session/host；`row` 按 `types.tsv` kind 豁免；超限 49→13 | **交付** | §1；`module_check --selftest` |
| R6-types/D-048 | 108 与 284 的口径说明 + A/B/C 待裁定 | **提案交付（未签）** | §1.4；[D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) |
| R6-cycle | TIR/LIR checkpoint 拆分；`module_check --check --recursive` cycle 1→0 | **交付** | §2；`test/ref1/run.sh R6-cycle` |
| R6-2c | `build` 依赖收口到 program/semantics/emit/lir | **未开工** | §3.4 |
| 14 目录 | 19 个 `module.toml` 归并到 14 个一级目录 | **未开工** | §3.1 |
| 类型 ≤12/12 | 13 条真实超限 | **未开工** | §3.3 |
| 函数 ≤250 | 21 个 >250 | **未开工** | §3.2 |

## 1 类型口径审计（任务 1）

### 1.1 `types.tsv` 284 行的 kind 分布

```console
$ python3 tools/module_check.py --types --expect 284
module_check: types.tsv: 284 row(s)   # rc=0
$ awk -F'\t' '!/^#/{print $3}' selfhost/types.tsv | sort | uniq -c
 268 row
  10 host
   5 session
   1 value
```

- 268 个 `row` 是纯数据记录（无方法）；16 个行为类型：`Lexer`、`TokenStream`、
  `Arena`、`Expr`、`MapBuild`、`ParseSupport`、`Parser`、`Stmt`、`Symbols`、
  `Memory`、`Emitter`、`Init`、`Cache`、`Module`、`Diag`、`Driver`。
- 按模块的 284 行与 14 个模块的 `module.toml types` 并集**逐项相等**
  （`--types` 通过），不存在「表里有、声明里没有」或反向的项。

### 1.2 哪些 `row` 未在 `module.toml rows` 声明

- 268 个 `row` 里，`module.toml` 只显式声明了 **1 个**：`semantics/ct_OwnHost`；
  其余 **267 个未声明**。
- 结论：`rows` 从来不是完整的数据记录清单，`--limits` 把它当唯一豁免凭据是错的；
  268 行逐一补进 19 份 `module.toml` 会把声明变成 `types.tsv` 的复制品，
  且下一次拆分必然再漂移。
- 修法（已落地）：`types.tsv` 的 kind 是事实源，`kind=row` 直接豁免；`rows`
  保留为**受校验的子集声明**（`--types` 仍校验它属于 `types` 且 kind 为 `row`）。
  `tools/module_check.py` 的 `collect_types`/`check_limits` 改读 kind，
  `--limits` 对 row 连方法也不再计（纯 row 不声明方法；若真有方法，属 kind
  误分类，由 `--types` 判，而不是字段/方法上限替它判）。

### 1.3 重新计算超限数

```console
$ python3 tools/module_check.py --limits --fields 12 --methods 12   # 修前
49 条 FAIL（44 个类型；36 条是 row、12 条 host、1 条 session）
$ python3 tools/module_check.py --limits --fields 12 --methods 12   # 修后
13 条 FAIL（8 个类型）
```

修后的 13 条全部是真实行为债：

| 类型 | 超限 | kind |
| --- | --- | --- |
| `Emitter` | methods 14 | host |
| `Lexer` | fields 17 | host |
| `TokenStream` | fields 17 | session |
| `Expr` | fields 16 / methods 18 | host |
| `ParseSupport` | fields 22 / methods 66 | host |
| `Parser` | fields 20 / methods 23 | host |
| `Stmt` | fields 15 / methods 25 | host |
| `Memory` | fields 15 / methods 16 | host |

E5-7 的「类型 ≤12/12」仍是红，**13 不写成 0**；本片只纠正口径，不拆类型。

### 1.4 108 与 284 的冲突（D-048，待 REQ/EDITOR 裁定）

「108」在不同文件里是三个口径：

| 出处 | 口径 | 与 284 的关系 |
| --- | --- | --- |
| D-040 D1 | 108–109 个**类型单元**（`.ct` 文件）× 每单元 ≤800 行 | 树今天恰有 **108 个 `.ct` 单元** |
| 模块切分 §0/§4 | 「约 108 个**类型节点**」（14 主 + 约 94 附属） | 设计估算，不枚举内部记录 |
| E5-7 / J-1 §2.3 | `--types --expect 108` | 被写成 `types.tsv` **声明行数**；实测 284 |

把 284 压到 108 只能合并或预造类型，违反 D-040 D1 的同一禁令；因此 DEV 不改判，
落 [D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md)（proposed），请 REQ 在 A（重钉 284）/B（单元数与
声明数拆成两条）/C（另立设计清单）中裁定，EDITOR 确认 §5.3 的措辞。裁定前
`--expect 284` 是如实钉，`--expect 108` 保持红。

## 2 断环：cycle 1→0（任务 2 的 cycle 部分）

### 2.1 根因

W1 baseline 的 8 条 SCC 边里，`semantics -> lir`（9 行）与 `semantics -> tir`
（7 行）**全部**来自 `backend/verify/Verifier.h.ct`。它同时被 `TBuilder`（tir）与
`Lower`（lir）调用，又同时 import `TModule`/`LModule`：放进 14 个模块中的任何一个
都会成环（§1 of [D-049](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-049.md)）。只改 `module.toml` 不可能断环。

### 2.2 做法

按 checkpoint 边界拆文件（不改判定逻辑）：

| 单元 | 内容 | 归属 |
| --- | --- | --- |
| `backend/verify/Verifier.h.ct` | TIR V1–V4、`ct_verifier_*`（1004→299 行） | `tir` |
| `backend/lir/LirExpect.type.ct`（新） | LIR V5–V10、`ct_lir_verify*`、`LirExpect`（780 行） | `lir` |
| `backend/lir/Lower.h.ct` | 4 处调用改指 `backend::lir::ct_lir_verify*` | `lir` |
| `types.tsv` | `Verifier`→tir、`LirExpect`→lir（行数仍 284） | — |
| `tools/ref1-module-baseline.tsv` | 8 条环 pin 全部撤除 | — |

`lir_expect` 更名为 `LirExpect` 是 `unit-name-lint` 的「单元名 = 主类型」要求，
不是为凑数新增类型。

### 2.3 证据

```console
$ sh test/ref1/run.sh R6-cycle          # 绿
  ok    module graph is acyclic (0 cycles, no baseline)
$ python3 tools/module_check.py --check --recursive
module_check: 109 unit(s), 19 module declaration(s), 64 observed dep edge(s), 0 cycle(s)   # rc=0
$ bash selfhost/check-seed.sh
check-seed: OK (106 .c + 108 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

红证：`c274b02b4` 的 R6-cycle 段在实现前报
`module cycle edge grammar -> semantics is not in the baseline`，且带 baseline 时
报告 `1 cycle(s)`；实现后为 `0 cycle(s)`。

### 2.4 没解决的问题（不得写成已解决）

- `grammar -> semantics` 55 行仍是反向 import（P2 遗留，parser 内联调 `chk_*`/`Memory`）；
  `lir -> grammar`、`tir -> grammar` 各 1 行（`ExprTypeText`）也仍在。它们已不在环上，
  但按模块切分的目标依赖方向仍是债，需另片处理。
- 19 个 `module.toml` 并未因此变成 14 个目录。

## 3 剩余 DoD 实测（`f95d90c32` → HEAD）

| 判据 | 命令 | 实测 | 结论 |
| --- | --- | --- | --- |
| 14 个一级目录 | `python3 tools/module_check.py --tree` | 19 个 `module.toml` / 14 个模块名；缺 11 个目标目录，`frontend/backend/runtime/tool` 仍在，根目录多 `types.tsv` | **红** |
| 无环 | `--check --recursive` | **0 cycle**（64 条边） | **绿** |
| 108 类型 | `--types --expect 108` | 284 行 | **红（口径待 D-048 裁定）** |
| 类型 ≤12/12 | `--limits --fields 12 --methods 12` | **13** 条 / 8 类型 | **红** |
| 函数 ≤250 | `tools/fn_size.py --all --max 250` | **21** 个（`pkg_index_refresh` 450、`parse_enum_def` 399、`parse_impl` 397 居首） | **红** |
| 四类直读 = 0 | `tools/direct_read_check.py --check --expect 0` | 0 | **绿** |
| R6-2c build 依赖 | `build/module.toml` | `deps` 仍 11 个：ast/diag/emit/grammar/lex/lir/program/semantics/source/symbols/tir | **未达成** |
| 命名 | 文档扫描 | 本报告只写「G1 交付未达成」 | 合规 |

## 4 T-7 映射（先红后绿）

| 任务 | 红提交 | 实现提交 | 红证（原始输出，rc=1） |
| --- | --- | --- | --- |
| R6-types | `e7330c8b6` `test(ref1): R6-types 类型口径红` | `61cecf83d` | `module_check selftest: FAIL: kind=row exempt absent from rows: expected green, got program/Row.h.ct:Row fields 13 > 12` |
| R6-cycle | `c274b02b4` `test(ref1): R6-cycle 模块无环红` | `31b3efc05` | `FAIL module graph is acyclic (0 cycles, no baseline): module_check: FAIL: module cycle edge grammar -> semantics is not in the baseline` |

两个红证的 `baseline` 都是 `f95d90c32`（`git merge-base --is-ancestor f95d90c32 HEAD`
为真），实现提交的直接父提交分别是各自的红提交。

## 5 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | 见 §5.1 |
| check-ast | `bash selfhost/check-ast.sh` | **OK（1845 passed, 0 failed, 6 skipped）** |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（106 .c + 108 .h，两轮逐字节，手改负例红）** |
| goldens | `check-goldens-ast.sh` / `check-emit-goldens.sh` | **25/25 · 4/4** |
| pkg | `bash test/pkg/run.sh` | **165 passed, 0 failed** |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks，无 sanitizer 报告）** |
| REF-1 | `sh test/ref1/run.sh` | **108 passed, 0 failed** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3**（342 诊断 / 58 types / 4 goldens） |
| docs | `python3 test/docs/check-docs.py` | **OK**（v1.3.1，10 hard gates） |

> 本机 `TMPDIR` 放在仓库内时，`test/c-boundary-wrap.sh` 的 temp-allow 分支
> （它只对仓库外的临时夹具生效）不触发，会让 37 条 C-interop 夹具报严格边界（另 2 条 JSON 输出差分随之）、
> `sh130` 误报绝对路径。改用仓库外的独立临时目录后全部转绿；这是环境口径，
> 不是代码修复，红日志与两次复跑都在 `.temp/` 未入库。

### 5.1 check-all

**`check-all: OK (10 hard gates green)`**（rc=0）。同一轮里 gate 8 为
`== summary: 1845 passed, 0 failed, 6 skipped ==`，gate 11 为 `check-docs: OK`
（v1.3.1，10 hard gates），gate 13 为 `check-seed: OK`；codegen quality
（15 corpus）与 emit-size（37 checks）也通过。

## 6 版本与边界

- 版本 **1.3.1** 不动；未 push、未 tag、未改 `CTC_VERSION`。
- 未手改 `bootstrap/`：`bootstrap/ct-ast` 由 `gen-seed.sh` 重新生成（106 .c + 108 .h），
  gate 13 两轮逐字节与手改负例都绿。
- 未写「1.5.0」「v1-PH-5」；REF-1 归 `v1-PH-3`。

## 7 回滚

| 片 | 回滚 | 影响面 |
| --- | --- | --- |
| R6-types | `git revert 61cecf83d` | `tools/module_check.py`、`types.tsv` 头注释、D-048；回到 49 条口径 |
| R6-cycle | `git revert 31b3efc05` | `LirExpect.h.ct`、`Verifier.h.ct`、两份 `module.toml`、`types.tsv` 两行、`Lower.h.ct`、`LirPrint.h.ct`、`test/ir/run.sh`、baseline、dogfood baseline、p88 指标、`bootstrap/`；回到 8 条环 pin |

两片互不依赖；单独回退任一片，另一片与其余门禁仍绿。

## 8 未完成 / 按片停

- **14 个一级目录的物理迁移**：需要移动 108 个单元、重写 94 条 namespace 与 1,243
  条 import、同步 30+ 个工具/测试的硬编码路径、再重生成 seed 与 goldens；整片结构
  改造，本轮未开工。
- **R6-2c**：`Module` 仍直接驱动 `Parser`/`TBuilder`/`Verifier`/`Lexer`，`build`
  的 11 条 deps 未收口。
- **21 个函数 >250**：本轮只做类型口径与断环，未拆函数；不写「已结清」。
- **13 条类型超限**：未拆；`Symbols`/`LModule`/`Unit` 等大 host 仍是红。
- 因此 **G1 交付未达成**；下一轮按片继续，不合并/预造 108，不写「重构完成」。
