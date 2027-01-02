# REQ-CAP-CONV-1 · 既有超限类型 cap 收敛与 `row` 归位（独立卡）

| 项 | 值 |
| --- | --- |
| 编号 | `REQ-CAP-CONV-1` |
| 状态 | **planned（2026-12-10 立卡）；provisional 自 `2027-07-06` 起（OO S7 收口 ~06-26 后）；C0 前置去重复核 2027-02-20 前；不承诺结束日期** |
| 优先级 | `P3`（结构维护；不阻塞发布、不阻塞 REF-3c/O7） |
| 性质 | **无 phase、不 bump**；只做 selfhost 结构收敛，不改语言特性、C ABI、诊断码/文本、用户可见行为、goldens 期望 |
| 基线 | `v1.6.0` 线；计数基线取 `type-cap-baseline.tsv` 的 O7.0 快照 |
| 依赖 | **O7.0 的 `tools/type_cap_report.py` 与 `tools/gates/type-cap-baseline.tsv`（`type-cap-baseline`）落地**；此前无法给出“真实方法数”与 only-down 基线，本卡不开工 |
| 依据 | [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) §2 B1 · [O7.0 裁定](../design/ref3c-o70-rulings.md) §1 · [REF-3c](ref3c-free-function-closeout.md) §2.4 B1 · [需求池](requirements-pool.md) |
| 卡外关系 | **不是 REF-3c 的出口，不由 REF-3c 承接**；REF-3c 只要求新增/增长面 ≤12，存量收敛在本卡 |
| 估时 | **70–130 个工作日（C0 复核后重估）**（基数见 §3）；provisional `2027-07-06` 起，不承诺结束日期 |

## 1 目标与范围

### 1.1 目标

1. **31 个既有字段/方法超 12 的类型**：按真实计数（`tools/type_cap_report.py`，方法数取 `p85_inventory` 的 `kind == "method"`）逐型处置为 ≤12，或留在 only-down 基线；处置手段是**字段瘦身、对象拆分、kind 归位**，不是把方法改回自由函数。
2. **35 个 `row` 带方法的类型**：按 `types.tsv` 的 kind 口径归位——要么拆成“`row` 纯数据 + companion/静态 namespace”，要么走升级前置（拆分后满足 kind 口径、0 自由实例/0 工厂）；`row` 继续带方法只在 only-down 基线里存在。
3. **`type-cap-baseline.tsv` 只降不升**：每个 commit 只允许删行或减计数；新增/增长为红。
4. **不阻塞 REF-3c**：O7.1–O7.11 的开工与出口判据不引用本卡任何任务。

### 1.2 范围

**在范围内：**

- `tools/gates/type-cap-baseline.tsv` 钉住的 31 个既有超限类型（方法与字段两个维度）；
- `types.tsv` 中 35 个声明了方法的 `row` 类型（`DeclWriter 49`、`LModulePlan 21`、`PkgInstall 15`…）；
- C1 点名的 10 个高债类型：

| 类型 | 真实方法数（O7.0 口径） | 所属模块 |
| --- | ---: | --- |
| `ParseSupport` | 84 | grammar |
| `Expr` | 71 | grammar |
| `EntryWriter` | 69 | emit |
| `TokenStream` | 53 | lex |
| `ShellWriter` | 50 | emit |
| `Emitter` | 44 | emit |
| `Memory` | 43 | semantics |
| `Stmt` | 34 | grammar |
| `Diag` | 31 | diag |
| `Module` | 22 | build |

**不在范围内：**

- 用户语法、C ABI 导出面、诊断码/文本、发布版本、tag；
- `row` 数据记录本身的对象化（REF-3b §6：不把 `row` 改成假对象）；
- REF-3c 的 1,425 条未标自由函数归零与 `pure=0`（那是 [REF-3c](ref3c-free-function-closeout.md) 的出口）；
- 生成的 `<base>.abi.c` / `.abi.h`。

