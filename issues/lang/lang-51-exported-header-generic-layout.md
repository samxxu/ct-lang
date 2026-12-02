# LANG-51 · 导出 `.h.ct` 的泛型按值字段完整布局支持

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（EmitHeader / EmitDecl / LModulePlan / Symbols）+ lib/core/Vec.h.ct + language-spec |
| 定性 | **bug（语言特性欠账，不是新特性）**：头文件把泛型实例用于按值字段，却只在 `.c` 里给完整定义，生成非法 C |
| 严重度 | **High（P1：导出接口不可用，且 `ct check` 不报错，落到 cc 才失败）** |
| 锚点 | `2026-12-02` 所有者裁定“是语言特性的欠账，是 bug，需要完整的修复”；外部复现 `ct v1.2.2` |
| 状态 | **open** |
| 窗口 | **v1.2.7**（完整布局批；受 `blocked-by` 约束，LANG-50 未合入则不得开工） |
| blocked-by | [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md) 诊断先行（唯一阻塞项）。B1/B3 已由 [LANG-29](lang-29-adt-match-complete.md) 交付并 `verified`（2026-11-24），不再是阻塞项；[LANG-28](lang-28-json-tree-b.md) 仅作历史依据 |
| 负责人 | DEV（EmitHeader/EmitDecl/LModulePlan）；ARCH（§4.51/§4.11.2 口径）；VERIFY（布局/胶体/ASan）；REV（golden/ABI） |
| 依据 | `pub struct Holder { Vec<String> v; } use Drop;` 生成头只有 `struct Vec_String;`，完整定义在 `x.c` 的 `#include "x.h"` 之后；消费方 cc 报 `field has incomplete type 'struct Vec_String'` |
| 关联 | [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)、[LANG-29](lang-29-adt-match-complete.md)（B1/B3 已交付，复用其机制）、[LANG-28](lang-28-json-tree-b.md)（历史依据：树存储结论维持 A）、[LANG-36](lang-36-owning-aggregate-container-elements.md)、§4.51、§4.11.2 |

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

