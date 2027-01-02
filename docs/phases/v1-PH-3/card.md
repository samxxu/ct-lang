---
phase-id: v1-PH-3
version-minor: 3
---

# v1-PH-3 — v1.3.x：ABI 方向 C + 字符串出口拆分 + 生成 C 体积批 → 生成 C 清理批

> **状态：已完成并发布**（第一阶段 `v1.3.0` → `994b604ef`；第二阶段 `v1.3.1` → `2d444630f`，
> 2026-12-04 收口；LANG-53 `verified`，E3-9…E3-15 通过）。
> 本卡经历三次口径变更：
> 1. 2026-12-02 原卡（只做 Q-7 拼写表迁移）被所有者取消，v1.3 不发布；Q-7 并入 hotfix
>    `v1.2.5`，2026-12-03 完成并通过 REV 复核（[报告](../../reviews/2026-12-03-q7-rev.md)）。
> 2. 2026-12-04 v1.3.0 以新的内容发布，本卡按**实际发布范围**复活：
>    LANG-51（导出头 ABI 方向 C）、LANG-52 / D-039（字符串出口拆分）、DCE 批次。
> 3. 2026-12-04 所有者决定：不新开 phase 4，把原 `v1.4.0` 的生成 C 清理批**全部并入本卡第二阶段**
>    （任务 S8–S12，patch `v1.3.1`）；[v1-PH-4](../../history/revoked/v1-PH-4.md) 冻结为编号记录、暂不排期。
> **性质：第一阶段是破坏性 MINOR**（D-037 的 ABI 方向 C + LANG-52 的 `print/println` 语义拆分）；
> **第二阶段是 patch**（`v1.3.1`），只清生成 C 自用面，不改用户语法、C ABI、诊断码或运行时行为。
> **前置**：第一阶段 `v1.2.6` tag + D-037 / D-038 / D-039 accepted；第二阶段 `v1.3.0` 已发布 + D-038 授权自用面裁剪。
> **Owner**：REQ 口径；ARCH（D-037 / D-039 / 规范）；DEV（ABI 分类器、字符串出口、DCE、LModulePlan、缓存）；VERIFY（布局/字节/体积）；REV（golden / release 签收）。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-3`（`MINOR = 3` ↔ `v1.3.x`；第一阶段收口 `v1.3.0`，第二阶段收口 `v1.3.1`） |
| 目标 | 第一阶段（已发布）：导出 `.h.ct` 的 ABI 方向 C；字符串出口区分数据/格式通道；自用面生成 C 按可达性裁剪、契约面全量。第二阶段（已交付）：清掉自用面剩余三个边界——U2 空声明、compile 模式整段 shim、用户单元不可达函数 |
| 范围 | 第一阶段 S1–S7（§2）；第二阶段 S8–S12（§7） |
| 非目标 | 不新增用户语法（除 LANG-52 的 `printf` 出口）；不改 `--lib` 契约面为按 consumer 裁剪；不做完整 IR/优化器；不承诺 `--emit-c` 是稳定 C ABI；不重开 Q-7（已归 v1.2.5）；不重开 SH-134 |
| 交付物 | 第一阶段：ABI 方向 C 分类器/唯一 owner/双视图删除、`print`/`println` 数据通道 + `printf` 格式通道、运行时 DCE、TEST-31/32、`v1.3.0` tag/release；第二阶段：无空 `extern` 的用户段、compile 模式体积预算、用户单元 DCE + keep-set 缓存摘要、测试/golden 更新、`v1.3.1`（已发布） |
| 任务清单 | §2（S1–S7，已完成）· §7（S8–S12，第二阶段） |
| 退出判据 | E3-1…E3-8（§3，第一阶段，已通过）· E3-9…E3-15（§7，第二阶段） |
| version-minor | 3 |
| 已知风险 | R3-1…R3-9（§4） |

## 1 入口

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 前置版本 | `v1.2.6` tag（`d4e7b5990`）已发布 | 已满足 |
| ABI 决策 | [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 定 C；LANG-51 的 `blocked-by` 已清 | 已满足 |
| DCE 决策 | [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 授权 `--emit-c` 放弃逐字节不变；契约面不裁 | 已满足 |
| 字符串出口 | [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) 数据/格式拆分 accepted | 已满足 |
| 发布前置 | `release-preflight` 通过；`v1.3.0` 在 `PUBLISH_TAGS` 白名单 | 已满足 |
| 第二阶段前置 | `v1.3.0` 已发布；[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 授权自用面裁剪；契约面全量 | 已满足 |
| 回退 | 每个 S 独立提交；`--emit-c` 可回退 D-038；`--lib` 不受影响；第二阶段 S10 的缓存摘要未定型前不得合入 | 设计 |

## 2 第一阶段任务（v1.3.0，已完成）

| 任务 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| S1 | 导出头分类器：完整布局 / 不透明 tag；唯一布局 owner；删除 `#ifdef CT_UNIT_PRIVATE` 双视图；按值拒绝与递归/重复 include 诊断 | 完成 | [LANG-51](../../../issues/lang/lang-51-exported-header-generic-layout.md) `verified`；`lang51` 40/41 通过（唯一失败为基线已有的 macOS `leaks`） |
| S2 | 规范与 ADR：§4.11.2 / §4.51 改写；D-037 口径落地；LANG-9 历史定性更正 | 完成 | [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) · [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) · `check-docs: OK` |
| S3 | 字符串出口拆分：`print`/`println` 数据通道；`printf` 格式通道；`CharStr` 映射 C；删除 `ct_str_emit_cstr`/`ct_str_write_cstr` | 完成 | [LANG-52](../../../issues/lang/lang-52-print-data-channel.md) `verified`；`lang30` / `lang32` / `lang33` / `lang35` 通过 |
| S4 | 自用面 DCE：`--emit-c` 与默认 build 裁运行时死函数；vtable 槽按可达性；`--lib` 不裁 | 完成 | [SH-133](../../../issues/selfhost/sh133-emit-c-dead-code-elimination.md) / [SH-135](../../../issues/selfhost/sh135-default-build-dead-code-elimination.md) / [SH-136](../../../issues/selfhost/sh136-mappro-reach-overflow.md) `verified`；`hello_str` 636 → 99 行 |
| S5 | 契约面守卫：`--lib` 全量；两个内部调用图不同的库变体 `nm` 集合与 `.abi.h` 一致 | 完成 | [TEST-32](../../../issues/testing/test32-lib-contract-full-surface.md) `verified`；[`package-guide.md` §5.1](../../package-guide.md) |
| S6 | 体积与 golden 收口：TEST-31 预算；codegen goldens；P85 语料哈希；REV 签收 | 完成 | [TEST-31](../../../issues/testing/test31-emit-size-budget.md) `verified`；`check-emit-size` 37 checks；`p85` / `p88` 通过 |
| S7 | 发布：版本 1.3.0；tag；Linux 构建/资产/签名；文档提交 | 完成 | tag `v1.3.0` → `994b604ef`；release 资产齐全；REQ 文档 `5604d4799` |

