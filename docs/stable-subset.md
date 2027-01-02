# Ct 稳定子集与改动授权

> 中文
>
> **状态**：定稿（2026-11-21 REQ 起草）；**v1.0.0 起生效**，v0.88→v1.0 为过渡期；
> **v1.2.0 起**：v1.2 新增语言面（下标协议、函子、`print`/`println`、默认 strict）进入「已冻结」，
> 此前标「冻结中」且截止已到期的条目按本节末的维护规则转档。
>
> **用途**：回答三个问题——哪些能力已经冻结、哪些还能改、改动要谁批。语言语义以
> [language-spec](language-spec.md) 为准；本文件只定“能不能改、怎么批、什么时候截止”，不重复语法。
>
> **机判断言**：`check-docs` 校验下面的「分档清单」：每行五列、档位合法、授权与版本列非空、
> 三档各至少一条。`已冻结` 条目的改动还必须在提交里引用一份存在的 ADR（评审级检查）。

## 1. 三档定义

| 档位 | 含义 | 典型对象 |
| --- | --- | --- |
| **已冻结** | v1.0.0 起只允许兼容性修复；语义、拼写、生成物形状不再变 | C 核心透传、trait 语义、ABI、lock 格式、诊断格式 |
| **冻结中** | v1.0 前可改；改动必须走 ADR 或 battle，破坏性改动给迁移窗 | String/Str、切片、`ref/out`、ADT、`Box`、容量、`lib/core` |
| **1.0 前可改** | 编译器内部、文档结构、测试基建；REQ 开 issue 即可，不碰语义的不需 ADR | 编译器分层（两层模型）、A 默认值、spec 拆分、tutorial 结构 |

**过渡期规则**：`已冻结` 条目在 v0.88→v1.0 期间**即按冻结对待**；唯一例外必须在「版本/截止」
列显式登记（当前是 LANG-24 与 DOC-87）。没有登记的一律视为已冻结。

## 2. 分档清单

