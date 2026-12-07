---
phase-id: v1-PH-4
version-minor: 4
---

# v1-PH-4 — v1.4.0：静态方法调用点的 slice 变参糖

> **状态：已开卡；S1 语义 ADR 可立即开始，S2–S5 待 `v1.3.6`（P0）发布后开工（2026-12-07 所有者决定）。**
> **开工条件**：S1 ADR 由 EDITOR 签收；S2–S5 另需 `v1.3.6` 已发布。`v1.3.6` 只含 P0 + PKG-28，不含 P1/P2。
> **性质**：新语言特性（调用点语法糖；零运行时、不改 C ABI），不是 1.3.x patch。
> **范围**：只做 [REQ-VARARG-SLICE-1](../../planning/requirements-pool.md#req-vararg-slice-1--静态方法调用点的-slice-变参糖)；其他条目不得并入。
> **版本位**：1.4.0（`MINOR = 4`）保留，不跳过、不复用。
> **Owner**：REQ（口径/验收）；ARCH（S1 语义 ADR）；DEV（S2–S4）；VERIFY（红证）；REVIEW（签收）。
> **历史**：本卡原“生成 C 清理批（v1.4.0）”已于 2026-12-04 并入
> [v1-PH-3 第二阶段](../v1-PH-3/card.md)（patch `v1.3.1`，S8–S12）交付；见附录 A，不重开。

## 0 卡片字段（开卡冻结）

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-4`（`MINOR = 4` ↔ `v1.4.0`） |
| 目标 | 让静态/固有方法的 `T[]` 形参支持调用点多实参糖：`Comparison<int>::min(a, b, c)` 降级为同类型栈数组后调用同一方法 |
| 范围 | S1–S5（§2）；只限 REQ-VARARG-SLICE-1 |
| 非目标 | 不实现 `T ...` typed pack；不复用 C `...`；不改函数指针/动态 trait 方法；不支持 C ABI 导出方法；首版不支持带 `Drop`/`own` 的 `T`；不为 `min` 开特例 |
| 交付物 | `docs/decisions/`（S1 新 ADR，编号由 EDITOR 落盘时分配）；`selfhost/ct-ast/grammar/**`（解析）；`selfhost/ct-ast/semantics/**`（检查）；`selfhost/ct-ast/emit/**`（降级/发射）；`test/ast/vararg_slice_*`；`docs/language-spec.md`；`docs/tutorial*`；goldens；`v1.4.0` |
| 任务清单 | §2（S1–S5，开卡冻结） |
| 退出判据 | E4-1…E4-7（§3，开卡冻结） |
| 依赖 | `v1.3.6`（P0 LANG-55 + PKG-28）发布；[REQ-VARARG-SLICE-1](../../planning/requirements-pool.md#req-vararg-slice-1--静态方法调用点的-slice-变参糖)；S1 ADR 由 EDITOR 签收。P1/P2（LANG-56/57、PKG-27）**不阻塞本卡**，排 `v1.4.1` |
| 规范版本 | `1.18.0`（`AGENTS.md` 生成块头） |
| version-minor | 4 |
| 已知风险 | R4-1…R4-5（§4） |

## 1 入口

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 前置版本 | `v1.3.6`（P0 + PKG-28）已发布；`v1.4.1` 的 P1/P2 不前置 | **未满足（1.3.6 未开工）** |
| 需求卡 | [REQ-VARARG-SLICE-1](../../planning/requirements-pool.md#req-vararg-slice-1--静态方法调用点的-slice-变参糖) 的语义/不做什么/验收已写 | 已满足 |
| 语义 ADR | S1 由 ARCH 起草、EDITOR 签收；可立即开始 | **未满足（S1 先做）** |
| 阻塞 | 无外部包/硬件依赖 | — |
| 回退 | 每个 S 独立提交；语法糖可整体回退到“显式 slice 调用”，不改 C ABI | 设计 |

## 2 任务（开卡冻结）

| 任务 | 交付 | 验收 | 状态 |
| --- | --- | --- | --- |
| S1 | ARCH 语义 ADR（`docs/decisions/`，编号由 EDITOR 分配）：`T[]` 目标匹配、栈数组生命周期、最多实参数、首批支持类型（可平凡复制 `T`） | ADR 定稿并由 EDITOR 签收；`check-docs: OK` | 待开工 |
| S2 | 解析：静态/固有方法调用点接受 ≥1 个实参，仅当目标形参为 `T[]` | `vararg_slice_parse` 正例绿；0 实参/非 `T[]` 目标仍按原语义报错 | 待开工 |
| S3 | 语义/类型检查：实参统一为同一 `T`、目标为 `T[]`、仅 static/固有方法、非 C ABI 导出、首版拒绝 `Drop`/`own` 的 `T` | 负例逐条固定诊断；正例通过 | 待开工 |
| S4 | 降级/发射：构造同类型栈数组/slice，按源码顺序求值，生命周期覆盖调用，不使用 `va_list` | 生成 C 含数组构造；ASan/UBSan 无报告；显式 slice 调用不回归 | 待开工 |
| S5 | 文档/goldens/收口：spec + tutorial + goldens + `v1.4.0` | `check-ast`、goldens、`check-docs`、seed 两轮绿；REVIEW 签收 | 待开工 |

> 顺序：S1 → S2 → S3 → S4 → S5。S2/S3 可并行准备，但 S3 的负例必须在 S4 合入前全绿。
> 每项任务一个交付物、一条验收命令、一次提交、可单独回滚（T-1…T-4）。

## 3 退出判据（开卡冻结）

| ID | 断言 |
| --- | --- |
| E4-1 | `Comparison<int>::min(a, b, c)` 生成数组并调用；`min(a, b)`、`min(a)` 合法 |
| E4-2 | `Comparison<int>::min(values)`（显式 slice）不回归 |
| E4-3 | 0 实参、混合类型、目标不是 `T[]`、动态 trait 方法、C ABI 导出 → 固定诊断 |
| E4-4 | 实参按源码顺序求值；数组生命周期覆盖调用；ASan/UBSan 无报告 |
| E4-5 | 首版对带 `Drop`/`own` 的 `T` 拒绝并有可定位诊断 |
| E4-6 | `check-ast`、goldens、`seed` 两轮、`check-docs` 全绿；任务清单每项可独立验收（6.6 T-6） |
| E4-7 | 发布：`v1.4.0` 版本、tag、release 资产齐全（tag 由所有者执行） |

## 4 风险

| 风险 | 触发信号 | 缓解 |
| --- | --- | --- |
| R4-1 栈数组生命周期短于调用 | S4 后 ASan 报告栈/悬垂 | 降级为调用语句前的临时数组；E4-4 硬门禁 |
| R4-2 0 实参/混合类型静默通过 | S3 负例不红 | 先把负例写死，再实现 |
| R4-3 显式 slice 调用回归 | `min(values)` 夹具红 | 两条入口共用同一目标解析；E4-2 |
| R4-4 混入 `T ...` 或 C `...` | 生成物出现 `va_list` / `va_start` | §5 明确不做；E4-3/E4-4 |
| R4-5 与 C ABI 导出耦合 | `--lib` 导出方法被纳入 | S3 硬拒绝；`--lib` 回归 |

## 5 不做什么

- 不实现 `T ...` typed pack；不复用 C `...`。
- 不改函数指针/动态 trait 方法；不支持 C ABI 导出方法。
- 首版不支持带 `Drop`/`own` 的 `T`。
- 不为 `min` 单独开特例；所有静态/固有方法走同一规则。
- 不把 1.3.x patch 或 REF-3 维护工作流并入本卡。

## 6 开卡记录

- 2026-12-07（开卡）：所有者决定 Phase 3 收口后进入 Phase 4；范围只取 REQ-VARARG-SLICE-1，
  任务/判据按 T-6 冻结；开工第一项为 S1 语义 ADR。
- 2026-12-07（前序）：本卡曾以“开卡未启动”登记；随后按所有者指令转为正式开卡。
- 2026-12-04：原“生成 C 清理批”S1–S5 全部并入 [v1-PH-3 第二阶段](../v1-PH-3/card.md)
  （patch `v1.3.1`）；本卡当时冻结，保留编号与 1.4.0 版本位。

## 附录 A 历史范围（已由 `v1.3.1` 交付，不重开）

> 以下 S1–S5 / E4-1…E4-7 是 2026-12-04 的历史记录，已迁移到 v1-PH-3 的 S8–S12 / E3-9…E3-15，
> 不单独验收；列在这里只为保留原卡事实。

| 历史任务 | 交付 | 验收 | 状态 |
| --- | --- | --- | --- |
| S1 | U2：用户段 Drop/生命周期前置声明改走 keep-set，声明与定义同源 | `--emit-c` 用户段无“有声明无定义”；`hello_lit` 不再出现 `ct_U16String_Drop_drop` 空声明 | 已迁移（v1-PH-3 S8） |
| S2 | compile 模式：复用 `LModulePlan` keep-set / 按需 shim，不再整段展开 `*.shim.h` | `ct hello.ct --emit-c=single` 行数预算 + stdout 不变 | 已迁移（v1-PH-3 S9） |
| S3 | 用户单元 DCE：以 `main` / 导出面 / 取地址 / raw / shim 引用为根，裁不可达私有函数和方法 | 死函数 0（白名单除外）；`pub` 与 C 宿主可调用符号保留 | 已迁移（v1-PH-3 S10） |
| S4 | 缓存：keep-set 摘要进入 `cache_key_of`，增量构建与 clean 构建一致 | 增删调用矩阵通过；无旧死代码复用 | 已迁移（v1-PH-3 S11） |
| S5 | 测试/golden：U2/compile/用户单元/缓存夹具；更新 goldens 与 P85 哈希；REV 签收 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens 绿 | 已迁移（v1-PH-3 S12） |

| 历史判据 | 断言 |
| --- | --- |
| E4-1 | `--emit-c` 用户段没有“无定义的非白名单 `extern`”；U2 的 `ct_U16String_Drop_drop` / `ct_String_Drop_drop` 空声明消失 |
| E4-2 | compile 模式 hello 行数达标（建议 ≤150 行，最终以实测签收），stdout/退出码与旧产物一致 |
| E4-3 | 用户单元不可达私有函数/方法被裁；`pub`、取地址、raw、shim 引用保留 |
| E4-4 | 增量缓存正确：增删调用后与 clean 构建逐字节一致 |
| E4-5 | `--lib` 契约面不变：所有层单元归档，A/B 变体 `nm` 与 `.abi.h` 同（TEST-32） |
| E4-6 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens、`check-docs` 全绿；REV 签收 |
| E4-7 | 发布：`v1.4.0` 版本、tag、release 资产与签名齐全（由所有者执行 tag） |