> 顺序：S1 → S2 → S3 → S4 → S5 → S6 → S7。S3 与 S4 可并行准备，但 S4 的
> `--emit-c` 体积结论依赖 S3 的 `println` 数据路径；本卡按实际合入顺序记录。

## 3 第一阶段退出判据（v1.3.0）

| ID | 断言 | 结果 |
| --- | --- | --- |
| E3-1 | 导出头只有完整布局/不透明两种形态；混合可见性按值在 Ct 阶段硬错；完整布局四形态 + 嵌套 + 双头共用无重复定义 | 通过（`lang51` 正/负例；`lang50` 0 failure） |
| E3-2 | `use Drop` / 递归 / 重复 include / ABI 归属；`.abi.h` 无布局泄漏 | 通过（LANG-51 F1–F5） |
| E3-3 | `print` / `println` 只写字节；`%`、`%n`、内嵌 `\0` 是数据；`printf` 才解释格式；树内无 `ct_str_emit_cstr` / `ct_str_write_cstr` | 通过（`lang30` / `lang35`；`hello_lit` 21 行） |
| E3-4 | `hello_str --emit-c=single` ≤150 行且无格式化 kernel；`hello_lit` 无格式化 kernel；死符号 0 | 通过（99 行 / 21 行；`check-emit-size` 37 checks） |
| E3-5 | 契约面全量：`--lib` 所有已加载层单元归档；A/B 变体 `nm` 与 `.abi.h` 相同 | 通过（TEST-32；7 个层单元） |
| E3-6 | `check-warnings` 0；codegen goldens；P85/P88 语料哈希；docs | 通过（710 ok；`p85` / `p88` 通过；`check-docs: OK`） |
| E3-7 | 发布：`v1.3.0` tag、`CTC_VERSION` 1.3.0、release 非 draft、资产与签名齐全 | 通过（`994b604ef`；`ct-linux-x64.tar.gz` / 源码 / `SHA256SUMS` / `.sig`） |
| E3-8 | 文档：spec §4.78、D-039、REQ-STROUT-1、LANG-52、roadmap、CHANGELOG 同步 | 通过（`5604d4799`；`check-docs: OK`） |

