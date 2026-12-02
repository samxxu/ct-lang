# LANG-50 · 导出头按值字段引用不可见泛型实例时缺 Ct 诊断

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/typecheck + EmitHeader 规划）+ language-spec |
| 定性 | **bug（诊断缺陷）**：导出头把泛型实例用于按值字段，布局不可见时仍生成不完整 C，`ct check` 假绿，直到 cc 才失败 |
| 严重度 | **High（P1：导出接口不可用，且错误暴露在 cc 阶段）** |
| 锚点 | `2026-12-02` 所有者裁定“是 bug，需要完整修复”；外部复现 `ct v1.2.2` |
| 状态 | **open** |
| 窗口 | **v1.2.6 第一批，本批第一张卡** |
| 负责人 | DEV（frontend/typecheck + EmitHeader 规划）；ARCH（§4.51 诊断口径）；VERIFY（负例/退出码）；REV（不误伤既有形态） |
| 依据 | `pub struct Holder { Vec<String> v; } use Drop;` 生成头只有 `struct Vec_String;`，完整定义在 `x.c` 的 `#include "x.h"` 之后，消费方 cc 报 `field has incomplete type` |
| 关联 | [LANG-51](lang-51-exported-header-generic-layout.md)（完整布局支持，本卡是其前置）、[LANG-28](lang-28-json-tree-b.md)、§4.51 2615-2616 / 2670-2671、§4.11.2 |

## 1 目标

只做止血：在 **Ct 编译期**识别“导出 `.h.ct` 的 `pub struct` 含按值泛型实例字段，而该实例布局无法在本头文件内闭合”，给出固定诊断并非零退出；禁止再生成不完整 C 交给 cc。

本卡**不实现**完整布局，不声称支持 `Vec<UserStruct>` / `Map<String,UserStruct>`；完整支持见 [LANG-51](lang-51-exported-header-generic-layout.md)。

## 2 判定范围

必须报错的形态：

- `pub struct Holder { Vec<String> v; }`
- `pub struct Holder { Vec<UserStruct> v; }`
- `pub struct Holder { Map<String,UserStruct> m; }`
- `pub struct Holder { Map<String,UserStruct *> m; }`
- 上述形态即使带 `use Drop` 也一样报错（`use Drop` 会强制整份布局进头，见 [§4.11.2](../../docs/language-spec.md#4112-字段级可见性lang-9--v0-ph-73)）。

不得误伤的形态：

- 已预实例化、布局在共享头可见的 `Vec<int>`、`Map<int,int>`、`Vec<Foo *>`、`Map<char *, Foo *>`；
- 指针字段 `Vec<Foo> *` / `Map<String,Foo> *`（只需前向声明）；
- 普通 `.ct` 单元里的同类字段（现有路径可编译）。

## 3 诊断契约

- 触发点：导出头类型规划阶段；错误带文件、行、列、字段名、实例名。
- 固定文本（草案，实现时定稿）：
  `exported field '<field>' uses generic instance '<inst>' whose layout is not available in this header; use a pointer field or wait for LANG-51`
- 退出码非 0；不产出可被 cc 消费的 `.h`/`.c` 组合（至少保证 `ct build` 在 cc 前失败）。
- 负例进 `test/ast`，断言错误文本与退出码；正例断言既有形态不变。

## 4 规范同步（验收项）

- [§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 当前写“层头文件字段不完整，只留前向声明”；本卡落地后补一句“该形态在 Ct 阶段硬错”，但**不得**改写成“已支持完整布局”。
- 在 LANG-51 改写 2670-2671 之前，任何文档/卡片不得声称 `Vec<UserStruct>` / `Map<String,UserStruct>` 已支持。

## 5 验收判据

- 四个失败形态全部在 `ct check` / `ct build` 阶段报固定诊断，**没有** cc 的 `incomplete type`。
- 四个既有可过形态与普通 `.ct` 形态不回归。
- `check-ast`、`check-warnings`、`check-semantics`、`check-goldens-ast`、`check-seed`（两轮）、`check-all`、`check-docs` 绿。
- 新增负例覆盖 `Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>`、`use Drop`；正例覆盖四个既有可过形态。

## 6 与后续卡的关系

- LANG-51 的完整布局实现会移除本卡对已支持形态的诊断；本卡的负例在 LANG-51 完成后转为正例或保留为“递归/不可闭合”负例。
- 本卡不依赖 LANG-28 的 B1/B3；LANG-51 也不再依赖——B1/B3 已由 [LANG-29](lang-29-adt-match-complete.md) 于 2026-11-24 交付并 `verified`（见 LANG-51 §2.1）。
