# LANG-51 · 导出 `.h.ct` 的 ABI 方向 C 落地（完整布局 / 不透明）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（EmitHeader / EmitDecl / LModulePlan / Symbols）+ lib/core/Vec.h.ct + language-spec |
| 定性 | **bug（语言特性欠账，不是新特性）**：头文件把泛型实例用于按值字段，却只在 `.c` 里给完整定义，生成非法 C；按 [D-037](../../docs/decisions/D-037.md) 的 **C 规则**落地（完整布局或只有 tag） |
| 严重度 | **High（P1：导出接口不可用，且 `ct check` 不报错，落到 cc 才失败）** |
| 锚点 | `2026-12-02` 所有者裁定“是语言特性的欠账，是 bug，需要完整的修复”；外部复现 `ct v1.2.2` |
| 状态 | **open** |
| 窗口 | **1.3.0**（破坏性 MINOR，**非 patch**；受 `blocked-by` 约束，LANG-50 未合入则不得开工） |
| blocked-by | [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md) 诊断先行（唯一阻塞项）。B1/B3 已由 [LANG-29](lang-29-adt-match-complete.md) 交付并 `verified`（2026-11-24），不再是阻塞项；[LANG-28](lang-28-json-tree-b.md) 仅作历史依据。ABI 方向已由 [D-037](../../docs/decisions/D-037.md) 定为 **C** |
| 负责人 | DEV（EmitHeader/EmitDecl/LModulePlan/分类器）；ARCH（D-037 / §4.51 / §4.11.2 口径）；VERIFY（布局/胶体/ASan）；REV（golden/ABI） |
| 依据 | `pub struct Holder { Vec<String> v; } use Drop;` 生成头只有 `struct Vec_String;`，完整定义在 `x.c` 的 `#include "x.h"` 之后；消费方 cc 报 `field has incomplete type 'struct Vec_String'` |
| 关联 | [D-037](../../docs/decisions/D-037.md)（ABI 方向 C）、[battle/abi-direction-1](../../battle/abi-direction-1/question.md)、[LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)、[LANG-29](lang-29-adt-match-complete.md)（B1/B3 已交付，复用其机制）、[LANG-28](lang-28-json-tree-b.md)（历史依据：树存储结论维持 A）、[LANG-36](lang-36-owning-aggregate-container-elements.md)、§4.51、§4.11.2 |

## 1 现象

```ct
// x.h.ct
pub struct Holder { Vec<String> v; } use Drop;
```

```console
$ ct build u.ct -I . -o u
.ctbuild/x.h:20:23: error: field has incomplete type 'struct Vec_String'
    struct Vec_String v;
```

同一类型放在普通 `.ct` 单元可通过；问题只在**导出头 + 未预实例化的泛型按值字段**：

- `Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>` 均失败；
- `Vec<int>`、`Map<int,int>`、`Vec<Foo *>` 因已有预实例化定义可通过；
- `Map<char *, Foo *>` 可通过但键语义退化。

## 2 根因