> 全量 `check-ast` 的 4 个失败为环境/基线已有：`lang51` / `lang44` / `l29b3` 的 macOS
> `leaks` 报告（未修改的 HEAD 基线同样失败）与 `baremetal_renode` 的 podman UART 缺失。
> 不计入本卡回归；其余关键项已单独复跑。

## 4 风险

| 风险 | 缓解 |
| --- | --- |
| ABI 方向 C 是破坏性变更 | 只在 `1.3.0` 窗口发布；D-037 记录否决 A/B/S 的理由与推翻条件 |
| `print/println` 语义拆分破坏旧格式化调用 | 迁移到 `printf`；D-039 + spec §4.78 + tutorial 明确；树内全部迁移 |
| DCE 按调用图裁剪误删 | 只裁运行时、不裁用户单元；解析不确定的调用保守保留；`--lib` 全量 |
| 增量缓存复用旧死代码 | 内置单元强制 dirty（SH-135）；用户单元裁剪留第二阶段 |
| `--emit-c` 不再是逐字节契约 | D-038 明确放弃；需要稳定面时用 `--lib` |
| 发布标签被重切 | 本次已公开重写 `v1.3.0`；消费者需删除旧 tag 后重新 fetch |
| 第二阶段缓存键漏掉 keep-set | S10 前先定摘要格式；增量 vs clean 矩阵作为硬判据 |
| 第二阶段误删 C 宿主可调用的 `pub` 或取地址函数 | 根集合显式包含 `pub`、取地址、raw、shim 引用；解析不确定时保守保留 |
| 第二阶段 compile 模式 shim 展开改变行为 | 只改“是否展开/按需包含”，不改 shim 语义；stdout/退出码逐项 diff |

## 5 不做什么

- 不重开 Q-7；它已在 `v1.2.5` 完成并 REV 复核。
- 不新增除 `printf` 外的用户语法；不做格式串类型校验。
- 不把 `--lib` 契约面改成按 consumer 裁剪。
- 不承诺 `--emit-c` 是稳定 C ABI。
- 第二阶段不做完整 IR/优化器，不重开 SH-134 单元拆分，不把 `--emit-c` 提升为稳定 C ABI。

## 6 后续边界（第二阶段之后）

原 §6 的第 1–3 项（U2 空声明、compile 模式整段 shim、用户单元 DCE）已收进本卡第二阶段
（S8–S10）；下表只剩仍需另立的边界：

| # | 边界 | 现状 | 建议 |
| --- | --- | --- | --- |
| 1 | `String` / `CharStr` 单元仍 `#include "Str.shim.h"` | `println` 已不调用 shim；include 是单元级组织 | SH-134 已 `rejected`；仅在仍超预算时重评 |
| 2 | Q-7 剩余边界（函数体发射、`LPS_PROTO`/`LPS_DROP`、Drop 定义体、vtable/实例/Box 胶水、map/model JSON；`emit_plan_only` O1/O2） | v1.2.5 已完成主路径 | 另立 `SH-137`（纯架构，收益低于第二阶段） |
| 3 | TEST-28 FR-09/FR-19、TEST-29 CI/nightly、TEST-30 GCC/Linux 基线 | `deferred`，有触发条件 | 按各卡 §8 触发，不占 `v1.3.1` |

> 第二阶段完成后 `v1.3.x` 线收口；`v1.4.0` / [v1-PH-4](../../history/revoked/v1-PH-4.md) 暂不排期，
> 仅保留编号与范围记录。

## 7 第二阶段（v1.3.1）：生成 C 清理批

> 2026-12-04 所有者决定：原 `v1-PH-4` / `v1.4.0` 的生成 C 清理批**全部并入本卡第二阶段**；
> phase 4 暂不排期，[v1-PH-4 卡](../../history/revoked/v1-PH-4.md) 冻结为记录。第二阶段是 patch，
> 不改用户语法、C ABI、诊断码与运行时行为；`--emit-c` 仍不是稳定 C ABI。

