# LANG-53 · `--emit-c` 清理：声明同裁、compile 模式 shim、用户单元 DCE

| 项 | 值 |
| --- | --- |
| 模块 | `backend/emit` / `frontend/module/LModulePlan` / compile 模式 / `tool/cache` + tests |
| 定性 | **代码生成质量债（P2）**，不是新语言特性；不改用户语法、C ABI、诊断码或运行时行为 |
| 严重度 | **P2**：影响生成 C 的可读性与 compile 模式体积；`--lib` 契约面不受影响 |
| 锚点 | v1.3.0 发布后复核：U2 用户段 `extern` 声明无定义；compile 模式 `ct hello.ct --emit-c=single` 约 910 行；用户单元仍整发 |
| 状态 | **open** |
| 窗口 | **1.3.1**（[v1-PH-3 第二阶段](../../docs/phases/v1-PH-3/card.md)；原 `1.4.0` 已于 2026-12-04 并入，phase 4 暂不排期） |
| blocked-by | 空（[D-038](../../docs/decisions/D-038.md) 已授权自用面裁剪；`--lib` 契约面不动） |
| 负责人 | REQ（口径）；DEV（发射器/LModulePlan/缓存）；VERIFY（声明/定义、缓存、体积）；REV（golden 签收） |
| 依据 | [REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md#req-emitsize-1--生成-c-的体积必须与真实依赖成比例) 的已知边界；[DCE 复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) U2/compile 模式/用户单元三项；[LANG-52](lang-52-print-data-channel.md) 后的 `print/println` 数据路径已无格式化 kernel |
| 关联 | [SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md)、[SH-135](../selfhost/sh135-default-build-dead-code-elimination.md)、[D-038](../../docs/decisions/D-038.md)、[TEST-31](../testing/test31-emit-size-budget.md)、[TEST-32](../testing/test32-lib-contract-full-surface.md) |

## 1 背景

v1.3.0 已把运行时 DCE 做到 decl 级，`hello_str --emit-c=single` 从 636 行降到 99 行。但复核留下三个明确边界：

1. **U2**：用户段仍有 `extern void ct_U16String_Drop_drop(...)` / `ct_String_Drop_drop` 之类声明，文件里没有对应定义。基线已有，不影响构建/运行，但违反了“声明与定义同裁”。
2. **compile 模式**：`ct hello.ct --emit-c=single` 仍把整段 `*.shim.h` 展开，约 910 行；SH-133 明确把它排除在自用面 DCE 之外。
3. **用户单元 DCE 第二阶段**：SH-135 只裁运行时，用户单元仍整发；一旦要裁用户函数，单个 `.c` 就依赖全程序可达集，必须把 keep-set 摘要纳入缓存键。

这三项合起来是“生成 C 清理批”，不改变语言语义，属于 `1.3.1`（v1-PH-3 第二阶段）的工程质量窗口。

## 2 需求与范围

- **需求**：自用面生成 C 中，任何 `extern` 声明必须要么有定义，要么属于明确登记的外部符号白名单；compile 模式不应为简单 hello 展开整段 shim；用户单元的不可达私有函数/方法可裁，且增量缓存不能复用旧产物。
- **契约面不变**：`ct build --lib` + `.abi.h` 仍全量，所有已加载单元、`pub`、实例/vtable 都保留；本卡只动自用面。
- **不引入新语法**；`--emit-c` 仍不是稳定 C ABI。

## 3 任务

| 任务 | 交付 | 验收 |
| --- | --- | --- |
| S1 | U2：用户段 Drop/生命周期前置声明改为走 keep-set；声明与定义同源 | `--emit-c` 用户段无“有声明无定义”；`hello_lit` 不再出现 `ct_U16String_Drop_drop` 空声明 |
| S2 | compile 模式：复用 `LModulePlan` 的 keep-set / 按需 shim，不再整段展开 `*.shim.h` | `ct hello.ct --emit-c=single` 行数预算（建议 ≤150 行，最终以实测签收）；行为与 stdout 不变 |
| S3 | 用户单元 DCE：以 `main` / 导出面 / 取地址 / raw / shim 引用为根，裁不可达私有函数和方法 | 死函数 0（白名单除外）；`pub` 与 C 宿主可调用符号保留 |
| S4 | 缓存：keep-set 摘要进入 `cache_key_of`；增删调用后增量构建与 clean 构建一致 | 增删 `println` 的缓存矩阵通过；无旧死代码复用 |
| S5 | 测试与 golden：新增 U2/compile/用户单元/缓存夹具；更新受影响 goldens 与 P85 哈希 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens 全绿 |

顺序：S1 → S2 → S3 → S4 → S5。S1/S2 可独立先做；S3 必须在 S4 之前完成缓存设计。

映射：本卡 S1–S5 = [v1-PH-3 第二阶段](../../docs/phases/v1-PH-3/card.md) S8–S12；
验收并入 `E3-9…E3-15`。

## 4 验收判据

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | `--emit-c` 用户段没有“无定义的非白名单 `extern`” | 新增夹具逐行扫描；白名单只允许 libc/宿主符号 |
| A2 | U2 回归：`hello_lit` / `hello_str` 不再出现 `ct_U16String_Drop_drop` / `ct_String_Drop_drop` 的空声明 | `grep` + 编译链接通过 |
| A3 | compile 模式 hello 行数达标且 stdout 不变 | `ct hello.ct --emit-c=single -o ...`；行数预算 + 运行 diff |
| A4 | 用户单元不可达私有函数/方法被裁；`pub`、取地址、raw、shim 引用保留 | 正/负例；`nm` 或生成 C 符号检查 |
| A5 | 缓存正确：增删调用后增量构建与 clean 构建逐字节一致 | `cmp` 为空；缓存矩阵 |
| A6 | `--lib` 契约面不变：所有层单元归档，A/B 变体 `nm` 与 `.abi.h` 同 | TEST-32 回归 |
| A7 | 全量关键门禁：`check-emit-size`、`check-warnings`、`p85` / `p88`、goldens、`check-docs` | 逐项绿；golden 由 REV 签收 |

## 5 风险

| 风险 | 缓解 |
| --- | --- |
| 缓存键漏掉 keep-set，复用旧产物 | S3 前先定摘要格式；增量 vs clean 矩阵作为硬判据 |
| 误删 C 宿主可调用的 `pub` 或取地址函数 | 根集合显式包含 `pub`、取地址、raw、shim 引用；解析不确定时保守保留 |
| compile 模式 shim 展开影响行为 | 只改“是否展开/按需包含”，不改 shim 语义；stdout/错码逐项 diff |
| 与 `--lib` 契约面混淆 | 本卡只动自用面；TEST-32 作为反向守卫 |
| 用户单元 DCE 让生成 C 不再逐字节稳定 | `--emit-c` 已由 D-038 放弃逐字节契约；golden 更新需 REV 签收 |

## 6 不做什么

- 不改 `--lib` / `.abi.h` 的全量契约。
- 不新增用户语法、不改诊断码、不改运行时行为。
- 不做完整 IR/优化器。
- 不重开 SH-134（`String` / `CharStr` 单元拆分）；`Str.shim.h` 的单元级 include 不在本卡范围。
- 不把 `--emit-c` 提升为稳定 C ABI。

## 7 来源

v1.3.0 发布后复核（[DCE 报告](../../docs/reviews/2026-12-04-dce-batch-rev.md) §10/§11；[v1-PH-3 卡 §6](../../docs/phases/v1-PH-3/card.md)）+ 用户 2026-12-04 要求把后续边界排进下一个窗口；
同日所有者决定并入 v1-PH-3 第二阶段（`1.3.1`），phase 4 暂不排期。
