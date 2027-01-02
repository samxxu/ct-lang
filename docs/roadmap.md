# 路线图

> 中文

本文只做**简要罗列**：阶段、主题、状态、收口版本、详情入口。逐相流水账、版本记录与已定决策见
[history/phase-log.md](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md)。当前已实现能力见 [README](../README.md) 与
[language-spec](language-spec.md)。语言稳定性分档与改动授权见 [stable-subset](stable-subset.md)。

**兼容承诺**：v1.0 起不再自称 C 超集；仍接受 C 核心，不承诺全集。弃用窗口见 [spec §1.2](language-spec.md)。
<!-- ct-compat: not-c-superset claim=v1.0-not-c-superset spec=1.2 -->

---

## 阶段总览

| 阶段 | 主题 | 状态 | 收口版本 | 详情 |
| --- | --- | --- | --- | --- |
| Phase 0 | 完整 OO（trait/接口/派发） | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 0.1 | 缺陷修复与回归 | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 0.2 | 接口多态 | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 0.3 | 剥离越位特性 | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 1 | 自举（L1 逐字节一致） | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 2 | 模块化（namespace/import） | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 3 | 内存（Drop/delete） | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 4 | 诊断与溯源 | ✅ 完成 | v0.4.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 5 | AutoDrop/泄漏分析/目录即 namespace | ✅ 完成 | v0.5.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 6 | map/方言/增量缓存 | ✅ 完成 | v0.6.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 7 | 单入口 `ct` | ✅ 完成 | v0.7.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 8 | 包管理 ct-pkg | ✅ 完成 | v0.8.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 9 | AST 版编译器（新主线） | ✅ 完成 | v0.9.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 10 | 主线切换 ct-ast | ✅ 完成 | v0.10.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 11 | map 构造 | ✅ 完成 | v0.11.x | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 12 | bindings + 方言 | ✅ 完成 | v0.12.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 17 | 工程质量 + std/raw/文档门禁 | ✅ 完成 | v0.17.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 18 | 生态建设（ct-pkg 包族） | ✅ 完成 | v0.18.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 19 | 受限语义检查 | ✅ 完成 | v0.19.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 20 | 包支持 | ✅ 完成 | v0.20.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 21 | 非逃逸栈闭包 | ✅ 完成 | v0.21.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 22 | loop(n) | ✅ 完成 | v0.22.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 23 | loop(a..b) | ✅ 完成 | v0.23.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 24 | 数组 range 初值 | ✅ 完成 | v0.24.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) |
| Phase 25 | 静态映射闭包实参 | ✅ 完成 | v0.25.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-25/card.md) |
| Phase 26 | 泛型函数 | ✅ 完成 | v0.26.x | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-26/card.md) |
| Phase 27 | foreach | ✅ 完成 | v0.30.0（合并） | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-27/card.md) |
| Phase 28 | 约束泛型 | ✅ 完成 | v0.30.0（合并） | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-28/card.md) |
| Phase 29 | 泛型 struct + Vec/Map | ✅ 完成 | v0.30.0（合并） | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-29/card.md) |
| Phase 30 | into 块 | ✅ 完成 | v0.30.0（合并） | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-30/card.md) |
| Phase 31 | 容器能力补齐 | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [设计](phases/v0-PH-31/card.md) |
| Phase 32 | `ct check --types` 类型安全检查网 | ✅ 完成 | v0.33.0（合并） | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-32/card.md) |
| Phase 33 | 有界泛型 struct + 嵌套 impl | ✅ 完成 | — | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-33/card.md) |
| Phase 34 | pub 泛型 / 固有 impl / Option/Result | ✅ 完成 | v0.34.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-34/card.md) |
| Phase 35 | 泛型 trait | ✅ 完成 | v0.35.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-35/card.md) |
| Phase 36 | 泛型 Drop + Str | ✅ 完成 | v0.36.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-36/card.md) |
| Phase 37 | trait 签名硬错 + runtime checks | ✅ 完成 | v0.37.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-37/card.md) |
| Phase 38 | defer 块级清理 | ✅ 完成 | v0.38.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-38/card.md) |
| Phase 39 | C ABI 导出面与库制品 | ✅ 完成 | v0.39.0 | [卡](phases/v0-PH-39/card.md) |
| Phase 40 | errdefer + err: 错误出口 + 尾随声明 | ✅ 完成 | v0.40.0 | [卡](phases/v0-PH-40/card.md) |
| Phase 41 | 原子并发能力（`atomic T` + 内建原子操作） | ✅ 完成 | v0.41.0 | [卡](phases/v0-PH-41/card.md) · [D-004](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-004.md) |
| Phase 42 | `impl` 方法可见性（方法级 `pub`，默认私有） | ✅ 完成 | v0.42.0 | [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表) · [卡](phases/v0-PH-42/card.md) |
| Phase 43 | 错误出口类型契约（`return err:` 载荷检查） | ✅ 完成 | v0.43.0 | [卡](phases/v0-PH-43/card.md) |
| Phase 44 | `?` 错误传播运算符（后缀 `?`，同 `E`） | ✅ 完成 | v0.44.0 | [卡](phases/v0-PH-44/card.md) |
| Phase 45 | 类型契约一致性（闭包 `return` 与指针基类型判据） | ✅ 完成 | v0.45.0 | [卡](phases/v0-PH-45/card.md) |
| Phase 46 | `Map` 元素完整性（用户 struct 按值入 `Map`，`ct build` 可编译） | ✅ 完成 | v0.46.0 | [卡](phases/v0-PH-46/card.md) |
| Phase 47 | 容器键协议（`Str` 键深拷贝；`put_owned` 已删） | ✅ 完成 | v0.47.0 | [卡](phases/v0-PH-47/card.md) |
| Phase 48 | Drop 语义闭环（指针字段胶水 + 跨单元 Drop 体） | ✅ 完成 | v0.48.0 | [卡](phases/v0-PH-48/card.md) |
| Phase 49 | `own` 所有权转移（初始化式接工厂返回值） | ✅ 完成 | v0.49.0 | [卡](phases/v0-PH-49/card.md) |
| Phase 50 | 容器取用契约（`has` / `at`；出参形态已废） | ✅ 完成 | v0.50.0 | [卡](phases/v0-PH-50/card.md) |
| Phase 51 | 指针接收者 `.` 调用的发射缺陷（链式前置） | ✅ 完成 | v0.51.0 | [卡](phases/v0-PH-51/card.md) |
| Phase 52 | 自定义类型下标 `[]`（方案 A，只主张单层字符串键） | ✅ 完成 | v0.52.0 | [卡](phases/v0-PH-52/card.md) |
| Phase 53 | 可选链 `?.`（指针 / map；值上取到的指针或 map 跳） | ✅ 完成 | v0.53.0 | [卡](phases/v0-PH-53/card.md) · [记录](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/phase53-optional-chain-draft.md) |
| Phase 54 | ct-pkg 共享库包体系（工具侧：store / lock v2 / `ns-root`） | ✅ 完成（S0–S7） | v0.54.0–v0.58.0（S0–S3、S5/S6 各一个 MINOR；偏移见 AGENTS §0.3） | [卡](phases/v0-PH-54/card.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md) · [需求](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ct-pkg-shared-store-requirements.md) |
| Phase 57 | 限定名与 namespace 常量（类型位置 `A::B`、值位置 `Type::Member`；SH-18 + LANG-15） | ✅ 完成 | v0.59.0 | [卡](phases/v0-PH-57/card.md) · [重排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-plan.md) |
| Phase 59 | 模型导出 `--emit-model`（S0：无 import 单单元端到端） | ✅ 完成 | v0.60.0 | [卡](phases/v0-PH-59/card.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-model-export-proposal.md) · [决策](https://github.com/samxxu/ct-governance/blob/main/docs/design/static-mapping-feasibility.md) · [重排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-plan.md) |
| Phase 60 | 视图节点注记（`view` 子句） | ⏭️ 跳过（无消费者，[D-006](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-006.md)） | 不占位 | [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-view-annotation-proposal.md) · [决策](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-006.md) |
| Phase 62 | 容器下标可写与嵌套链（吸收 v0-PH-61） | ✅ 完成 | v0.61.0 | [卡](phases/v0-PH-62/card.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-writable-subscript-proposal.md) · [研判](https://github.com/samxxu/ct-governance/blob/main/docs/review/ct-writable-subscript-proposal-review.md) |
| Phase 63 | 删除 `vendor/` 支持（v0-PH-54 S7） | ✅ 完成 | v0.62.0 | [卡](phases/v0-PH-63/card.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md) |
| Phase 64 | 裸机生成契约（`--freestanding` / 按需单元 / `--alloc` / const vtable） | ✅ 完成 | v0.63.0 | [卡](phases/v0-PH-64/card.md) · [需求](https://github.com/samxxu/ct-governance/blob/main/docs/planning/hardware-readiness-requirements.md) |
| Phase 65 | 严格 C 边界（外部库/用户默认 strict；`.m.ct` 映射例外；Ct 仓内 1.0 前代码豁免） | ✅ 完成 | v0.64.0 | [卡](phases/v0-PH-65/card.md) · [battle](../battle/cinclude-2/verdict.md) |
| Phase 66 | libc I/O 内置例外（按调用补头；空程序零系统头） | ✅ 完成 | v0.65.0 | [卡](phases/v0-PH-66/card.md) · [D-008](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-008.md) · [SH-89](../issues/selfhost/sh89-libc-io-auto-include.md) |
| Phase 67 | 无真机硬件能力扩展（PLL / nRF52840 / FreeRTOS / DMA / GDB） | ✅ 完成 | v0.66.0 | [卡](phases/v0-PH-67/card.md) · [TEST-21](../issues/testing/test21-baremetal-renode-stm32f4.md) |
| Phase 68 | 类型核心（`ct check --types`；修 234 误报） | ✅ 完成 | v0.67.0 | [卡](phases/v0-PH-68/card.md) · [方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/typecheck-semantic-plan.md) · [battle](../battle/typecheck-1/verdict.md) |
| Phase 69 | 跨单元/泛型/trait 类型检查 | ✅ 完成 | v0.68.0 | [卡](phases/v0-PH-69/card.md) · [方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/typecheck-semantic-plan.md) |
| Phase 70 | CFG/定值/控制流语义检查 | ✅ 完成 | v0.69.0 | [卡](phases/v0-PH-70/card.md) · [方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/typecheck-semantic-plan.md) |
| Phase 71 | own/borrow/Drop + 包级 strict | ✅ 完成 | v0.70.0 | [卡](phases/v0-PH-71/card.md) · [方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/typecheck-semantic-plan.md) |
| Phase 72 | 静默错误与诊断批（LANG-3 / LANG-4 / LANG-11 / LANG-16+DF-1 / SH-76 / SH-18+LANG-15） | ✅ 完成 | v0.71.0 | [卡](phases/v0-PH-72/card.md) · [post-58 评估](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-plan.md) · [issues](../issues/) |
| Phase 73 | 字段可见性与 ABI（LANG-9：`pub` 决定头文件导出面） | ✅ 完成 | v0.72.0 | [卡](phases/v0-PH-73/card.md) · [LANG-9](../issues/lang/lang-9-struct-field-visibility-abi.md) |
| Phase 74 | 模型导出（v0-PH-59 M1/M2；J11 行列；SH-79 两 facet） | ✅ 完成 | v0.73.0 | [卡](phases/v0-PH-74/card.md) · [SH-79](../issues/selfhost/sh79-build-lib-emit-map-silent.md) |
| Phase 75 | 闭包作方法实参（SH-65 / SH-67 同族） | ✅ 完成 | v0.74.0 | [卡](phases/v0-PH-75/card.md) · [SH-65](../issues/selfhost/sh65-closure-as-method-arg.md) · [SH-67](../issues/selfhost/sh67-closure-method-arg-silent-invalid-c.md) |
| Phase 76 | 链中 inline 物化 `$name`（最小 A′：声明即可、多变量、链尾） | ✅ 完成 | v0.76.0 | [卡](phases/v0-PH-76/card.md) · [battle](../battle/inline-materialize-2/verdict.md) |
| Phase 77 | 官方包身份与解析契约（`ct/std`；裸名限官方；`ct get` 展示 `url@version`；旧锁自动迁移） | ✅ 完成 | v0.77.0 | [卡](phases/v0-PH-77/card.md) · [D-010](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-010.md) · [契约](planning/ct-pkg-get-contract.md) |
| Phase 78 | `ref` / `out` 参数（S2；上下文关键字、调用点 lvalue、`out` 定值） | ✅ 完成（S2a–S2c / E78-1–E78-6；REV fix v0.78.1） | v0.78.0（fix v0.78.1） | [卡](phases/v0-PH-78/card.md) · [安排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md) |
| Phase 79 | 切片 `T[]`（S3；`T[]` 唯一、带检查 place、`const T[]`） | ✅ 完成（S3a–S3e / E79-1–E79-6） | v0.79.0 | [卡](phases/v0-PH-79/card.md) · [安排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md) |
| Phase 80 | `String` / `Str`（S5；UTF-8/UTF-16 双类型、L1 字面量、std 迁移） | ✅ 完成（v0.80.4；SH-102 verified，D-015） | v0.80.4 | [卡](phases/v0-PH-80/card.md) · [安排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md) |
| Phase 81 | `Box<T>` + `new`（S1；共享句柄协议、`new` 仅具名 struct） | ✅ 完成（v0.81.0；P-7.5 + S1a/S1b/S1c，E81-1…6 通过） | v0.81.0 | [卡](phases/v0-PH-81/card.md) · [安排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md) |
| Phase 82 | 泄漏防护（`leaks` 两档 `warn` / `error`；`Box` 字段直接环告警；树模式文档） | ✅ 完成（v0.82.1；E82-1…8 通过，D-012；SH-103 Linux 字段表修复） | v0.82.1 | [卡](phases/v0-PH-82/card.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/leak-guards.md) · [判决](../battle/leak-guards-1/verdict.md) · [D-012](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-012.md) |
| Phase 83 | 包管理契约 v1 与索引校验（只读 `ct index verify`；Linux x64 产物；conformance） | ✅ 完成（v0.83.0；E83-1…8 通过，D-014；PKG-14 fixed v0.83.1；Linux 默认索引路径 fix v0.83.2） | v0.83.0（fix v0.83.1 / v0.83.2） | [卡](phases/v0-PH-83/card.md) · [评估](reviews/2026-11-20-pkg-contract-proposal-eval.md) · [契约](planning/ct-pkg-get-contract.md) · [D-014](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md) |
| Phase 84 | 最小 ADT / `match`（名义和类型 + 负载 + 穷尽检查 + 变量绑定；D3）+ **S84e 文档一致性（B 判决，最小集）** | ✅ 完成（S84a–S84e，v0.84.0；E84-1…9 通过；v0.84.1 为 REV F1/F2 修复；A 的全量审计归 DOC-77/78/79） | v0.84.0（fix v0.84.1） | [卡](phases/v0-PH-84/card.md) · [battle doc-consistency-1](../battle/doc-consistency-1/question.md) · [LANG-21](../issues/lang/lang-21-minimal-adt-match.md) |
| Phase 85 | v1-pre：inventory + 单切片 spike（门）+ M0 粗切 + A 机制接线（`off/warn/error`） | ✅ 完成（v0.85.0；**E85-2 有条件通过（D-018）**，其余 E85 通过；spike 只证结构等价，整子系统重写门不通过、移交 v0-PH-86 per-function，见卡 §8） | v0.85.0 | [卡](phases/v0-PH-85/card.md) · [v1 路线 §2.3/§2.4/§2.7](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) · [D-017](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-017.md) |
| Phase 86 | v1-pre：词法器重写（零拷贝 token 视图；NUL/长度契约） | ✅ 完成（v0.86.0；S86a–S86d，E86-1…8 通过；S86c 的 `?`/errdefer 按 battle/p86-errorpath 采 A：词法器无错误通道 + L2 引导链不支持，改为错误出口清单 + 345 条诊断逐字对照） | v0.86.0 | [卡](phases/v0-PH-86/card.md) · [battle](../battle/p86-errorpath/verdict.md) · [度量](design/p86_metrics.md) · [v1 路线 §2.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) |
| Phase 87 | v1-pre：解析器 + 检查器重写（按 kind 切片 / 单判别式；`switch→match` 字面项移交 v0-PH-88） | ✅ 完成（v0.87.0；S87a–S87d，E87-1…8 见卡 §7；13 + 15 个切片，语料逐字节 + 345 诊断逐字 + 自举不动点通过；`switch→match` 按 battle/p87-kind-match 移交 v0-PH-88） | v0.87.0 | [卡](phases/v0-PH-87/card.md) · [battle](../battle/p87-kind-match/verdict.md) · [度量](design/p87_metrics.md) · [dogfood](design/p87_dogfood.md) · [v1 路线 §2.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) |
| Phase 88 | v1-pre：发射器重写 + 扩展自举回环（轮数参数化） | ✅ 完成（v0.88.0；S88a–S88d，E88-1…8 见卡 §7；发射器 76 个 kind 切片 + 判别式单读；fixpoint 日常 2 / tag 前 3 轮；字面 `match` 按 battle/p88-emit-match 承接 `v1-PH-0` seed cutover） | v0.88.0 | [卡](phases/v0-PH-88/card.md) · [battle](../battle/p88-emit-match/verdict.md) · [度量](history/p88_metrics.md) · [v1-pre 证据](history/v1-pre-evidence.md) · [v1 路线 §2.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) |
| `v1-PH-0` | v1.0 收口（ct-ast 构建/安装改走 **seed = 冻结 ct-ast 生成的 C**，D-022 已定；L1/L2 降为回归 oracle、v1.0 不删；**A 证据 FP=0 硬门禁**；前置 goldens 静态化 + J-6 台账；在 v0-PH-88 之后） | ✅ 完成（v1.0.0；seed cutover + 字面 match + 13 门） | v1.0.0（MAJOR） | [卡](phases/v1-PH-0/card.md) · [D-022](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-022.md) · [v1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) · [编号提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/phase-numbering-major-reset.md) |
| `v1-PH-1` | v1.1：S1 M1 精细切分 + SH-94 → S2 LANG-26 剩余 / **ADT-match 完整化（LANG-29）** → S3 A 默认 `error` + TEST-23 → S4 删 `box` 别名与收口 | ✅ 完成（v1.1.0；S0–S4） | v1.1.0 | [卡](phases/v1-PH-1/card.md) · [DOC-99](../issues/docs/doc-99-v11-prework-tracker.md) · [v1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) |
| `v1-PH-2` | v1.2：**容量上限放开 → SH-94 单元收敛 → LIR 先行**（S1a-0→S1a-1→S1b 总闸）+ 历史欠账清零（小欠账、下标协议、函子、ADT 模式、检查器、**源码狗粮化**、**样例/文档去指针化**、**全局默认 strict**）；单卡 S0–S10，只 bump 一次 MINOR | ✅ 完成（2026-11-28：S0–S10、I1 常量键折叠、I2 接口值下标、S8b 收尾均已交付；E-V3-9b 条件通过、SH-123 保留；`v1.2.0` 未打 tag，由所有者手工执行） | v1.2.0 | [卡](phases/v1-PH-2/card.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/typed-lowered-ir.md) · [D-026](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-026.md) · [需求池](planning/requirements-pool.md) · [容量清单](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md) · [狗粮化](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md) · [TEST-27](../issues/testing/test27-feature-examples-pointer-free.md) |
| `v1-PH-3` | v1.3.x：第一阶段 v1.3.0（导出头 ABI 方向 C + 字符串出口拆分 + 生成 C 体积批，已发布）；第二阶段 v1.3.1（生成 C 清理批：LANG-53，已交付）；后续 patch v1.3.2（已发布）、v1.3.3（LANG-54，已发布）、v1.3.4（REF-2 收口，已发布）与 v1.3.5（deferred 收口，已发布） | ✅ **完成**（第一阶段 tag `v1.3.0` → `994b604ef`；第二阶段 tag `v1.3.1` → `2d444630f`，E3-9…E3-15 通过，LANG-53 `verified`；`v1.3.2` 已发布；`v1.3.3` 已发布（tag → `e7cfb33f5`）；`v1.3.4` 已发布（tag → `dce379156`）；`v1.3.5` 已发布（tag → `a00547302`）） | v1.3.0 / v1.3.1 / v1.3.2 / v1.3.3 / v1.3.4 / v1.3.5 | [卡](phases/v1-PH-3/card.md) §7 · [LANG-51](../issues/lang/lang-51-exported-header-generic-layout.md) · [LANG-52](../issues/lang/lang-52-print-data-channel.md) · [LANG-53](../issues/lang/lang-53-emit-c-cleanup.md) · [LANG-54](../issues/lang/lang-54-charstr-slice-compare-mapping.md) · [REV 复核](reviews/2026-12-04-lang53-rev.md) · [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) · [DCE 报告](reviews/2026-12-04-dce-batch-rev.md) |
| `v1-PH-4` | v1.4.0：**trait 成员方法的 C ABI adapter**（不透明句柄 + 自由函数，不暴露 vtable） | ✅ **完成（2026-12-08）**：S0 D-055 + REVIEW 签收；S1 spec/package-guide；S2 标记/hidden bridge/`.abi.c`；S3 `ct_<Trait>Obj` tag dispatch；S4 `abi_adapter.sh` 51 项 + C 消费者；S5 seed/版本 1.4.0/门禁；E4-1…E4-8 见卡 §7 | v1.4.0 | [卡](phases/v1-PH-4/card.md) · [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md) · [LANG-58](../issues/lang/lang-58-trait-c-abi-adapter.md) |
| `v1-PH-5` | v1.5.0：**静态方法调用统一为 `::`**（`Type::name` / `Type<Args>::name` / `ns::Type::name`，旧点形态硬错且给固定迁移文案；破坏性 MINOR）+ **Arena 试点**（`ArenaOps` 删除、5 个固有方法、`arena_node`→`a->node`、生成头 5 条 `ct_ast_Arena_*`） | ✅ **已完成（2026-12-09）**：S0 D-057/ARCH；S1 语法 + 可见性放宽 + seed #1；S2 examples/test/docs 迁移；S3 Arena 5 方法 + 4981 处调用迁移 + seed #2；S4 删除点形态 + seed #3；S5 spec/tutorial/package-guide/CHANGELOG + 1.5.0 + 全量门禁；C1–C13 逐条见卡 §6 | v1.5.0 | [卡](phases/v1-PH-5/card.md) · [D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md) · [ARCH](https://github.com/samxxu/ct-governance/blob/main/docs/design/static-method-unify.md) |
| `v1-PH-6` | v1.6.0：**import alias 全名还原 + 静态 type class**——`import ... as` 覆盖 struct/union/enum/typedef/trait/`.m.ct` static trait（`out.puts` → `std::io::Stdout.puts`），两条 import 路径探测（整条路径 unit / 父路径 unit），非类型目标固定诊断；`CharStr` 按 D-058/D-059 只在“局部变量 + 初始化式”处物化（宿主推断，无 struct/iface/vtable，C ABI 不变）；参数/返回/容器首版固定诊断 | ✅ **完成（2026-12-10）**：S0 D-059/设计；S1 import 双路径 + 固定诊断；S2 `AliasRow.target/kind` + alias 静态调用；S3 type-class 局部推断；S4 spec §4.42.1/§4.84 + tutorial §10.21 + CHANGELOG + goldens/ABI；S5 `CTC_VERSION 1.6.0`；C1–C7 见卡 §6 | v1.6.0 | [卡](phases/v1-PH-6/card.md) · [D-058](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-058.md) · [D-059](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-059.md) · [S0 设计](https://github.com/samxxu/ct-governance/blob/main/docs/design/v160-import-alias-type-class.md) |
| `v1-PH-7` | v1.7.0：**指针型临时接收者的方法调用**（D-064）——接收者是指向既有存储的指针时，实参/条件/`return`/比较操作数/链式中间节均可调用；每 hop 物化 `T * _ct_tmpN = <receiver>;`，只求值一次；值型临时量、`&f()`、`f().field` 与左侧有未物化副作用的形态仍拒；`E-LOWER-001` 文案/码与 C ABI 不变 | ✅ **已完成（2026-12-10；tag `v1.7.0` → `d667b3d7d`）**：S0 红证（baseline `1a28bc8ef`）；S1 AST hoist + 条件值型收窄（LIR 回落）；S2 spec §4.5 中/英；S3 `CTC_VERSION 1.7.0` + seed 重钉；E7-1…E7-6 见卡 §3/§6 | v1.7.0 | [卡](phases/v1-PH-7/card.md) · [LANG-61](../issues/lang/lang-61-method-on-temporary.md) · [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) |
| `v1-PH-8` | v1.8.0：**LANG-73 编译器支持面**——`.type.ct` / `.trait.ct` 形态层硬约束内建为编译器硬错（不新增诊断码，固定文案两条，复用 `DiagBanner::sem_error`）+ OO 门禁子节灰度（D-099 方案 C）；迁移批次（01-13～01-27，fmt 锁形 01-28～02-03，D-57）不占 MINOR 随批交付；SH-207 重分类延期 P2 不入本卡 | 🟨 **在途（2026-12-16 开卡，USER 批准方案 A）**：S0 红证（`0b682fe88`，baseline `f029697c9`）；S1 形态硬错已交付（`1e13c2a72`）；S2 OO 门禁子节灰度待 DEV；S3 收口 `v1.8.0`（tag + GitHub Release + `git archive` 种子自举判据）目标 12-24 前；E8-1…E8-6 见卡 §3 | v1.8.0（收口时） | [卡](phases/v1-PH-8/card.md) · [LANG-73](../issues/lang/lang-73-file-type-family.md) · [D-099](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-099.md) |
| `REF-1` | **REF-1 selfhost 重构（W0–W6）**：14 模块 / 类型节点 / 叶子不透明 / 颗粒度棘轮 / 四类直读归零；G1 后尾波 W9–W12 已移出 REF-2 | ✅ **完成（带登记例外，2026-12-07，用户选 A）**：G1 交付（2026-12-06）+ R6-2c 完成 + R6-2d 完成；**D-052/D-053 例外已由 REF-2 W12 清偿（2026-12-07）**：Symbols 10、真双实例 30/6、全量 DoD 绿；完成时版本 1.3.3（历史） | —（不 bump） | [工作流](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-workstream.md) · [路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-refactor-roadmap.md) · [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) · [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) · [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) · [R6-2c REV](reviews/2026-12-07-ref1-completion-rev.md) |
| `REF-2` | **v1.3.4 尾波（原 REF-1 W9–W12）**：W9 ADR（D-054）替代 SH-126 B3、W10 22 registry→host/session + 真双实例、W11 74 入口 / 1,565 调用迁移、W12 收口；维护工作流，不新增 phase | ✅ **完成（2026-12-07）**：W9–W12 全交付；D-052 例外移除（Symbols 10 + 只降不升基线）、D-053 真双实例（30/6）；`--externals` 6/5/10、`--two-instance` 30、`--opaque` 6/1/0、14 模块/0 环/直读 0/类型 12/函数 250 全绿 | `v1.3.4`（已发布，tag → `dce379156`） | [REF-2 计划](planning/ref2-v134-plan.md) · [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) · [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) · [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) |
| `REF-3` | **OO 单元化**：空壳对象/自由函数宿主/过宽 trait → 对象；先低风险样板；不占 phase、不 bump | ✅ **O0–O6 全部完成（2026-12-09）**；O5b/O6 S3 收口、SH-137 verified；类型级由 REF-3b 追加 | —（不 bump） | [O1 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o1-report.md) · [O2 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o2-report.md) · [O3 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o3-report.md) · [O4 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o4-report.md) · [O0-b 设计](planning/ref3-o0-b-pkginstall-design.md) · [O0-a 审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) · [计划](planning/ref3-oo-unitization.md) · [SH-137](../issues/selfhost/sh137-oo-unitization.md) |
| `REF-3b` | **类型级 OO 契约**：85 行为类型全部对象 API；22 候选清零；项目单 ABI 例外 | ✅ **完成（2026-12-10）**：T0–T4 全交付；`type-level` 0 pin、79 行为类型全绿 | —（不 bump） | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md) · [SH-152](../issues/selfhost/sh152-type-level-oo-gate.md) |
| `REF-3c` | **unit 级自由函数收口**：95 unit/1,425 条 → 0；`pure`→0；O7.0–O7.11 串行；不占 phase、不 bump | ✅ **完成（2026-12-11）**：O7.0–O7.11 全交付，`untagged=0` 且 `pure=0`（原出口 2027-04-19 提前达成）；O7.0 证据复核 12-18～24 | —（不 bump） | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) · [O7.0 启动卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-o70-start.md) · [总排期](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) |
| `OO-REFACTOR` | **OO 化重构程序**（D-087）：S0 冻结 → S0.5 DDR（517）→ S1 TModule → S2 CallTemps → S3/S4 facade → S5 → S5.5 c_name → S6 命名 → S7 门禁；不占 phase、不 bump | 🟨 **进行中（2026-12-13）**：S0/S0.5/S1 全部 done；S2-01～04 done、S3-01～04 done（REV 复核 PASS，D-093 立案）；SH-182 修复小窗插在 S3 收口后、S4 开工前（USER 方案 A）；S4–S7 于 02-23 恢复（USER 方案 1，日期不变）；派工明细见 [批次卡](planning/oo-batches/) | —（不 bump） | [D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) · [排期](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) · [任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) |
| `REF-4` | **`pub` 声明去重**：`pub` 定义即契约；只删同文件同签名声明；static 按调用图保留前向声明；不占 phase、不 bump | ✅ **完成（2026-12-08）**：R4-0→R4-5 全部交付 | —（不 bump） | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref4-pub-declaration-elision.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pub-declaration-elision.md) |
| `SUPPLY-SEC` | **供应链/发布安全**：树摘要框架、默认校验、release/installer manifest | 🟨 **CI-22/23 已交付（v1.7.14/v1.7.15，12-15）**；SH-175/176 已交付（1.7.6/1.7.10）；**SH-177 排 01-22～24**（随 CI-22/23 树摘要框架） | —（不 bump） | [评估](reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) · [findings](planning/supply-chain-audit-findings.tsv) |
| `ROBUSTNESS-SEC` | **稳健性/DoS 修复**：parser heap OOB、Driver -1、TIR 递归、TypeInfer O(N³)、资源耗尽 | 🟨 **SH-168/169 已交付（1.7.3/1.7.8）**；**SH-170–172 排 01-27～02-02**、**SH-173/174 排 02-03～05**（2026-12-13 压缩版，详见 [master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) 归位表） | —（不 bump） | [评估](reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) · [findings](planning/robustness-audit-findings.tsv) |
| `BOUNDARY-SEC` | **C 边界/ABI 运行时安全**：`#line` 注入、格式串、CharStr 越界、`.m.ct` 宏 ABI；合并 SH-158/161/163 | 🟨 **SH-164 已交付（1.7.4）、SH-158 已交付（1.7.7）**；SH-165/166 随 **MEM-OWN M1（12-18～31）**；**SH-167 排 01-21～22** | —（不 bump） | [评估](reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) · [findings](planning/boundary-audit-findings.tsv) |
| `GATE-SEC` | **门禁完整性修复**：seed symlink、C 边界绕过、CI 未跑 gate、baseline/扫描器、`--lib` 泄漏、fail-open | 🟨 **SH-157 已交付（1.7.5）、CI-20 已交付（1.7.9）**；**SH-159–163 + CI-21 排 01-13～20**（BOOT-C B3 / ABI-AUDIT A3 前（01-24）清零） | —（不 bump） | [评估](reviews/2026-12-11-antigravity-gate-audit-evaluation.md) · [findings](planning/gate-audit-findings.tsv) |
| `CRITICAL-FIX` | **P1 修复插队**：SH-156 struct Drop、SH-153 ct_str_live race、TEST-35 Result 复现；P2 顺延 | ✅ **F1/F2/F3 已交付**：SH-156 `v1.7.1`、SH-153 `v1.7.2`、TEST-35 `v1.7.11`（2026-12-12，局部释放不对称；`?` owning payload 另行立项） | `v1.7.11` | [排期](https://github.com/samxxu/ct-governance/blob/main/docs/planning/critical-fix-schedule.md) · [findings](planning/antigravity-findings.tsv) |
| `QUEUE` | **selfhost 单写者队列**：REF-4 → REF-3 O2–O6；同一窗口只一个写者 | ✅ **已收口（2026-12-10）**；REF-4/REF-3 均完成 | — | [队列](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-writer-queue.md) |
| `AUDIT-HARDEN` | **Antigravity 源码审计后续**：ct_str_live race、Result release 夹具、$ 可移植性、shell 注入、OOM；架构债归 REF-3c | 🟨 **SH-156（1.7.1）、SH-153（1.7.2）已交付**；**SH-154 排 01-23**；SH-155 已复核（verified，v1.8.1）；**LANG-65 排 02-06**（2026-12-12 核对：仍 open，前记"已修"有误）；TEST-35 `?` 余项待 REQ 立项（立项后入 M2） | —（不 bump） | [评估](reviews/2026-12-11-antigravity-source-audit-evaluation.md) · [findings](planning/antigravity-findings.tsv) |
| `MEM-OWN` | **所有权/内存模型**：模型规范、Drop/RC/OOM、Rc/Arc/Weak、unsafe、逃逸诊断、线程标记、dogfooding | 🟨 **M0 12-15～17、M1 12-18～31（与 OO S1-05/06 串行）**；M2 **默认生效 01-01～12**（首项 [LANG-72](../issues/lang/lang-72-question-owning-payload-overretain.md)；2026-12-13 前移）；M3–M5 窗口待 M0 签收时定（S7 后队列）；M6 挂 2.0 | —（不 bump） | [路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) · [LANG-70](../issues/lang/lang-70-memory-model-spec.md) · [LANG-71](../issues/lang/lang-71-unsafe-boundary.md) |
| `LANG-MODERN` | **现代性改进**：TypeId、Rc/Arc/Weak、loop 显式化、DX 工具链、dogfooding | 🟨 **决策落定（2026-12-12）**：LANG-67 verified；LANG-66 → [D-088](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-088.md) deferred（触发条件）；LANG-69 → [D-089](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-089.md) deferred（触发条件 + 最小起步范围）；LANG-68 rejected；EDITOR 已签收（2026-12-12，USER 授权） | —（不 bump） | [评估](reviews/2026-12-11-antigravity-modernity-evaluation.md) · [findings](planning/modernity-findings.tsv) |
| `LANG-LIFETIME` | **生命周期/悬垂诊断加强**：`Str`/slice/interface 逃逸；不做 borrow checker | 🟨 **设计 01-27～02-06（REQ/AN，不改源码）**；实施 provisional 2027-07-06（S7 收口 ~06-26 后） | — | [LANG-62](../issues/lang/lang-62-lifetime-diagnostics.md) · [处置](reviews/2026-12-11-antigravity-disposition.md) |
| `COMPAT` | **破坏性变更弃用窗**：breaking syntax 至少一个 MINOR warning + migration | ✅ **完成**：[LANG-63](../issues/lang/lang-63-breaking-change-policy.md) verified（2026-12-12 台账核对，原行 backlog 记录过期） | — | [LANG-63](../issues/lang/lang-63-breaking-change-policy.md) |
| `DEBUG-C` | **生成 C `#line` 调试映射**：指回 `.ct`，不要求保留全部注释 | 🟨 **已排期**：[LANG-64](../issues/lang/lang-64-generated-c-line-mapping.md) 并入 BOOT-C B3（2027-01-26～30） | — | [LANG-64](../issues/lang/lang-64-generated-c-line-mapping.md) |
| `THREAD-TEST` | **TSan/线程契约负例扩展**：atomic/context/共享句柄误用 | 🟨 **已排期**：[TEST-34](../issues/testing/test34-tsan-thread-negative.md) 排 12-17～19（test-only 并行线，2026-12-16 USER 批准提前；原 02-03～05 作废） | — | [TEST-34](../issues/testing/test34-tsan-thread-negative.md) |
| `THREAD-1` | **多线程语言支撑**：只做 move/原子/函数指针+context 契约与探针；线程实现归包 | ✅ **完成（2026-12-10）**：T0/T2、T1 探针 11/11、T3 cast/own 缺口修复 | —（不 bump） | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/thread-language-support.md) |
| `TEST-FR09` | **FR-09 覆盖矩阵**：能力/诊断码逐行覆盖 + `tools/fr09_matrix.py --check`；不改产品行为 | ✅ 完成（2026-12-10）：83 行矩阵、20/20、63/63 | — | [TEST-33](../issues/testing/test33-fr09-coverage-matrix.md) · [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/fr09-coverage-matrix.md) |
| `SOURCE-AUDIT` | **selfhost 源码审计**：`ct audit --json` + H/W/R 规则 + F-ID 覆盖；不占 phase、不 bump | 🟨 **已排期（立即启动）**：数据补齐 12-10～12；F-44 12-12～14；S0 12-22～23；S1 12-29～31；S2 2027-01-05～09；S3 01-12～16；S4 01-19～21；S5 01-26～28；core 第二阶段待 S5 后 | —（不 bump） | [D-068](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-068.md)～[D-076](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-076.md) · [register](planning/ct-feature-audit-register.md) · [rollout](https://github.com/samxxu/ct-governance/blob/main/docs/planning/feature-audit-rollout.md) · [spec map](planning/spec-feature-map.tsv) |
| `BOOT-C-QUALITY` | **bootstrap 生成 C 质量门禁**：C99 + `-Werror` + ASan/UBSan/LSan + 严格告警/分析器基线；不含 `.abi.*` | ✅ 2026-12-31 提前交付（B3+CQ-1 接 gate 16；analyzer 全量基线留后续报告） | —（不 bump） | [D-077](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-077.md) · [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/boot-c-quality.md) |
| `ABI-AUDIT` | **`*.abi.c`/`*.abi.h` 单独 ABI 审计**：布局/符号/所有权/C consumer；不混普通 C 门禁 | ✅ 2026-12-31 提前交付（A3 接 gate 17；allowlist/baseline/exceptions 落库） | —（不 bump） | [D-077](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-077.md) · [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/abi-c-audit.md) |
| `CQ-1` | **生成 C 品位项软门禁**：可读性/前奏/行宽报告 + 只降不升基线；不阻断构建 | ✅ 2026-12-31 随 BOOT-C B3 交付（`check-c-quality.sh --report`） | —（不 bump） | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/generated-c-soft-gates.md) |
| `JSON-P4` | **JSON 存储 P-4 判据**：外部交接给 JSON 包/Jason 组；Ct 不排期 | ⬜ 外部（2026-12-10 复核；待 Jason 结果） | — | [交接](https://github.com/samxxu/ct-governance/blob/main/docs/planning/json-p4-handoff.md) |
| `HW-1` | **真板 pilot**（REQ-HW-020：真实板卡 + 厂商 HAL + RTOS；含 [TEST-22](../issues/testing/test22-dma-real-transfer-hardware-gated.md) DMA 真实搬运） | 🟨 在途（硬件 RP2040 Pico 已到位；P0 12-26～31 本地物理环境启动，**不进 CI 门禁**；T22-H 等 STM32F4 补购） | — | [需求](https://github.com/samxxu/ct-governance/blob/main/docs/planning/hardware-readiness-requirements.md) · [TEST-22](../issues/testing/test22-dma-real-transfer-hardware-gated.md) |
| `HW-2` | **第二厂商真板**（nRF52840 / RP2040 的烧录、调试与电气验证） | ⬜ 外部依赖（无硬件，不阻塞开发） | — | [v0-PH-67 卡](phases/v0-PH-67/card.md) · [TEST-21](../issues/testing/test21-baremetal-renode-stm32f4.md) |
> **连续性规则**：任一工作流完成前，必须在 roadmap/计划写清下一项或下一窗口；没有下一项就标 backlog，不得留空窗后再说“停在某版本”。
>
> 硬件类工作统一排在最后（`HW-*`）：无真机时不阻塞、不伪造；模拟器侧能力已在
> v0-PH-64 / v0-PH-67 交付。TEST-22 归入 `HW-1`。phase-ID 迁移（`v0-PH-*`）是横切任务，
> 不占 phase 号，见 [blockers](https://github.com/samxxu/ct-governance/blob/main/docs/planning/phase-migration-blockers.md)。

## 当前执行排期（2026-12-08 排）

> 依据 [selfhost 单写者队列](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-writer-queue.md)：同一窗口只一个写源码工作流；
> 只读清单/设计可并行。上一项未收口，下一项不以日期开工。

| 窗口 | 工作流 | 写源码 | 交付 / 闸门 |
| --- | --- | --- | --- |
| 2026-12-08 ～ 12-10 | REF-4 R4-0 / R4-1 | 否 | `pub` 声明清单 + S2 验证；R4-1 不过则 R4-2 停工 |
| 2026-12-11 ～ 12-16 | REF-4 R4-2 | 是 | `CallTemps` 样板；生成 `.h` 仍有 7 原型；跨 unit 绿 |
| 2026-12-17 ～ 12-18 | REF-4 R4-3 | 是 | `TBuilder` static 样板；互递归/前向引用保留 |
| 2026-12-21 ～ 12-31 | REF-4 R4-4 | 是 | 按 unit 分批；每批独立提交/回退 |
| 2027-01-04 ～ 01-05 | REF-4 R4-5 + REF-3 O2 设计 | 是 / 否 | REF-4 收口（seed/check-ast/goldens、无 ABI 变化）；O2 边界设计并行 |
| 2027-01-06 ～ 01-08 | REF-3 O2 | 是 | `RuntimeAmalgam` → `AmalgamWriter`；逐字节 |
| 2027-01-11 ～ 01-20 | REF-3 O3 | 是 | `EmitEntry`/`EmitDecl`/`EmitShell` → writer；清 `g_plan` |
| 2027-01-21 ～ 01-27 | REF-3 O4 | 是 | `TBuilder` → 对象方法 + 子 builder |
| 2027-01-28 ～ 02-10 | REF-3 O5 | 是 | `Expr`/`Parser`/`Stmt`；内含 3 片 |
| 2027-02-11 ～ 02-24 | REF-3 O6 | 是 | `EmitWriters`/`Module`；内含 2 片 |

**不进日期排期（阻塞 / 触发式）**：

| 项 | 状态 | 唤醒条件 |
| --- | --- | --- |
| [REQ-UNITPARITY-1](planning/requirements-pool.md)（P0） | planned，阻塞 | `battle/unit-parity-1` EDITOR 判决；判决后 3 个工作日内出施工卡 |
| [REQ-PKG-CSTD-1](planning/requirements-pool.md) C 路 | open，阻塞 | `ct build` 消费包元数据 + 锁 schema 定案 |
| [REQ-PKG-1](planning/requirements-pool.md) | planned，外部 | ct-pkg 侧 shell `check` 可调用 |
| [REQ-STD-COVER-1](planning/requirements-pool.md) | planned，外部 | CTPKG 评估结论 |
| [REQ-ABI-2](planning/requirements-pool.md) | open，触发式 | 下游出现 `#if` 编译期 pin 需求 |
| [REQ-MEM-1](planning/requirements-pool.md) | dormant | 复评触发 |
| TEST-22 / HW-1 / HW-2 | deferred | 真板到位 |

> **REF-1（维护工作流，完成（带登记例外）2026-12-07；不占 phase、不 bump；不写「全量 DoD 全绿」/「重构完成」）**：selfhost 重构（14 模块 / 类型-单元 / 叶子不透明 / 颗粒度棘轮）。
> [路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-refactor-roadmap.md) · [方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-refactor-plan.md) · [判决](../battle/selfhost-refactor-1/verdict.md) ·
> [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) · [D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) · [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) · [J-1](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-j1-spec.md) · [J-8/J-11/J-12](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-governance.md) · [W3 REV](reviews/2026-12-05-ref1-w3-rev.md) · [W4 REV](reviews/2026-12-05-ref1-w4-rev.md) · [R6-2c REV](reviews/2026-12-07-ref1-completion-rev.md)。
> W0–W5 已达成（W3–W5 为记录式；D4.4 由 D-046 的 8 文件机械 call-site 例外闭合，类型口径/T-7 见 [W3 整改轮报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-w3-remedy.md)；W4 见 [W4 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-w4-report.md) 与 [W4 REV](reviews/2026-12-05-ref1-w4-rev.md)）；W6 判「G1 交付」（2026-12-06）、R6-2c/R6-2d 完成（2026-12-07）；2026-12-07 按用户选择 A 以 **D-052/D-053 登记例外**完成 REF-1，W9–W12 与 E5-8 移出至 [REF-2 / v1.3.4](planning/ref2-v134-plan.md)。**文件大小本阶段不设门禁**（2026-12-04 所有者决定，R6-5 再评估）。
> **指针退场（v0.78–v0.82）**：v0-PH-78 S2 `ref/out` → v0-PH-79 S3 切片 → v0-PH-80 S5 `String/Str`
> → v0-PH-81 S1 `Box/new`；S2 ∥ S3 可并行准备，单卡纪律先开 S2；S4 函子并入 `v1-PH-2` S3
> （原定 v1.1+ Wave 2；2026-11-25 所有者改判：不单开 phase）。
> v0-PH-78 已收口（v0.78.0 / fix v0.78.1），v0-PH-79 已收口（v0.79.0）；
> v0-PH-80 已收口（v0.80.4；S5a 内建层 + S5b 删旧 `str` 与消费者迁移，E80-7 通过；SH-102 自动 retain R1–R7 修复，D-015 口径）；
> v0-PH-82 已收口（v0.82.0；`leaks` 两档、直接环告警、`allow-cycle`、树模式；E82-1…8）；v0-PH-83 已收口（v0.83.0；契约 v1 / `ct index verify` / conformance / Linux x64 产物，E83-1…8；D-014）。
> J-6 全量仍未过；v1.0 顺延到 v0-PH-82 之后。
> v0-PH-82 见 [phase82](phases/v0-PH-82/card.md) / [D-012](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-012.md)。
> 详见 [pointer-free-phase-plan](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md)。

> **包管理契约 v1（v0-PH-83，v0.83.0，已收口）**：不属于指针退场，排在 v0-PH-82 与 v1.0 之间；
> 只做只读 `ct index verify`、Linux x64 产物与 conformance；发布/索引生成仍留在 index CI
> （[D-014](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md) · [评估](reviews/2026-11-20-pkg-contract-proposal-eval.md) ·
> [卡](phases/v0-PH-83/card.md)）。

> **ADT/match 与 v1-pre（D1/D3 已定）**：v0-PH-84 最小 ADT/match（名义和类型 + 负载 +
> 穷尽检查 + 变量绑定）→ v0-PH-85 inventory+spike 门 + **A 机制接线**（`off/warn/error`）
> → v0-PH-86 词法 → v0-PH-87 解析+检查 → v0-PH-88 发射器+三轮自举；随后才发 v1.0。
> 每张卡独立合入/回滚，同一时刻只开一张。泛型 ADT/or/嵌套模式留 v1.1+。
> v0-PH-85–88 期间主线**只收 bugfix**，新特性暂停（D6）；不设 hard deadline（D5）。
> 源码单元切分：M0 粗切并入 v0-PH-85，M1 精细切分落 v1.1 S1；判据两级制与集合基线见
> [D-017](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-017.md) · [评估](reviews/2026-11-21-unit-split-eval.md)。
> **A 的证据**（全量 FP=0）是 v1.0 硬门禁；**默认强制**由 v1-pre 证据决定，未达标回退“可用不默认”（D2 = B+）。

> **v1.0 发布前清单（2026-11-21 已定项）**：J-6 证据台账、goldens 静态化、SH-73、冻结清单、
> 兼容承诺、能力→节号断言、新特性文档核对、包体系收尾；跟踪见
> [v1 路线 §1.5](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md#L57-L71) 与 [评估](reviews/2026-11-21-v1-campaign-eval.md)。
> “ADT 时序、函子依赖、deadline/冻结策略、页首版本注入”等仍在讨论，
> 见 [v1 路线 §6](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md)，未定前不落计划。

> Phase 13–16 未使用；Phase 27–30 合并为 v0.30.0 发布，Phase 31–33 合并为 v0.33.0 发布（Phase 31 / 33
> 未单独 bump）。逐相细节与出口证据见 [流水账](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#阶段总览详表)。
>
> **Phase 45–52 已收口**（v0.45.0–v0.52.0）；Phase 50–52 的卡面、修法与判据按
> [裁决记录](reviews/phase46-52-freeze-verdict.md)改定（73 条输入：采纳 67 / 部分 6 / 不采纳 1），
> 五条待裁项全部按建议值签字。总排期与依赖见 [phase46-52-plan.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-plan.md)，
> 施工入口见 [phase46-52-handoff.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-handoff.md)。
> 45–49 的流程缺口（无 T-7 红证父提交、正文 `red: n/a`）已在
> [plan §13.1](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-plan.md) 登记，不补造红证；
> 数字下标（`v[0]`）的参数类型匹配登记为 [REQ-JSACCESS-1](planning/requirements-pool.md)，
> 属「JS 风格访问」长期目标，**不占相号、不得砍掉**。
> `?.` 可选链经第二轮 battle 定稿为 **Phase 53 施工**：只收指针 / map，struct 值接收者拒绝；
> 切词按 parser 组合识别（`c?.5 : 1.0` 保持三目），见 [施工卡](phases/v0-PH-53/card.md)。
> 原记录保留为设计依据；其余候选（DF-1/2/3、REQ-JSACCESS-1 等）留需求池或后续相，不占 v0-PH-53。

## ct-pkg 共享库包体系（Phase 54，S0–S7）

契约变更：以 `ct.pkg` 的 `ns-root` 取代「包根 = 单元根」的隐含约定，`ct install` 的 `-I vendor/<name>` 输出契约作废。判据见[需求定稿](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ct-pkg-shared-store-requirements.md)，条款见[提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md)。

| 切片 | 主题 | 版本位 | 前置 | 退出判据 | 回滚 |
| --- | --- | --- | --- | --- | --- |
| S0 | 观测：lock 格式识别、`ct pkg check` 只读骨架、现状文档与缺陷落库 | v0.54.0 ✅ | 无 | [phase54.md](phases/v0-PH-54/card.md) §4 J1–J8 全绿 | `git revert` 单提交 |
| S1 | 工具最小可用：`publisher`/`ns-root` 解析、store 落盘、lock v2、按 lock 生成 `-I` | v0.55.0 ✅ | S0 收口 | SP-001/002/003/004/005/007/014/017/019/020 全绿 | 关闭 store 写路径，恢复 vendor 写 |
| S2 | 编译读 lock：默认读、`--locked`、dev override 留痕、同名/裸名硬错 | v0.56.0 ✅ | S1 收口 | SP-006/008/009/010/011/013/015 全绿 | 去掉 `--locked` 与自动 `-I`，保留显式 `-I` |
| S3 | 校验与迁移：`ct verify` 校 store、`ct migrate`、`--strict` | v0.57.0 ✅ | S2 收口 | SP-016/029 全绿 | 恢复 vendor 读路径 |
| S5 | 消费端与门禁切换（仓内）：`test/pkg` 共享库用例、双 HOME 复现性、安装脚本提示 | v0.58.0 ✅ | S3 收口 | SP-028 告警落地；本仓无手算 `-I` | 恢复旧构建脚本 |
| S6 | 文档改写与 errata | v0.58.0（公开文档与历史 errata ✅） | S5 | SP-030 现行文档通过（历史 errata 待办） | 回滚文档提交 |
| S7 | 删除 `vendor/` 支持 | v0.62.0 ✅ | **仓内自证（三条可执行）**：① `test/pkg` 的 v1 / 无 lock 工程 `ct build` RC=0，stderr 含 `is read from vendor/ (v1)`；② `ct install` 对每个 v1 包只告警一次；③ `ct migrate` 后移走 `vendor/` 仍可 build | 本仓无 vendor 读写；v1 lock 只报错 | 恢复 S3 读路径一个 minor |

> 包仓对齐（原 S4：std / ct-http / ct-fsguard / ct-json / ct-sse / ct-token / ct-process / ct-llm-sse）归各包仓，不属于本 phase；本仓只提供工具与判据，移交清单按仓分发。
>
> 包仓迁移状态（是否已迁移、`ct migrate` 是否覆盖其全部包、PK-6/12 是否绿）是**外部登记项**，
> 由各包仓自行维护；Ct 不追踪、不判定、不代为登记，也不进入本 phase 的完成判据。

## v0.58.0 之后的排期（2026-11-15 重排）

逐项证据、依赖与放弃/合并理由见 [post-58-plan.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-plan.md)；
可直接照着走的施工顺序见 [post-58-phase-sequence.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-phase-sequence.md)。顺序：

1. **静默错误 patch**：PKG-5（缓存键裸名）→ LANG-9（字段可见性）→ LANG-4（下标类型错配）
   → LANG-17（预处理行截断）→ LANG-5 字段形态 / LANG-11。
2. **诊断与工具**：LANG-16 / LANG-8 / LANG-7 / LANG-3（Lexer 与 Expr 族串行）、SH-76；SH-79 只挡 v0-PH-59 M2。
3. **文档收口**：v0-PH-54 S6 历史 errata、issue 状态回填、过时提案退役（不占版本位）。
4. **v0-PH-57 限定名**（SH-18 + LANG-15）→ **v0.59.0**：无前置、无卡，先开卡即可开工。
5. **v0-PH-59 M1 模型导出** → **v0.60.0**：真实前置是 LANG-10 7c（`Field` 补行列），不是不存在的「v0-PH-58」。
6. **v0-PH-60 视图注记** → 条件位 **v0.61.0**：等 v0-PH-59 schema 冻结且确认真实消费者；无消费者则**不立相**，v0-PH-62 顺延到 v0.61.0，不留空号。
7. **v0-PH-62 可写下标**（吸收 v0-PH-61）→ **v0.62.0**：方向已通过研判，先开卡，再按 S0–S3 切片。
8. **v0-PH-54 S7 删除 vendor**：最后做，前置是 S6 errata 完成与 S7 仓内自证三条全绿。

> 版本位按 AGENTS §0.3 的相位表：v0-PH-54 已占 v0.54.0–v0.58.0，后续从 v0.59.0 起按下一个空位连续分配。
> v0-PH-60 为条件相位：无消费者则不立相，v0-PH-62 与 v0-PH-63 依次顺延，不空占版本位。`v0.58.x` 只收 fix。

编号说明：Phase 55 / 56 / 58 不再作为 phase 存在（分别并入 v0-PH-62、放弃、拆成 patch + 前置任务）；
v0-PH-61 已被 v0-PH-62 吸收。**本轮不重排既有编号**；版本位与 phase 号的偏移问题见
[post-58-plan.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-58-plan.md) §8，待裁定。

## 补丁版本序列（v1.2.x hotfix）

**v1.3 已取消（2026-12-02）**：该版原计划没有新语言特性；原排在 v1.3 与 v1.3 前的任务全部转为 hotfix。补丁号不再当流水号，按**批次**收敛为 7 个必要节点（`v1.2.1`–`v1.2.6` + `1.3.0`，其中 `v1.2.2` 是已发布的安装器 hotfix）。前 6 个是 hotfix 批次，不占 MINOR / phase；末节点 `1.3.0` 因 ABI 方向 C 定案（[D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md)）按**破坏性 MINOR** 发布，**不是 patch**。原 18 个窗口逐条映射见下表，新增的 LANG-50/51 也已登记，已落卡窗口不会消失。版本号在批次收口提交内移动，不提前单独 bump。

| 版本 | 内容 | 卡片 | 依赖 | 验收判据 |
| --- | --- | --- | --- | --- |
| `v1.2.1` | 安全残余收口：安装器 TOCTOU / `$top` 修复 + 其余残余逐项接受/关闭（**已发布，流程不动**） | [SEC-27](../issues/security/sec27-security-residuals.md)（FR-11） | 无 | `check-all` 绿；TOCTOU/`$top` 探针通过；残余清单每项有接受/关闭结论，无未分类项 |
| `v1.2.2` | **安装器升级 hotfix**：已有 `ctc` 别名时的升级路径（**已发布，流程不动**） | release `6cedb317` | 无 | 已发布；安装器升级冒烟通过 |
| `v1.2.3` | **字面量绑定 bug 批**：ADT 构造实参接受字符串字面量 + `U16String.from_utf8("abc")` 直传（消除“检查绿、构建红”） | [LANG-48](../issues/lang/lang-48-adt-ctor-literal-binding.md) · [LANG-49](../issues/lang/lang-49-u16-from-utf8-literal.md) | 无；两项同一绑定点根因，同批修复 | LANG-48：展示层直传、测试层计数夹具保留、裸 `Str`/`int` 负例仍硬错；LANG-49：直传端到端构建成功、immortal `Str` 零拷贝、UTF-16 字面量仍硬错；`ct check` 与 `ct build` 结论一致 |
| `v1.2.4` | **质量门禁与文档批**：FR-03 安全硬门禁、`perf-sec08` 阈值收紧、生成 C baseline G1/G2、conformance/golden/TSan 补强、文档台账漂移、dist 许可清单（离线，不依赖外部索引） | [TEST-28](../issues/testing/test28-full-review-gates-conformance-goldens.md) · [TEST-29](../issues/testing/test29-perf-sec08-threshold.md) · [TEST-30](../issues/testing/test30-codegen-quality-gates.md) · [DOC-117](../issues/docs/doc117-full-review-doc-ledger-drift.md) · [PKG-17](../issues/packages/pkg17-full-review-release-chain.md) | 无；baseline 行须在 `v1.2.3` 之后记录 | 安全探针失败时 `check-all` 非 0；nightly 有 `perf-sec08`；阈值 2.2× 连续多轮绿；T1 硬清零、T2 ratchet 有基线；`check-docs` OK；dist 含两个 LICENSE 且条目数一致 |
| `v1.2.5` | **架构批**（2026-12-03 仓库内交付；tag 由所有者执行）：Q-7 拼写表迁入 `LModulePlan` + 巨型函数拆分 + 前后端分层/容量硬边界 + 大单元拆分收口与源码狗粮化 | [v1-PH-3 卡](phases/v1-PH-3/card.md) · [SH-127](../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md) · [SH-128](../issues/selfhost/sh128-full-review-layering-capacity.md) · [SH-126](../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) · [REQ-DOGFOOD-1](planning/requirements-pool.md) | `v1.2.4` 的 baseline；Q-7 → SH-127 → SH-128 顺序 | 生成 C 逐字节不变；三条路径零 `Symbols`；`parse_postfix` ≤400 行；容量超限给诊断；D0–B4 每批 J1–J8 全绿；`check-seed` 两轮 |
| `v1.2.6` | ✅ **已完成**（2026-12-04 仓库内交付；tag 由所有者执行）：**代码生成批**：LANG-50 导出头缺布局诊断先行（本批第一张卡）+ `--emit-c` 两形态、可移植性与符号卫生、发射器清理、`Str.ptr` 改 `const char *`；SH-129 已实现并 `verified`（在本批 tag 之后入树，不占版本；随 `1.3.0` 树）；**生成 C 体积批（2026-12-04 追加，DCE 批次已复核）**：自用面（`--emit-c` 与默认 build）运行时函数级裁剪 + 体积预算门禁 + 契约面（`--lib`）全量守卫（SH-133 / SH-135 / SH-136 / TEST-31 / TEST-32 `verified`；SH-134 实测后 `rejected`；报告 [2026-12-04-dce-batch-rev](reviews/2026-12-04-dce-batch-rev.md)） | [LANG-50](../issues/lang/lang-50-exported-header-incomplete-instance-diagnostic.md) · [SH-130](../issues/selfhost/sh130-single-file-emit-layout.md) · [SH-131](../issues/selfhost/sh131-codegen-portability-symbols.md) · [SH-132](../issues/selfhost/sh132-emitter-cleanup.md) · [LANG-47](../issues/lang/lang-47-str-const-ptr-abi.md) · [SH-129](../issues/selfhost/sh129-arena-initial-capacity.md) · [SH-133](../issues/selfhost/sh133-emit-c-dead-code-elimination.md) · [SH-134](../issues/selfhost/sh134-core-unit-split.md) · [SH-135](../issues/selfhost/sh135-default-build-dead-code-elimination.md) · [SH-136](../issues/selfhost/sh136-mappro-reach-overflow.md) · [TEST-31](../issues/testing/test31-emit-size-budget.md) · [TEST-32](../issues/testing/test32-lib-contract-full-surface.md) · [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) | `v1.2.5`；LANG-50 先落；LANG-47 最后；REQ-UNITPARITY-1 / [battle/unit-parity-1](../battle/unit-parity-1/question.md) 须在本批开工前由 EDITOR 裁定；体积批按 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)：契约面（`--lib`）全量不裁，自用面（`--emit-c` 与默认 `ct build`）裁剪；TEST-32 先绿 → TEST-31 红 → SH-133 → SH-135 → SH-136 fix → SH-134（条件项，实测后 `rejected`） | LANG-50：四个不可见实例形态在 Ct 阶段硬错、无 cc `incomplete type`；其余：两形态构建一致、`-pedantic-errors` 全过（`?:` / `if` 条件内 format 仍为已登记 A3 边界）、`__ct_sret` 0、`nm -g` 白名单、G4 重复项 0、`Str.ptr` const；体积批：`hello_str` single ≤150 行、multi runtime ≤150 行、死符号 0、无派发 vtable 不发射、默认 build 缓存同步、契约面所有加载单元归档且 A/B 变体 `nm` 相同、`check-seed` 两轮、golden 签收；`const self` 未落地、容量表未动态化（见 CHANGELOG 已知边界） |
| `1.3.0` | ✅ **已发布**（2026-12-04，tag `v1.3.0` → `994b604ef`；`CTC_VERSION` 1.3.0；GitHub Release 含 `ct-linux-x64.tar.gz`、源码包、`SHA256SUMS` 与签名）：**导出头 ABI 方向 C 落地（破坏性 MINOR，非 patch）** + **字符串出口拆分（LANG-52 / D-039）**：`print` / `println` 只写字节，`printf` 显式格式化；按「完整布局 / 只有 tag」分类；混合可见性类型改不透明句柄；删除 `#ifdef CT_UNIT_PRIVATE` 双视图；唯一 owner、重复 include、递归闭合、`use Drop`、ABI 归属；**另含 `v1.2.6` tag 之后入树的 DCE 批次**（SH-133 / SH-135 / SH-136 / TEST-31 / TEST-32 `verified`，SH-134 `rejected`）与 fixes（SH-128 / SH-129 / LANG-51 F1–F5） | [v1-PH-3 卡](phases/v1-PH-3/card.md) · [LANG-51](../issues/lang/lang-51-exported-header-generic-layout.md)（`verified`） · [LANG-52](../issues/lang/lang-52-print-data-channel.md)（`verified`） · [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) · [DCE 报告](reviews/2026-12-04-dce-batch-rev.md) | LANG-50（诊断先行）；`v1.2.6`；[D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 已定 C；受 [REQ-UNITPARITY-1](planning/requirements-pool.md) 约束（跨单元不得退化）。B1/B3 已由 [LANG-29](../issues/lang/lang-29-adt-match-complete.md) `verified`，不占前置 | 分类器正/负例；不透明类按值硬错；完整布局类四形态 + 嵌套 + 双头共用无重复定义；双视图清零；§4.11.2 / §4.51 已改写；`.abi.h` 断言；`check-all`/goldens/seed 绿；DCE 批次 10 门禁全绿；字符串出口拆分（LANG-52）的 data/format 对照、hello 零 shim 与体积断言全绿；`v1.3.0` release 资产齐全 |
| `1.3.6` | ✅ **已发布**（2026-12-08，tag `v1.3.6` → `9b2ce99c9`）：**P0/P1/P2 全部收口**：LANG-55 导出 ADT 胶水、LANG-56 match 绑定所有权、LANG-57 导出 ADT 诊断、PKG-27 `ct get std`、PKG-28 `c-boundary`；P1/P2 原计划 `v1.3.7` 已提前并入本 patch | [LANG-55](../issues/lang/lang-55-exported-adt-glue-linkage.md) · [PKG-28](../issues/packages/pkg-28-c-boundary-unknown-key-warning.md) · [发布检查表](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v136-release-checklist.md) | `1.3.5`；P0 先行 | P0 repro/递归/ASan 绿；PKG-28 正负例；回归 l29b1/b2/b3/b5、goldens、`p77_bare` |
| `1.3.7` | ✅ **已发布**（2026-12-08）：累积维护补丁，内容与 v1.3.6 相同（LANG-55/56/57、PKG-27/28），按所有者要求单独成版 | [LANG-56](../issues/lang/lang-56-match-binding-ownership.md) · [LANG-57](../issues/lang/lang-57-exported-adt-diagnostics.md) · [PKG-27](../issues/packages/pkg-27-ct-get-std-registry.md) | `1.3.6`；P1 按 LANG-29 B3 统一 retain | P1 生成物一致；P2 固定诊断；PKG-27 裸名/镜像/锁不变；回归 l29b1/b2/b3/b5、LANG-36、LANG-51、goldens、`p77_bare` |
| `1.4.0` | ✅ **已交付（2026-12-08，待 tag）**：v1-PH-4 trait 方法 C ABI adapter（`ABI` 标记、hidden bridge、项目级 `.abi.h`/`.abi.c`、`ct_<Trait>Obj` tag dispatch、D8 负例）；additive，既有 `pub`/`.abi.h`/`ABI_VERSION` 不变 | [v1-PH-4 卡](phases/v1-PH-4/card.md) · [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md) · [LANG-58](../issues/lang/lang-58-trait-c-abi-adapter.md) | `1.3.8`；S0 签收后 S2 | A/B/ABI-pub/跨单元/C 消费者夹具 51 项；lib_contract 27；p39 golden 不变；seed 两轮；check-all/pkg/security/sanitizer 绿；tag 不自动打 |
| `CORE-STR` | **`Str` 工厂**：`from_char_str` / `from_bytes` / `CharStr.to_str`；`ct_str_view` 从消费端撤下 | ✅ 完成（2026-12-09，随 v1.4.1） | — | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/core-str-factories.md) · [SH-150](../issues/selfhost/sh150-str-factories.md) |
| `1.4.2` | ✅ **已发布（2026-12-09，tag `v1.4.2` → `70e278e73`）**：SH-151 `Result<T,E>::ok/err` by-value 泛型载荷入口 retain/出口 release；Vec/String/ADT/`?` 0 泄漏 | [SH-151](../issues/selfhost/sh151-result-byvalue-payload-leak.md) · [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v142-result-ownership.md) | `v1.4.1` | check-all 10 / seed 两轮 / goldens / sanitizer 717 |
| `1.5.0` | ✅ **已发布（2026-12-09，tag `v1.5.0` → `ca225dc25`）**：v1-PH-5 静态方法调用统一为 `::`（破坏性 MINOR，无兼容窗；三条固定文案 + sed 配方）；Arena 试点（删除 `ArenaOps`、5 个固有方法、4981 处调用迁移、生成头 5 条 `ct_ast_Arena_*`、`--opaque` 5/5） | [v1-PH-5 卡](phases/v1-PH-5/card.md) · [D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md) · [ARCH](https://github.com/samxxu/ct-governance/blob/main/docs/design/static-method-unify.md) | `v1.4.2` | C1–C13 全通过；check-all 10；seed 两轮；goldens 33/33；lib 契约 27；安全探针 |
| `1.7.0` | ✅ **已收口（2026-12-10；tag `v1.7.0` → `d667b3d7d`）**：指针型临时接收者的方法调用放宽（MINOR）：实参/条件/两级 hop 里 `T *` 临时接收者物化为 `T * _ct_tmpN = <receiver>;` 且只求值一次；值型/`&f()`/`f().field` 仍拒；`E-LOWER-001` 文案/码与 C ABI 不变 | [v1-PH-7 卡](phases/v1-PH-7/card.md) · [LANG-61](../issues/lang/lang-61-method-on-temporary.md) · [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) | `v1.6.0` | E7-1…E7-6；check-all 10、seed 两轮、goldens 33/33、docs |
| `1.6.0` | ✅ **已收口（2026-12-10；未打 tag / 未 push，按派工指令）**：`import ... as` 覆盖全部可导入的已导出名字（含 `.m.ct` 静态 map trait）与两条 import 路径探测；静态 mapping trait 按 type class 在局部声明处物化（`CharStr cs = "..."` → `char *cs`，C ABI 不变） | [v1-PH-6 卡](phases/v1-PH-6/card.md) · [LANG-59](../issues/lang/lang-59-import-alias-namespace-host.md) · [LANG-60](../issues/lang/lang-60-mapping-host-type.md) · [D-058](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-058.md) · [D-059](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-059.md) · [S0 设计](https://github.com/samxxu/ct-governance/blob/main/docs/design/v160-import-alias-type-class.md) | `v1.5.0` | C1–C7 逐条见卡 §6；check-all 10、seed 两轮、goldens 33/33、docs/g0/g1/g8 全绿 |
| `1.4.1` | ✅ **已发布（2026-12-09，tag `v1.4.1` → `0aff40a2d`）**：JSON P-4 Ct 侧修复合集：R1 SH-143（D-056 move）→ R2 SH-144 → R3 SH-145 → R5 SH-147；JSON 组 12-22 复跑 P-4；B 整树零泄漏前不进入 parse/emit | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v141-json-p4-fixes.md) · [SH-143](../issues/selfhost/sh143-return-local-container-move.md) · [SH-144](../issues/selfhost/sh144-pointer-field-overwrite-release.md) · [SH-145](../issues/selfhost/sh145-use-drop-adt-field-cascade.md) · [SH-147](../issues/selfhost/sh147-str-rvalue-method-receiver.md) · [SH-149](../issues/selfhost/sh149-ct-get-json-chain.md) | `1.4.0`；PATCH | 4 条 issue 红/绿；B 整树 0 泄漏；P-4 复跑；check-all/seed/goldens 绿；tag v1.4.1 |
| `AUDIT-141` | **v1.4.1 收口审计 / v1.4.2 闸门**：检查 4 个 fix、P-4、G-22；v1.4.2/1.5.0 已交付，独立审计被越过 | ⏹ **superseded**（2026-12-09） | — | [审计计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v141-post-audit.md) |
| `1.3.8` | ✅ **已交付（2026-12-08，待 tag）**：bootstrap C 资源路径修复合集：SH-140 Symbols 泄漏 → SH-139 Parser realloc → SH-138 Driver `insrc` → SH-141 hoist `chain` → SH-142 `tmpname`；不塞 REF-3 | [SH-140](../issues/selfhost/sh140-symbols-impl-match-leak.md) · [SH-139](../issues/selfhost/sh139-parser-ensure-rels-realloc.md) · [SH-138](../issues/selfhost/sh138-driver-insrc-error-leak.md) · [SH-141](../issues/selfhost/sh141-hoist-chain-leak.md) · [SH-142](../issues/selfhost/sh142-pkg-tmpname-leak.md) · [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v138-plan.md) | `1.3.7`；资源路径修复 | 5 条 issue 各自红/绿；ASan/LSan 无新增；check-all/seed/goldens/pkg 绿；tag v1.3.8 |
| `1.3.5` | ✅ **已发布**（2026-12-07，tag `v1.3.5` → `849216f4d`；GitHub Release 资产齐全）：deferred 收口批：TEST-30 GCC 基线、TEST-29 CI 样本、TEST-28 FR-19 六 gates 进 CI 已完成；DOC-116 英文全文重译已完成、TEST-28 FR-09/TSan、TEST-22 T22-S Renode 通过；PKG-16 已 verified | [计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v135-plan.md) · [DOC-116](../issues/docs/doc-116-english-full-retranslation.md) · [TEST-28](../issues/testing/test28-full-review-gates-conformance-goldens.md) · [TEST-29](../issues/testing/test29-perf-sec08-threshold.md) · [TEST-30](../issues/testing/test30-codegen-quality-gates.md) · [PKG-16](../issues/packages/pkg-16-external-baseline-and-schedule.md) · [TEST-22](../issues/testing/test22-dma-real-transfer-hardware-gated.md) | `1.3.4`；Linux/GCC、TSan、nightly；Renode + arm-none-eabi-gcc | 软件项全绿；T22-S 通过；T22-H 无板保持 `deferred`；PKG-16 已完成 |
| `1.3.4` | ✅ **已发布**（2026-12-07，tag `v1.3.4` → `dce379156`）：REF-2 W9–W12 完成；D-052 例外移除（Symbols 10 + cap/基线）、D-053 真双实例（30/6）、全量 DoD 绿（14 模块/0 环/0 反向/直读 0/类型 ≤12/函数 ≤250）；维护工作流，不新增 phase | [REF-2 计划](planning/ref2-v134-plan.md) · [W12 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref2-w12-report.md) · [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) · [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) | REF-1 完成（带登记例外，已清偿） | `CTC_VERSION` 1.3.4；check-all 10 / seed 两轮 / goldens / J-7 / REF-1 / pkg / security / sanitizer 全绿；GitHub Release 资产齐全 |
| `1.3.3` | ✅ **已发布**（2026-12-07，tag `v1.3.3` → `e7cfb33f5`）：LANG-54 core `CharStr` 的 `slice` / `compare` 映射修正；从 `v1.3.2` 单独切，不混 REF-1 | [LANG-54](../issues/lang/lang-54-charstr-slice-compare-mapping.md) | `v1.3.2` | 原始 repro 构建/运行 rc=0；slice 三例；compare 三态；`lang33_charstr.sh` 全绿；Linux/GCC 与 macOS/clang 各一次 |
| `1.3.2` | ✅ **已发布**（2026-12-06，tag `v1.3.2`）：**phase 3 PATCH**：PKG-26 A（C11 自动升标准）、SH-131 A3（条件表达式 C99 化）、LANG-51 指针前向 tag | [PKG-26](../issues/packages/pkg-26-c-standard-contract.md) · [SH-131](../issues/selfhost/sh131-codegen-portability-symbols.md) · [LANG-51](../issues/lang/lang-51-exported-header-generic-layout.md) | `v1.3.1`；G1 已交付 | `check-all` 10 门绿、seed 两轮、goldens、sanitizer；三条 fix 全部有红证 |
| `1.3.1` | ✅ **已发布**（2026-12-04，tag `v1.3.1` → `2d444630f`；`CTC_VERSION` 1.3.1）：**生成 C 清理批（[v1-PH-3 第二阶段](phases/v1-PH-3/card.md)）**：U2 声明同裁、compile 模式按需 shim、用户单元 DCE（缓存摘要） | [LANG-53](../issues/lang/lang-53-emit-c-cleanup.md)（`verified`） | `v1.3.0`；无 open 前置；[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 已授权自用面裁剪；`--lib` 契约面保持全量 | U2 无空声明；compile hello 行数预算；用户单元死函数 0 且缓存增量 = clean；`--lib` TEST-32 回归绿；E3-9…E3-15 通过；[REV 报告](reviews/2026-12-04-lang53-rev.md) |

> `1.4.0` / [v1-PH-4](phases/v1-PH-4/card.md) **已完成（2026-12-08，待 tag）**：范围为
> [LANG-58](../issues/lang/lang-58-trait-c-abi-adapter.md)（trait C ABI adapter）；S0 契约/ADR
> [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md)、S1 文档、S2–S5 实现与测试均已交付；tag 由所有者执行。
> 原 vararg 糖取消记录保留在 `history/revoked/`，不重开；原“生成 C 清理批”已于
> 2026-12-04 并入 `1.3.1`（v1-PH-3 第二阶段）。

### 前置裁定：REQ-UNITPARITY-1 / battle/unit-parity-1 / battle/abi-direction-1

`v1.2.6` 与 `1.3.0` 开工前必须先完成对抗评审，裁定「单元边界是否允许语言能力退化」：

- 硬需求：[REQ-UNITPARITY-1](planning/requirements-pool.md)（P0，`planned`）：同一语言能力不得因单元边界而退化；单单元可表达的形态跨单元必须同样可表达。
- 第一场：[battle/unit-parity-1/question.md](../battle/unit-parity-1/question.md)（已出 [verdict](../battle/unit-parity-1/verdict.md)：B-1 / B-2 采纳 A、B-3 有条件允许、B-4 更新表述、**B-5 `unresolved-owner`**）。
- 第二场（补 B-5）：[battle/abi-direction-1/question.md](../battle/abi-direction-1/question.md)（A / B / C / S 四立场；所有者 2026-12-02 接受 **C**，见 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md)）。
- 辩题：B-1 一致性是否硬需求、B-2 不透明句柄能否长期等价、B-3 能否放弃生成 C 逐字节不变、B-4 LANG-28「维持 A」是否重议、B-5 导出 ABI 方向。
- 约束：B-3 的逐字节豁免仅限导出布局；2026-12-04 所有者以 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 单独授权 `--emit-c` 运行时产物的可达性裁剪（普通 `ct build` 与 `--lib` ABI 不在内）；B-5 已裁定 C，`1.3.0` 按**破坏性 MINOR**落地，不得作为 patch。判决与 ADR 由 EDITOR 落盘，主张方不代裁。

### 原窗口 → 批次映射

| 原窗口 | 并入 | 内容 |
| --- | --- | --- |
| `v1.2.1` | `v1.2.1` | SEC-27（已发布） |
| `v1.2.2`（实际） | `v1.2.2` | 安装器升级 hotfix（已发布，release `6cedb317`） |
| `v1.2.2`（原计划） | `v1.2.3` | LANG-48 ADT 构造字面量 |
| `v1.2.3` | `v1.2.3` | LANG-49 U16 字面量（与 LANG-48 同根因） |
| `v1.2.4` | `v1.2.4` | TEST-28 FR-03 安全硬门禁 |
| `v1.2.5` | `v1.2.4` | DOC-117 文档/台账 |
| `v1.2.6` | `v1.2.4` | PKG-17 FR-22 dist 许可（离线） |
| `v1.2.7` | `v1.2.5` | Q-7 拼写表 |
| `v1.2.8` | `v1.2.5` | SH-127 巨型函数/镜像谓词 |
| `v1.2.9` | `v1.2.5` | SH-128 分层/容量 |
| `v1.2.10` | `v1.2.5` | SH-126 + REQ-DOGFOOD-1 |
| `v1.2.11` | `v1.2.4` | TEST-28 FR-08/09/19 conformance/golden/TSan |
| `v1.2.12` | `v1.2.4` | TEST-30 G1/G2 baseline |
| `v1.2.13` | `v1.2.6` | SH-130 `--emit-c` 两形态 |
| `v1.2.14` | `v1.2.6` | SH-131 可移植性/符号 |
| `v1.2.15` | `v1.2.6` | SH-132 发射器清理 |
| `v1.2.16` | `v1.2.6` | LANG-47 `Str.ptr` const |
| `v1.2.17` | `v1.2.6` | SH-129 arena（2026-12-04 实现并 REV `verified`；首块 `MAX_NODES/64`，见卡 §7/§8；不单占版本，随 `1.3.0` 树） |
| 新增（2026-12-04 所有者） | `v1.2.6` | SH-133 `--emit-c` 自用裁剪 + SH-135 默认 build 自用裁剪 + TEST-31 体积门禁 + TEST-32 契约面守卫 + SH-136 `reach`/`seen` 越界；DCE 批次复核后 SH-133 / SH-135 / SH-136 / TEST-31 / TEST-32 `verified`，SH-134 单元拆分 `rejected`（[报告](reviews/2026-12-04-dce-batch-rev.md)） |
| `v1.2.18` | `v1.2.4` | TEST-29 阈值收紧 |
| 新增（外部提案） | `v1.2.6` | LANG-50 诊断先行（本批第一张卡） |
| 新增（外部提案） | `1.3.0` | LANG-51 按 C 落地（blocked-by 仅 LANG-50；D-037 已定 C；B1/B3 已由 LANG-29 verified） |

> **2026-12-07 重排**：原 `v1.2.11` / `v1.2.12` 中仍未交付的 TEST-28 FR-09/19 与
> TEST-30 GCC 基线，已并入 [`v1.3.5` 收口计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v135-plan.md)；上表保留历史映射。

### 产物口径：契约面全量 / 自用面裁剪（2026-12-04 所有者拍板）

| 产物 | 消费方式 | 口径 | 裁剪 |
| --- | --- | --- | --- |
| `ct build --lib` + `.abi.h` | 第三方链接 | **ABI 契约** | **全量**：所有已加载单元、所有 `pub`、所有实例/vtable；只发不删，不得依赖任何 consumer 或本次调用图 |
| 默认 `ct build` 可执行 | 自己运行 | 自用 | 裁剪：[SH-135](../issues/selfhost/sh135-default-build-dead-code-elimination.md) |
| `ct build --emit-c=multi/single` | 自己查看/编译 | 自用 | 裁剪：[SH-133](../issues/selfhost/sh133-emit-c-dead-code-elimination.md) |
| compile 模式 `ct ... -o x.c` | 自己 | 自用 | 裁剪（shim 整段展开另计） |

- **不变式**：契约面只由库自身源码决定，同一版本的 `--lib` 对任意消费者符号面一致；自用面应当裁掉不可达运行时。`--emit-c` 不是稳定 C ABI，需要稳定面时用 `--lib`。
- **守卫**：[TEST-32](../issues/testing/test32-lib-contract-full-surface.md) 锁 `--lib` 全量；[TEST-31](../issues/testing/test31-emit-size-budget.md) 锁自用面预算。契约面的体积优化只能在 consumer 链接期做，不得写回归档。
- **口径依据**：[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) §2.5。

### tag 与 release 分离

- **tag 只是指针**：推 `vX.Y.Z` tag 触发 build/preflight；是否出 GitHub Release 由发布白名单决定。
- **`v1.2.1` 与 `v1.2.2` 已出 Release**；`v1.2.2` 是安装器升级修复的例外，后续 patch 默认只打 tag，不发版。
- release workflow 的 `publish` job 受仓库变量 `PUBLISH_TAGS` 控制（默认 `v1.2.1,v1.2.2`，逗号分隔）；不在名单的 tag 跳过 publish，因此不会因签名密钥未配置而常红。需要发版时把 tag 追加进 `PUBLISH_TAGS`，不靠改代码硬编码。
- `v1.2.1` / `v1.2.2` 的发布流程本身不变（环境审批、拒绝重复发布、SHA256SUMS 均保留）。

> 顺序约束：`v1.2.3` 先收两个字面量绑定 bug；`v1.2.4` 的 baseline/Ratchet 必须在 `v1.2.3` 之后记录，否则基线会被 bug 修复的生成 C 漂移；`v1.2.5` 固定 `Q-7 → SH-127 → SH-128`，SH-126 的 B3/B4 让位于 SH-127/SH-128 之后；`v1.2.6` 先落 LANG-50 诊断（第一张卡），其余代码生成项随后，LANG-47 最后做；`1.3.0` 已等 `v1.2.6` 落地并在仓库内准备完成，**版本 bump / tag 由所有者手工执行**（当前仍 `1.2.6`）；按 D-037 的 C 规则以破坏性 MINOR 发布，不作为 patch；B1/B3 已由 LANG-29 `verified`，不构成阻塞。SH-129 不占版本，已实现并 `verified`。体积批（2026-12-04 追加，**已收口**）：TEST-32 先绿（锁 `--lib` 全量）→ TEST-31 红 → SH-133 绿（`--emit-c`）→ SH-135 绿（默认 build）→ SH-136 fix（`reach`/`seen` 动态）→ SH-134 实测后 `rejected`（decl DCE 已达成按需，拆分无额外收益）→ golden/seed 重签；DCE 复核对报告见 [2026-12-04-dce-batch-rev](reviews/2026-12-04-dce-batch-rev.md)。契约面/自用面口径见 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) §2.5。`1.3.0` 的仓库内准备已完毕，**版本 bump / tag 仍由所有者手工执行**。批次内部可并行，批次之间按上述依赖推进。判断项（可读性 1–5、前奏 ≤20%、行宽 ≤0.5%）不进硬门禁，裁定见 [生成 C 质量评估](reviews/2026-12-02-generated-c-quality-review-assessment.md)。

## 未排期（治理项）

- **外部包已摘除**：`packages` 门禁改为离线（只跑 `test/pkg/run.sh` 的仓内夹具），不再依赖 `ct-pkg/index`、`ct get` 或 `hal-posix`；这些外部包不作为任何批次的硬前置。`std` 内置 pin 的实测确定性失配降级为记录项，不阻断门禁。
- **增量编译基准**：并入 [`v1-PH-2` S9](phases/v1-PH-2/card.md) 的收口证据——冷/热构建各测一次并记录，不单独立项。
- **稳定子集清单**：已由 [stable-subset.md](stable-subset.md) 交付，无待办。
- **泛型类型应用语法缺口**：`Node<T>*`、`Vec<Tree<T>>` 仍 parse 失败（评审 [2026-12-02](reviews/2026-12-02-generic-tree-support-review.md) §3.1⑦），与导出头布局是两条独立轨；目前无独立卡，是否另开卡或并入 LANG-51 由所有者裁定，本轮不擅自排期。

## 外部计划（不在本仓）

- 包仓计划（Agent 内核运行库、ct-pkg Phase 2 等）归各包仓，不属于本仓任何 phase；按仓分发的移交清单见包外册。

## 已定决策与待定项

版本记录见 [流水账 §版本记录](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#版本记录详表)；已定设计决策见
[流水账 §已定的设计决策](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#已定的设计决策)；未定项见
[流水账 §决策待定项](https://github.com/samxxu/ct-governance/blob/main/docs/history/phase-log.md#决策待定项)。
