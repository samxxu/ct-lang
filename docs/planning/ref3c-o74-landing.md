# REF-3c O7.4 落地记录：模块与 TIR 5 单元 116 条、874 → 758

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O74-LANDING-1`（O7.4 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-10）**：5 个单元的 116 条未标自由函数 → 0；`free_fn_check` 874 → **758**；`pure` 37 未动（本批不拥有任何 `pure`） |
| 基线 | `891bd6fba`（O7.4 开工前 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.3 落地记录](ref3c-o73-landing.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §7 |

> 本文件回答 O7.4 的四项交付：①`LModule`/`TModule` 保持 `row` 不升
> kind（D-067 B3），实例访问器落 companion/static namespace，单例入口
> 留 `get`（`LModule` 另有 `plan` 与实例 `reset`）；②`TGraph`/`Verifier`
> 做薄方法化，`TBuilder` 已在上限，5 条入口落 `ct_TirEntry`；③每个 unit
> 先红后绿、独立提交，fixture 与 seed 同 commit；④`row` 带方法按 B1-2
> 登记 type-cap。

## 1. 结论总表

| 项 | 结论 |
| --- | --- |
| `tir/TModule.type.ct` | 47 → 0；`TModule::get` 1 条 + 6 个 companion 共 46 条（9/10/7/7/5/9） |
| `lir/LModule.type.ct` | 39 → 0；`LModule::get`/`plan` + 实例 `reset` 3 条 + 5 个 companion 共 36 条（5/2/12/8/9） |
| `tir/TGraph.h.ct` | 16 → 0；`TGraph` 方法面 6 条（5 实例 + `builtin_live` 静态）+ `ct_TgNs` 10 条 |
| `tir/Verifier.type.ct` | 9 → 0；全部落 `Verifier` 方法（2 静态入口 + 6 实例 walk + 静态 `run`） |
| `tir/TBuilder.type.ct` | 5 → 0；`ct_TirEntry` 5 条静态（TBuilder 仍 14 方法，不增长） |
| 账目 | `free_fn_check`: `82 unit(s), 758 legacy free function(s), 122 tagged exception(s)`；减少 116 = 116 |
| tagged | 122：`ffi` 13 / `entry` 7 / `callback` 65 / `pure` 37（本批不增不减） |
| 类型级 | `type_level_check`: `136 behaviour type(s), 0 pinned, 0 new free instance/factory`（123 → 136，新增 13 个 companion） |
| 类型上限 | `type_cap_report`: `71 pinned, 31 over-cap behaviour, 40 row-with-methods, 0 removed`；`TModule row 6 1`、`LModule row 49 3`、`TGraph row 6 6`、`Verifier row 2 9` 按 B1-2 入基线 |
| 版本 | 1.7.0 未变；无 tag、无 push |

## 2. `TModule`：`get` + 6 个 companion

`TModule` 是 `row`（D-067 B3），47 条自由函数不升 kind：

- 单例入口：`tmod_get` → `TModule::get()`（`g_tir` 是唯一构造点；没有
  `new`，模型是进程级单例）。
- `ct_TmodTypes`（9）：`tir_reserve` / `tir_free_param` / `tir_type_kind` /
  `tir_type_intern` / `tmod_type` / `tmod_type_void` / `tmod_cspell` /
  `tmod_has_free_param` / `tmod_spelling_free`。
- `ct_TmodLinks`（10）：六个 record accessor + `tmod_mark` /
  `tmod_graph_node` / `tmod_graph_edge` / `tmod_report`。
- `ct_TmodStore`（7）：file / unit / declaration 行。
- `ct_TmodBody`（7）：expr / stmt / scope / var / cleanup 行。
- `ct_TmodInsts`（5）：实例与 member 行。
- `ct_TmodAdt`（9）：struct / ADT / root 行。

**递归（B8）**：`tmod_type` 原来自递归一次（为单字母类型参数行建行）。
Ct 静态方法没有前向声明、不能自递归，故把行 intern 拆成
`tir_type_intern(self, spelling, in_template, created)`；`tmod_type` 只对
**新建**行解析参数，参数行（单字母）再直接调用一次 intern。`created`
标志保证“已存在行早返回、不重复挂参数”的原语义不变。

**静态方法的 `self` 参数**：Ct 允许静态方法声明名为 `self` 的形参，但 C
发射器把方法体里的 `self` 写成 `_self`、签名仍写 `self`，gate 13 会红；
本批把静态方法的接收者改名为 `m`（TModule）/`l`（LModule）/`g`（TGraph
companion）。`TModule::get` 无接收者参数。

## 3. `LModule`：`get`/`plan`/`reset` + 5 个 companion

`LModule` 也是 `row`（49 字段），39 条不升 kind：

- `LModule::get()`（`g_lir`）、`LModule::plan()`（`&g_lir.plan`）两个
  静态入口；`reset` 收为实例方法（清 per-unit 表、保留 plan，S8 契约）。
- `ct_LmodBase`（5）：`lir_reserve` / `lir_type_kind` / `lir_add_int` /
  `lir_tmp_prefix` / `lmod_report`。
- `ct_LmodTypes`（2）：拼写表。
- `ct_LmodBody`（12）：expr / stmt / block / scope 行。
- `ct_LmodFunc`（8）：function / param / temp / raw-C / header 行。
- `ct_LmodPlanRows`（9）：shell 行、map/model JSON、拼写行与 plan 行访问器。

**发射顺序**：`LModulePlanOps` 仍是 `LModulePlan` 的 trait impl，移到
companion 之后（它调用 `lmod_row`/`lir_reserve`）。trait impl 在生成 C 里
先于本单元普通方法发射，而私有静态方法没有原型，所以这两个 helper 改为
`pub static`；其余 helper 保持私有。

**receiver 形态**：5 处 `plan()->...` 改为具名本地接收者。方法调用的接收者
若是“限定静态方法调用”不是合法接收者形态（`E-IR-103` / “method receiver
must be a variable, an element, a call or a field chain”）。

`lmod_report_printed` 是 O7.3 之后遗留的无定义前向声明，本批随转换删除。

## 4. `TGraph` / `Verifier` / `TBuilder`

- **TGraph**（薄方法化）：`reset`/`dispose`/`node`/`edge`/`has_cycle` 实例
  方法，`builtin_live` 静态入口；内部 10 条落 `ct_TgNs`。`tgraph_free` 改名
  `dispose`，避免方法体里的 C `free` 被同名方法遮蔽。`tg_dfs` 是纯自递归，
  按 B8 改显式栈：灰/黑染色、按边序扫描与回边早返回不变，帧数组在 helper
  内分配，颜色数组仍由调用者持有；OOM 仍返回 -1。因为扫描 helper 调
  `node`/`edge`、方法面又调 `tg_reserve`/`tg_dfs`，两个方向各占一个 impl
  块，按“被调者在前”发射。
- **Verifier**（薄方法化）：`set_quiet`/`error_count` 静态入口、6 个实例
  walk、静态 `run`。quiet 从文件级 `g_verifier_quiet` 移入 `Verifier.quiet`
  （1 → 2 字段），诊断文本逐字不变。
- **TBuilder**：host 已 pin 14 方法（only-down），不能再加；5 条 build 入口
  落 `ct_TirEntry` 静态（`ct_tir_shadow_on` / `build_program` /
  `shadow_program` / `build_unit` / `shadow_unit`），按被调者在前排列。

## 5. 树工具与 fixture（B7 同 commit）

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_o74_tir.py` | 新增：5 个 unit 的 0 自由函数、方法归属/静态性、companion ≤12、types.tsv 登记、TBuilder 仍 14 方法、批末 874 → 758（未标口径） |
| `test/ref1/check_o73_lir.py` | 批末总数断言改为“至多 874”（后续批次只减不涨；精确增长归 free_fn_check 棘轮） |
| `test/ref1/check_tmodule_split.py` | `has_entry` 接受 companion 静态拼写；record-link accessor 的 `return &<recv>->field` 与 `&m->graph` 不再算 direct read |
| `tools/gates/ct-free-baseline.tsv` | 5 行删除，头 `# baseline: 891bd6fba` |
| `tools/gates/type-cap-baseline.tsv` | +4 行 row-with-methods（TModule 6/1、LModule 49/3、TGraph 6/6、Verifier 2/9） |
| `selfhost/types.tsv` / `tir/module.toml` / `lir/module.toml` | +13 个 `host` companion |
| `docs/history/p88_metrics.md` | live pin `emitted_after` 173121 → 174902 |