| 能力面 | 档位 | 授权 | 版本/截止 | 依据 |
| --- | --- | --- | --- | --- |
| C 表达式 / 语句 / 类型核心的透传与语义 | 已冻结 | REQ + ADR + REVIEW 签收；破坏性改动需 MAJOR 或 ADR 批准的迁移窗 | v1.0.0 起 | spec §1、§4 |
| `trait` / `impl` / `use` 语义（含默认方法、接口值装箱与派发） | 已冻结 | 同上 | v1.0.0 起 | spec §4.8–§4.12 |
| 生成 C 命名契约（`<Type>_<Trait>_<method>`、`_Drop_drop`、实例符号） | 已冻结 | 同上；改名前必须在 v1.0 前完成或提供别名 | v1.0.0 起；LANG-24 的 `Box_*` 改名须在 v1.0 前完成 | spec §3、§5.1；[LANG-24](../issues/lang/lang-24-box-pascalcase-rename.md) |
| C ABI 静态库（`.h.ct` / `.abi.h` / `lib<base>.a`） | 已冻结 | 同上 | v1.0.0 起 | spec §4.57 |
| `ct.lock` v2 格式与包 store 布局 | 已冻结 | 同上；只允许追加字段 | v1.0.0 起 | spec 不覆包管理；[package-guide](package-guide.md) §8 |
| 诊断人读前缀 `file:line:col: error/warning:` 与 `--diagnostics=json` 必填字段、退出码 0/1 | 已冻结 | 同上；JSON 只允许追加字段 | v1.0.0 起 | spec §9；[LANG-10](../issues/lang/lang-10-machine-readable-diagnostics.md) |
| `ct` CLI 子命令与主要选项名（`compile` / `build` / `check` / `get` / `index verify`） | 已冻结 | 同上；新增选项属兼容改动 | v1.0.0 起 | spec §0、§1；[tutorial §11](tutorial.md)、README §2 |
| 内建容器与结果类型 API（`Vec` / `Map` / `Option` / `Result` 的公开方法名与语义） | 已冻结 | 同上 | v1.0.0 起 | spec §4.51、§4.52.1、§4.56 |
| `foreach` 语义（数组/Vec 绑定只读 `i`；`Map` 只给 `item.key` / `item.value`） | 已冻结 | 同上 | v1.0.0 起 | spec §4.49 |
| 命名契约 §5.1（类型 PascalCase、函数 snake_case；保留名清单封闭） | 已冻结 | 同上；保留名清单只能经 ADR 追加 | v1.0.0 起 | spec §5.1 |
| `String` / `Str` 的布局、存放位置与释放分层 | 已冻结 | REQ + ADR 或 battle；破坏性改动 MINOR + 一个 MINOR 回退 | v1.1.0 起 | spec §4.70；[LANG-22](../issues/lang/lang-22-nonimmortal-view-store-lint.md) |
| 切片 `T[]` 的拼写、位置白名单与边界行为 | 已冻结 | 同上 | v1.1.0 起 | spec §4.69；[SH-108](../issues/selfhost/sh108-p87-dogfood-t-a-fp.md) |
| `ref` / `out` 参数语义与 `out` 定值分析 | 已冻结 | 同上；逃逸契约已写入 spec §4.68（J-4b） | v1.1.0 起 | spec §4.68；D-011 J-4b |
| ADT 与 `match` 的形态（泛型 ADT 自 S6 起支持；or 模式自 S5 起；泛型 C enum 仍不支持）；ADT/变体/负载计数从初始值倍增到形式上限 `CAP_LIMIT`=65536，不再有 64/96/8 语义上限（S1a-0 C3/C4） | 已冻结 | 同上 | v1.1.0 起（泛型 ADT：v1.2.0 起） | spec §4.73、§7 |
| ADT 模式扩展：字面量模式（整数 / 字符）、or 模式、守卫、泛型 ADT 负载（S4 / S5 / S6；字符串字面量与指针负载模式不做） | 已冻结 | REQ + ADR；只允许兼容性修复，新增模式形态须另立 ADR | v1.2.0 起 | spec §4.73；[adt-patterns](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md) |
| 泛型元数（struct / trait 的类型参数个数）：初始 2、倍增到形式上限 `CAP_LIMIT`=65536，不再有“最多两个”语义上限（S1a-0 C3/C4） | 已冻结 | 同上 | v1.1.0 起 | spec §7、§4.51、§4.55 |
| `Box<T>` / `new` 的语义与规范拼写 | 已冻结 | REQ + ADR；`box<T>` 别名已于 v1.1.0 删除（硬错） | v1.1.0 起 | spec §4.71；[D-016](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-016.md)；LANG-24 |
| 用户类型下标协议：`get` / `set` 按方法名 + 参数个数 + 实参静态类型匹配；读写与 `+=` / `++` / `&x[k]` 二值化 | 已冻结 | REQ + ADR；破坏性改动 MINOR + 一个 MINOR 回退 | v1.2.0 起 | spec §4.64；[D-028](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-028.md) |
| 常量键折叠：字面量键 + 非指针用户 struct 值 → `p.x`；字段优先，字段与 `get` 并存报歧义；未命中回退 `get` | 已冻结 | REQ + ADR；只认字面量与读形态，不做运行期映射 | v1.2.0 起 | spec §4.79；[D-031](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md) |
| 接口值下标：trait 方法级 `index`；读 `o[k]` / 写 `o[k] = v`；具体类型仍只走固有 `impl`（D-034 选 (i)） | 已冻结 | REQ + ADR；不新增 vtable 槽、不承诺槽位 ABI、不做运行期映射 | v1.2.0 起 | spec §4.80；[D-034](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-034.md) |
| 函子签名糖 `(A,B) => R`（与 `R (*)(A,B)` 同型，零运行期成本） | 已冻结 | REQ + ADR；语法糖不得引入独立类型 | v1.2.0 起 | spec §4.77；[D-029](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-029.md) |
| `Str.print()` / `Str.println()`（stdout 数据通道，零堆分配；`String` / `char *` 同名同义；`printf(...)` 是格式通道） | 已冻结 | REQ + ADR；`print` / `println` 只写字节、`%` 与内嵌 `\0` 是数据、不接受额外实参；`printf` 的 receiver 是格式串、不自动换行；实参不检查、责任在调用方；不新增全局 `ct_print*` | v1.2.0 起；v1.3.0 拆分 | spec §4.78；[D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md)、[D-030](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-030.md)、[D-036](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-036.md) |
| 内置层宿主映射 `core::CharStr`（`char *` 的 37 个方法；`len` / `length`、`print()` / `println()` / `printf(...)`；与 `Str` / `String` 共用 `ct_str_emit` / `ct_str_*` 基座，无 `CharStr.shim.h`） | 已冻结 | REQ + ADR；宿主仍是 `char *`，不做隐式转换、不加 vtable/ABI；数据通道是 `fputs` / `fprintf`，`printf` 直映射 C `printf` | v1.2.0 起；v1.3.0 拆分 | spec §4.81；[D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md)、[D-036](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-036.md)、[LANG-33](../issues/lang/lang-33-charstr-into-core.md) |
| 模板字面量 `"…{x}…".format()`（返回 owning `String`；数据通道再写出；`{{` / `}}`） | 已冻结 | REQ + ADR；不新增 `%` 源级语法、不做通用 `String` 插值、`{expr}` 扩展须另立 ADR；`print` / `println` / `printf` 不解析花括号 | v1.2.0 起 | spec §4.82；[D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md)、[LANG-32](../issues/lang/lang-32-variadic-methods-and-print-template.md) |
| 方法可变参数 `...`（固有 / 动态 trait 方法；`self` 作锚点；vtable 槽带尾；可变段不检查） | 已冻结 | REQ + ADR；只放宽到方法，不扩到非变参方法；D035-W1 保留到能力稳定 | v1.2.0 起 | spec §4.83；[D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md)、[LANG-32](../issues/lang/lang-32-variadic-methods-and-print-template.md) |
| 字面量接收者按编译期长度物化为 `Str`（`char *` 候选优先；不推广到任意 `char *`） | 已冻结 | REQ + ADR；只限字面量接收者，不做隐式 `char * → Str` 转换 | v1.2.0 起 | spec §4.82；[D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md) |
| `c-boundary` 默认 `strict`（无 `#include` 的普通 `.ct` 不受影响；C 互操作显式 allow） | 已冻结 | REQ + ADR；默认值不得回退，迁移便利例外走 manifest/CLI/shim | v1.2.0 起 | spec §1.2、§4.66；[S9](phases/v1-PH-2/card.md) |
| `MAX_FUNCS` 动态增长（初始 512、倍增、`CAP_LIMIT`=65536 安全阀） | 已冻结 | REQ + ADR；只允许扩大形式上限，不收紧 | v1.2.0 起（S1a-0 已实现动态增长） | spec §7；[提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-max-funcs-growth.md)；[SH-109](../issues/selfhost/sh109-max-funcs-capacity.md) |
| `lib/core` 目录与 `namespace core` 布局 | 已冻结 | REQ + ADR；根拼写兼容窗已关闭 | v1.2.0 起 | spec §4.51.1；[DOC-87](../issues/docs/doc-87-lib-core-rename.md) |
| 泄漏策略 `leaks = warn 或 error` 与 `c-boundary = allow 或 strict` 的键名（S9 起默认 strict，显式 allow 仍可用） | 已冻结 | REQ + ADR；默认值不得回退 | v1.2.0 起 | spec §4.72、§4.66；D-012；S9 |
| `std` 包导入名与单元命名（`std::str::CharStr` 等） | 冻结中 | 包维护者 + 索引记录；std 0.20.0 起无旧名别名（[D-025](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-025.md)） | 已随 PKG-22 发布 | spec §4.51.1、§4.70；[PKG-22](../issues/packages/pkg-22-std-str-charstr-rename.md) |
| UTF-16 类型对 `U16String` / `U16Str`：`core::utf16` 规范名、仅显式工厂、自有 8 字节头、无 `ct_str_*` 基座 | 冻结中 | REQ + ADR 或 battle（涉及所有权/布局必须 ADR） | v1.2.0 起；根拼写与旧别名清理窗口关闭后收敛 | spec §4.70；[lib/core](../lib/core/README.md)；[Phase 80](../battle/phase80-retain-scope-1/verdict.md) |
| 内建 trait（`Drop` / `Handback`）的可见声明显性化 | 已冻结 | REQ + ADR；不得引入 vtable/vptr | v1.2.0 起 | spec §4.56、§4.40；[LANG-23](../issues/lang/lang-23-builtin-trait-declarations.md) |
| 非 immortal `Str` 视图存入容器的 lint（warn 级） | 已冻结 | REQ + ADR；先 warn，不升硬错；v1.1 已实现（compile/build warning，`ct check` error） | v1.2.0 起 | spec §4.70；[LANG-22](../issues/lang/lang-22-nonimmortal-view-store-lint.md) |
| 编译器内部分层：ct-ast 安装入口 + `bootstrap/ct-ast` 冻结 seed（L0/L1/L2 已于 SH-119 退役，仅附录追溯） | 1.0 前可改 | REQ 开 issue；语义不变的不需 ADR | 已收口（SH-119，v1.2.0） | spec §1.1、附录 A；[v1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) §2 |
| A 检查的默认值（`--check-level` 默认 off/warn/error） | 1.0 前可改 | REQ + ADR（产品契约） | **SH-115 起默认 `warn`；v1-PH-1 S3 起默认 `error`**（FP=0 证据 [SH-118](../issues/selfhost/sh118-full-corpus-fp-zero.md)；`off` 保留逃生，单提交可回退） | spec §1、§4.53；[SH-115](../issues/selfhost/sh115-b-plus-strengthening.md)、[v1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) §2.4 |
| spec 结构（是否拆分、目录与锚点） | 1.0 前可改 | REQ 开 issue；结构不动语义 | v1.1 起 | spec §0 目录；[DOC-88](../issues/docs/doc-88-spec-split-decision.md) |
| README / tutorial 的结构与示例 | 1.0 前可改 | REQ 开 issue；事实修正不需 ADR | 持续 | spec 不覆文档结构；[DOC-86](../issues/docs/doc-86-readme-v088-rewrite.md)、[DOC-90](../issues/docs/doc-90-tutorial-string-slice-chapters.md) |
| phase-ID 迁移（旧编号 → `v1-PH-*`） | 1.0 前可改 | REQ 开 issue；历史记录不改写 | v1.0 发布前 | spec 不覆治理面；[DOC-83](../issues/docs/doc-83-phase-id-migration-decision.md) |
| J-6 证据台账与 goldens 静态化 | 1.0 前可改 | REQ 定验收，DEV 实施；不改语言语义 | `v1-PH-0` 前 | spec 不覆治理面；[SH-104](../issues/selfhost/sh104-j6-evidence-ledger.md)、[SH-105](../issues/selfhost/sh105-goldens-static-freeze.md) |
| 文档门禁增强（锚点校验等） | 1.0 前可改 | REQ 开 issue；并入 `test/docs/check-docs.py`（19 条不变量，不新增门禁编号） | v1.1 起（现行） | spec §0 目录；[DOC-89](../issues/docs/doc-89-anchor-validation.md) |