1. 规范说“同一实例只有一份定义，由**模板所在单元**发布到生成头”（[§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29)）。`Vec<Foo>` 的模板在 `lib/core`，`Foo` 只在消费方 `x.h.ct`，模板单元无法知道 `Foo`，实例只能落到消费方 `.c`。
2. 发射器按“首次提及”发实例布局（[Emitter.h.ct:615-619](../../selfhost/ct-ast/backend/emit/Emitter.h.ct#L615-L619)）；导出头的类型 pass 只发结构体字段类型，不触发实例定义，首次提及实际发生在 `.c`。
3. 头文件只按 `LModulePlan` 的 `LPS_STRUCTFWD` 行发前向声明（[EmitHeader.h.ct:179-196](../../selfhost/ct-ast/backend/emit/EmitHeader.h.ct#L179-L196)），前向声明不足以支撑按值字段。
4. `inst_visible_in_unit` / `host_hidden` 把“看不到实例定义”的单元胶体退化为空（[EmitDecl.h.ct:981-1040](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L981-L1040)），所以即使补头文件，也要同步修可见性判定。

## 2.1 状态纠正（2026-12-02）

原 `blocked-by` 写“LANG-28 的 B1 实例壳预发射 + B3 ADT glue”，该阻塞已失效：

- [LANG-29](lang-29-adt-match-complete.md) 于 2026-11-24 交付 B1/B3，状态 `verified`（复核：l29b1 13/0、l29b3 14/0，`check-all` 9 门绿）；
- LANG-28 在 §1 与 §后续 明确“B1/B2/B3/B4/B5 的语言面由 LANG-29 承接”，其 `rejected` 只针对“把 JSON 树存储切到 B”；
- 因此本卡唯一前置为 [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)（诊断先行）。

> 范围说明：LANG-29 的 B1 是**单元内** ADT 之前的实例壳预发射；本卡需要的是**导出头内**的按值实例布局与跨单元 owner，两者不是同一实现面。B1/B3 就位只表示机制可复用，不表示本卡已完成。

规范已登记相邻限制：[§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 说 `Option<X>`/`Result<X>` 在实参为消费方 struct 时“层头文件字段不完整，只留前向声明”。该口径已由 [D-037](../../docs/decisions/D-037.md) 修正：头里只有「完整布局」或「只有 tag」两种形态，不存在字段不全的第三种。本卡按 C 规则落地，不再以“完整布局”为唯一目标。

## 3 修复方案（完整修复）

> S0 诊断先行已拆到 [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)，本卡从 S1 开始；LANG-50 未合入前不得开工。

### S1 可见性分类器（C 规则）

- 在声明处为每个导出 `pub struct` / 泛型实例判定形态：
  - 含任一非 `pub` 字段 → **不透明**（只发 tag + 指针 API）；
  - 全字段 `pub`，或全字段非 `pub` 但布局完整可见（`Box` / `Option` / `String` 等核心类型）→ **完整布局**（按值）。
- 分类是类型属性：定义单元、消费单元与单单元构建必须得到同一形态；不得按使用点分别判定。
- 混合可见性类型在其定义单元内也禁止按值穿过导出面；构造改为返回指针。

### S2 完整布局类的头内发射

- 仅对 S1 判为「完整布局」的类型，在头内首次提及前发完整布局与依赖闭包。
- 顺序固定：元素 struct 定义 → 内层实例 → `MapEntry` → `Map` → 外层实例 → 使用它的导出 struct。
- 覆盖 `Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>`、`MapEntry`、嵌套实例（`Vec<Vec<Foo>>`）；指针字段只需 tag。
- 复用 `inst_emit_one` / `inst_layout_closure` / `inst_visible_in_unit`（[EmitDecl.h.ct:1781](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L1781)、[:1839](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L1839)、[:1867](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L1867)）。

### S3 不透明类的头形态与双视图删除

- 混合可见性类型：头只发 `struct X;`（tag）与返回 `X *` / 接收 `X *` 的 API；按值使用在 Ct 阶段硬错。
- 删除 `#ifdef CT_UNIT_PRIVATE`：公开头与实现视图必须同尺寸；同一 tag 不得出现两种字段集合。
- 唯一 owner：完整布局实例由**能给出完整布局的属主单元**发布；层头无法给完整布局时只能 tag，不得放字段不全的定义。
- `inst_visible_in_unit` 认“头内实例”为可见；`host_hidden` 不再把可见实例的 Drop/retain/release 胶体退化为空。
- ABI 与版本：完整布局类型进公开 ABI；不透明类型布局不在公开面。C 是破坏性变更，随 `1.3.0` 发布。

### S4 规范、ABI 与 golden

- 规范已由 [D-037](../../docs/decisions/D-037.md) 改写：§4.11.2（完整布局 / 不透明两种形态、所属单元内同禁）与 §4.51（实例 owner、`Option`/`Result` 层头只能 tag）。
- 更新 `--emit-model` / golden / `.abi.h` 预期；该变更**不要求生成 C 逐字节不变**。
- 既有 `Vec<int>`、`Map<int,int>`、`Vec<Foo *>`、`Map<char *, Foo *>` 不得回归。

## 4 验收判据

- 分类器：混合可见性类型判为不透明；全 `pub` 与全私有完整布局核心类型判为完整布局；定义单元与消费单元判定一致。
- 不透明类：头只有 `struct X;` + 指针 API；按值使用（含定义单元内）在 Ct 阶段硬错；无 `cc` incomplete type。
- 完整布局类：`Holder { Vec<String> v; }` 端到端 `ct build` 成功并运行；四个变体（`Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>`）全过；`use Drop` 下 ASan 无泄漏/双释放。
- 嵌套实例、两个头共用同一实例、跨单元 import 三种场景无重复定义、无 incomplete type。
- 递归/不可闭合形态（`Foo { Vec<Foo> v; }`）在 Ct 阶段报固定诊断，**不得**出现 cc 错误。
- 双视图删除：公开头与 `.c` 视图同尺寸；`#ifdef CT_UNIT_PRIVATE` 不再出现在生成物。
- `.abi.h` 断言覆盖完整布局类；不透明类不进入公开布局。
- [§4.11.2](../../docs/language-spec.md#4112-字段级可见性lang-9--v0-ph-73) 与 [§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 已按 D-037 改写；未改写前不得在文档/卡片声称已支持。
- 既有可过形态与 golden 不回归；`check-ast`、`check-warnings`、`check-semantics`、`check-goldens-ast`、`check-seed`（两轮）、`check-all`、`check-docs` 绿；新增夹具含正例与负例。

## 5 风险

- **破坏性迁移**：混合可见性类型从按值改为指针 API；消费方要改签名/构造；随 `1.3.0` 发布，不能以 patch 混入。
- **分类误判**：泛型实例 / 导入类型的「布局完整性」必须能在声明处判定；判错会导致单/跨单元形态不一致（D-037 §7 推翻条件）。
- **重复定义**：两个头各发一份完整布局会在同一 TU 重定义；必须靠“能给出完整布局的属主头唯一 owner”约束。
- **胶体变化**：可见性从 false 变 true 后，原本空的 Drop 胶体会开始访问字段，retain/release 路径必须重验。
- **双视图残留**：`#ifdef CT_UNIT_PRIVATE` 必须在生成物中清零；残留会让 ABI 指纹重新分叉。
- **不另起机制**：复用 [LANG-29](lang-29-adt-match-complete.md) 已交付的 B1 实例壳预发射与 B3 glue；本卡只扩展“导出头”场景，不重开 LANG-28 的 ADT 边界。

## 6 排期

| 版本 | 内容 | 依赖 |
| --- | --- | --- |
| `v1.2.3` | 字面量绑定批（LANG-48/49）发布 | 已 verified |
| `v1.2.4` | 质量门禁与文档批 | v1.2.3 |
| `v1.2.5` | 架构批（生成 C 逐字节不变） | v1.2.4 baseline |
| `v1.2.6` | 代码生成批 + LANG-50 诊断先行（第一张卡） | v1.2.5 |
| **`1.3.0`** | **本卡按 C 落地（破坏性 MINOR，非 patch）** | LANG-50 + v1.2.6；D-037 已定 C；B1/B3 已由 LANG-29 `verified`，不占前置 |

S1–S3 同一批次收口，S4 与实现同批。该变更会改头文件与 ABI，不能放进要求“生成 C 逐字节不变”的架构批，并以 `1.3.0`（破坏性 MINOR）发布，不作为 patch。

## 7 开放问题（D-037 已定方向，余实现细节）

| # | 问题 | 状态 |
| --- | --- | --- |
| 1 | 支持边界：只修导出 `.h.ct` 的按值字段，还是所有生成头？ | **已定（D-037）**：所有导出类型按 C 分类；`Vec` / `Map` / `MapEntry` / `Option` / `Result` / 用户泛型 struct 同一规则。 |
| 2 | 定义归属：多个导出头使用同一实例时，唯一 owner 是谁。 | **已定（D-037）**：能给出完整布局的属主单元；层头无法给出完整布局时只能 tag。 |
| 3 | 递归与闭合：`Foo { Vec<Foo> }`、互递归、闭包深度上限的判定与诊断文本。 | 实现细节，仍开放。 |
| 4 | ABI 声明：实例布局是否属于公开 ABI。 | **已定（D-037）**：完整布局类进公开 ABI；不透明类不在公开面。 |
| 5 | 胶体语义：实例可见性变化后，各单元 Drop/retain/release 胶体由谁发、是否仍允许空胶体。 | 实现细节，仍开放。 |
| 6 | 诊断契约：LANG-50 的临时诊断在哪些形态下转为正例、哪些永久保留为负例。 | **已定（D-037）**：按值使用完整布局不可见 → 永久负例；完整布局形态转正例。 |
| 7 | 测试矩阵与门禁：正负例、golden/seed 更新范围、`.abi.h` 断言、ASan/UBSan 用例。 | 实现细节，仍开放。 |
| 8 | 与既有卡的依赖：LANG-29 B1/B3、LANG-36 owning 聚合体路径、LANG-28 历史依据。 | **已定**：LANG-29 已 `verified`；LANG-36 路径复用；LANG-28 仅历史依据。 |
