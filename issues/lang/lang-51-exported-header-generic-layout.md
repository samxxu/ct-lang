# LANG-51 · 导出 `.h.ct` 的 ABI 方向 C 落地（完整布局 / 不透明）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（EmitHeader / EmitDecl / LModulePlan / Symbols）+ lib/core/Vec.h.ct + language-spec |
| 定性 | **bug（语言特性欠账，不是新特性）**：头文件把泛型实例用于按值字段，却只在 `.c` 里给完整定义，生成非法 C；按 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 的 **C 规则**落地（完整布局或只有 tag） |
| 严重度 | **High（P1：导出接口不可用，且 `ct check` 不报错，落到 cc 才失败）** |
| 锚点 | `2026-12-02` 所有者裁定“是语言特性的欠账，是 bug，需要完整的修复”；外部复现 `ct v1.2.2` |
| 状态 | **verified** |
| 窗口 | **1.3.0**（破坏性 MINOR，**非 patch**；受 `blocked-by` 约束，LANG-50 未合入则不得开工） |
| blocked-by | [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md) 诊断先行（唯一阻塞项）。B1/B3 已由 [LANG-29](lang-29-adt-match-complete.md) 交付并 `verified`（2026-11-24），不再是阻塞项；[LANG-28](lang-28-json-tree-b.md) 仅作历史依据。ABI 方向已由 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 定为 **C** |
| 负责人 | DEV（EmitHeader/EmitDecl/LModulePlan/分类器）；ARCH（D-037 / §4.51 / §4.11.2 口径）；VERIFY（布局/胶体/ASan）；REV（golden/ABI） |
| 依据 | `pub struct Holder { Vec<String> v; } use Drop;` 生成头只有 `struct Vec_String;`，完整定义在 `x.c` 的 `#include "x.h"` 之后；消费方 cc 报 `field has incomplete type 'struct Vec_String'` |
| 关联 | [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md)（ABI 方向 C）、[battle/abi-direction-1](../../battle/abi-direction-1/question.md)、[LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)、[LANG-29](lang-29-adt-match-complete.md)（B1/B3 已交付，复用其机制）、[LANG-28](lang-28-json-tree-b.md)（历史依据：树存储结论维持 A）、[LANG-36](lang-36-owning-aggregate-container-elements.md)、§4.51、§4.11.2 |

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
2. 发射器按“首次提及”发实例布局（[Emitter.h.ct:615-619](../../selfhost/ct-ast/emit/Emitter.h.ct#L615-L619)）；导出头的类型 pass 只发结构体字段类型，不触发实例定义，首次提及实际发生在 `.c`。
3. 头文件只按 `LModulePlan` 的 `LPS_STRUCTFWD` 行发前向声明（[EmitHeader.h.ct:179-196](../../selfhost/ct-ast/emit/EmitHeader.h.ct#L179-L196)），前向声明不足以支撑按值字段。
4. `inst_visible_in_unit` / `host_hidden` 把“看不到实例定义”的单元胶体退化为空（[EmitDecl.h.ct:981-1040](../../selfhost/ct-ast/emit/EmitDecl.h.ct#L981-L1040)），所以即使补头文件，也要同步修可见性判定。

## 2.1 状态纠正（2026-12-02）

原 `blocked-by` 写“LANG-28 的 B1 实例壳预发射 + B3 ADT glue”，该阻塞已失效：

- [LANG-29](lang-29-adt-match-complete.md) 于 2026-11-24 交付 B1/B3，状态 `verified`（复核：l29b1 13/0、l29b3 14/0，`check-all` 9 门绿）；
- LANG-28 在 §1 与 §后续 明确“B1/B2/B3/B4/B5 的语言面由 LANG-29 承接”，其 `rejected` 只针对“把 JSON 树存储切到 B”；
- 因此本卡唯一前置为 [LANG-50](lang-50-exported-header-incomplete-instance-diagnostic.md)（诊断先行）。

> 范围说明：LANG-29 的 B1 是**单元内** ADT 之前的实例壳预发射；本卡需要的是**导出头内**的按值实例布局与跨单元 owner，两者不是同一实现面。B1/B3 就位只表示机制可复用，不表示本卡已完成。

规范已登记相邻限制：[§4.51](../../docs/language-spec.md#451-泛型-struct固有方法与内置容器phase-29) 说 `Option<X>`/`Result<X>` 在实参为消费方 struct 时“层头文件字段不完整，只留前向声明”。该口径已由 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 修正：头里只有「完整布局」或「只有 tag」两种形态，不存在字段不全的第三种。本卡按 C 规则落地，不再以“完整布局”为唯一目标。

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
- 复用 `inst_emit_one` / `inst_layout_closure` / `inst_visible_in_unit`（[EmitDecl.h.ct:1781](../../selfhost/ct-ast/emit/EmitDecl.h.ct#L1781)、[:1839](../../selfhost/ct-ast/emit/EmitDecl.h.ct#L1839)、[:1867](../../selfhost/ct-ast/emit/EmitDecl.h.ct#L1867)）。

### S3 不透明类的头形态与双视图删除

- 混合可见性类型：头只发 `struct X;`（tag）与返回 `X *` / 接收 `X *` 的 API；按值使用在 Ct 阶段硬错。
- 删除 `#ifdef CT_UNIT_PRIVATE`：公开头与实现视图必须同尺寸；同一 tag 不得出现两种字段集合。
- 唯一 owner：完整布局实例由**能给出完整布局的属主单元**发布；层头无法给完整布局时只能 tag，不得放字段不全的定义。
- `inst_visible_in_unit` 认“头内实例”为可见；`host_hidden` 不再把可见实例的 Drop/retain/release 胶体退化为空。
- ABI 与版本：完整布局类型进公开 ABI；不透明类型布局不在公开面。C 是破坏性变更，随 `1.3.0` 发布。

### S4 规范、ABI 与 golden

- 规范已由 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 改写：§4.11.2（完整布局 / 不透明两种形态、所属单元内同禁）与 §4.51（实例 owner、`Option`/`Result` 层头只能 tag）。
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

## 8 DEV 处置（分支 `issue/lang51`；未 push / 未改版本 / 未打 tag）

> 实现基线 `d4e7b5990`（v1.2.6，`CTC_VERSION` 仍 1.2.6）。S1–S4 同批落地，按
> D-037 的 C 规则；每个 stage 都有独立红/绿证据（见 §8.2、§8.3）。

### 8.1 实现

| stage | 内容 | 落点 |
| --- | --- | --- |
| S1 | 可见性分类器：混用 `pub` / 非 `pub` → 不透明；全 `pub` 与全私有（`Box`/`Option`/`String` 形态）→ 完整布局；声明处静态判定，定义/消费/单单元一致 | `Symbols::ct_struct_mixed_vis`；`ParseSupport::opaque_value_check` 在局部/全局/字段/参数/返回/`sizeof` 处硬错 |
| S2 | 完整布局实例的头内发射：唯一属主头（非内建 plain/ADT 实参单元 → 按值 String 单元 → 内建实参单元 → 模板单元）；`MapEntry` 先于 `Map`、内层先于外层；布局/胶体/方法只在属主单元落一份，原型由属主头发布、外部链接 | `Module::assign_layout_owners` / `ct_plan_hdr_insts` / `ct_shell_plan_add_glue`；`Emitter` 的 `inst_visible_in_unit` / `emit_struct_insts` |
| S3 | 不透明类头只有 tag + 指针 API；`.c` 唯一完整布局；删除 `#ifdef CT_UNIT_PRIVATE`；胶体可见性随属主头可达性（不再退化为空） | `EmitShell::write_unit_header_body` / `emit_unit_body`；`EmitDecl::em_decl_struct` |
| S4 | 规范 §4.11.2 / §4.51 按实现定稿；`--emit-model` 不变（声明模型仍列字段）；`.abi.h` 仍只有函数声明与 tag 前向 | `docs/language-spec.md`；`docs/history/p88_metrics.md` 复测 |

固定诊断（Ct 阶段，非零退出，不落 `cc`）：

- 不透明类型按值：`opaque type '<tag>' cannot be used by value; use a pointer (D-037)`
  （局部/全局/字段/参数/返回/数组/`sizeof`，含定义单元）。
- 递归/不可闭合元素：`exported field '<field>' uses generic instance '<inst>' that is recursive by value; store a pointer instead (D-037)`
  （`Foo { Vec<Foo> }`、互递归）。
- 仍无法在单一头部闭合的形态保留 LANG-50 的
  `exported field '<field>' uses generic instance '<inst>' whose layout is not available in this header; use a pointer field (D-037)`。

关键边界：

- 属主规则避开 `Vec.h` 承载 `String` 按值布局（`String_.h -> Vec.h -> String_ 定义`
  的包含方向会先看到不完整 `String`）：`Map<String, User *>` 归 `String_` 单元，
  `Map<String, User>` 归 `User` 的单元，`Vec<String>` 归 `String_` 单元。
- 接口元素（`Vec<Show>`）保留 Phase-33 的消费方静态副本：`Show_iface` 由消费方生成，
  没有可发布的头。
- plain `.ct` 里的 ADT / 模板（`Foo{Vec<Foo>}`、`Opt<T>`）不进入属主头，保留旧的
  按命名单元发射。
- 只被死内建单元实例化的实例（`Vec<U16String>`）不发射；类型只用的层依赖
  （`Vec<String>`、`Map<String,User>` 的 `Str`）在计划前对补 live。
- `--lib` 保持“发射全部已加载层单元”的历史形状；实例方法随属主变为归档的全局符号
  （`p39 r5` 内部面更新），`.abi.h` 公开声明不变。

### 8.2 红证

`baseline: d4e7b5990`，ct-ast 由冻结 seed 构建，未用当前产物复跑：

```console
$ sh test/ast/lang51_export_layout.sh .temp/dev/ct-ast
FAIL lang51: lang51_vec_string: Vec<String> did not build
  ./lib/x.h.ct:4:17: error: exported field 'v' uses generic instance 'Vec_String' whose layout is not available in this header; use a pointer field (D-037)
...（四个 LANG-50 形态 + MapEntry/Option/嵌套）
FAIL lang51: lang51_opaque: header still defines the layout
FAIL lang51: lang51_opaque: private field leaked into the public header
FAIL lang51: lang51_opaque: the unit .c lacks the full layout
FAIL lang51: lang51_opaque_field: by-value use accepted
FAIL lang51: lang51_opaque_param: by-value use accepted
FAIL lang51: lang51_opaque_local: by-value use accepted
FAIL lang51: lang51_opaque_sizeof: by-value use accepted
FAIL lang51: lang51_opaque_consumer: sizeof accepted
FAIL lang51: lang51_recursive: fixed diagnostic
  ./lib/x.h.ct:3:14: error: exported field 'v' uses generic instance 'Vec_lib__Foo' whose layout is not available in this header; use a pointer field (D-037)
FAIL lang51: lang51_abi: --lib failed
FAIL lang51: lang51_drop: build failed
lang51: 2 passed, 20 failure(s)
$ echo $?
1

$ sh test/ast/lang50_export_layout.sh .temp/dev/ct-ast
lang50: 5 failure(s)        # 五个旧负例转正后失败
$ echo $?
1

$ sh test/ast/p73_export.sh .temp/dev/ct-ast
FAIL p73/export: the dual view survived in the header
FAIL p73/export: the public header still carries a layout
FAIL p73/export: a field leaked into the public header
FAIL p73/export: the unit .c lacks the full layout
FAIL p73/export: by-value use of the opaque type was accepted
FAIL p73/export: sizeof(Conn) built
$ echo $?
1
```

红证提交：`d33239715 test(ast): LANG-51 红（导出头完整布局 / 不透明分类）`。

### 8.3 绿证（最终树，ct-ast 由新 seed 构建）

```console
$ sh test/ast/lang51_export_layout.sh .temp/dev/seedbin
...
lang51: 25 passed, 0 failure(s)
$ sh test/ast/lang50_export_layout.sh .temp/dev/seedbin
lang50: 0 failure(s)
$ sh test/ast/p73_export.sh .temp/dev/seedbin
OK p73/export (opaque tag + pointer surface, Ct by-value refusal)
$ bash test/ast/p46_map.sh .temp/dev/seedbin
p46/map-user-struct: 0 failure(s)
$ bash test/modules/p39_lib/r3_probe.sh .temp/dev/seedbin
p39_r3: OK
$ bash test/modules/p39_lib/r5_probe.sh .temp/dev/seedbin
p39_r5: OK
$ bash selfhost/check-ast.sh
== summary: 1836 passed, 0 failed, 6 skipped ==
$ bash selfhost/check-seed.sh
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

`lang51` 的 25 项覆盖：四个 LANG-50 形态 + `MapEntry` + `Option<User>` +
`Vec<Vec<User>>` 的端到端构建/运行与头内布局；`MapEntry` 先于 `Map`；两个头共用
`Vec<User>` 时只有一个属主头；不透明类的 tag/无布局/无字段泄漏/`.c` 全量；字段、
参数、定义单元局部、`sizeof`、消费方 `sizeof` 五个按值负例；`Foo{Vec<Foo>}` 固定
诊断且无 `cc`；`.abi.h` 只有 tag 前向且 `-Werror` 可编译；`use Drop` 全字段删除
路径 ASan 干净（本机 clang 不支持 LeakSanitizer，未设 `detect_leaks`）。

### 8.4 门禁

| 门禁 | 结果 |
| --- | --- |
| `check-all` | `check-all: OK (9 hard gates green)`（`CT_C_BOUNDARY=allow`，gate 12 在本机需要） |
| `check-ast` | `1836 passed, 0 failed, 6 skipped`；含 `lang51: 25 passed, 0 failure(s)`、`lang50: 0 failure(s)`、`p33/p31/p39/p46` 更新项 |
| `check-warnings` | `710 ok, 0 failed` |
| `check-semantics` | `OK (24 assertions)` |
| `check-goldens-ast` | `25/25`；`check-emit-goldens: 4/4`；`archive-manifest: OK (46 files)` |
| `check-seed`（两轮） | `OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| `check-docs` | `OK (4835 relative links in 553 files, …, v1.2.6, 9 hard gates, …)` |
| `g0` / `g1` / `g6` / `g8` | `g0 OK`；`g1 OK (77 cards/77 rows)`；`g6 OK (400 issues)`；`g8 OK (PN-2)` |
| `test/pkg/run.sh` | `165 passed, 0 failed` |
| `test/security/run.sh` | `10 PASS, 0 EXPECTED-FAIL` |
| `check-codegen-quality --soft` | `OK (15 corpus, clang 21.0.0)` |
| 自举 | 两轮 `diff -r` byte-identical；seed 两轮 byte-identical |
| 版本 | 仍 `1.2.6`（`CTC_VERSION` 未动；不 bump `1.3.0`，不 tag） |

### 8.5 提交

| 提交 | 内容 |
| --- | --- |
| `d33239715` | `test(ast): LANG-51 红（导出头完整布局 / 不透明分类）`（父 `d4e7b5990`） |
| `d8e356699` | `fix(selfhost): LANG-51 导出头按 D-037 C 分类并发布完整布局` |
| `725d225e8` | `chore(seed): LANG-51 重钉 bootstrap/MANIFEST`（gen-seed，未手改） |
| 本次 docs 提交 | `docs(spec): LANG-51 §4.11.2/§4.51 定稿、度量复测与处置` |

### 8.6 破坏性迁移清单（随 `1.3.0`，不以 patch 混入）

1. **混合可见性导出类型降为 tag**：`.h.ct` 的 `pub struct` 只要含任一非 `pub`
   字段且不是全私有核心形态，头里不再有字段；消费方改为 `X *` + 指针 API。
2. **按值使用在 Ct 硬错**，定义单元同样：`X v;`、`X a[n]`、`X f(X)`、返回 `X`、
   字段 `X`、`sizeof(X)`（以及含 `X` 按值的泛型实参）都报
   `opaque type '<tag>' cannot be used by value; use a pointer (D-037)`。
   构造改为返回指针（`new`/`Box` 或 shim 分配）；私有字段只能在定义单元经
   `X *` 访问。
3. **`#ifdef CT_UNIT_PRIVATE` 删除**：生成物不再出现该宏；依赖“公开视图只有
   `pub` 字段”的外部工具/头解析器必须改读 tag。
4. **实例布局/方法随唯一属主头/单元落码**：如 `Vec<String>` 的布局/方法进入
   `String_.h`/`String.c`，`Vec<User>` 进入 `User` 的单元；手工 C 集成必须包含
   属主头并链接全部 `ct build` 产物（`ct build` 自动完成），不能只拿单个 `.c`。
5. **实例方法变为属主单元的外部符号**：`nm` 面变大（如 `ct_Vec_U16String_*` 进入
   p39 内部面）；`.abi.h` 公开声明不变，仍只有函数声明与 tag 前向。
6. **递归/不可闭合元素形态新增硬错**：`Foo { Vec<Foo> }`、互递归（按值）改为指针
   或去掉自引用。
7. **层活集补洞**：类型只用的 `Vec<String>` / `Map<String,User>` 会强制
   `String`/`Str`/`Vec` 等层单元进入产物与头包含；产物文件集可能比 v1.2.6 大。
8. **`Foo { Vec<Foo*> }` / 指针字段不变**；`Vec<int>` / `Map<int,int>` /
   `Vec<Foo *>` / `Map<char *, Foo *>` 不回归。

### 8.7 未覆盖 / 观察

- 本机 clang 的 LeakSanitizer 不可用（`detect_leaks` 报 unsupported），ASan/UBSan
  的 use-after-free/UB 覆盖有效，泄漏检查以 `check-warnings`/p27 的 `leaks` 段为准。
- `--lib` 的归档全局面因实例方法外部化而变大；这是 C 规则下单属主的直接结果，
  公开 `.abi.h` 未变。
- `--emit-model` 仍是声明模型（列出字段、`visibility: "unknown"`）；未把 ABI
  形态写进 JSON，因为模型描述声明而非导出面。
- 用户自定义泛型模板 + 两个不同非内建按值实参单元（如 `Pair<A,B>`）仍无法由单一
  头闭合，保留 LANG-50 的按值诊断；需要时改用指针或把两类型放进同一单元。

## 9 REV F1–F5 处置（分支 `issue/lang51fix`，baseline `7cfdb2a3a`）

> 只在本 worktree 改动；未 push、未改版本（`CTC_VERSION` 仍 `1.2.6`）、未 tag；
> 每项先红后绿、独立提交；TMPDIR 独立（`/tmp/dev-lang51fix-tmp`）。

### 9.1 F1 p88 发射 C pin 陈旧

- 现象：合并后 `docs/history/p88_metrics.md` 的 `emitted_after` 仍为 `126228`，
  当前树实为 `126250`。
- 原因：LANG-51 分支的 `126228` 以老主线 `124979` 为基；合并 main 的
  SH-128/SH-129 后老主线先到 `125001`（+22，`Module.c` 6989 -> 7011），
  LANG-51 自身的 `+1249` 不变。用同一 seed 发射 `d8e356699` 树 = `126228`，
  HEAD 树 = `126250`。
- 处置：按当前树回填；之后每次实现提交（F2/F2b/F3/F3b/F3c）复测并同步 pin，
  终值 `126387`（`EmitShell` +103、`EmitExpr` +23、`Expr` +11）。
- 红证（baseline `7cfdb2a3a`）：

  ```console
  $ bash test/ast/p88_metrics.sh .temp/dev/ct-ast-src
  FAIL p88metrics: emitted C is 49169 -> 126250, doc says 49169 -> 126228
  p88metrics: 8 passed, 1 failed
  ```

- 绿证：`p88metrics: 9 passed, 0 failed`（`emitted C 49169 -> 126387`）。

### 9.2 F2 互递归 / 前向引用

- 红证（`03399ac84`，baseline `7cfdb2a3a`）：

  ```console
  FAIL lang51: lang51_mutual: fixed diagnostic
    .ctbuild/Vec.h:34:28: error: unknown type name 'B'
       34 | struct Vec_B ct_Vec_B_from(B * items, int n);
  FAIL lang51: lang51_mutual: the failure reached cc
  lang51: 27 passed, 2 failure(s)
  ```

  非递归前向引用同样只在 cc 失败（`79973bc2d`）：

  ```console
  FAIL lang51: lang51_forward: fixed diagnostic
  FAIL lang51: lang51_forward: the failure reached cc
  ```

- 处置（`4611980ca` / `d037e8fa8`）：
  - `header_elem_struct`：头写出时所有单元已解析，前向元素名按实例声明单元的
    `nsprefix`（`lib_`）补限定再查 struct 行；
  - `header_inst_display`：诊断里的实例名按解析后的元素重编码
    (`Vec` + `struct lib_B` -> `Vec_lib__B`)；
  - `header_elem_cycle` 走解析后的 struct 行，互递归得到固定递归诊断；
  - 非递归前向引用：`header_inst_display` 与实例行名不同即说明实例创建早于
    声明，按 LANG-50 固定文案拒绝，不把裸 `B` 留给 cc。
- 绿证：

  ```console
  ok   lang51_mutual: fixed recursive diagnostic    # Vec_lib__B
  ok   lang51_mutual_fwd: fixed recursive diagnostic
  ok   lang51_forward: fixed layout diagnostic      # Vec_lib__B
  lang51: 36 passed, 0 failure(s)
  ```

### 9.3 F3 macOS `leaks` 3 leaks / 96 B

- 红证（`1df4e7ffb`，baseline `7cfdb2a3a`）：

  ```console
  FAIL lang51: lang51_leak: leaks reported
    Process ...: 3 leaks for 96 total leaked bytes.
    ROOT LEAK: <malloc in ct_Vec_lib__User_push> ... 64 bytes
    ROOT LEAK: <malloc in ct_str_alloc> ... 32 bytes
  ```

- 归属判定：两处都是生成胶体漏放，不是夹具少 release。
  - 32 B：`h.names.push("alpha".to_string())` 的 owning 形参在内建实例方法里
    仍是模板 `T`，`argtemp_formal_owns("T")` 为假，临时量没有承接；
  - 64 B：`h.nested.push(inner)` 的 `inner` 是调用方持有的容器局部，push 的
    元素 glue 是 retain，但 mcall 的通用“转手”清掉了作用域释放。
- 处置：
  - `2c7d0ec8a`（F3）：kind 2 形参按 `ibase` 替换；容器 push/set/put 保留
    调用方句柄（字段接收者回退到节点 `text` 上的 `ibase`）；
  - `3c298ef27`（F3b）：语句根的 argtemp 调用不再绑定未使用结果
    （gate 9 `-Wunused-variable`，299/p50 三个夹具）；
  - `9c69e9c16`（F3c）：`Option.set` / `Result.set_ok/set_err` 是 move，
    不建 owning 实参临时量（否则 `vec_opt_str` 提前释放 payload 段错误）。
- 绿证：`ok lang51_leak: macOS leaks reports no leak`；`lang51: 36 passed`。
  Linux 腿：夹具带 ASan/LSan 分支（`ASAN_OPTIONS=detect_leaks=1`），CI 装
  sanitizer runtime 后执行；本机 Apple clang 的 LSan 不可用，skip 分支如实
  打印，未声称本机跑过 Linux 腿。

### 9.4 F4 英文 §4.11.2 镜像

- `07638bca7`：把中文 §4.11.2 已定稿的「完整布局实例的唯一属主头/顺序/
  属主规则/单次落码」与三条固定诊断补进 `docs/language-spec.en.md`；
  中文仍是 normative，英文仅供参考。
- 绿证：`test/docs/check-docs.py` -> `check-docs: OK (... 679 EN link(s) in
  24 English mirror(s))`。

### 9.5 F5 `.abi.h` 完整布局字段机械断言

- scope 结论：`.abi.h` 按 L39-3 只发布指针面；`--lib` 在 Ct 阶段拒绝按值
  struct 导出，因此 ABI 头不需要、也不允许出现完整布局。F5 的机械断言落在
  两处：
  - 完整布局字段在真正发布的属主头里逐字段精确匹配
    (`struct lib_Holder { struct Vec_lib__User v; }`、
    `struct Vec_lib__User { struct ct_buf * h; }`，空白归一)；
  - ABI 面边界：按值 `Holder h` 的导出函数由 Ct 固定诊断拒绝且不落 cc，
    `.abi.h` 仍只有 tag 前向 + 函数声明。
- 绿证（`03cf6ee99`）：

  ```console
  ok   lang51_abi_fields: lib_Holder.v is 'Vec_lib__User'
  ok   lang51_abi_fields: Vec_lib__User.h is 'ct_buf *'
  ok   lang51_abi_byval: by-value struct export refused in Ct
  ok   lang51_abi_byval: no cc failure
  lang51: 36 passed, 0 failure(s)
  ```

### 9.6 提交（`7cfdb2a3a..HEAD`）

| sha | 内容 |
| --- | --- |
| `686982b37` | F1 p88 pin 126228 -> 126250（合并后复测） |
| `03399ac84` | F2 红（互递归夹具） |
| `4611980ca` | F2 修复（前向元素解析 + 归一化诊断） |
| `1df4e7ffb` | F3 红（宿主泄漏检查） |
| `2c7d0ec8a` | F3 修复（argtemp 形参替换 + 容器保留调用方句柄） |
| `07638bca7` | F4 英文 §4.11.2 镜像 |
| `03cf6ee99` | F5 完整布局字段 / ABI 面断言 |
| `79973bc2d` | F2b 红（非递归前向引用） |
| `d037e8fa8` | F2b 修复（Ct 拒绝，不落模板属主） |
| `66e836d1f` / `8b91f8f4d` / `47d632840` | seed 重钉（gen-seed，未手改） |
| `d0149ec73` / `1d822d2cd` / `3932853ec` / `09ed598b3` | p88 pin 随实现复测 |
| `3c298ef27` / `9c69e9c16` | F3b / F3c 修复 |

### 9.7 门禁（最终树 `09ed598b3` 后，TMPDIR `/tmp/dev-lang51fix-tmp`）

| 门禁 | 结果 |
| --- | --- |
| `check-all` | `check-all: OK (9 hard gates green)`（G0/G8 前置也绿） |
| gate 1 L0 | `test/run: 4 passed, 0 failed` |
| gate 7 pkg | `165 passed, 0 failed` |
| gate 8 check-ast | `1839 passed, 0 failed, 6 skipped`；含 `lang51: 36 passed, 0 failure(s)`、`lang36_s1: 13 passed` |
| gate 9 warnings | `check-warnings: 710 ok, 0 failed` |
| gate 10 semantics | `check-semantics: OK (24 assertions)` |
| gate 11 docs | `check-docs: OK (... v1.2.6, 9 hard gates ...)` |
| gate 12 goldens | `check-goldens-ast: 25/25`；`check-emit-goldens: 4/4`；`archive-manifest: OK (46 files)` |
| gate 13 seed | `check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| gate 14 security | `security probes: 10 PASS, 0 EXPECTED-FAIL` |
| codegen quality | `check-codegen-quality: OK (15 corpus, clang 21.0.0)`（soft） |
| sanitizer | `selfhost/check-sanitizers.sh`：见下方原样输出（ASan/UBSan；本夹具的泄漏腿见 §9.3） |
| 自举 / seed | 自举两轮逐字节、seed 两轮逐字节（均由 gate 8/13 覆盖） |
| 版本 | 仍 `1.2.6`（`CTC_VERSION` 未动；未 bump `1.3.0`，未 tag） |

```console
$ bash selfhost/check-sanitizers.sh
...
check-sanitizers: OK (709 checks, no sanitizer report)
```

ASan/UBSan 覆盖有效；该脚本按设计 `detect_leaks=0`（编译器 arena 长活），
生成程序的泄漏由 §9.3 的 `leaks`/LSan 腿负责。本机 Apple clang 的 LSan
不可用，Linux LSan 腿在 CI 执行，未在本机声称跑过。

## 10 REV P1/P2 处置（分支 `issue/lang51fix2`，baseline `4adc4f344`）

> 只在本 worktree 改动；未 push、未改版本（`CTC_VERSION` 仍 `1.2.6`）、未 tag；
> 先红后绿、独立提交；独立 TMPDIR（`/tmp/dev-lang51fix2-tmp`）。

### 10.1 P1 seed 陈旧（`Module.c` 行号 +1）

- 现象：`check-seed` round 1 报 `Module.c differs from the seed`。
- 根因：main 的 `327189d55` 把 `Module.h.ct` 的 `ct_unit_dead_builtin` 注释
  3 行改成 4 行；`Module.c` 的 `/* …Module.h.ct:NNNN */` 行号注释随之整体
  +1，而上次 seed 重钉 `ec73f58f0` 早于该注释改动。
- 红证（baseline `4adc4f344`）：

  ```console
  $ TMPDIR=/tmp/dev-lang51fix2-tmp bash selfhost/check-seed.sh
  ok   manifest: 95 .c + 97 .h, every digest matches
  ok   cc builds the seed warning-free (95 .c + 97 .h)
  ok   the seed binary runs (ct v1.2.6)
  FAIL round 1: Module.c differs from the seed
      --- bootstrap/ct-ast/Module.c
      +++ .../r1/Module.c
      @@ -417,14 +417,14 @@
       static struct frontend_module_Unit * frontend_module_g_units;
  ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
  ok   negative: a hand-edited seed copy is rejected
  check-seed: FAIL (1 failure(s))
  $ echo $?
  1
  ```

- 处置：`bash selfhost/gen-seed.sh` 重出（冻结 seed 作发射器，未手改）；
  `Module.c` 的 114 行行号注释整体 +1。
- 绿证：

  ```console
  $ TMPDIR=/tmp/dev-lang51fix2-tmp bash selfhost/check-seed.sh
  ok   manifest: 95 .c + 97 .h, every digest matches
  ok   round 1: the seed rebuilds ct-ast byte-identically
  ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
  ok   negative: a hand-edited seed copy is rejected
  check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
  ```

### 10.2 P2 两类前向引用仍落 cc

- 现象：
  - 无 namespace：`pub struct A { Vec<B> b; } use Drop;` 写在 `B` 前，
    cc 报 `must use 'struct' tag to refer to type 'B'`；
  - `namespace lib;`：`pub struct A { Vec<Vec<B>> v; } use Drop;` 写在 `B` 前，
    cc 报 `unknown type name 'B'`。
- 根因：F2b 以「实例名是否与规范名不同」判断前向引用，这两类都看不出来：
  - 无 namespace 时 `Vec_B` 与 B 声明后的编码相同，名字比较无差别；
  - 嵌套时裸 `B` 在内层实例里，外层 ctype 已带 `struct` 前缀，旧逻辑跳过
    含 `<`/`>` 的实参，`Vec_Vec__B` 被当成规范名。
- 处置（`753861b2b`）：新增 `header_inst_forward`，按实参的 C 拼写判定——
  按值实参不带 `struct`/`union`/`enum` 前缀、且能在当前单元/命名空间解析到
  结构行，即为声明前引用，直接给 LANG-50 固定诊断；嵌套实例递归检查。
  `header_inst_display_at` 递归归一嵌套实例名。
- 红证（baseline `4adc4f344`，`a0dc8ca99`）：

  ```console
  $ TMPDIR=/tmp/dev-lang51fix2-tmp sh test/ast/lang51_export_layout.sh <baseline ct-ast>
  FAIL lang51: lang51_forward_plain: fixed diagnostic
    .ctbuild/x.h:31:28: error: must use 'struct' tag to refer to type 'B'
  FAIL lang51: lang51_forward_plain: the failure reached cc
  FAIL lang51: lang51_forward_nested: fixed diagnostic
    .ctbuild/Vec.h:38:28: error: unknown type name 'B'
  FAIL lang51: lang51_forward_nested: the failure reached cc
  lang51: 37 passed, 4 failure(s)
  $ echo $?
  1
  ```

- 绿证（新 seed 构建的 ct-ast）：

  ```console
  ok   lang51_forward_plain: fixed layout diagnostic
  ok   lang51_forward_plain: no cc failure
  ok   lang51_forward_plain_ok: declared-before-use stays complete
  ok   lang51_forward_nested: fixed layout diagnostic
  ok   lang51_forward_nested: no cc failure
  lang51: 41 passed, 0 failure(s)
  ```

- 固定诊断样例：

  ```console
  $ ct build -I . prog.ct -o out/prog
  ./lib/x.h.ct:1:23: error: exported field 'b' uses generic instance 'Vec_B' whose layout is not available in this header; use a pointer field (D-037)
  ./lib/x.h.ct:2:28: error: exported field 'v' uses generic instance 'Vec_Vec__lib____B' whose layout is not available in this header; use a pointer field (D-037)
  $ echo $?
  1
  ```

- 不误伤：`B` 先声明（无 namespace）继续生成 `struct B` 原型；`struct lib_B`
  规范拼写、标量/`String`/`Str` 实参与 include 的 C typedef 不命中；既有
  `lang51_mutual`/`lang51_mutual_fwd` 仍报递归诊断。

### 10.3 提交（`4adc4f344..HEAD`）

| sha | 内容 |
| --- | --- |
| `a0dc8ca99` | `test(ast): LANG-51 P2 红 — 无 namespace / 嵌套前向引用不得落 cc`（父 `4adc4f344`） |
| `753861b2b` | `fix(selfhost): LANG-51 P2 前向引用按类型拼写识别，不再落 cc` |
| `a6d62e456` | `docs(history): LANG-51 P2 后 p88 发射 C pin 126387 -> 126495` |
| `cdc220c60` | `chore(seed): LANG-51 REV P1/P2 重钉 bootstrap/MANIFEST`（gen-seed，未手改） |
| 本次 docs 提交 | `docs(issues): LANG-51 REV P1/P2 处置与门禁` |

### 10.4 门禁（最终树，TMPDIR `/tmp/dev-lang51fix2-tmp`）

| 门禁 | 结果 |
| --- | --- |
| `check-all` | `check-all: OK (9 hard gates green)`（G0/G8 前置也绿） |
| gate 1 L0 | `test/run: 4 passed, 0 failed` |
| gate 7 pkg | `== summary: 165 passed, 0 failed ==` |
| gate 8 check-ast | `== summary: 1839 passed, 0 failed, 6 skipped ==`；`lang51: 41 passed, 0 failure(s)`、`lang50: 0 failure(s)`；`self-compile (fixpoint: 2 rounds byte-identical)`；`p88/metrics` ok |
| gate 9 warnings | `check-warnings: 710 ok, 0 failed` |
| gate 10 semantics | `check-semantics: OK (24 assertions)` |
| gate 11 docs | `check-docs: OK (... v1.2.6, 9 hard gates ...)` |
| gate 12 goldens | `check-goldens-ast: 25/25`；`check-emit-goldens: 4/4`；`archive-manifest: OK (46 files)` |
| gate 13 seed | `check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| gate 14 security | `security probes: 10 PASS, 0 EXPECTED-FAIL` |
| p88 metrics | `emitted C 49169 -> 126495`（pin 已更新，`p88metrics: 9 passed, 0 failed`） |
| sanitizer | `check-sanitizers: OK (709 checks, no sanitizer report)` |
| `g0` / `g1` / `g6` / `g8` | `g0: OK (block 1.18.0, session-map present)`；`g1: OK (77 cards/77 rows)`；`g6: OK (405 issues)`；`g8: OK (PN-2 version coherence; 9 legacy offsets)` |
| 版本 | 仍 `1.2.6`（`CTC_VERSION` 未动；未 bump `1.3.0`，未 tag） |

### 10.5 边界

- 指针实参的声明前引用（`Vec<B *>` 写在 `B` 前）仍只在 cc 失败；不属本次
  REV P2 的两个按值形态，本次未改，留作后续观察。
- 红证由 baseline `4adc4f344` 的冻结 seed 构建的 ct-ast 产生，未用工作树
  当前产物复跑。
- 生成头在失败路径可能留下 `.ctbuild/Vec.h` 等层头，但不产生可消费的
  `.h`/`.c` 组合；`ct build` 在 cc 前非零退出。

## 11 收口（VERIFIED，2026-12-04）

> **版本仍 `1.2.6`**：`CTC_VERSION` 未动，**未 bump `1.3.0`、未打 tag**。
> 本卡按 `verified` 关闭的是「实现 + REV 复核」，不是发布；`1.3.0` 的版本 bump
> 与 annotated tag 由所有者在收口时手工执行。

### 11.1 REV 报告与处置链

| 阶段 | 报告 | 对应处置 |
| --- | --- | --- |
| 初次复核（提出 F1–F5） | [2026-12-04-lang51-rev.md](../../docs/reviews/2026-12-04-lang51-rev.md) | 本卡 §9.1–§9.6（F1 p88 pin / F2 互递归与前向 / F3 leak / F4 英文镜像 / F5 ABI 字段） |
| F1–F5 修复复核（提出 P1/P2） | [2026-12-04-lang51-fix-rev.md](../../docs/reviews/2026-12-04-lang51-fix-rev.md) | 本卡 §10.1–§10.4（P1 seed 重钉 / P2 无 namespace 与嵌套前向） |

- 初次 REV：S1–S3 功能面通过；F1–F5 五项按上表处置后复核，F1/F3/F4/F5 通过，
  F2 为「有条件通过」，并发现 P1（seed 陈旧、gate 13 红）与 P2（两处前向仍落 `cc`）。
- P1/P2 处置：`cdc220c60` 重钉 seed；`753861b2b` 按类型拼写识别前向；红证
  `a0dc8ca99`（`lang51: 37 passed, 4 failure(s)`），绿证 `lang51: 41 passed, 0 failure(s)`。
- 收口结论：**F1–F5 与 P1/P2 全部关闭**；`check-all`、`check-ast`、`check-seed`、
  `p88metrics`、`l50`/`p73`/`p46` 均绿（§9.7、§10.4）。

### 11.2 收口复核（本 worktree，独立复跑）

编译器由冻结 seed 构建（`sh selfhost/seed-ct.sh build .temp/prep13/ct-ast`，
`ct-ast v1.2.6`），未用工作树当前产物：

```console
$ sh test/ast/lang51_export_layout.sh .temp/prep13/ct-ast
lang51: 41 passed, 0 failure(s)          # exit 0；含 mutual/forward_plain/forward_nested 固定诊断、ABI 字段与 leaks 0
$ sh test/ast/lang50_export_layout.sh .temp/prep13/ct-ast
lang50: 0 failure(s)                     # exit 0
$ sh test/ast/p73_export.sh $PWD/.temp/prep13/ct-ast
OK p73/export (opaque tag + pointer surface, Ct by-value refusal)
$ sh test/ast/p46_map.sh $PWD/.temp/prep13/ct-ast
p46/map-user-struct: 0 failure(s)
```

门禁（见 §9.7 / §10.4）与 `check-seed` 由本 worktree 复跑；`check-docs`、`g0`/`g1`/`g6`/`g8`/`g9`
由本轮 prep13 收口记录复跑。复核环境仍为 macOS / arm64 / Apple clang 21.0.0。

### 11.3 破坏性迁移清单（保留，随 `1.3.0`）

[§8.6](#86-破坏性迁移清单随-130不以-patch-混入) 仍是 `1.3.0` 的迁移清单，**不因本卡
`verified` 而删除或降级**；收口后原文继续有效。八项摘要（细节与命令以 §8.6 为准）：

1. 混合可见性导出类型降为 tag，消费方改用 `X *` + 指针 API；
2. 按值使用在 Ct 硬错（局部/全局/字段/参数/返回/数组/`sizeof`，含定义单元）；
3. 删除 `#ifdef CT_UNIT_PRIVATE`，公开头与实现视图同尺寸；
4. 实例布局/方法与唯一属主头/单元同落码，手工 C 集成须包含属主头并链接全部产物；
5. 实例方法变为属主单元外部符号，`nm` 面变大，`.abi.h` 公开声明不变；
6. `Foo { Vec<Foo> }` / 互递归等按值不可闭合形态给固定诊断，不再落 `cc`；
7. 层活集补洞：类型只用的层单元进入产物与头包含，文件集可能大于 v1.2.6；
8. `Vec<int>` / `Map<int,int>` / `Vec<Foo *>` / `Map<char *, Foo *>` 不回归。

### 11.4 指针与前向边界（保留，不声称已修）

> 2026-12-06：本段第 1 条「指针实参的声明前引用」已由 [§12](#12-已知边界关闭指针实参前向引用分支-issuelang51pbaseline-7a24ded1f)
> 关闭；以下保留 2026-12-04 收口时点的记录。

- **指针实参的声明前引用**（`Vec<B *>` 写在 `B` 前）仍只在 `cc` 失败；它不属于
  REV P2 的两个按值形态，本轮未改（§10.5）。若消费方需要，另立条目，不在本卡内
  冒充已修。
- 用户自定义泛型 + 两个不同非内建按值实参（如 `Pair<A,B>`）仍无法由单一头闭合，
  保留 LANG-50 的按值诊断，消费方应改用指针（§8.7）。
- Linux 的 ASan/LSan 腿未在本机执行（Apple clang 无 LSan）；macOS `leaks` 为 0/0，
  CI 的 Linux LSan 结果按 CI 记录，不把 macOS 的 0/0 当作 Linux 已过。

### 11.5 结论

LANG-51 的 S1–S4、REV F1–F5 与 P1/P2 修复均在仓库内落地，夹具与门禁复核通过，
状态置 **`verified`**；版本仍 `1.2.6`，`1.3.0` 仅处于「仓库内已准备」状态，
**未 bump、未 tag**，其发布动作由所有者手工执行。


## 12 已知边界关闭：指针实参前向引用（分支 `issue/lang51p`，baseline `7a24ded1f`）

> 只在本 worktree 改动；未 push、未改版本（`CTC_VERSION` 仍 `1.3.1`）、未 tag；
> 先红后绿、独立提交；独立 TMPDIR（`/tmp/dev-lang51p-tmp`）。本段是 DEV 处置，
> **不改 `status` 字段**（仍 `verified`），也不改 ABI。

### 12.1 边界

§10.5 / §11.4 第 1 条：`Vec<B *>` 写在 `struct B` 之前时只在 `cc` 失败
（`unknown type name 'B'`）。按 [D-037](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-037.md) 的 C 规则，
**指针实参不需要元素的完整布局**：实例布局只经由指针存储元素，头里只需
`struct B;` tag，元素定义可以在头/单元后面再出现。该形态不得按 LANG-50 的
「完整布局不可见」拒绝。

### 12.2 实现

- `build/Module.h.ct`：`module_assign_layout_owners` 之前新增
  `module_tag_forward_ptrs`，在全部单元解析后把实例 C 实参里的裸前向拼写
  （`B *`）重写为解析后的 tag 拼写（`struct lib_B *`）；同步实例 struct 字段
  （`MapEntry.value`）与泛型 ADT 实例字段。
- `ct_forward_struct_row`：先精确名，再按唯一 namespace 拼接解析（不按使用点
  分别判定）；`ct_forward_ptr_tag` 只改「裸标识符 + `*`」，tagged / 数组 /
  函数指针 / 按值拼写原样保留，union / enum 不误加 `struct`。
- 实例名与 `carg` 是身份，不重写；头里 `struct lib_B;` tag 仍由既有前向行在
  实例行之前发出，`B` 允许稍后声明。
- 不新增 LModulePlan 行；不改 ABI / `.abi.h`；`bootstrap` 由 `gen-seed.sh`
  重出（未手改）。

### 12.3 红证（baseline `7a24ded1f`，冻结 seed 构建的 ct-ast）

```console
$ TMPDIR=/tmp/dev-lang51p-tmp sh test/ast/lang51_export_layout.sh .temp/ct-ast-base
FAIL lang51: lang51_ptr_forward: Vec<B *> did not build
  lib/core/Vec.h.ct:15:35: error: unknown type name 'B'
  static void Vec_B_p__elem_release(B * *e);
FAIL lang51: lang51_map_ptr_forward: Map<String, B *> did not build
  .ctbuild/String_.h:39:5: error: unknown type name 'B'
  B* value;
FAIL lang51: lang51_ptr_shared_tag: build failed
  lib/core/Vec.h.ct:18:35: error: unknown type name 'B'
lang51: 43 passed, 3 failure(s)
$ echo $?
1
```

红证提交 `87671e0b6`（父 `7a24ded1f`），只含夹具与断言：三个正例覆盖
`Vec<B *>`、`Map<String,B *>`、`Vec<Vec<B *> *>`；两导出头共用 tag；
断言头内 `struct lib_B;` 先于实例布局、生成 C 用 `struct lib_B *`，
且指针形态不得报 LANG-50 诊断。

### 12.4 绿证（新 seed 构建的 ct-ast）

```console
$ sh test/ast/lang51_export_layout.sh .temp/ct-ast-seed
lang51: 49 passed, 0 failure(s)          # exit 0
$ sh test/ast/lang50_export_layout.sh .temp/ct-ast-seed
lang50: 0 failure(s)
$ sh test/ast/p73_export.sh $PWD/.temp/ct-ast-seed
OK p73/export (opaque tag + pointer surface, Ct by-value refusal)
$ bash test/ast/p46_map.sh .temp/ct-ast-seed
p46/map-user-struct: 0 failure(s)
$ bash test/modules/p39_lib/r3_probe.sh .temp/ct-ast-seed
p39_r3: OK
$ bash test/modules/p39_lib/r5_probe.sh .temp/ct-ast-seed
p39_r5: OK
```

负例不回归：`Vec<B>` 按值前向仍报 LANG-50 固定诊断（`lang51_forward` /
`lang51_forward_plain` / `lang51_forward_nested`），`Foo { Vec<Foo> }` / 互递归
仍报 D-037 递归诊断，不透明按值仍硬错，均无 `cc` 失败。`Vec<B *>` 的
`ct build --lib` 也通过，`.abi.h` 仍只有 tag 前向与函数声明。

### 12.5 门禁（最终树，TMPDIR `/tmp/dev-lang51p-tmp`）

| 门禁 | 结果 |
| --- | --- |
| `check-all` | `check-all: OK (10 hard gates green)` |
| gate 1 L0 | `test/run: 4 passed, 0 failed` |
| gate 7 pkg | `== summary: 166 passed, 0 failed ==` |
| gate 8 check-ast | `== summary: 1845 passed, 0 failed, 6 skipped ==`；`lang51: 49 passed, 0 failure(s)`、`lang50: 0 failure(s)` |
| gate 9 warnings | `check-warnings: 724 ok, 0 failed` |
| gate 10 semantics | `check-semantics: OK (24 assertions)` |
| gate 11 docs | `check-docs: OK (... v1.3.1, 10 hard gates ...)` |
| gate 12 goldens | `check-goldens-ast: 25/25`（golden 未手改） |
| gate 13 seed | `check-seed: OK (108 .c + 110 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| gate 14 security | `security probes: 10 PASS, 0 EXPECTED-FAIL` |
| p88 metrics | `p88metrics: 9 passed, 0 failed`（emitted C `49115 -> 143263`） |
| sanitizer | `check-sanitizers: OK (711 checks, no sanitizer report)` |
| `g0` / `g1` / `g6` / `g8` | `g0 OK`；`g1 OK (78 cards/79 rows)`；`g6 OK (409 issues)`；`g8 OK (PN-2)` |
| 版本 / ABI | `CTC_VERSION` 仍 `1.3.1`；未 tag；ABI 不变 |

### 12.6 提交

| sha | 内容 |
| --- | --- |
| `87671e0b6` | `test(ast): LANG-51 指针实参前向引用红 — Vec<B *>/Map<String,B *> 仍落 cc`（父 `7a24ded1f`） |
| `535cf7d8f` | `fix(selfhost): LANG-51 指针实参前向引用只需 tag，不再落 cc` |
| `c196d8e92` | `docs(history): LANG-51 指针前向后 p88 发射 C pin 143108 -> 143263` |
| `cab0e6d89` | `chore(seed): LANG-51 指针实参前向引用重钉 bootstrap/MANIFEST`（gen-seed，未手改） |

### 12.7 边界与未覆盖

- 只覆盖「指针实参」的前向引用；按值前向（`Vec<B>`）仍按 LANG-50 固定诊断，
  不因本段转为正例。
- 前向形态的实例名仍是创建时的编码（如 `Vec_B_p`）；同一逻辑类型在声明后
  另写一次可能得到 `Vec_lib__B_p`，两者都是合法 C 且各自只有一个属主布局，
  本轮不做实例合并（不影响 ABI 或消费方使用）。
- `const` 限定的前向指针实参不在本段范围（parser 已拒绝 `const ` 类型实参）。