## 2 任务 C0–C5

| 任务 | 内容 | 估时 | 出口（二值） |
| --- | --- | --- | --- |
| C0 | **盘点/分类**：用 `tools/type_cap_report.py` 全量列出 31 个超限类型与 35 个 `row` 带方法类型；每型登记方法数、字段数、归属模块、处置路线（瘦身/拆子对象/kind 归位/留基线）与触碰文件；与本卡 §1.2 表核对 | 3–5 工作日 | 一张全量清单，无“待定”行；每行都有处置路线与单写者归属 |
| C1 | **10 个高债类型**拆分/瘦身：`ParseSupport 84` / `Expr 71` / `EntryWriter 69` / `TokenStream 53` / `ShellWriter 50` / `Emitter 44` / `Memory 43` / `Stmt 34` / `Diag 31` / `Module 22`；每次只动一个类型，新落点按 ≤12 设计（companion/静态 namespace/子对象），方法名尽量机械迁移 | 2–4 工作日/型 | 每型 `type_cap_report --type <T>` 的 `methods` 降到 ≤12 或写入 only-down 基线；seed/goldens 同 commit |
| C2 | **其余 21 个超限类型**：同一路线，按 C0 清单逐型处置；低于 C1 的规模，但同样要求 fixture/seed 同 commit | 1–2 工作日/型 | 同上 |
| C3 | **35 个 `row` 带方法类型**：按 kind 口径归位——拆 `row` 纯数据 + companion/namespace，或走升级前置；不新增 `row` 带方法 | 0.5–1 工作日/型 | 每型要么 `row + methods == 0`，要么在基线内且计数不涨 |
| C4 | **baseline / 门禁 / seed / goldens**：维护 `type-cap-baseline.tsv` 只降不升；`check_type_caps` 与 `ref1/run.sh` 消费 `type_cap_report --check`；`gen-seed.sh` + `bootstrap/MANIFEST.sha256` 与 unit 同 commit；goldens 与诊断逐字不变 | 8–12 工作日 | `type_cap_report --check` 退出 0；`check-all.sh` 末行 `check-all: OK`；seed 两轮字节一致；goldens 无缺失/多余 |
| C5 | **收口审计**：全量重算 31 + 35 的最终状态；逐型给出“≤12”或“留 only-down 基线”的结论；核对本卡验收五条 | 1–3 工作日 | 审计记录 + 最终 `type-cap-baseline.tsv`；无未分类行 |

> C1–C3 都是一个类型一个可独立回退的 commit；不把两个类型的计数下降写在同一 commit。同一 `selfhost/ct-ast` 文件同一时间只有一个写者，遵循 [selfhost 单写者队列](selfhost-writer-queue.md)。

## 3 估时（70–130 工作日）

| 项 | 基数 | 小计（工作日） |
| --- | --- | ---: |
| C0 盘点/分类 | 3–5 | 3–5 |
| C1 10 个高债类型 | 10 × 2–4 | 20–40 |
| C2 其余 21 个超限类型 | 21 × 1–2 | 21–42 |
| C3 35 个 `row` 带方法类型 | 35 × 0.5–1 | 17.5–35 |
| C4 baseline/门禁/seed/goldens | 8–12 | 8–12 |
| C5 收口审计 | 1–3 | 1–3 |

逐项之和是 70.5–137 个工作日；**所有者批准的区间按 70–130 个工作日记**：下界取整为 70；上界收到 130，与逐项上界之和的 7 个工作日差额作为未拆分类型的风险缓冲，不另立任务。

- **provisional 起点 `2027-07-06`**（OO S7 收口 ~06-26 后；2026-12-13 随压缩排期前移）；
  - 原 `2027-04-20` 与 OO S2–S7 撞车，撤销；
  - **C0 前置去重复核（REQ/ARCH，2027-02-20 前）**：对照 OO S2–S7 与 SH-178/179/180（02-09～20，D-090 轨道，即本卡前三刀）已消的超限清单，重新盘点存量并重估 70–130 天；
  - REF-3c.11 的 provisional 窗口（04-15～19）不再作为本卡时序依据；