## 3. 授权矩阵

| 档位 | 谁批 | 要不要 ADR / battle | 版本后果 |
| --- | --- | --- | --- |
| 已冻结 | REQ + REVIEW 签收 | 必须 ADR；破坏性改动还要显式迁移窗 | 兼容修复 MINOR；破坏 MAJOR（或永不做） |
| 冻结中 | REQ | ADR 或 battle 二选一；涉及所有权/ABI 必须 ADR | 破坏性 MINOR + 一个 MINOR 回退；迁移说明入库 |
| 1.0 前可改 | REQ | 不碰语义的不需；碰语义按“冻结中” | 文档/内部改动不 bump；语义改动按冻结中 |

**判定优先级**：一条改动同时命中多档时，取**更严**的档位。不确定时默认按 `已冻结` 处理，
再由 REQ 裁定是否降档。

**C 互操作逐项**（指针、`const`/`volatile`、数组衰减、struct 布局、enum、bit-field、
函数指针、变参、`setjmp`/`longjmp`、`restrict`、宏、attribute/中断、内联汇编、C++）的
“透传 / strict 禁区 / shim”判定见 [C Interop Semantics Matrix](c-interop-semantics-matrix.md)。
该附录只索引权威节与证据，**不改本表的档位**；C shim 的作者义务见
[C Shim 契约](c-shim-contract.md)。