规范已登记相邻限制：[§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 说 `Option<X>`/`Result<X>` 在实参为消费方 struct 时“层头文件字段不完整，只留前向声明”。本卡把这个口径扩展到 `Vec`/`Map`，并给出完整布局，而不是继续保留“头不完整”。

## 3 修复方案（完整修复）

> S0 诊断先行已拆到 [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)，本卡从 S1 开始；LANG-50 未合入前不得开工。

### S1 头内首次提及发射

- 头文件类型 pass 遇到按值实例字段时，在**当前头文件内、该 struct 之前**发实例完整布局，而不是留到 `.c`。
- 复用 `inst_emit_one` / `inst_layout_closure` / `inst_visible_in_unit`（[EmitDecl.h.ct:1781](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L1781)、[:1839](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L1839)、[:1867](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L1867)），新增“头内实例”发射上下文。
- 覆盖 `Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>`、`MapEntry`、嵌套实例（`Vec<Vec<Foo>>`）。

### S2 依赖顺序与闭包

- 顺序固定：元素 struct 定义 → 内层实例 → `MapEntry` → `Map` → 外层实例 → 使用它的导出 struct。
- 闭包深度沿用 `inst_layout_closure` 上限；超限报 Ct 错误，不截断。
- 指针字段只需前向声明，不强制完整布局；按值字段必须完整。

### S3 归属、去重与胶体

- 唯一 owner：实例布局由**定义其实参 struct 的那个头文件**发布；核心类型实参由核心头发布；其他单元通过 Ct `import` 拿到该头，不重复定义。
- 两个导出头都用 `Vec<Foo>` 时，只允许 `Foo` 的属主头发一次；另一头通过 import 依赖它，禁止各自发一份。
- `inst_visible_in_unit` 认“头内实例”为可见；`host_hidden` 不再把可见实例的 Drop/retain/release 胶体退化为空。
- `use Drop`、`pub`/非 `pub` 字段、`CT_UNIT_PRIVATE` 视图按 §4.11.2 现有规则处理；实例布局进头视为公开布局，写入 ABI 说明。

### S4 规范、ABI 与 golden

- 修 §4.51 2615-2616：补充“模板单元不知道实参时，由实参属主头发布实例布局”。
- 修 §4.51 2670-2671：`Option`/`Result` 的“头只前向”改为按新的头内实例规则；若仍保留限制，必须给 Ct 诊断。
- §4.11.2 增一句：实例布局进公开头属于 ABI 面，增删/改序其实参 struct 的 `pub` 字段是破坏性变更。
- 更新 `--emit-model` / golden / `.abi.h` 预期；该变更**不要求生成 C 逐字节不变**。

## 4 验收判据

- 最小复现 `Holder { Vec<String> v; }` 端到端 `ct build` 成功并运行。
- 四个变体全过：`Vec<String>`、`Vec<UserStruct>`、`Map<String,UserStruct>`、`Map<String,UserStruct *>`；`use Drop` 下 ASan 无泄漏/双释放。
- 嵌套实例、两个头共用同一实例、跨单元 import 三种场景无重复定义、无 incomplete type。
- 递归/不可闭合形态（`Foo { Vec<Foo> v; }`）在 Ct 阶段报固定诊断，**不得**出现 cc 错误。
- 唯一 owner、重复 include、公开/私有字段、`use Drop`、ABI 归属五项各有正例与负例；`.abi.h` 断言覆盖实例布局。
- [§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 已随完整支持改写；未改写前不得在文档/卡片声称支持。
- 既有 `Vec<int>`、`Map<int,int>`、`Vec<Foo *>`、`Map<char *, Foo *>` 行为与 golden 不回归。
- `check-ast`、`check-warnings`、`check-semantics`、`check-goldens-ast`、`check-seed`（两轮）、`check-all`、`check-docs` 绿；新增夹具含正例与负例。

## 5 风险

- **ABI 扩大**：实例布局进入公开头，`Vec<T>` 内部字段（如 `ct_buf *h`）成为可见布局；`.abi.h` 哈希与 golden 会变。
- **重复定义**：两个头各发一份会在同一 TU 重定义；必须靠“实参属主头唯一 owner”约束。
- **胶体变化**：可见性从 false 变 true 后，原本空的 Drop 胶体会开始访问字段，retain/release 路径必须重验。
- **依赖排序**：`MapEntry` 与嵌套实例必须先于外层；不能只做“字段前插一行”。
- **不另起机制**：复用 [LANG-29](lang-29-adt-match-complete.md) 已交付的 B1 实例壳预发射与 B3 glue；本卡只扩展“导出头”场景，不重开 LANG-28 的 ADT 边界。

## 6 排期

| 版本 | 内容 | 依赖 |
| --- | --- | --- |
| `v1.2.3` | 字面量绑定批（LANG-48/49）发布 | 已 verified |
| `v1.2.4` | 质量门禁与文档批 | v1.2.3 |
| `v1.2.5` | 架构批（生成 C 逐字节不变） | v1.2.4 baseline |
| `v1.2.6` | 代码生成批 + LANG-50 诊断先行（第一张卡） | v1.2.5 |
| **`v1.2.7`** | **本卡完整布局支持** | LANG-50 + v1.2.6；B1/B3 已由 LANG-29 `verified`，不占前置 |

S1–S3 同一批次收口，S4 与实现同批。该变更会改头文件与 ABI，不能放进要求“生成 C 逐字节不变”的架构批。

## 7 开放问题（提案八条，未决）

1. 支持边界：只修导出 `.h.ct` 的按值字段，还是所有生成头？只 `Vec`/`Map`/`MapEntry`，还是含 `Option`/`Result`/用户泛型 struct？
2. 定义归属：多个导出头使用同一实例时，唯一 owner 是谁；实例头命名、include 顺序、重复 include guard。
3. 递归与闭合：`Foo { Vec<Foo> }`、互递归、实例闭包深度上限的判定与诊断文本。
4. ABI 声明：实例布局是否属于公开 ABI；`pub`/非 `pub` 字段与 `use Drop` 整份布局如何取舍；`.abi.h` 是否包含实例布局。
5. 胶体语义：实例可见性变化后，各单元 Drop/retain/release 胶体由谁发、是否仍允许空胶体。
6. 诊断契约：LANG-50 的临时诊断在哪些形态下转为正例、哪些永久保留为负例。
7. 测试矩阵与门禁：正负例、golden/seed 更新范围、`.abi.h` 断言、ASan/UBSan 用例。
8. 与既有卡的依赖：LANG-29 B1/B3（已交付）、LANG-36 owning 聚合体路径的先后与验收复用；LANG-28 只作历史依据。
