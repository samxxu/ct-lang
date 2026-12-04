---
phase-id: v1-PH-4
version-minor: 4
---

# v1-PH-4 — v1.4.0：生成 C 清理批（已冻结，暂不排期）

> **状态：规划中（已冻结，暂不排期；2026-12-04 所有者决定）**。本卡范围已**全部并入**
> [v1-PH-3 第二阶段](../v1-PH-3/card.md)（patch `v1.3.1`，任务 S8–S12）；phase 4 暂不开工、不排期。
> 保留本卡只作编号与范围记录，不再作为施工入口。
> **前置**：`v1.3.0` 已发布（tag `v1.3.0` → `994b604ef`）；[D-038](../../decisions/D-038.md)
> 已授权自用面裁剪；`--lib` + `.abi.h` 契约面仍全量。
> **性质：代码生成质量批**，不是破坏性语言变更；不改用户语法、C ABI、诊断码或运行时行为。
> **Owner**：REQ（口径）；DEV（Emitter / LModulePlan / Cache / compile 模式）；VERIFY（声明/定义、缓存、体积）；REV（golden 签收）。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-4`（`MINOR = 4` ↔ `v1.4.0`） |
| 目标 | 清掉 v1.3.0 留下的三个生成 C 边界：U2 空声明、compile 模式整段 shim、用户单元不可达函数（**已并入 v1-PH-3 第二阶段 S8–S12**） |
| 范围 | 原 S1–S5 → v1-PH-3 S8–S12；本卡不再施工 |
| 非目标 | 不新增语言特性；不改 `--lib` 契约面；不做完整 IR/优化器；不重开 SH-134；不把 `--emit-c` 提升为稳定 C ABI |
| 交付物 | 由 [v1-PH-3 第二阶段](../v1-PH-3/card.md) 交付（`v1.3.1`）；本卡不再单独交付 |
| 任务清单 | §2（S1–S5，已全部迁移） |
| 退出判据 | E4-1…E4-7（§3，已并入 v1-PH-3 的 E3-9…E3-15） |
| version-minor | 4 |
| 已知风险 | R4-1…R4-5（§4） |

## 1 入口

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 前置版本 | `v1.3.0` tag / release 已完成 | 已满足 |
| 需求卡 | [LANG-53](../../../issues/lang/lang-53-emit-c-cleanup.md) `open`，S1–S5 已冻结 | 已满足 |
| 决策 | [D-038](../../decisions/D-038.md) 授权自用面裁剪；契约面不裁 | 已满足 |
| 阻塞 | 无 open 前置；不依赖外部包/硬件 | 无 |
| 回退 | 每个 S 独立提交；S3 的缓存摘要未定型前不得合入 | 设计 |

## 2 任务

| 任务 | 交付 | 验收 | 状态 |
| --- | --- | --- | --- |
| S1 | U2：用户段 Drop/生命周期前置声明改走 keep-set，声明与定义同源 | `--emit-c` 用户段无“有声明无定义”；`hello_lit` 不再出现 `ct_U16String_Drop_drop` 空声明 | 已迁移（v1-PH-3 S8） |
| S2 | compile 模式：复用 `LModulePlan` keep-set / 按需 shim，不再整段展开 `*.shim.h` | `ct hello.ct --emit-c=single` 行数预算 + stdout 不变 | 已迁移（v1-PH-3 S9） |
| S3 | 用户单元 DCE：以 `main` / 导出面 / 取地址 / raw / shim 引用为根，裁不可达私有函数和方法 | 死函数 0（白名单除外）；`pub` 与 C 宿主可调用符号保留 | 已迁移（v1-PH-3 S10） |
| S4 | 缓存：keep-set 摘要进入 `cache_key_of`，增量构建与 clean 构建一致 | 增删调用矩阵通过；无旧死代码复用 | 已迁移（v1-PH-3 S11） |
| S5 | 测试/golden：U2/compile/用户单元/缓存夹具；更新 goldens 与 P85 哈希；REV 签收 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens 绿 | 已迁移（v1-PH-3 S12） |

> 顺序固定：S1 → S2 → S3 → S4 → S5。S1/S2 可独立先做；S3 必须在 S4 的缓存摘要设计之后合入。

## 3 退出判据

| ID | 断言 |
| --- | --- |
| E4-1 | `--emit-c` 用户段没有“无定义的非白名单 `extern`”；U2 的 `ct_U16String_Drop_drop` / `ct_String_Drop_drop` 空声明消失 |
| E4-2 | compile 模式 hello 行数达标（建议 ≤150 行，最终以实测签收），stdout/退出码与旧产物一致 |
| E4-3 | 用户单元不可达私有函数/方法被裁；`pub`、取地址、raw、shim 引用保留 |
| E4-4 | 增量缓存正确：增删调用后与 clean 构建逐字节一致 |
| E4-5 | `--lib` 契约面不变：所有层单元归档，A/B 变体 `nm` 与 `.abi.h` 同（TEST-32） |
| E4-6 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens、`check-docs` 全绿；REV 签收 |
| E4-7 | 发布：`v1.4.0` 版本、tag、release 资产与签名齐全（由所有者执行 tag） |

## 4 风险

| 风险 | 缓解 |
| --- | --- |
| 缓存键漏掉 keep-set，复用旧死代码 | S3 前先定摘要格式；增量 vs clean 矩阵作为硬门禁 |
| 误删 C 宿主可调用的 `pub` 或取地址函数 | 根集合显式包含 `pub`、取地址、raw、shim 引用；解析不确定时保守保留 |
| compile 模式 shim 展开改变行为 | 只改“是否展开/按需包含”，不改 shim 语义；stdout/错码逐项 diff |
| 与 `--lib` 契约面混淆 | 本卡只动自用面；TEST-32 作为反向守卫 |
| 用户单元 DCE 让生成 C 不再逐字节稳定 | `--emit-c` 已由 D-038 放弃逐字节契约；golden 更新需 REV 签收 |

## 5 不做什么

- 不改 `--lib` / `.abi.h` 的全量契约。
- 不新增用户语法、不改诊断码、不改运行时行为。
- 不做完整 IR/优化器。
- 不重开 SH-134（`String` / `CharStr` 单元拆分）；`Str.shim.h` 的单元级 include 不在本卡范围。
- 不把 `--emit-c` 提升为稳定 C ABI。

## 6 开卡与冻结记录

- 2026-12-04：v1.3.0 发布后按 [v1-PH-3 卡 §6](../v1-PH-3/card.md) 的后续边界开卡；
  第一张施工卡为 [LANG-53](../../../issues/lang/lang-53-emit-c-cleanup.md)，窗口 `1.4.0`。
- 2026-12-04（同日冻结）：所有者决定不新开 phase 4，把本卡 S1–S5 **全部并入**
  [v1-PH-3 第二阶段](../v1-PH-3/card.md)（patch `v1.3.1`，S8–S12）；本卡暂不排期，
  仅保留编号与范围记录。`E4-1…E4-7` 对应 `E3-9…E3-15`，不再单独验收。