## 4. 当前待决与过渡登记

| 事项 | 为什么必须在 v1.0 前定 | 跟踪 |
| --- | --- | --- |
| `box` → `Box` 规范拼写、`box_*` → `Box_*` 生成符号 | 生成 C 命名契约 v1.0 起冻结；之后再改只能加别名 | [LANG-24](../issues/lang/lang-24-box-pascalcase-rename.md) |
| `lib/std` → `lib/core` 目录（Stage 1，迁移已落地）+ `namespace core` / `core::*`（Stage 2，已落地；C 符号兼容窗内保持根拼写） | 目录与加载键属于构建契约；命名空间是生成物可见变更 | [DOC-87](../issues/docs/doc-87-lib-core-rename.md) |
| v1.0 冻结时点 | 所有 `冻结中` 条目必须在此之前收敛或转入 `已冻结` | [v1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) §1.5 |

## 5. 变更本清单

1. 移动条目 = 改档位：按“授权矩阵”走；`已冻结` 降档视同破坏性改动。
2. 新增条目：先写档位、授权、版本/截止、依据四列；依据必须是 spec 节号、ADR、issue 或实测。
3. 删条目：不允许静默删除；删除必须在提交说明里写理由，并在 `issues/` 留一条记录。
4. `check-docs` 只校验结构（五列、档位合法、三档齐全）；“冻结项改动必须带 ADR”由评审执行，
   机器只校验被引用的 ADR 文件存在。