`tools/dogfood_metrics.py --check` 无变化（本批不增减 C-style/L2 构造）。

## 6. 验证记录

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (82 unit(s), 758 legacy free function(s), 122 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (136 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (71 pinned type(s), 31 over-cap behaviour type(s), 40 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 435 row(s), all declared, no empty shell

$ python3 test/ref1/check_o74_tir.py
check_o74_tir: ok (5 landed unit(s); O7.4 shape)

$ sh test/ref1/run.sh REF-3C
test/ref1: 6 passed, 0 failed

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct-ast>
check-goldens-ast: 33/33

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash tools/check.sh g1 / g6 / g8
g1: OK (phase IDs all v<M>-PH-<n>, window W2)
g6: OK (436 issues; verified=416 rejected=15 deferred=2 superseded=3)
g8: OK (PN-2 version coherence; 9 legacy offsets)

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)

$ sh test/ref1/run.sh                 # HEAD（含 O7.4）
test/ref1: 148 passed, 27 failed
$ git archive 891bd6fba | tar -x -C /tmp/o74-base && cd /tmp/o74-base && sh test/ref1/run.sh
（基线 FAIL 标签集合与 HEAD 逐条相同；见 §7）

$ bash test/ast/p88_metrics.sh <ct-ast>
p88metrics: 9 passed, 0 failed          # emitted C 173121 -> 174902
$ bash test/ast/p88_docs.sh <ct-ast>
p88docs: 26 passed, 0 failed
$ python3 test/docs/check-docs.py
check-docs: OK
```

## 7. 未完成 / 仍然红

1. **O7.5–O7.11 未开工**：608 条仍在 baseline；`pure` 37 条按计划由
   O7.5（11）/ O7.11（26）收口，本批不新增也不代收。
2. **`entry` 仍 7 条**：计划出口是 5；多出的 2 条在 `LirPrint`，归 O7.5
   复核后转方法 / callback / ffi。
3. **`LModule`/`TModule`/`TGraph`/`Verifier` 的 `row + methods` 是新登记的
   类型级债**：D-067 B1-2 的 only-down 基线已登记（1/3/6/9），存量收敛归
   [REQ-CAP-CONV-1](req-cap-conv-1-card.md)。本批没有升 kind、没有改
   `types.tsv` 既有 kind。
4. **ref1 的 27 条失败是既有面**：与基线 `891bd6fba` 的 FAIL 标签集合相同
   （见 §6）；本批不修这些门禁。
5. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 随每个
   unit commit 重钉（B11）。

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `891bd6fba` | 基线 | O7.4 开工前 HEAD |
| `7f655b9f1` | `test` 红 | TModule 形状 |
| `cf0f754a7` | `feat` 绿 | TModule 47 → 0 + companion + seed + pin |
| `0960b0d04` | `test` 红 | LModule 形状 |
| `f04b3f7c1` | `feat` 绿 | LModule 39 → 0 + companion + seed + pin |
| `f98908ef6` | `test` 红 | TGraph 形状 |
| `38d41990f` | `feat` 绿 | TGraph 16 → 0 + 方法面 + 显式栈 DFS |
| `1fc7cf22b` | `test` 红 | Verifier 形状 |
| `f4d896f6e` | `feat` 绿 | Verifier 9 → 0 + quiet 入对象 |
| `489b616a4` | `test` 红 | TBuilder 形状 |
| `b57e12f29` | `feat` 绿 | TBuilder 5 → 0，874 → 758，工具与 fixture，p88 pin |
| `（本提交）` | `docs` | 本落地记录与排期 |