- **不承诺结束日期**：实际以单写者队列与门禁结果为准，不以日期倒逼拆分；
- 估时不包含 REF-3c 的任何批次工作，也不与其共享工作日。

## 4 验收（二值）

| # | 判据 | 命令 / 锚点 | 通过条件 |
| ---: | --- | --- | --- |
| C-A1 | 基线只降不升 | `python3 tools/type_cap_report.py --root . --check` | `type-cap-baseline.tsv` 无新增行、无计数增长；`delta > 0` 即红 |
| C-A2 | 新增/增长红 | 同上 | 基线外 `(module,type)` 满足 `fields <= 12 && methods <= 12`，否则红 |
| C-A3 | `row` 新增方法红 | `type-cap-baseline.tsv` + `types.tsv` | 35 个存量 `row` 在基线内；基线外 `row + methods > 0` 即红 |
| C-A4 | 全量门禁 | `bash selfhost/check-all.sh` / `bash selfhost/check-seed.sh` / `bash selfhost/check-goldens-ast.sh <ct-ast>` | 全部退出 0；seed 两轮字节一致；goldens 无缺失/多余；诊断逐字一致 |
| C-A5 | 每型收敛或留基线 | `python3 tools/type_cap_report.py --root . --type <T>` | 每个类型要么 `fields <= 12 && methods <= 12`，要么整行留在 only-down 基线；无第三种状态 |

## 5 风险

| # | 风险 | 证据 / 根因 | 处理 |
| ---: | --- | --- | --- |
| R1 | 方法上限 | `check_type_caps` 的 `CAP = 12` 只对新增面可判；存量 31 型远超（`ParseSupport 84`、`Expr 71`） | 以 `type_cap_report` 真实计数为准；拆分后每型单独复核，不以 gate 旧的失真数字为依据 |
| R2 | 递归 | 方法与自由函数一样不能自递归（Ct 固有方法无方法前向声明）；`LowerTypes`/`LowerExpr`/`LowerStmt`/`Parser` 等 12 个单元存在活跃递归 | 沿用 REF-3c 的规则：同单元互递归挂 `use` trait 拿 proto，纯自递归改显式栈；保持 DFS 顺序与输出逐字 |
| R3 | method-on-temporary | 拆分/方法化会把部分调用变成对指针型临时接收者的调用（`EmitWriters.h.ct:1862` 一类） | 依赖 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) 的接收者规则；超出规则面的调用点先停批，不夹带语言改动 |
| R4 | seed 漂移 | 拆分改内部 C 符号名与发射行数，seed 是冻结自举物 | `gen-seed.sh` + `MANIFEST` 与 unit 同 commit；每批两轮 `check-seed.sh`；报告中列出符号变更 |
| R5 | 与 REF-3c 同文件单写者 | 两卡会触碰同一批 `selfhost/ct-ast` 文件；REF-3c O7.x 在 2027-04 前占队列 | 按 [selfhost 单写者队列](selfhost-writer-queue.md) 串行；本卡在 REF-3c.11 收口后开窗，不并行改同一 subsystem |

## 6 不做什么

- 不把 `row` 数据记录改成假对象；
- 不把方法改回自由函数来“降计数”（同数替换的计数盲区，[REF-3c](ref3c-free-function-closeout.md) §1.2 第 4 条）；
- 不新增门禁编号；只用 `type_cap_report` / `type-cap-baseline` / `check_type_caps` / `check-all` / seed / goldens；
- 不改用户语法、C ABI、诊断码/文本、goldens 期望；
- 不 bump 版本、不打 tag、不占 phase；
- 不把本卡的进度并入 REF-3c 的出口证据。