| 任务 | 交付 | 验收 | 状态 |
| --- | --- | --- | --- |
| S8 | U2：用户段 Drop/生命周期前置声明改走 keep-set，声明与定义同源 | `--emit-c` 用户段无“有声明无定义”；`hello_lit` 不再出现 `ct_U16String_Drop_drop` 空声明 | 完成（`d9e45ed63`；`lang53-u2: OK (10 checks)`） |
| S9 | compile 模式：复用 `LModulePlan` keep-set / 按需 shim，不再整段展开 `*.shim.h` | `ct hello.ct --emit-c=single` 行数预算（建议 ≤150 行，以实测签收）；stdout/退出码不变 | 完成（`733b6fec9`；`hello_str` 1300→111 行） |
| S10 | 用户单元 DCE：以 `main` / 导出面 / 取地址 / raw / shim 引用为根，裁不可达私有函数和方法 | 死函数 0（白名单除外）；`pub` 与 C 宿主可调用符号保留 | 完成（`229a13fad`；`lang53-dce: OK (15 checks)`） |
| S11 | 缓存：keep-set 摘要进入 `cache_key_of`，增量构建与 clean 构建一致 | 增删调用矩阵通过；无旧死代码复用 | 完成（`c5ccfdcea`；`lang53-cache: OK (8 checks)`） |
| S12 | 测试/golden 与收口：U2/compile/用户单元/缓存夹具；更新 goldens 与 P85 哈希；REV 签收；`v1.3.1` 发布准备 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens、`check-docs` 绿 | 完成（`6761f225f`；golden REV 签收；`v1.3.1` 已发布） |

> 映射：S8–S12 = [LANG-53](../../../issues/lang/lang-53-emit-c-cleanup.md) 的 S1–S5。
> 顺序固定：S8 → S9 → S10 → S11 → S12。S8/S9 可独立先做；S10 必须在 S11 的缓存摘要设计之后合入。

### 7.1 第二阶段退出判据

| ID | 断言 | 结果 |
| --- | --- | --- |
| E3-9 | `--emit-c` 用户段没有“无定义的非白名单 `extern`”；U2 的 `ct_U16String_Drop_drop` / `ct_String_Drop_drop` 空声明消失 | 通过（`lang53-u2: OK (10 checks)`；REV 报告 §2） |
| E3-10 | compile 模式 hello 行数达标，stdout 与退出码与旧产物一致 | 通过（`hello_str` 1300→111；`lang53-compile: OK (7 checks)`；REV 报告 §3） |
| E3-11 | 用户单元不可达私有函数/方法被裁；`pub`、取地址、raw、shim 引用保留 | 通过（`lang53-dce: OK (15 checks)`；REV 报告 §4） |
| E3-12 | 增量缓存正确：增删调用后增量构建与 clean 构建逐字节一致 | 通过（`lang53-cache: OK (8 checks)`；REV 报告 §5） |
| E3-13 | `--lib` 契约面不变：所有层单元归档，A/B 变体 `nm` 与 `.abi.h` 同（TEST-32） | 通过（`lib-contract: OK (27 checks)`；REV 报告 §9） |
| E3-14 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens、`check-docs` 全绿；REV 签收 | 通过（`check-all: OK (10 hard gates green)`；`check-ast: 1845 passed, 0 failed, 6 skipped`；REV 报告 §8） |
| E3-15 | 发布准备：`CTC_VERSION` 1.3.1、tag/release 资产与签名（tag 由所有者执行） | 通过（`v1.3.1` → `2d444630f`；`CTC_VERSION` 1.3.1） |

### 7.2 第二阶段收口记录（2026-12-04）

| 项 | 值 |
| --- | --- |
| 版本 / tag | `v1.3.1` → `2d444630f`（annotated；message 含 `v1-PH-3` 与收口 sha 前 7 位） |
| 需求卡 | [LANG-53](../../../issues/lang/lang-53-emit-c-cleanup.md) `verified` |
| REV 复核 | [2026-12-04-lang53-rev](../../reviews/2026-12-04-lang53-rev.md)（复核树 `6761f225f`；E1–E5 已处置） |
| 任务链 | S8 `4ae32aef3`→`d9e45ed63`；S9 `317694eac`→`733b6fec9`；S10 `d80b54100`→`229a13fad`；S11 `08940dd67`→`c5ccfdcea`；S12 `6761f225f` |
| 门禁 | `check-all: OK (10 hard gates green)`；`check-ast: 1845 passed, 0 failed, 6 skipped`；`check-docs` / `g0` / `g1` / `g2` / `g4` / `g6` / `g8` 绿 |
| 边界 | `--emit-c` 仍不是稳定 C ABI（D-038）；`--lib` / `.abi.h` 契约面全量不变；不改用户语法/诊断码/运行时行为 |

> `v1.3.x` 线到此收口；`v1.4.0` / [v1-PH-4](../../history/revoked/v1-PH-4.md) 暂不排期，仅保留编号与范围记录。
