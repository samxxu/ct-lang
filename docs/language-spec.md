# .ct 语言规范

> 中文 · [English](language-spec.en.md)

> **适用版本**：安装入口 **ct-ast**（`selfhost/ct-ast/main.ct`），不在此固定版本号——实际版本以
> `ct -v` 为准。最近一次全文复核是 v0.53.1（2026-11-15），此后正文按 phase 增量修订，
> 未复核段落以 §11 的缺口登记为准。
>
> 本文默认描述**安装入口 ct-ast** 的实际行为。构建只有两层：安装入口
> `selfhost/ct-ast/main.ct` 与冻结 seed `bootstrap/ct-ast/**`（D-022，发版时由 ct-ast 自身
> 重生成），见 §1.1。退役的 L0/L1/L2 三代只作历史追溯，统一收在文末
> [附录 A](#附录-a历史编译器代际已退役仅追溯)；正文不再以其作为当前差异模型。
>
> **读法**：想直接写代码看 §0；语法总览看 §3；展开后的 C 形态看 §4；已知限制看 §6；
> 明确不支持看 §8。凡本文未写明、且探针未覆盖的行为，均属未定义，不应依赖。
>
> **稳定性**：哪些能力已冻结、改动要谁批、截止到哪个版本，见 [stable-subset](stable-subset.md)。

## 目录

> 本目录覆盖全部 H2 与全部 H3；§4.1–§4.50 是 §4 下的 H3 小节。
> `test/docs/check-docs.py` 双向校验：每个 H2/H3 在此恰好一条，每条都能解析。

- [0. 快速开始](#0-快速开始)
- [1. 源文件模型（ct-ast）](#1-源文件模型ct-ast)
- [1.1 编译器代际与 L0/L2 差异（唯一集中处）](#11-编译器代际与-l0l2-差异唯一集中处)
- [1.2 兼容承诺（v1.0 起不再自称 C 超集）](#12-兼容承诺v10-起不再自称-c-超集)
- [2. 词法与书写要求（ct-ast）](#2-词法与书写要求ct-ast)
- [3. 语法总览](#3-语法总览)
- [3.1 表达式（ct-ast）](#31-表达式ct-ast)
- [4. 展开规则](#4-展开规则)
- [4.1 trait → vtable 类型](#41-trait--vtable-类型)
- [4.2 struct + use → 追加 vptr 字段](#42-struct--use--追加-vptr-字段)
- [4.3 三形态：struct / methods / impl](#43-三形态struct--methods--impl)
- [4.4 变量声明 → 限定 `struct` + 追加 vptr 指定初始化](#44-变量声明--限定-struct--追加-vptr-指定初始化)
- [4.5 方法调用重写](#45-方法调用重写)
- [4.6 普通函数的签名 → 限定 struct 类型](#46-普通函数的签名--限定-struct-类型)
- [4.7 组合、数组与堆对象（构造语义）](#47-组合数组与堆对象构造语义)
- [4.8 接口多态（trait 作类型）](#48-接口多态trait-作类型)
- [4.9 AutoDrop（Phase 5 新增，仅 Ct 线）](#49-autodropphase-5-新增仅-ct-线)
- [4.9.1 块级 `defer`（Phase 38，仅 ct-ast）](#491-块级-deferphase-38仅-ct-ast)
- [4.10 `map`（Phase 11 新增 + SH-20 扩展，仅 ct-ast）](#410-mapphase-11-新增--sh-20-扩展仅-ct-ast)
- [4.10.1 链式构建器范式：权威定义与两档路径](#4101-链式构建器范式权威定义与两档路径)
- [4.11 跨单元链接：`pub` 全局与 `extern`（ct-ast）](#411-跨单元链接pub-全局与-externct-ast)
- [4.11.1 可见性：`pub` 只作用在顶层声明（ct-ast）](#4111-可见性pub-只作用在顶层声明ct-ast)
- [4.11.2 字段级可见性（LANG-9 / v0-PH-73）](#4112-字段级可见性lang-9--v0-ph-73)
- [4.11.3 链中物化 `expr$name`（v0-PH-76）](#4113-链中物化-exprnamev0-ph-76)
- [4.12 函数指针（ct-ast）](#412-函数指针ct-ast)
- [4.13 `switch` 与 `do-while`（ct-ast）](#413-switch-与-do-whilect-ast)
- [4.14 `enum`、常量表达式与 `offsetof`（ct-ast）](#414-enum常量表达式与-offsetofct-ast)
- [4.15 `union`（ct-ast）](#415-unionct-ast)
- [4.16 `goto` 与标签（ct-ast）](#416-goto-与标签ct-ast)
- [4.17 位域（ct-ast）](#417-位域ct-ast)
- [4.18 匿名成员（ct-ast）](#418-匿名成员ct-ast)
- [4.19 `static` 局部变量（ct-ast）](#419-static-局部变量ct-ast)
- [4.20 复合字面量（ct-ast）](#420-复合字面量ct-ast)
- [4.21 空语句与 `for` 首句的 `static`（ct-ast）](#421-空语句与-for-首句的-staticct-ast)
- [4.22 变参函数（ct-ast）](#422-变参函数ct-ast)
- [4.23 内置类型词与 `inline`（ct-ast）](#423-内置类型词与-inlinect-ast)
- [4.24 浮点字面量（ct-ast）](#424-浮点字面量ct-ast)
- [4.25 `case` 范围标签（ct-ast）](#425-case-范围标签ct-ast)
- [4.26 `_Static_assert`（ct-ast）](#426-_static_assertct-ast)
- [4.27 一条声明多个字段（ct-ast）](#427-一条声明多个字段ct-ast)
- [4.28 数组长度表达式（ct-ast）](#428-数组长度表达式ct-ast)
- [4.29 前缀 `++` / `--`（ct-ast）](#429-前缀-----ct-ast)
- [4.30 初始化器的长度（ct-ast）](#430-初始化器的长度ct-ast)
- [4.31 变参函数指针（ct-ast）](#431-变参函数指针ct-ast)
- [4.32 逗号表达式（ct-ast）](#432-逗号表达式ct-ast)
- [4.33 头文件里的类型名（ct-ast）](#433-头文件里的类型名ct-ast)
- [4.34 表达式里的赋值（ct-ast）](#434-表达式里的赋值ct-ast)
- [4.35 C11 对齐与泛型选择（ct-ast）](#435-c11-对齐与泛型选择ct-ast)
- [4.36 GNU `__attribute__((…))`（ct-ast）](#436-gnu-__attribute__ct-ast)
- [4.37 整数字面量后缀与其余 C 拼写（ct-ast）](#437-整数字面量后缀与其余-c-拼写ct-ast)
- [4.38 头文件里的写法顺序（ct-ast）](#438-头文件里的写法顺序ct-ast)
- [4.39 trait 默认方法（第三十六批，仅 ct-ast）](#439-trait-默认方法第三十六批仅-ct-ast)
- [4.40 `borrow` 与 `Handback`（Phase 5 续，仅 ct-ast）](#440-borrow-与-handbackphase-5-续仅-ct-ast)
- [4.41 raw 透传（`#ct-raw`，Phase 17.3，仅 ct-ast）](#441-raw-透传ct-rawphase-173仅-ct-ast)
- [4.42 类型别名 `type`（Phase 20，仅 ct-ast）](#442-类型别名-typephase-20仅-ct-ast)
- [4.42.1 `import ... as` 的目标与两条 import 路径（v1.6.0）](#4421-import--as-的目标与两条-import-路径v160)
- [4.43 外部 C 符号：Ct 认识哪些、不认识哪些（DOC-64）](#443-外部-c-符号ct-认识哪些不认识哪些doc-64)
- [4.44 闭包（Phase 21，仅 ct-ast）](#444-闭包phase-21仅-ct-ast)
- [5. 命名规则（稳定契约）](#5-命名规则稳定契约)
- [5.1 源码命名约定（语言 + 标准库 + ct-pkg，稳定契约）](#51-源码命名约定语言--标准库--ct-pkg稳定契约)
- [6. 语义约束与已知问题](#6-语义约束与已知问题)
- [6.1 会被诊断的约束](#61-会被诊断的约束)
- [6.2 已知限制](#62-已知限制)
- [4.45 `loop(n)` 计数循环（Phase 22，仅 ct-ast）](#445-loopn-计数循环phase-22仅-ct-ast)
- [4.46 `loop(a..b)` 半开区间循环（Phase 23，仅 ct-ast）](#446-loopab-半开区间循环phase-23仅-ct-ast)
- [4.47 数组 range 初值 `a..b($)`（Phase 24，仅 ct-ast）](#447-数组-range-初值-abphase-24仅-ct-ast)
- [4.48 泛型函数（Phase 26，仅 ct-ast）](#448-泛型函数phase-26仅-ct-ast)
- [7. 容量上限](#7-容量上限)
- [8. 明确不支持](#8-明确不支持)
- [9. 诊断与退出码](#9-诊断与退出码)
- [10. L2 独有：模块系统与诊断（本文不描述其语法）](#10-l2-独有模块系统与诊断本文不描述其语法)
- [4.49 `foreach` 语句形态（Phase 27，仅 ct-ast）](#449-foreach-语句形态phase-27仅-ct-ast)
- [4.50 约束泛型（Phase 28，仅 ct-ast）](#450-约束泛型phase-28仅-ct-ast)
- [4.51 泛型 struct、固有方法与内置容器（Phase 29）](#451-泛型-struct固有方法与内置容器phase-29)
- [4.51.1 内置层命名空间 `core`（DOC-87 Stage 2，仅 ct-ast）](#4511-内置层命名空间-coredoc-87-stage-2仅-ct-ast)
- [4.52 接收者上下文块 `expr into { … }`（Phase 30，仅 ct-ast）](#452-接收者上下文块-expr-into---phase-30仅-ct-ast)
- [4.52.1 内置容器方法速查](#4521-内置容器方法速查)
- [4.53 可选类型检查 `ct check --types`（Phase 32）](#453-可选类型检查-ct-check---typesphase-32)
- [4.54 有界泛型 struct 与嵌套 impl pattern（Phase 33）](#454-有界泛型-struct-与嵌套-impl-patternphase-33)
- [4.55 泛型 trait（Phase 35，仅 ct-ast）](#455-泛型-traitphase-35仅-ct-ast)
- [4.56 `Drop` 与长度前缀字符串 `Str`（Phase 36，仅 ct-ast）](#456-drop-与长度前缀字符串-strphase-36仅-ct-ast)
- [4.57 C ABI 静态库（`ct build --lib`，Phase 39，仅 ct-ast）](#457-c-abi-静态库ct-build---libphase-39仅-ct-ast)
- [4.57.1 trait 方法的 C ABI 适配（v1.4.0）](#4571-trait-方法的-c-abi-适配v140)
- [4.58 `errdefer`、`err:` 错误出口与尾随声明（Phase 40，仅 ct-ast）](#458-errdefererr-错误出口与尾随声明phase-40仅-ct-ast)
- [4.59 `atomic` 原子修饰符与 `ct_atomic_*`（Phase 41，仅 ct-ast）](#459-atomic-原子修饰符与-ct_atomic_phase-41仅-ct-ast)
- [4.60 `impl` 方法可见性：方法级 `pub`，默认私有（Phase 42，仅 ct-ast）](#460-impl-方法可见性方法级-pub默认私有phase-42仅-ct-ast)
- [4.61 `return err:` 载荷类型契约（Phase 43，仅 ct-ast）](#461-return-err-载荷类型契约phase-43仅-ct-ast)
- [4.62 后缀 `?` 错误传播（Phase 44，仅 ct-ast）](#462-后缀--错误传播phase-44仅-ct-ast)
- [4.63 类型契约一致性（Phase 45，仅 ct-ast）](#463-类型契约一致性phase-45仅-ct-ast)
- [4.64 自定义类型下标（Phase 52，仅 ct-ast）](#464-自定义类型下标phase-52仅-ct-ast)
- [4.65 可选链 `?.` / `?［`（Phase 53，仅 ct-ast）](#465-可选链---phase-53仅-ct-ast)
- [4.66 C 边界：`c-boundary` 与 shim（Phase 65，仅 ct-ast）](#466-c-边界c-boundary-与-shimphase-65仅-ct-ast)
- [4.67 libc I/O 内置例外：按直接调用补头（Phase 66，仅 ct-ast）](#467-libc-io-内置例外按直接调用补头phase-66仅-ct-ast)
- [4.68 `ref` / `out` 参数（Phase 78，仅 ct-ast）](#468-ref--out-参数phase-78仅-ct-ast)
- [4.69 切片 `T［］`（Phase 79，仅 ct-ast）](#469-切片-tphase-79仅-ct-ast)
- [4.70 `String` / `Str`：UTF-8 owning 与借用（Phase 80，仅 ct-ast）](#470-string--strutf-8-owning-与借用phase-80仅-ct-ast)
- [4.71 `Box<T>` / `new`：单对象句柄（Phase 81，仅 ct-ast）](#471-box--new单对象句柄phase-81仅-ct-ast)
- [4.72 泄漏防护：`leaks` 与直接环检测（Phase 82，仅 ct-ast）](#472-泄漏防护leaks-与直接环检测phase-82仅-ct-ast)
- [4.73 最小 ADT 与 `match`（Phase 84，仅 ct-ast）](#473-最小-adt-与-matchphase-84仅-ct-ast)
- [语法（冻结）](#语法冻结)
- [S4 模式扩展（`v1-PH-2` S4，仅语句 `match` 扩主语）](#s4-模式扩展v1-ph-2-s4仅语句-match-扩主语)
- [S5 模式扩展（or 与守卫）](#s5-模式扩展or-与守卫)
- [S6 泛型 ADT（`v1-PH-2` S6）](#s6-泛型-adtv1-ph-2-s6)
- [LANG-79 Wave 0 工效（E1/E2/E3/A1/A3/A5）](#lang-79-wave-0-工效e1e2e3a1a3a5)
- [布局与 ABI（冻结）](#布局与-abi冻结)
- [实现上限与边界](#实现上限与边界)
- [冻结清单登记（v0-PH-84 范围）](#冻结清单登记v0-ph-84-范围)
- [C enum 不变（E84-1 / E84-8）](#c-enum-不变e84-1--e84-8)
- [11 文档与实现一致性（缺口登记，2026-11-15）](#11-文档与实现一致性缺口登记2026-11-15)
- [4.74 解析器/检查器的判别式切片（v0-PH-87，实现内部）](#474-解析器检查器的判别式切片v0-ph-87实现内部)
- [4.75 发射器的判别式切片与自举不动点轮数（v0-PH-88，实现内部）](#475-发射器的判别式切片与自举不动点轮数v0-ph-88实现内部)
- [4.76 绑定点转换（LANG-26 / D-020，v1.1 切片）](#476-绑定点转换lang-26--d-020v11-切片)
- [4.77 函子签名糖 `(A, B) => R`（v1-PH-2 S3，仅 ct-ast）](#477-函子签名糖-a-b--rv1-ph-2-s3仅-ct-ast)
- [4.78 字符串出口：`print` / `println` 数据通道，`CharStr.printf` C 互操作](#478-字符串出口print--println-数据通道charstrprintf-c-互操作)
- [4.79 常量键折叠（v1-PH-2 S8a，仅 ct-ast）](#479-常量键折叠v1-ph-2-s8a仅-ct-ast)
- [4.80 接口值下标（v1.2 / D-034，仅 ct-ast）](#480-接口值下标v12--d-034仅-ct-ast)
- [4.81 内置层宿主映射与 `CharStr`（LANG-33 / D-036，仅 ct-ast）](#481-内置层宿主映射与-charstrlang-33--d-036仅-ct-ast)
- [4.82 模板字面量：唯一入口 `.format()`（LANG-32 / LANG-37 / D-035，仅 ct-ast）](#482-模板字面量唯一入口-formatlang-32--lang-37--d-035仅-ct-ast)
- [4.83 方法可变参数（LANG-32 / D-035，仅 ct-ast）](#483-方法可变参数lang-32--d-035仅-ct-ast)
- [4.84 静态 type class：`CharStr` 的局部推断（LANG-60 / D-058 / v1.6.0）](#484-静态-type-classcharstr-的局部推断lang-60--d-058--v160)
- [4.85 显式 `unsafe` 边界（LANG-77 / M3，仅 ct-ast）](#485-显式-unsafe-边界lang-77--m3仅-ct-ast)
- [附录 A：历史编译器代际（已退役，仅追溯）](#附录-a历史编译器代际已退役仅追溯)
- [A.1 三代模型与差异表](#a1-三代模型与差异表)
- [A.2 接口多态的历史限制](#a2-接口多态的历史限制)
- [A.3 AutoDrop 在 L0/L2 的位置要求](#a3-autodrop-在-l0l2-的位置要求)
- [A.4 行重写管线与引导链（仅 L2）](#a4-行重写管线与引导链仅-l2)
- [A.5 链式构建器的 0.44.1 边界](#a5-链式构建器的-0441-边界)
- [A.6 L2 的模块系统与诊断（原 §10 正文）](#a6-l2-的模块系统与诊断原-10-正文)
- [A.7 诊断与错误恢复的代际差异](#a7-诊断与错误恢复的代际差异)
- [A.8 零散历史边界](#a8-零散历史边界)

---

## 0. 快速开始

```c
#include <stdio.h>

trait Shape { int area(void); }

struct Rect { int w; int h; } use Shape;

impl Shape for Rect {
    int area(void) { return self->w * self->h; }
}

int main(void) {
    struct Rect r = { 3, 4 };
    Shape s = r;                 /* 接口值：自动装箱 */
    printf("%d\n", s.area());    /* 12 */
    return 0;
}
```

```sh
ct build hello.ct -o hello && ./hello   # 单文件也可直接 ct-ast hello.ct -o hello.c
ct check --types hello.ct               # 可选类型检查
```

写代码前先记住五条：

1. 顶层构造以行首关键字开始（`trait` / `struct` / `union` / `enum` / `methods` / `impl` / `pub` / `namespace` / `import`）；普通 C 声明与语句原样透传。
2. ct-ast 解析整棵 AST，**函数与全局可先用后定义**（自动补原型）；类型与 trait 必须先声明，`methods` / `impl` 必须在两者之后。
3. `struct` 值加 `use Trait;` 后才有 vptr；`Trait x = s;` 把 struct 变量装箱成胖指针，`x.m()` 动态派发。
4. 资源用 `own` / `delete` / `Drop` / `defer` / `errdefer`；错误用 `Result<T,E>` 加后缀 `?` 或 `return err:`。
5. `ct build` 自动加载 `lib/core` 的 `Vec` / `Map` / `Option` / `Result` / `Str`，不需要 `import`。

---

## 1. 源文件模型（ct-ast）

一个 `.ct` 文件是一个编译单元，可包含**顶层构造**与普通 C 代码；ct-ast 解析整棵 AST 后发射 C，
不做按行透传。三条入口：

| 入口 | 用途 |
| --- | --- |
| `ct-ast file.ct -o file.c` | 单文件编译（不解析 `import`） |
| `ct build main.ct -o prog` | 多文件构建；`import` 生效，最后调用 `cc` |
| `ct build --emit-c main.ct -o dir` | 多文件构建，只写生成的 C：用户 `.c`/`.h` + 一份 `ct_runtime.c`/`ct_runtime.h` |
| `ct build --emit-c=single main.ct -o dir` | 单文件 C：用户代码在前、`lib/core` 运行时段后置；每个用户函数带 `/* file.ct:NN */` 回溯标记 |
| `ct build --check-level=off\|warn\|error main.ct -o prog` | 构建时运行 B 的 `--types` 检查（v0-PH-85 / SH-115 / v1-PH-1 S3）：**默认 `error`**，报告并阻断、不写产物；显式 `warn` 把发现按 `warning:` 报告、构建继续并写产物（生成物与 `off` 逐字节相同）；`off` 是静默逃生口 |

**B 检查的构建接线（v0-PH-85，D2 = B+）**：`ct build --check-level=…` 把 `ct check --types`
已有的判定（赋值/初值/`return`/`$` 目标/实参的静态类型）接进构建路径。v0-PH-85 交付机制时默认
`off`；SH-115（2026-11-22）把 CLI 默认升为 `warn`；**v1-PH-1 S3（2026-11-24）把 CLI 默认升为
`error`**：发现即用 `error:` 打印并在写任何 `.c`/`.h` 之前退出。显式 `--check-level=warn`
保留「只报告、继续写产物」的旧行为（生成物与 `off` 逐字节相同），`--check-level=off` 是静默
逃生口。SH-115 同批补了函数指针**字段**调用（LANG-19 残余路径）与结构体花括号初值的可判定错配。
`ct check --types` 与 `ct build --check-level=warn` 同判定、同文案。

**三个层级分开**：CLI/`ct build` 的默认级别（SH-115 起 `warn`，v1-PH-1 S3 起 `error`）；
v1-pre 的 CI/发布门禁在 FP=0 前以 `--check-level=warn` 运行、FP=0 后升 `error`；v1.1 S3
按 FP=0 证据把 CLI 默认升到 `error`（回退只需一次提交：`--check-level=off` 保留）。

**单元类型**：`.h.ct` 发布接口；`.m.ct` 可被 `.h.ct` / `.ct` 单元 import（`map` 单元与 shim
依赖它，夹具 `map_unit_cross` 钉住这个方向）；普通 `.ct` 单元不能被 import（`resolve_import`
明确拒绝，提示改名 `.h.ct`）。`import a::b;` 由 `-I` 根目录解析到对应单元。

**类型文件家族**（LANG-73 / v1-PH-8 起；迁移执行 [D-36](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)）：
类型声明四后缀——`.trait.ct`（trait 声明）、`.type.ct`（类型声明：struct/union/enum/typedef）、
`.h.ct`（历史接口文件，兼容保留）、`.m.ct`（实现单元）。导入解析顺序
`.trait.ct` → `.type.ct` → `.h.ct` → `.m.ct`；**同基名互斥**：同一包内 `X.h.ct` / `X.type.ct` /
`X.trait.ct` / `X.m.ct` 四者不得并存（语义歧义禁则）。内容规则：`.type.ct` 禁自由函数；
`.trait.ct` 白名单只放 trait 声明，且**一个 `.trait.ct` 文件只允许一个 trait**（USER
2026-12-17 裁定，OO 风格）；单一实现的 trait 可随宿主类型留在 `.type.ct`，多实现 trait
必须独立 `.trait.ct`。**命名锚定**（USER 2026-12-17，2026-12-17 追加禁令）：`.trait.ct`
的 trait 名必须与文件基名一致（`Foo.trait.ct` 内恰为 `trait Foo`）；`.type.ct` 的基名必须
与文件**主类型**完全一致（`Foo.type.ct` 以 `Foo` 为主类型）。**trait 名禁用 `Ops` 后缀**
（USER 2026-12-17：「Ops 就不能用，这根本不是 OO 的方式」；与 §5 的 trait 命名原则同源）——
迁移期若原 trait 名仍带 `Ops`，文件名取其**去后缀形式**（`FieldRow.trait.ct` 内为
`trait FieldRowOps`），由 D-37 的改名批次统一清掉后缀，文件名不再变动。

**SH-219 限时命名例外（D-105 / battle `sh219-trait-names`，2026-12-25）**：下列 4 对
trait 名与同名 struct 类型名当前允许共用标识符——`EmitInvariant`、`ExprBinding`、
`ExprTraitInst`、`ExprTry`。仅当同时满足：该 trait 恰有 1 个 impl；声明内联在宿主
`.type.ct` 中（不是独立 `.trait.ct`）；仓库不存在同名 `<Name>.trait.ct` 且无同基名文件
冲突；仍在 SH-219 卡登记且 SH-220 的命名名单未占用这些名字。本例外只豁免
「`trait 名 ∩ 类型名`」的标识符交集，**不**豁免 `X.trait.ct` 与 `X.type.ct` 的同基名互斥、
**不**改 loader、**不**据此创建 `.trait.ct`；这 4 对之外仍按 `trait 名 ∩ 类型名 = ∅`
检查。任一失效条件命中即自动失效：D-37 单实现接缝 trait 折叠落地（trait 被删除）、
任一 trait 出现第二实现、上述生效条件破坏、或 SH-220 命名名单占用这些名字。折叠仍是
终态（D-37/D-39）；本例外只是折叠前对尚未落地命名门禁的过渡，不以「方法帽」为理由。

**顶层构造**（ct-ast 接受，详见 §3）：

```
import / namespace / pub / extern
trait / struct / union / enum / typedef
impl（trait impl、固有 impl）、泛型 struct / impl / 函数
函数定义、全局变量声明、static 断言、raw C 文本
```

**顺序规则**（P1）：

- 函数与全局**可以先用后定义**：ct-ast 自动发射原型 / `extern` 声明（探针 `order.ct`：`main` 先调 `later()`，rc=0）。
- **泛型函数模板是例外（SH-114，方向 B：保留「必须先定义」）**：`T f<T>(T)` 必须先定义后使用；
  先用后定义报专文 `generic template 'f' must be defined before its first instantiation`
  （`file:line:col` 指向模板名，不是 `<`）。这是本节顺序规则的唯一例外；不引入前向声明语法，
  也不改变实例化顺序，v1.1 再评估是否统一语义。
- `struct` / `union` / `enum` / `trait` 必须先声明；`impl` 必须在 trait 与 struct 之后。
- 变量仍遵守块作用域；同一作用域内重复声明按既有规则处理（§6）。

生成物第一行固定是溯源注释 `Generated by ct v<版本> from <输入路径> -- do not edit; ...`
（`.h` 头部也有一段等效注释），它不属于源文件内容。

### 1.1 编译器代际与 L0/L2 差异（唯一集中处）

> 本节标题与锚点为兼容既有链接保留；正文只描述当前的两层模型。退役的 L0/L1/L2 三代差异
> 已移入文末附录 A（[历史编译器代际（已退役，仅追溯）](#附录-a历史编译器代际已退役仅追溯)）。

**当前两层模型**（安装与构建只使用这两层）：

| 层 | 路径 | 角色 | 随版本更新 |
| --- | --- | --- | --- |
| 安装入口 | `selfhost/ct-ast/main.ct` | 用户拿到的 `ct` / `ctc`；唯一开发主线，本文描述的全部语言特性都在这里实现 | 是 |
| 冻结 seed | `bootstrap/ct-ast/**` | 由 ct-ast 自身发射的 C（[D-022](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-022.md)）；`install.sh` 用宿主 `cc` 编译 seed 得到 `ct`，只用于冷启动 | 否；发版时由 `selfhost/gen-seed.sh` 重生成 |

构建链：`bootstrap/ct-ast` --(cc)--> `ct` --(`ct build`)--> 重建自身。没有第二套解析器或行重写
管线参与安装、CI 或门禁；seed 与安装入口同源（同一份 ct-ast 源码的产物），差异只在生成时点。

**正文默认 ct-ast。** 正文里不再出现其它编译器代际的现行行为描述；需要读旧行为时查附录 A。

**Lowering 现状与方向（非语言契约）**：ct-ast 当前由 AST 直接发射 C，没有独立 IR。
v1.1 先固化轻量 lowering 不变量——临时值物化、求值顺序、`Drop`/`defer`/`errdefer` 清理边、
`return`/`break`/`continue`/`goto` 清理——并在发射前加不变量检查与小 golden（SH-111）；
实现侧规则、机械检查子集与剩余项见 [design/lowering-invariants.md](design/lowering-invariants.md)。
完整的 Typed/Lowered IR 与统一清理 CFG 归 v1.2 架构议题（SH-112），不进入 v1.0/v1.1 的发布门禁。

> 出处：本表按 [DOC-72](../issues/docs/doc-72-spec-audit-followup.md) 的 B2-1 收敛；DOC-72 仍保留
> 「正文零散提及收敛」的剩余项。

### 1.2 兼容承诺（v1.0 起不再自称 C 超集）

> 生效版本：v1.0.0。v0.x 用户按本节窗口迁移。
<!-- ct-compat: not-c-superset claim=v1.0-not-c-superset spec=1.2 -->

| 维度 | 承诺 |
| --- | --- |
| 仍接受 | C 的表达式、语句、类型核心按原语法透传；`struct` / `union` / `enum`、指针等 C 机制可用，但 C 头文件/裸 C 声明只在**显式 C 边界**（`.m.ct`、`<base>.shim.h`、`--c-boundary=allow`、包清单 `c-boundary = allow`）内可用 |
| 不再承诺 | C 全集：函数式宏、strict C 边界下的 `#include` / `#ct-raw` / `extern`、已退役代际的旧管线语法（附录 A）；不以「C 代码原样全收」为兼容目标 |
| 旧工程迁移 | 用 v0.x 编译器或 `ct migrate`；**v1.2 起 C 边界全局默认 strict**（Ct 仓四目录豁免已收回），`ct migrate` 为旧项目写 `c-boundary = allow`；弃用窗口内旧拼写仍可用，窗口结束即硬错 |

**四类常见偏离**（v1.0 起；细节见各节）：

| 偏离 | v1.0 写法 | 依据 |
| --- | --- | --- |
| `new` 是上下文关键字 | `new T { … }`；`int new;`、`r.new` 仍是标识符 | D-016、§4.71 |
| 单维 `T a[]` 作形参 / 字段 / 无初值声明 | `T[]`（切片）或 `T a[N]`；v0.x 警告，v1 起硬错 | §4.69 |
| 字符串字面量的裸类型 | 仍是 `char *`；要 owning 写 `String s = "x";` 或 `Str v = "x";` | §4.70 |
| `String` / `Str` 传给 `printf` | 先用 `to_char_str(buf, cap)` 写入栈缓冲；`%s` 直接吃 `.data` 不保证 NUL | §4.70 |
| `.ct` / `.h.ct` 里的 `#include`、`#ct-raw`、`extern`、函数式宏 | 全局 strict（v1.2 起）：改放 `.m.ct`、`<base>.shim.h`，或显式 `--c-boundary=allow` / `c-boundary = allow` | §4.66 |

**弃用窗口**（窗口结束即硬错，不自动续期）：

| 旧名 / 旧拼写 | 新名 / 新拼写 | 窗口 |
| --- | --- | --- |
| 单维 `T a[]`（形参 / 字段 / 无初值） | `T[]` 或 `T a[N]` | v0.x 警告；v1.0 起硬错 |
| `box<T>` | `Box<T>` | v1.0 起弃用并告警；v1.1 删除（LANG-24） |
| `std::str::String` | `std::str::CharStr` | std 0.20.0 起（D-025；旧名已删除，无兼容窗） |
| `std::str::CharStr` | `core::CharStr` | v1.2 起（D-036；零 import；std 0.21 删除包内副本，迁移期 core 遮蔽并 warn） |
| `lib/std` 根拼写（DOC-87 迁移） | `lib/core` | 一个 MINOR（DOC-87 Stage 1） |

## 2. 词法与书写要求（ct-ast）

- 关键字按**独立单词**识别；`traitx`、`my_struct` 不会被误判。`into`、`foreach` 是上下文关键字，
  只在特定位置生效（§4.49、§4.52）。
- `namespace` / `pub` / `import` 是 ct-ast 的正式关键字，不是普通标识符。
- 标识符为 `[A-Za-z_][A-Za-z0-9_]*`；单个标识符按需容纳到形式文本上限
  `TEXT_LIMIT` = 65536 字节（S1a-0 C2o；旧 159 字节行上限已退役），超过才报
  `identifier is too long (over the 65536-byte formal text limit)`，不静默截断。
- 空白、换行、`//` 行注释、`/* */` 块注释可自由插入；ct-ast 丢弃注释，生成物只带 banner。
- 字符串 / 字符字面量按 C 转义规则接受。单个字面量同样按需容纳到 `TEXT_LIMIT`
  = 65536 字节（S1a-0 C2o）：旧的 158 字节上限已退役，超过形式上限才报
  `string literal exceeds 65536 bytes; split it`，不静默截断；相邻字面量仍会拼接。
- 容量按需增长到形式上限（§7）；超限报错，不静默丢数据；v0.53.1 起字符串字面量也归入这一类。
- **token 文本是实现内部的源缓冲视图（v0-PH-86 起，仅 ct-ast）**：当前 token 以
  `{ptr,len}` 指向源缓冲，不逐 token 复制、也不保证 NUL 终止；源缓冲在整段解析期间
  有效。实现内部只在 C 边界转换（调用方缓冲或词法器 scratch），因此
  `TEXT_LIMIT` 是唯一的可见词法长度规则，用户代码不需要关心 NUL。

## 3. 语法总览

ct-ast 的顶层构造（只列构造与语义入口；产生式细节以 §4 各小节为准，本文不写伪 EBNF）：

| 构造 | 形态 | 语义入口 |
| --- | --- | --- |
| 导入 / 命名空间 | `import a::b;`、`namespace a::b;` | §1、§4.10 |
| 可见性 | 顶层 `pub`；`methods` / `impl` 方法级 `pub` | §4.60 |
| 外部声明 | `extern` | §4 |
| trait / struct / union / enum / typedef | `trait T { … }`、`struct S { … } use T;` | §4.7–§4.8、§4.51 |
| methods / impl | 自有方法 `methods S { … }`（`impl S { … }` 1.x 弃用别名）；trait 实现 `impl T for S { … }` | §4.3、§4.60 |
| 泛型 | 泛型函数、泛型 struct、泛型 trait | §4.48、§4.51、§4.54、§4.55 |
| 函数 / 全局 | `ret name(params) { … }`、`[pub] T g = …;` | §1、§5 |
| static 断言 / raw 文本 | `static_assert(…)`、`#ct-raw` 块 | §4.41 |

语句层是 C 的子集加上下列 Ct 构造：

| 构造 | 形态 | 说明 |
| --- | --- | --- |
| 声明 / 赋值 | C 形态 | 支持初始化式、复合字面量、指定初始化 |
| 控制流 | `if` / `else` / `while` / `for` / `do…while` / `switch` / `goto` / 标签 | C 语义 |
| 范围 for | `loop(0..n) { … }` / `loop(x) { … }` | 隐式 `i`、`$`；见 §4.28 |
| 容器遍历 | `foreach (vec) { … item … }` | 数组、`Vec`、`Map`；见 §4.49 |
| 资源 | `own` 声明、`delete`、`defer { … }`、`errdefer { … }` | §4.9、§4.58 |
| 错误 | `return err: e;`、`expr?`、`Result<T,E>` | §4.61、§4.62 |
| 后继块 | `expr into { … }` | 接收者上下文；见 §4.52 |
| 可选链 | `p?.f` / `p?[i]` | 仅指针接收者；见 §4.65 |

### 3.1 表达式（ct-ast）

ct-ast 按 C 的优先级解析表达式，支持的运算符子集由紧到松为：

| 层级 | 运算符 |
| --- | --- |
| 后缀 | `()` `[]` `.` `->` `++` `--` |
| 一元 | `!` `~` `-` `+` `&`（取地址） `*`（解引用）、强制转换、`sizeof` |
| 乘除 | `*` `/` `%` |
| 加减 | `+` `-` |
| 移位 | `<<` `>>` |
| 比较 | `<` `>` `<=` `>=` `==` `!=` |
| 位与 | `&` |
| 位异或 | `^` |
| 位或 | `\|` |
| 逻辑 | `&&` `\|\|` |
| 条件 | `?:` |
| 赋值 | `=` 以及复合赋值 `+=` `-=` `*=` `/=` `%=` `&=` `\|=` `^=` `<<=` `>>=` |

生成物给每个二元 / 一元运算都加括号，因此源码语义不依赖 C 侧的优先级重排。
`ct` 是全 AST 重写，**不要求语句与构造分行**。

## 4. 展开规则

### 4.1 trait → vtable 类型

```c
trait Greeter { void greet(); int add(int a, int b); }
```

```c
struct Greeter_vtbl {
    void (*greet)(void *);
    int (*add)(void *, int, int);
};
```

每个方法多出一个前置参数 `void *`；参数列表在 vtable 中**只保留类型、去掉参数名**。

### 4.2 struct + use → 追加 vptr 字段

```c
struct Person {
    char *name;
    int age;
} use Greeter;
```

```c
struct Person {
    char *name;
    int age;
    struct Greeter_vtbl *__greeter_vptr;
};
```

字段体原样保留，vptr 字段按 `use` 的书写顺序追加在末尾。

### 4.3 三形态：struct / methods / impl

Ct 把类型的三种职责分开写，**源码形态 = 生成物形态 = 成本模型**：

| 形态 | 语义 | C 降层 | 成本 |
| --- | --- | --- | --- |
| `struct Vec { ... }` | 纯数据，C 风格记录 | 原样 `struct` | 0 |
| `methods Vec { ... }` | 自有方法集：成员方法（隐式 `self`，源码参数表不写）+ `static` 方法 | 具名 C 函数直调（`struct Vec *` 接收者，`ct_Vec_push(&v, 42)`） | 零抽象税，无 vtable |
| `impl T for X { ... }` | 专职 trait 实现 | vtable + `__<trait>_vptr` 派发 | 运行时多态代价 |

**隐式 `self` 口径**：`methods X` 的成员方法隐式接收者是 `self`（类型 `struct X *`），源码参数表不写；
`static` 方法没有 `self`：经实例句柄（`x.m(...)` / `x->m(...)`）调用时按静态调用落码
`<Instance>_<name>(args)`，不物化接收者；原型、定义与调用点同读方法自身的 `static` 位（D-116）。
`impl T for X` 的方法同样隐式接收 `self`，但它实现的是 trait `T` 声明的槽。

**解析规则**：

- `methods X { }` 是固有方法（自有方法集）的鼓励形态，服务 struct 与 enum ADT 类型；一个类型恰一块。
  模板形式为 `methods<T> Name<Args> { … }`；`methods` 不得带 `use` / `for`（它是自有方法，不是 trait 实现）。
- **唯一性（硬错，D-133）**：同一编译单元内一个 type 至多一个 `methods X { }` 块；
  **任意位置**的第二块（相邻或跨声明分段）一律硬错 `duplicate methods block`
  （LANG-74 A7 的「跨声明分段保持可解析」条款已作废）。`impl X { }` 弃用别名与 `methods X { }`
  共用同一唯一性约束。一个 `(type, trait)` 对至多一个 `impl T for X { }` 块
  （重复报 `duplicate impl of trait`）。跨编译单元的存量多块归并到 `struct` 声明所在的宿主单元
  （类型方法表只有一个定义处）。
- **`impl X { }` 是 1.x 弃用别名**：仍接受且语义同 `methods X { }`，但发 deprecation 警告
  `'impl X { }' is deprecated; write 'methods X { }'`（`--deny-deprecated` 下升为 error）；
  2.0 硬切删除该形态（`impl` 只剩「实现 trait」一个含义）。
- **方法体前向可见**：同一 `methods X { }` 块先登记全部方法签名再解析方法体；块内兄弟方法可互相前向调用（含互递归），与声明顺序无关。
- **自有方法优先**：宿主 `use` 的 trait 方法与 `methods` 块自有方法同名时，直调自有方法；
  被遮蔽的 trait 方法给出可移除提示（非错误）：
  `method 'f' is declared by trait 'T' and shadowed by the own method; the own method is used`
  （`ct check` 沿用既有 warning 策略，默认编译/构建路径为 warning、退出码不变）。
  调用被遮蔽的 trait 实现需显式装箱成接口值。
- 生成物：`methods` 直调路径无 vtable 引用（`nm` 无 `__vptr` / `_vtbl`）；`impl T for X` 的 vtable 路径不变。

trait 实现 `impl T for X` 的降层细节：

```c
impl Greeter for Person {
    void greet() {
        printf("Hello, %s\n", self->name);
    }
}
```

```c
static void Person_Greeter_greet(void *self) {
    struct Person *_self = (struct Person *)self;
    printf("Hello, %s\n", _self->name);
}

static struct Greeter_vtbl Person_Greeter_vtable = {
    .greet = Person_Greeter_greet
};
```

- 生成函数的参数是「`void *self` + 方法中书写的方法参数」，函数体第一行固定为 `_self` 强转。
- 方法体的缩进按最小公共缩进去除后重新以 4 空格排版。
- **方法体走与顶层代码完全相同的重写管线**：先把 `self`（指向当前 struct 的指针）与方法中书写的
  方法参数登记进变量表，再逐行 `transform_line`，最后把标识符 `self` 重命名为 `_self`。因此方法体内
  的各类接收者都会被派发，与顶层代码无差别：
  - 兄弟方法：`self->other()` → `_self->__<trait>_vptr->other(_self)`（`methods` 自有方法则为直调 `X_other(_self)`）；
  - 字段链：`self->field->m()` → `_self->field->__<trait>_vptr->m(_self->field)`（可递归，见 §4.5）；
  - 方法参数：`o->m()` → `o->__<trait>_vptr->m(o)`、`v.m()` → `v.__<trait>_vptr->m(&v)`；
  - 方法体内局部变量：`P q; q.m();` → `q.__<trait>_vptr->m(&q)`。
  - **同名跨 trait**：宿主 `use` 的多个 trait 都声明方法 `f` 时，裸调用 `s.f()` 按 `use` 顺序**取第一个**
    匹配（`s.__<首个 trait>_vptr->f(&s)`）。顺序即语义，属**已知限制**；要调用另一个实现，需把 `s`
    装箱成目标 trait 的接口值（`struct B_iface x = B_of(&s); x->f();`）或改名。
- 只要某个方法体会产生派发，就会在方法函数之前先输出一行前向声明
  `static struct <Trait>_vtbl <Struct>_<Trait>_vtable;`，以解决 vtable 变量的前向引用
  （C 的 tentative definition，随后再带初始化式定义，合法）。
- vtable 初始化项按 **trait 实现中的书写顺序**排列（探针 `vt.ct`：trait 先声明 `b`、impl 先写 `a`，生成物 `.a` 在前），
  不是 trait 中方法的声明顺序；只影响生成物形状，不影响派发。
- 跨单元（ct-ast `build` 模式）：当 trait 与 struct **都标 `pub`** 时，vtable 改为外部链接——声明单元的
  头文件发射 `extern struct <Trait>_vtbl <Struct>_<Trait>_vtable;`，实现单元给出定义，消费单元可直接装箱。
  其它情况仍为 `static`，且同一对 `struct`/trait 的 `impl` 必须位于同一编译单元。

### 4.4 变量声明 → 限定 `struct` + 追加 vptr 指定初始化

```c
Person p = { .name = "Tom", .age = 36 };
```

```c
struct Person p = { .name = "Tom", .age = 36, .__greeter_vptr = &Person_Greeter_vtable };
```

规则：

| 源码形态 | 处理 |
| --- | --- |
| `Person p = { … };`（指定初始化） | 前缀 `struct `，并在 `}` 前追加 vptr 指定初始化项 |
| `Person p = { "Tom", 36 };`（位置式初始化） | 同上：追加的 vptr 项接在位置式元素之后（C99 允许 `{ 1, .v = 0 }` 混用） |
| `Person p = {};` / `Person p;` | 前缀 `struct `；空列表追加 vptr，无初始化式则补上 `= { <vptr> }` |
| `struct Person p = { … };` | 同上（已有限定符时不重复添加） |
| `static Person p;` / `static Person ps[2];` | 前缀 `static` 原样保留；ct-ast 在静态初始化式里写 vptr |
| `Person *p = …;` | 前缀 `struct `，其余原样输出；指针变量**登记为指针**，故 `p->m()` 会重写为 `p->__t_vptr->m(p, …)` |
| 其它类型 | 完全不动 |

被识别为「结构体类型变量」的名字会登记进变量表，供后续方法调用重写使用。

### 4.5 方法调用重写

```c
p.greet();
p.greet_name("Jerry");
```

```c
p.__greeter_vptr->greet(&p);
p.__greeter_vptr->greet_name(&p, "Jerry");
```

触发条件（满足 1、1′ 或 1″，且 2–4 全满足才重写）：

1. 左边是一个标识符，且它在**本文件此前**已被登记为某 struct 类型的变量（`T x`、`T *x`、
   `T x[n]`、`T *x[n]` 均可）；**或**
1′. 左边是一次调用 `f(...)`，且 `f` 的返回类型是**此前已登记的 struct**（值返回或指针返回均可，
   如 `f().m()`、`mk()->m()`、`f().a.b.m()`）；**或**
1″. 左边是一次方法调用 `a.m(...)`（含 trait 动态派发与固有 `impl`），其静态返回类型可物化为
   值 / 指针 / 接口（SH-110；见本节「右值接收者」与 §4.10.1）；
2. 若该变量是数组或指针，其后可先跟一个下标 `[<表达式>]`（表达式可为任意平衡内容，例如
   `ps[i]`、`ps[i + 1]`、`ps[f()]`）；
3. 之后是 `.`、`->`，或一串字段跳（每跳 `.field` / `->field`），且**最终**成员名是（跳转后那个
   struct 的）某个 trait 的**方法名**；
4. 成员名后紧跟 `(`。

方法归属的判定顺序：按该 struct `use` 子句中的 trait 顺序查找，**取第一个**声明了该名字的 trait。

重写细节：

- 形如 `x.m()` 的无参调用 → `x.__t_vptr->m(&x)`（不产生多余逗号）。
- 形如 `x.m(a)` → `x.__t_vptr->m(&x, a)`。
- 指针接收者不补 `&`：`p->m()` → `p->__t_vptr->m(p)`，`p->m(a)` → `p->__t_vptr->m(p, a)`。
- 数组元素 / 指针下标：`ps[i].m()` → `ps[i].__t_vptr->m(&ps[i])`；`T *ps[n]` 的元素**自身是指针**，
  故 `ps[i]->m()` → `ps[i]->__t_vptr->m(ps[i])`；而 `T *p` 上的 `p[i]` 是值，补 `&`。
- 指针字段链按**每跳字段是否为指针**决定 `.` 或 `->`，末跳经指针则不补 `&`：
  `a.next->m()` → `a.next->__t_vptr->m(a.next)`；`a.next.m()`（`next` 是值字段）→ `a.next.__t_vptr->m(&a.next)`。
- 参数内部的嵌套调用会被继续处理：`q.add(1, q.add(2, 3))` → `q.__greeter_vptr->add(&q, 1, q.__greeter_vptr->add(&q, 2, 3))`。
- **总则**：动态派发要求接收者的**静态类型已知**；lowering 需要重复接收者或取其地址时，先把它物化为
  `__ct_tmp<N>`。**值型**接收者**只允许**在语句行首或赋值 / 声明初始化式的右值行首物化（位置与语义条件见下条）；
  **指针型**接收者按“指针型临时接收者”条放宽。
  接收者本身是一次**方法调用**的形态（`a.m().n()`，AST 里是 `N_MCALL`）时，只要它的静态类型可物化
  （值 / 指针 / 接口，见下条），**每个 hop 各物化一次**，因此 `a.m(x)->n(y)->status()` 合法；
  静态类型是数组或函数指针的结果没有可拼进 `TYPE __ct_tmpN = …` 的简单声明，仍按位置化错误拒绝。
  方法物化只在 ct-ast／v1 线；退役的行重写管线不回溯（历史差异见附录 A）。
  类型宿主（§4.10）不走这条路径，不受此限；链式构建器的合法形态与边界见 §4.10.1。
- **右值接收者**（条件 1′）：接收者先被提升为一个临时变量，求值**恰好一次**，再按上面同一规则派发。
  临时变量名为 `__ct_tmp<N>`（`N` 在单个文件内递增，从 0 开始）：
  - 值返回：`f().m(a)` → 前一行 `struct S __ct_tmp0 = f();`，本行 `__ct_tmp0.__t_vptr->m(&__ct_tmp0, a)`；
  - 指针返回：`mk()->m(a)` → 前一行 `struct S *__ct_tmp0 = mk();`，本行 `__ct_tmp0->__t_vptr->m(__ct_tmp0, a)`。
  - **值型**接收者的提升**只允许**在两种位置：接收者位于**语句行首**（`f().m();`），或位于**赋值 /
    声明初始化式的右值行首**（`int r = f().m();`）。这两种位置求值无条件且有序，提升到前一行**不改变语义**。
  - **指针型临时接收者**（v1.7.0 / LANG-61，D-064）：接收者的静态类型是**指针**（`T *`、接口指针、
    内置 `ct_*` 指针等），且指针链的根是**已存在的存储**（`self`、参数、局部、堆对象或既有对象的字段），
    不是指向本表达式内创建的值临时对象时，除上述两种位置外还允许出现在：链式调用的中间节；**实参**、
    `if`/`while`/`for`/`do-while` 条件、`return` 表达式、`&&`/`||` 与比较运算的操作数。降级把每个 hop
    物化为一条 `T * __ct_tmpN = <receiver>;`（声明在语句头部、顺序自内向外、每个接收者只求值一次），
    本行以 `__ct_tmpN->m(...)` 派发；被指对象的存活期由原持有者保证，hoist 不复制、不 `retain`/`release`、
    不延长或缩短它。
  - 指针型接收者的**求值顺序**：接收者左侧、同一语句内已有未物化的副作用操作数（方法调用、赋值、
    `++`/`--`）时仍按位置错误拒绝；否则 hoist 不改变从左到右的求值顺序。循环条件里的指针型接收者保持
    内联（每次条件求值各求一次），不提到循环体外。
  - **指针型仍拒**：指针根是值临时量（`f().field->m()`）；对值临时量取地址（`&f()`）；接收者左侧有
    未物化的副作用操作数（`g(h(), s->scope()->find_var(n))`）；数组 / 函数指针声明符结果。以上与
    值型临时量的位置错误共用 `E-LOWER-001`，文案与码不变，只收窄触发条件。
  - 方法调用结果作接收者（`a.m()->n()`）同样按 hop 物化：声明顺序**自内向外**，因而运行顺序与源码
    从左到右一致，每个接收者只求值一次，实参与 hop 都不重排：
    `a.m(x)->n(y)->status()` → 前两行 `struct I_iface __ct_tmp0 = a.m(x);`、
    `struct I_iface __ct_tmp1 = __ct_tmp0.n(y);`，本行 `__ct_tmp1.vt->status(__ct_tmp1.self)`。
    临时量活到整条链结束；接口值只复制 `vt` / `self` 两个字段，不复制载荷、不 `malloc`。
  - 不可物化形态仍硬错：静态类型含数组维度或函数指针声明符（`(*)(...)`）的方法结果、复合字面量、
    二元 / 三元 / 一元等非白名单接收者；错误文案保持位置化。
  - 接收者出现在其它位置（如 `x = 1 + f().m();`、`g(f().m());`）时无法在不改变求值顺序的前提下重写，
    **按 `文件:行:列: error:` 报错退出**，而不是产出明知编不过的 C。
  - 提升出的临时变量声明文本为等宽对齐的源行缩进；它在生成的 `.c` 中占一行。
- 字符串字面量、字符字面量、注释内的内容**永不重写**。
- `impl` 方法体与顶层代码共用同一重写管线：方法体内的 `self->m(...)`、字段链 `self->f->m(...)`、
  参数接收者 `o->m(...)`、局部变量接收者 `q.m(...)` 都按同一规则重写（见 4.3）。
- **仅变量下标接收者的表达式会被求值两次**（`ps[i]` 在产物里出现两遍），因此带副作用的下标
  （如 `ps[i++]`）不保证正确；右值接收者（1′）用临时变量，只求值一次。

### 4.6 普通函数的签名 → 限定 struct 类型

```c
void show(Person p);
static Person make(char *n);
Person *pick(Person *a, Person *b);
```

```c
void show(struct Person p);
static struct Person make(char *n);
struct Person *pick(struct Person *a, struct Person *b);
```

规则：

| 源码形态 | 处理 |
| --- | --- |
| 返回类型里的已知 struct 名（含 `static` 等前缀词、多词类型、指针返回） | 原地插入 `struct `（其余字符原样保留） |
| 值参数 `Person p` | 插入 `struct `；**有函数体时**把参数登记进变量表（`ptr=0`），使体内 `p.m()` 可被重写 |
| 指针参数 `Person *q` | 插入 `struct `；登记为指针（`ptr=1`），使体内 `q->m()` 可被重写 |
| 函数原型 `void f(Person *q);` | 只限定类型，**不登记**参数（没有函数体） |
| 参数已写成 `struct X …` | 不重复插入 `struct ` |
| `if` / `while` / `else if` / `return …` 等语句 | 不会被误判为函数签名 |
| 参数**列表本身跨多行**的签名 | 不识别，按原样透传 |

### 4.7 组合、数组与堆对象（构造语义）

vptr 在「构造点」写入：对象**自身**的 vptr 写进初始化式；**嵌套字段 / 数组元素 / 堆对象**改用
**声明之后的赋值语句**（避免追加的 `.field` 指定初始化覆盖用户自己写的 `.field = {…}`）。

| 源码形态 | 处理 |
| --- | --- |
| `struct Shop { Person owner; };` | 字段类型补 `struct `：`struct Person owner;` |
| `Shop s;` | `struct Shop s = { … };` 之后追加 `s.owner.__greeter_vptr = &Person_Greeter_vtable;` |
| `s.owner.greet();` | `s.owner.__greeter_vptr->greet(&s.owner);` |
| `Person ps[3];` | 声明 + 块内循环 `for (…; __ct_i < 3; …) ps[__ct_i].__greeter_vptr = …;` |
| `ps[0].greet();`、`ps[i].greet();` | `ps[0].__greeter_vptr->greet(&ps[0]);`（下标可为任意表达式） |
| `Person *ptrs[2]; ptrs[0]->greet();` | `ptrs[0]->__greeter_vptr->greet(ptrs[0]);`（元素自身是指针） |
| `struct Box { Person *who; } … b.who->greet();` | `b.who->__greeter_vptr->greet(b.who);`（指针字段链） |
| `delete q;` | `if (q) { free(q); q = 0; }`（`q` 必须是已登记的指针变量；ct-ast 会置空） |

命名与限制：

- 数组展开的循环变量固定为 `__ct_i`，包在块内。
- **文件作用域的对象 / 数组**：ct-ast 直接把 vptr 写进静态初始化式
  （`Person p = { .__greeter_vptr = &Person_Greeter_vtable };`），不生成
  `static void __ct_init(void) __attribute__((constructor))` 构造器。
- 数组支持声明时初始化与变长数组（`int a[] = {…};`、`int a[n];`），ct-ast 逐元素补 vptr；
  只有无法静态求值的接口数组初始化才会落到块内循环。
- **ct-ast 会改写类型名**：`sizeof(Person)` 发射为 `sizeof(struct Person)`，不必手写 `struct`。

### 4.8 接口多态（trait 作类型）

每个 trait 额外生成一个**接口值类型**（胖指针，`self` + 该对象的 vtable）：

```c
struct Greeter_iface { void *self; struct Greeter_vtbl *vt; };
```

| 源码形态 | 处理 |
| --- | --- |
| `Greeter g;` | `struct Greeter_iface g = { 0, 0 };` |
| `Greeter g = p;` | `struct Greeter_iface g = (struct Greeter_iface){ (void *)&p, &Person_Greeter_vtable };` |
| `Greeter g = q;`（`q` 是 `Person *`） | 同上，`self` 取 `q` 本身（**不加 `&`**） |
| `g = s;` | 按 `g` 的 trait 装箱后再赋值 |
| `void announce(Greeter who);` | `void announce(struct Greeter_iface who);` |
| `announce(p);` | `announce((struct Greeter_iface){ (void *)&p, &Person_Greeter_vtable });` |
| `Greeter pick(void);` | `struct Greeter_iface pick(void);` |
| 返回接口的函数里 `return p;` | `return (struct Greeter_iface){ (void *)&p, &Person_Greeter_vtable };` |
| `g.greet();` | `g.vt->greet(g.self);` |
| `g.greet_name("Jerry");` | `g.vt->greet_name(g.self, "Jerry");` |

**接口作为 struct 字段**（值字段 `T x;` → `struct T_iface x;`；指针字段 `struct T *x;` → `struct T_iface *x;`）：

| 源码形态 | 处理 |
| --- | --- |
| 字段 `Node lhs;` / `struct Node *lhs;` | 字段类型展开为 `struct Node_iface lhs;` / `struct Node_iface *lhs;` |
| `s.lhs.show();` / `self->lhs.show();` | `s.lhs.vt->show(s.lhs.self);`（值字段经 `.`，字段链可递归） |
| `s.p->lhs->show();` | `s.p->lhs->vt->show(s.p->lhs->self);`（指针字段经 `->`） |
| `s.lhs = v;`（**值**接口字段） | 按字段声明的 trait 装箱：`s.lhs = (struct Node_iface){ (void *)&v, &Lit_Node_vtable };` |

规则与限制：

- 设计上只允许**变量**、`&变量` 或「返回同款接口」的调用装箱；类型无法推断 → `die`。
  **v0.53.1 起**：`T t = mk();`（`mk()` 返回 struct 值）这类不可取址的右值在编译期硬错
  `cannot box an rvalue struct; assign it to a variable first`，不再发射 `(void *)&mk()` 交给 `cc`。
  需要装箱时先落到变量：`struct S tmp = mk(); T t = tmp;`。
- 装箱的目标 trait 由**声明/赋值的左值**或**当前函数返回类型**决定；实参则由**函数签名表**决定。
  ct-ast 会先收集整单元再发射，因此不受定义顺序限制。
- 被装箱的 struct 必须 `use` 了该 trait；跨 trait 装箱 → `die`。
- **不做**隐式空检查：空接口值（`{0,0}`）上派发会崩，与 C 一致。
- **接口数组 / 指定初始化（ct-ast v0.53.1）**：接口值数组、接口指针数组、接口数组字段、
  `Pair p = { .lhs = v };` 指定初始化与堆对象装箱都支持（逐元素 / 逐字段装箱）；
  仍不支持的是带聚合初始化式的接口指针（`T *g = { ... };`）与接口接收者的 `into`。
- **接口形态总表（ct-ast）**：统一模型是「接口值 / 指向接口值的指针 / 接口值数组 / 接口指针数组」，
  装箱规则在**赋值、构造点、`return`、实参**四处一致：

| 形态 | 含义 | 派发 | 下标元素的种类 |
| --- | --- | --- | --- |
| `T x` | 接口值（胖指针） | `x.m()` → `x.vt->m(x.self)` | — |
| `T *x` | 指向接口值的指针 | `x->m()` → `x->vt->m(x->self)` | `x[i]` 是**值**（`x[i].m()`） |
| `T xs[n]` | 接口值数组 | `xs[i].m()` → `xs[i].vt->m(xs[i].self)` | 值 |
| `T *xs[n]` | 接口指针数组 | `xs[i]->m()` | 指针 |
| 形参 `T xs[]` / `T *xs` | 同上，函数体内可下标 | 同左 | 值 |

  另有：接口**数组字段**（`Node items[4]`、`self->items[i].eval()`）、指针接口字段的下标
  （`s.f[0].m()`）、**构造点**装箱（`Pair p = { .l = v, .ptr = &v };`，值字段与指针字段各走
  各的装箱路径）、以及**堆对象装箱**（`Num *p = malloc(sizeof(struct Num)); Expr e = p;`）。
  **struct 类型的数组字段**（`struct Duo { Num ab[2]; }`）ct-ast 已支持（逐元素写 vptr，见 §6）。
  退役 L0/L2 代际在接口装箱上的历史差异见附录 A。

### 4.9 AutoDrop（Phase 5 新增，仅 Ct 线）

> **AutoDrop 不是 trait**（LANG-23）。它是 `own` 的自动释放机制，`lib/core` 不为它
> 生成声明；`Drop` / `Handback` 才是保留名内建 trait，声明见 §4.56。

`own` 是一个**上下文关键字**，只出现在声明行的行首：它把变量标记为「持有对象生命周期」，
编译器在作用域出口自动释放。它是 Phase 5 新增项，由 ct-ast 实现；出口注入的位置要求如下。

| 源码形态 | 处理 |
| --- | --- |
| `own Person *p = malloc(sizeof(struct Person));` | 去掉 `own` 后照常声明；登记 autodrop |
| `own Person *p = make();`（工厂返回 `struct Person *`） | 同上；初始化式可以是**返回类型字面量为 `struct X *` 的函数调用**（v0-PH-49） |
| `own Person *p = 0;`（零值） | 去掉 `own` 后照常声明，但**不登记** autodrop（零值不拥有对象，块尾不释放） |
| 声明作用域的闭合 `}`（行首） | 在该行之前插入 `if (p) { Person_Drop_drop(p); free(p); p = 0; }` |
| 每个 `return` 之前 | 同上，插入全部 autodrop 变量的释放（声明逆序） |
| 每个 `break` / `continue` 之前（仅 ct-ast） | 同上，只释放该循环体（含嵌套块）自建立以来登记的 autodrop 变量；`switch` 只登记 `break` 基线，`case … break` 不会碰循环外的 `own` |
| `delete p;` | 既有的 `free`/`drop` 照旧；同时取消 autodrop（不重复释放） |
| `p = …;`（重新赋值） | 取消 autodrop（所有权已转移，不再兜底） |
| `p` 以**独立值**形式出现在赋值右值（`q = p;`）或 `return` 的返回表达式中 | 取消 autodrop（逃逸）；读取字段 / 元素（`x = p->n;`、`x = p[0];`）**不**算逃逸 |

约束与限制：

- 初始化式只有三种：`malloc(...)`、`calloc(...)`，或一个**自由函数调用**且其 `Symbols` 记录的返回类型
  字面量为 `struct X *`（X 必须与声明的结构体一致，v0-PH-49 D49-1）。判定只看调用点与符号表返回串，
  不做表达式类型推导；`&x`、字段取址、指针算术等其他指针表达式仍是 L49-1 硬错。
  必须是**结构体指针**且该 struct 必须 `use Drop`；否则编译期报错。
- **零值**初始化（`= 0`）合法但不登记 autodrop：块尾不释放，也不产生诊断；运行时工厂返回 0 时依赖
  既有的 `if (p)` 守卫。同一作用域对同一标识符写两次 `own` 是 L49-2 硬错（不做数据流分析；
  嵌套作用域的同名遮蔽不受影响）。
- `own` 只允许出现在**函数体内**。文件作用域的 `own` 变量仍报旧文案；写在**返回类型位置**的 `own`
  （`own struct P *make(void)`）保持拒绝，但报 L49-3 并指向调用点写法；写在**形参位置**的
  `own`（`void f(own struct P *p)`）同样拒绝，报 `'own' is only allowed inside a function body`
  ——函数形参不是 move 位置。不支持数组形态（`own T *ps[n]`）。
- 同一作用域的多个 `own` 变量按**声明逆序**释放。
- 闭合 `}` 必须位于**行首**；行内形式（`b->n = 1; }`）编译期报错 `error: auto-drop requires the
  closing '}' at the start of a line`，不静默跳过。`return` 无位置要求，分支内与行内的 `return`
  都会在它之前注入（v0.16.0 起，见 §4.40）。
- `goto` 跨出/跨入带 `own` 的块是硬错 `a goto cannot cross a block with own`（M4 / LANG-62）；不跨该块的 `goto` 正常，`break` / `continue` 在它们之前释放循环体（含嵌套块）登记的 autodrop 变量，与 `return` 同一套机制（见 §4.45 的 `loop` 说明）。
- `static` 局部变量不能是 `own`（`a static local cannot be 'own'`）：静态对象的生命期不归作用域管。
- 逃逸判定是**保守**的：变量以独立值形式出现在赋值右值或 `return` 行上即取消 autodrop；漏放（内存泄漏）
  优于错放（重复释放 / 释放借用对象）。

### 4.9.1 块级 `defer`（Phase 38，仅 ct-ast）

```c
int load(void)
{
    int fd = open_db();
    defer { close_db(fd); }
    defer { flush_db(fd); }   /* 先 flush，再 close */
    return use_db(fd);        /* 返回值先求值，再跑 defer */
}
```

- **语法**：`defer { … }` 只能出现在函数体内的语句位置，后面必须紧跟 `{`；其它位置的 `defer`
  仍是普通标识符（D38-7）。只收块形态，没有 `defer expr;`。
- **顺序**：同一块内按源码逆序执行（LIFO），内层块先于外层块。
- **四条出口**：正常落出、`return`、`break`、`continue` 都执行对应块的 defer。`return expr` 先把
  返回值放进临时量，再跑 defer，最后返回该临时量，所以 defer 改写局部变量不影响返回值。
- **与 `own` 的顺序**：同一块内 defer 先于 `own` 的自动释放；两组各自 LIFO（D38-4）。既有
  `own` 的释放点不变。
- **诊断**：`goto` 跨出/跨入带 defer 的块报 `a goto cannot cross a block with defer`；defer 内
  `return` / `break` / `continue` / 嵌套 `defer` 报 `a defer block cannot transfer control`；defer 内
  label 报 `a defer block cannot declare a label`；`switch` 内 defer 报
  `defer is not allowed inside a switch`（v1 不定义 case/fallthrough 语义，case 内嵌套块也禁止）；
  文件作用域 defer 报 `defer is only allowed inside a function`。
  **v0.53.2 起** `.h.ct` 单元的函数体与 `.ct` 一致，`defer` / `errdefer` 均可用；此前后缀检查会报
  `defer is not allowed in a .h.ct unit`（L38-3）与 `errdefer is not allowed here`（L40-5），该限制已撤销。
  `.m.ct` 是映射单元，本就不能定义函数（`a .m.ct unit cannot define a function`），两种块在那里不可达。
- **不做**：`errdefer`、`try` / `?`、全局作用域的 defer、defer 内的控制转移、`switch` 内 defer（T38-1–T38-4）。

### 4.10 `map`（Phase 11 新增 + SH-20 扩展，仅 ct-ast）

`map` 把一个 trait 的方法绑定到一处具体的 C 调用，并为该绑定发射包装函数与一张 vtable。宿主有两种
形态；**Phase 11.2 已把两者接入派发**——被当作 trait 接口值使用时（赋给 `T` 类型的变量、传给 `T`
接口参数、从接口返回、或作为函数实参），装箱会使用绑定的 vtable，从而作为该 trait 的实例运行：

- **对象宿主**：`map trait T for instance x { … }`，`x` 是已声明的全局变量，接口值的 `self` 指向它。
- **命名空间宿主**（SH-20）：`map trait T for namespace A::B { … }`，绑定的是命名空间里的一组函数，
  没有对象可挂，接口值的 `self` 为 `NULL`。

`map` 是 Phase 11 新增项，只由 **ct-ast**（`selfhost/ct-ast/main.ct`）支持。

**零成本静态映射（第三十八批，已实现）**：`.m.ct` 编译期映射单元、静态 trait、命名空间静态调用
`host::Trait::method(…)` 与类型宿主 `map trait T for type <ctype>`——绑定在**调用点**直接展开为裸 C
调用，不生成 wrapper / `_iface` / `_vtbl` / vtable，跨单元同样零成本。规格见
[design/batch38-map-unit/spec.md](history/design/batch38-map-unit/spec.md)。本节其余内容描述动态 `map`，
其产物与行为不变。

```c
trait Controller {
    int send(char *buf, int len);
}
struct Uart { int fd; };
struct Uart uart1;                                    /* 对象宿主：必须是已声明的全局变量 */

map trait Controller for instance uart1 {
    send(buf, len) -> mock_uart_send(&uart1, buf, len);
}

namespace hal;
pub trait Writer { int write(char *buf, int len); }
int hal_write(char *buf, int len) { return len + buf[0]; }

map trait Writer for namespace hal {                  /* 命名空间宿主：没有对象 */
    write(buf, len) -> hal_write(buf, len);
}
Writer w = Writer::hal;                               /* 装箱：self 为 NULL，vt 指向 hal_Writer_vtable */
```

符号命名：宿主路径把 `::` 换成 `_` 得到 `h`，trait 的 C 名记为 `tr`；若 `tr` 已经以 `h_` 开头则
`p = tr`，否则 `p = h_tr`。包装函数是 `p_<方法>`，vtable 是 `p_vtable`。对象宿主的 `h` 是实例的
C 名（如 `uart1`），命名空间宿主的 `h` 是宿主路径（如 `hal`）。

| 产物 | 规则 | 示例 |
| --- | --- | --- |
| 包装函数 | `<宿主>_<Trait>_<方法>`，首参 `void *self`（体内 `(void)self;`）；对象宿主的**直绑不生成**，命名空间宿主**必然生成** | `static int uart1_Controller_send(void *self, char *buf, int len)`；`static int hal_Writer_write(void *self, char *buf, int len)` |
| vtable 变量 | `<宿主>_<Trait>_vtable`，指定初始化 `.方法 = 包装函数`（直绑时为被绑定的 C 函数本身） | `static struct Controller_vtbl uart1_Controller_vtable = { .send = uart1_Controller_send };` |

约束与限制：

- `for` 之后只能跟 `instance` 或 `namespace`，其它写法编译期报错。
- 对象宿主的 `x` 必须是**已声明的全局变量**（文件作用域），否则编译期报错。实例名可写成**命名空间
  限定形式** `A::B::h`（2b.3）；全局按命名空间 mangling（见 §4.11），实际绑定的 C 名是 `A_B_h`，
  实例的 vtable 与包装函数也以它为前缀（`A_B_h_T_vtable`）。
- **不合成宿主**：编译器不会替未声明的名字合成对象（拼写错误会变成静默的宿主）。没有对象可挂时用
  **命名空间宿主**（`map trait Writer for namespace hal { … }`），而不是伪造 `void *netlib;` 占位变量
  ——后者仍可用，但已不必要。
- 命名空间宿主的路径逐段写 `A::B`。装箱 `T::A::B` 在找不到对应 map 时报
  `no map binds trait 'T' to namespace '<宿主路径>'`（`<宿主路径>` 按源写法回显，如 `nosuch` / `a::b`）。
- 命名空间宿主**不接受直绑**：没有 `self` 可以交给被绑函数，`-> fn;` 会被拒绝
  （`a namespace host has no self: bind with a wrapper call`）。
- 命名空间宿主的装箱语法是 `Trait::ns`，且**只能作为接口值**使用；放进其它上下文（如 `int x = Writer::hal;`）
  报 `a namespace host value is only usable as an interface value`。`Trait::ns(...)` 仍是限定调用，不产生装箱。
- `T` 必须是已定义的 trait；无 vtbl 的 trait 不可映射。
- 绑定方法名必须是 `T` 的既有方法，`( … )` 里的参数个数须与 trait 声明一致。
- 绑定必须覆盖 `T` 的**每一个**方法，且每个方法**只绑一次**：漏绑会让 vtable 留一个空指针槽（调用即崩溃），
  重复绑定会发射两份同名包装函数（C 重定义）；两种情况都在编译期报错。
- `->` 右侧（CALL）是**两级绑定**：
  - **直绑**：调用名是裸 C 函数名（纯标识符）时零生成，vtable 槽直接指向它；直绑不校验签名，
    被绑函数必须自行满足 trait 的槽类型（首参 `void *`）。命名空间宿主禁用直绑（见上）。
  - **fallback**：调用含表达式或成员路径时生成宿主级包装函数。每个实参按标识符逐个校验：字符串 / 字符
    字面量、数字字面量、`.` / `->` 后的成员名、`A::B` 限定名直接放行；其余标识符必须是左括号内的形参名、
    本 map 的实例、此前已声明的变量或 ALL_CAPS 宏，否则编译期报错。
- 多个 map 可作用于同一实例或同一命名空间；`MAX_MAPS`（64）是 map 构造的**初始容量**，ct-ast 按需倍增到形式上限 `CAP_LIMIT`（只作 OOM 保护，不是语言语义上限）。
- **跨单元**：vtable 在 `pub` trait 且（对象宿主）实例是有 `pub` 全局时外部链接（同 §4.11 的 impl 规则）；
  命名空间宿主没有实例，只看 `pub` trait。头文件声明 `extern`、声明单元给出定义，其它单元可直接装箱。
  否则包装函数与 vtable 发射在**声明该 map 的单元**的 `.c` 里（`static`），不会重复出现在其它单元。
- **派发（11.2 / SH-20）**：对象宿主装箱用**实例级** vtable——
  `Controller c = uart1;` → `c = (struct Controller_iface){ (void *)&uart1, &uart1_Controller_vtable };`
  （注意不是 struct 级的 `&Uart_Controller_vtable`）。因此**即便 `Uart` 未 `use Controller`**，
  `uart1` 也能作为 `Controller` 实例使用。命名空间宿主装箱写成
  `Writer w = Writer::hal;` → `w = (struct hal_Writer_iface){ (void *)0, &hal_Writer_vtable };`。
  此后 `c.send(...)` / `w.write(...)` 都经 `<接口>.vt->方法(<接口>.self, ...)` 派发到包装函数；
  命名空间宿主的 `self` 恒为 `NULL`，被绑函数不得解引用首参。
- `--emit-map` 的 JSON 新增 `maps` 字段，逐条列出 trait / instance / file / line 与 `bindings`
  （method → 生成符号）；每个 map 另有 `"host": "instance"|"namespace"` 标明宿主形态，
  每个 binding 还有 `"wrapper": true|false` 区分 fallback 与直绑。

**静态映射（第三十八批，仅 ct-ast）**

`.m.ct` 是**映射单元**：只允许 `namespace`、`import`、`#include` / `#define`（prologue）、`pub trait`
（只写抽象方法）、`pub type`（类型别名，见 §4.42）、`map` 与 `_Static_assert`；函数 / 全局 / 类型声明、
`impl` 与对象宿主都报错。它
**不产生任何产物**（无 `.c` / `.h`、不进末尾 `cc` 行、不写缓存），只能在 `ct build` 里被 import；
`ct compile` 直接拒绝 `.m.ct` 输入。同一 root 下同名 `foo.h.ct` 与 `foo.m.ct` 并存时报 import 歧义；
映射单元只能 import 另一个映射单元。

三种单元的产物与用法：

| 后缀 | 发布 `.h` | 可 import | 可单独 build | 用途 |
| --- | --- | --- | --- | --- |
| `<name>.ct` | 否 | 否 | 是 | 实现 / 入口；接口写在同目录的 `.h.ct` |
| `<name>.h.ct` | 是 | 是 | 是 | 发布类型、`pub` 声明与 vtable 接口 |
| `<name>.m.ct` | 否 | 是（映射单元之间） | 否（`ct compile` 直接拒绝） | 静态映射 recipe |

`import` 的搜索顺序：先 importer 所在目录，再按 `-I` 顺序逐个 root；每个 root 先探 `<name>.h.ct`、
再探 `<name>.m.ct`，两者都没有才回落到 `<name>.ct` 并报
`only a .h.ct unit can be imported: rename 'x.ct' to 'x.h.ct'`。

`.h.ct` 文件名与其中的**主类型**同名（`Parser.h.ct` ↔ `struct Parser`，入口 `main.ct` 例外）是
**仓库约定**、不是编译器规则：`selfhost/check-ast.sh` 的 unit-name lint 只扫描 `selfhost/ct-ast/**`，
用户工程不受检查。

声明在 `.m.ct` 里的 `pub trait` 自动是**静态 trait**：没有 `_iface` / `_vtbl` / vtable，不能 `impl`、
不能进 `use`、不能作类型、不能装箱（`T::host`），也不能带默认体。

两类宿主：

- **命名空间宿主**：`map trait T for namespace A::B { m(p…) -> callee(…); }`，trait 必须声明在
  宿主命名空间内；调用写成 `A::B::T.m(args)`，直接展开为 recipe 里的 C 调用（无接收者、无 `self`）。
- **类型宿主**：`map trait T for type <ctype> { m(recv, p…) -> callee(…); }`，首个绑定参数是接收者，
  trait 方法本身不声明它；绑定参数个数 = 方法参数个数 + 1。调用 `value.m(args)` 时按接收者的静态
  类型（数组先 decay 成元素指针）做规范化文本比较，命中后把 `recv` 换成接收者表达式；普通
  struct / 接口方法优先，查找失败才回退到类型宿主，多个候选报歧义。接收者与 `for type` 的主机
  拼写都先按 §4.42 展开类型别名，再参与这里的文本比较，因此别名与底层拼写是**同一个宿主**。
  接收者可以是任意**静态类型已知**的表达式——字面量、字段链、调用结果都行；recipe 只把接收者替换
  一次，因此 `s.trim().len()` 这类链式写法合法且可继续链（只有动态派发才需要 `__ct_tmpN`）。
- **接收者可变性 `mut`（SH-60 / D-60-1）**：静态 trait 的方法可以在参数表 `)` 之后写 `mut`
  （`void fill(int c, int n) mut;`），声明该方法会写接收者；前缀 `mut void fill(int c, int n);`
  拒绝，并提示后置写法。
  `mut` 只允许出现在 `.m.ct` 的 `pub trait` 方法上，`.h.ct` / 普通 `.ct` 的 trait 方法写它报错
  （动态 trait 的 `impl` 是 Ct 代码，另行决策）。调用点的接收者是字面量或顶层 `const` 值时，
  `ct build` / `ct compile` 打 `warning:` 并以 0 退出，`ct check` 同一条记录升为 `error:` 并以 1
  退出；`"abc".len()`、`char buf[8]; buf.fill('a', 8)` 零诊断。标注只是契约，不改变 vtable、mangled
  名、recipe 或生成的 C。`mut` 只对类型宿主（有接收者）有意义；命名空间宿主的方法写它不产生
  诊断，也没有可检查的接收者。裁决见 [D-023](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-023.md)。
- **声明点类型证据（SH-60 / D-60-2）**：`.m.ct` trait 方法签名（返回类型与参数）里的类型名必须是
  C 内建类型词、本单元或已 import 单元声明的类型 / 别名、由本单元 `#include` 的标准头提供的
  typedef（如 `#include <time.h>` 后的 `time_t`），或同单元 `pub type X = <C 拼写>;` 声明的别名；
  显式 `struct` / `union` / `enum` tag 拼写放行。`#include` 本身不是证据（编译器不解析 C 头），
  裸未知名字在声明点报 `error: unknown type '<X>' in a .m.ct trait signature`；项目头里的 typedef
  用 `pub type` 起同义词后使用（§4.42）。判据见 [D-024](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-024.md)。
- **限定调用消解同类型多映射**（P20-01）：两个包把同名方法绑到同一宿主类型时（如都把 `len` 绑到
  `char *`），未限定的 `value.m(args)` 会因两个候选报歧义；写成 `a::ALen::len(value, args)` 只保留
  该 trait 的映射。限定名按符号名规则拼接（`a::ALen` → `a_ALen`），最后一段必须是该静态 trait 的
  方法，因此不会劫持同名的命名空间函数；首实参是接收者，规则与 `value.len(args)` 相同（数组先
  decay）。歧义诊断把两种限定写法前置在 hint 里。
- **闭包实参（Phase 25，仅 ct-ast）**：静态映射调用与普通函数调用同口径接收闭包——闭包实参必须落在
  宿主方法相邻的 `ret (*fn)(void *env, …)` + `void *env` 形参对起点，arity 按两项计；recipe 必须把
  这个实参的 `fn` 与 `env` 各引用一次。闭包落在非 `(fn, env)` 位报 L25-1，`fn` / `env` 重复引用报
  L25-2、未成对引用报 L25-4，闭包跟在 `...` 尾部报 L25-3。合法的 `a.each(4, (int x) => …)` 展开为
  `ct_each_int(a, 4, __ct_cl_tramp_0, &(struct __ct_cl_env_0){ … })`，无运行时对象、无 vtable；
  落位细则见 §4.44。

recipe 替换（逐出现点）：

| recipe 写法 | 生成的 C |
| --- | --- |
| `p`（值位） | `(<actual>)` |
| `&p`（后接的不是 `[`） | `&(<TP>){<actual>}`（C99 compound literal） |
| `&p[…]` | `&((<actual>)[…])` |
| `sizeof p` | `sizeof(<TP>)`（不求值） |
| `p.field` / `p->field` / `p[i]` | `((<actual>).field)` / `((<actual>)->field)` / `((<actual>)[i])` |
| 参数没有求值出现 | 调用式前缀 `(void)(<actual>), `（按绑定参数顺序） |
| `p++` / `p--` / `p = …` / `p += …` | 编译期报错 |

一个参数最多一次求值出现；出现多次时实参必须是可重复表达式（字面量、变量或它们的稳定成员
链），否则要求先提局部变量。`<TP>` 是该绑定参数的声明类型（类型宿主的接收者是 `host_type`）。
`sizeof` 后只接受不加括号的绑定参数（`sizeof p`）；`sizeof(p)` 会替换成实参值的大小，故作为
编译期错误拒绝（`map recipe takes 'sizeof p', not 'sizeof(p)'`）。

`.m.ct` 的 prologue（`#include` / `#define`）按整行去重后展开进**消费者** `.c` 顶部（banner 之后），
消费者不写这些 `#include` 也能编译；消费者 `.h` 不含 prologue。`ct compile` 不解析 import，
故不参与展开。

**伴随 C shim（第三十九批，仅 ct-ast）**：映射单元可以让同目录同名的 C 文件承担 recipe 写不出的
形状——宏 / 语句宏、全局量（`errno` / `stdin`）、需要类型转换的调用、变参前缀转发、无 userdata 的
回调。约定是 `<base>.shim.h` 与 `<base>.shim.c`（两个都可选，但**有 `.shim.c` 就必须有
`.shim.h`**，否则报 `a shim source needs a matching .shim.h: <头路径>`）。

- 编译器只为 `.m.ct` 探测 shim（`foo.h.ct` / `foo.ct` 旁的 `foo.shim.h` 被忽略）；命中的文件必须是
  可读普通文件，否则报 `a shim header is not a readable file` / `a shim source is not a regular file`。
- 两个映射单元的 shim 同名但目录不同 → 构建失败：
  `ctc: shim base name '<base>' is ambiguous: <dir1> and <dir2>`（不静默取先命中者）。
- 消费者的生成 `.c` 自动出现 `#include "<base>.shim.h>"`（在该单元的 prologue **之前**，按整行
  去重）；shim 头按**文件名**解析，`ct build` 因此在该 `cc` 行打印 `-I <shim 目录>`（同一目录
  只一次）。
- 存在的 `<base>.shim.c` 直接列入同一条 `cc` 行的源文件（不复制、不进产物目录），头文件式 shim
  只增加 `-I`。
- shim 两文件的 `mtime.size` 折叠进映射单元的缓存 key，任一方变化都会重建消费者。
- `.m.ct` 仍然零产物；shim 不是生成物，也不是编译器构建步骤。

`--emit-map` 的静态条目带 `"static": true`、`"host": "namespace"|"type"`、类型宿主另有
`"type": "<ctype>"`，每个 binding 带 `"inline": true`、`"wrapper": false` 与 `"symbol": <callee>`；
带 shim 的静态条目还带 `"shim": {"header": "<path>", "source": "<path>"}`（无 `.shim.c` 时省略
`source`）。动态 `map` 的字段与取值不变。

### 4.10.1 链式构建器范式：权威定义与两档路径

本节是这条范式的**唯一权威定义**；README、tutorial、bindings §8 只引用本节，不再各自解释。

**范式定义（三段，顺序固定）：**

1. 以字符串为起点，不是构造器。
2. 通过 factory 创建由 trait 定义的对象类型，不是 struct；struct 是实现细节，不出现在使用者代码里。
3. 链式调用挂在接口上，配置方法返回同一接口类型。

**两档路径与判断依据**（紧邻定义，就近可查）：

| 判断项 | 轻量路径 | 完整路径 |
| --- | --- | --- |
| 对象有没有状态 | 没有 | 有 |
| 要不要多实现 | 不要 | 要 |
| 调用方是否需要面向接口 | 不需要 | 需要 |
| 写法 | 基本类型直接挂寄生方法 / 类型宿主映射；方法返回自身类型即可继续链 | 字符串 → factory → 由 trait 定义的对象类型 → 接口上链式 |
| 代表样例 | [examples/48_string_steps](../examples/48_string_steps/src/main.ct) | 目标形态见本节；当前可运行形态见 [examples/47_chain_factory](../examples/47_chain_factory/src/main.ct) |
| 代价 | 无 vtable、无装箱 | 有装箱；当前链式段受限 |

轻量路径不是「不完整的错写法」：无状态、单一实现的转换直接挂方法就够了，套 trait 只会多一层绕。
反过来，只有对象有状态、需要多个实现、调用方要面向接口时，才值得走完整路径。

**0.44.1 实测状态（逐段）：**

- **第 1 段成立**：`char *` 上的 `.m.ct` factory 可用，字面量可以起手。`map trait … for type char *`
  只能写在 `.m.ct`，消费单元 `import` 该映射单元后方法才存在。
- **第 2 段不成立（语言限制）**：能放类型宿主的单元看不见接口，能看见接口的单元不许放类型宿主。
  - `map trait … for type char *` 写进 `.h.ct` → `error: a type host is only allowed in a .m.ct unit`（rc=1）。
  - 改写在 `.m.ct` 并 `import` 接口所在的 `.h.ct`：未给 `-I` 时
    `ctc: cannot resolve import 'http/http'`；给了 `-I` 时
    `error: a .m.ct unit can only import another .m.ct unit`（rc=1）。反方向 `.h.ct` import `.m.ct`
    同样报 `ctc: cannot resolve import`。
  - `.m.ct` 自身也不能承载接口：`error: a .m.ct unit cannot declare a type` /
    `error: a .m.ct unit cannot contain an impl`。三个位置都试过，**没有**同时满足两个约束的位置。
  - 因此字符串 factory 只能接到 C shim 函数（静态宿主），或把 factory 写成 `.h.ct` 的自由函数
    （起点不再是字符串）。
- **第 3 段部分成立，但不能连跳**（0.44.1 实测）：
  - 接口值**落变量后逐跳调用**成立：`HttpRequest r = x; HttpRequest r2 = r.header(...); int s = r2.send();`
    编译、`cc`、运行全部通过（实测 `status=201`，rc=0）。
  - 0.44.1 时方法调用的结果不能直接作下一跳接收者：
    `error: method receiver must be a variable, an element, a call or a field chain`（SH-73）。
    所以 `.header(...).timeout(...)`、`.send().status()` 这类连跳写不出来，每个中间结果都必须落变量。
  - **SH-110 起（ct-ast／v1 线）连跳成立**：方法结果按 §4.5 逐 hop 物化后即可作下一跳接收者，
    `h.tap(1)->status()`、`h.tap(1)->tap(2)->status()`、`x.tuned(1).status()` 都编译、运行通过；
    数组 / 函数指针结果与复合字面量仍硬错。
  - 返回接口值的**调用点推断已修（SH-72）**：`HttpResponse res = req.send();` 不再报
    `cannot infer the type to box`，可以编译。
  - `return self;` 的装箱自 **SH-74** 起发射 `(void *)_self`（此前误发 `&_self`，指向已返回的栈帧）。
  - **已修（SH-75，v0.44.2 起）**：impl 方法或自由函数返回**局部**接口值时，ct-ast 先
    `malloc` 一份副本再装箱（`(void *)__ct_box`），返回后不再悬垂。探针 `sh75.ct` 实测 `0 201`，
    夹具 `239_local_iface_return` 覆盖该形态。§4.10.1 以下对 0.44.1 的描述仅作历史对照。

因此在 **0.44.1 及以前**，完整三段不能原样写出来：第 2 段被单元矩阵挡住（语言限制），
第 3 段被 SH-73 与「返回局部接口值悬垂」挡住。v0.53.1 上悬垂已解除（SH-75）；**SH-110** 起
ct-ast／v1 线解除 SH-73 的连跳限制（方法结果逐 hop 物化），可运行形态继续受 §4.5 与
§4.11 跨单元装箱边界约束。

- **A. 轻量静态映射链**（[examples/48_string_steps](../examples/48_string_steps/src/main.ct)）：
  满足第 1 段与链式，不满足第 2 段（没有 trait 对象）。
- **B. 带状态的静态宿主链**（[examples/47_chain_factory](../examples/47_chain_factory/src/main.ct)）：
  满足第 1 段与链式，宿主在映射单元内部是 struct，不满足第 2、3 段。

**当前可运行形态的约束：**

- `map trait … for type …` 只能出现在 `.m.ct`；消费方必须 `import` 该单元，方法才存在。
- 配置方法按值返回宿主；每一跳展开成裸 C 调用，无 vtable、无装箱。
- 经典 `impl` / 固有 `impl` 的方法结果自 SH-110 起可作下一跳接收者，但仅限静态类型可物化的
  值 / 指针 / 接口；返回数组或函数指针的结果仍硬错（§4.5）。
- 不透明 C shim 函数的调用结果没有 Ct 侧静态类型，不能直接起手；先落到变量，或包一层带显式
  返回类型的 Ct 函数。
- `impl char *` 不存在：`impl` 的属主必须是已声明 struct 名；`impl Trait for char *` 报
  `impl for undefined struct 'char'`，裸 `impl char *` 报 `impl of an unknown trait`。

逐条实跑证据（六种 `impl` 形态、接口返回、生成 C 对比、逐层对照表）见
[history/reports/chain-builder-paradigm/probe.md](https://github.com/samxxu/ct-governance/blob/main/docs/history/reports/chain-builder-paradigm/probe.md)。

### 4.11 跨单元链接：`pub` 全局与 `extern`（ct-ast）

- `pub int g_counter = 5;` 在其定义单元的 `.c` 里发射定义，在该单元的 `.h` 里发射 `extern int g_counter;`；
  其它单元 `import` 后即可按名引用。`pub` 只表示导出：未标 `pub` 的全局仍只属于本单元。
- `extern int lib_flag;` 只声明、不定义：声明进入 `.h`，本单元的 `.c` 不发射定义，符号由外部 C 目标文件
  或库提供。`extern` 不能带初始化式（编译期报错）。`extern` 同样接受函数原型
  （`extern int lib_fn(int);`）：只声明、不定义，`pub extern` 的原型进入 `.h`；`extern` 的名字不参与
  mangling，因为它指向 C 库的符号。
- 导出的类型（`pub struct` / `pub trait` / `pub typedef`）在命名空间内仍可**用裸名**引用：消费者写
  `Writer w;` 或 `struct Uart u;`，编译器解析到 `hal_Writer` / `hal_Uart`。两个被导入的命名空间导出同名
  类型时，裸名报错并要求用别名 import（`import a::b::T as T;`）。类型的**限定写法**（`struct A::B`）仍不支持。
- 命名空间内的全局变量按命名空间 **mangling**：`namespace A::B; int h;` 的 C 名是 `A_B_h`，因此两个命名空间
  可以各有一个 `h` 而不会在链接期冲突。`extern` 是例外——它声明的符号由 C 库提供，保留原名与空命名空间。
- 导入单元可以用**限定名**引用导出的全局：`a::h` 读写 `a_h`；只有一个候选时裸名同样可用。若两个被导入的
  命名空间导出同名全局，裸名会被拒绝并提示改用限定名，避免静默选错对象。
- **导出函数与方法只能用限定名调用**：消费方写 `lib::thing_new()`、`obj.method()`；
  裸写 `thing_new()` 报 `needs a qualified call`。裸名放宽只适用于类型（`Writer` / `struct Uart`）
  与全局变量，不适用于函数。
- `namespace A::B;` 必须与单元相对 `--ns-root` 的目录一致（如 `a/b/x.h.ct`）；不一致时报
  `namespace 'A::B' does not match the directory '…'`。`--ns-root` 缺省为构建根目录。
- 跨单元可装箱的边界：`impl` 的 vtable 仅在 **`pub` trait 且 `pub` struct** 同时成立时外部链接——
  头文件声明 `extern struct T_vtbl S_T_vtable;`，实现单元给出定义（不再是 `static`）；否则保持单元私有。
  同一 `struct` 的同一 trait 只能有一个 `impl`，重复定义在编译期报错并指出首个定义所在位置。

### 4.11.1 可见性：`pub` 只作用在顶层声明（ct-ast）

- `pub` 决定**顶层声明**是否跨单元可见：顶层函数、`typedef`、`struct` / `trait` 与全局变量。未标
  `pub` 的顶层函数和全局只属于本单元；未标 `pub` 的类型只出现在本单元的生成物里。
- 跨单元导出的顶层函数必须写在 `.h.ct` 里并标 `pub`；`.ct` 单元里的 `pub` 声明仍不能被 `import`
  （§4.51 的 `only a .h.ct unit can be imported`）。
- `pub struct` 的固有 `impl` 块中，方法**默认私有**：只在同单元可见，定义发 `static`，不进 `.h`；
  写 `pub` 才进 `.h`、才有外部链接、才允许跨单元调用（§4.60，Phase 42）。`pub` 只允许出现在
  `.h.ct` 单元的 `pub struct` 固有 `impl` 方法上；trait `impl T for S` 的方法随导出的 vtable 可达，
  写 `pub` 报 L42-2。
- 单元内私有 helper 既可以写成 `impl` 里不带 `pub` 的方法，也可以沿用 `.ct` 文件里的 `static`
  自由函数。

### 4.11.2 字段级可见性（LANG-9 / v0-PH-73）

- `.h.ct` 的 `pub struct` 导出形态只有两种，**不存在“有定义但字段不全”的第三种状态**（D-037）：
  - **完整布局**：头的该类型给出全部字段，可按值使用。典型是全字段 `pub`，或全字段都非 `pub`
    但布局完整可见（`Box` / `Option` / `String` 这类核心类型）；后者沿用旧行为，全部字段进头。
  - **不透明**：头只发 `struct X;`（tag）与返回 `X *` 的 API；按值使用在 Ct 阶段硬错。典型是
    **混用 `pub` 与非 `pub` 字段**的导出类型。
- 分类由**声明**静态决定，是类型属性，不是使用点属性：同一类型在定义单元、消费单元与单单元构建里
  都走同一形态。混用可见性的类型即使在其定义单元内也**不得按值穿过导出面**（构造改为返回指针）；
  全私有但布局完整可见的核心类型不受影响，继续按值。
- **完整布局实例的头发射（LANG-51 / `1.3.0`）**：导出 `.h.ct` 的完整布局类型若含**按值**泛型
  实例字段（`Vec<String>` / `Vec<User>` / `Map<String,User>` / `Map<String,User *>` / `MapEntry` /
  `Option<User>` / 嵌套 `Vec<Vec<User>>`，含 `use Drop`），该实例的完整布局由其**唯一属主头**在
  引用它的导出 struct 之前发出；`MapEntry` 在 `Map` 之前、内层实例在外层之前。属主规则：按值实参里
  唯一的非内建 plain-struct 单元优先；否则按值 `String` / `U16String` 实参的层单元（`Vec.h` 会在
  `String` 定义前包含 `String_.h`，不能承载 `String` 按值布局）；否则唯一内建实参单元；否则模板
  属主单元。实例的布局、元素胶体与方法定义都只在属主单元落一份，方法原型由属主头发布，消费方
  按外部链接调用；被死内建单元实例化的实例不发射。指针字段只需前向声明。
- **固定诊断（LANG-51）**：
  - 属主不可闭合、同一实例跨两个不同非内建实参单元等形态：
    `exported field '<field>' uses generic instance '<inst>' whose layout is not available in this header; use a pointer field (D-037)`；
  - 递归 / 不可闭合元素形态（`Foo { Vec<Foo> v; }`、互递归）：
    `exported field '<field>' uses generic instance '<inst>' that is recursive by value; store a pointer instead (D-037)`；
  - 不透明类型的任何按值使用（局部变量、全局、字段、参数、返回、数组、`sizeof`，含定义单元内）：
    `opaque type '<tag>' cannot be used by value; use a pointer (D-037)`。
  三者在 Ct 阶段硬错并非零退出，不落到 `cc`。
- `pub` 只决定字段是否可写，不决定 ABI 形态；判据是「头里能否给出完整布局」。`use Trait` 不再
  豁免：整份布局可见则完整布局，否则不透明。
- 不再使用 `#ifdef CT_UNIT_PRIVATE` 双视图；公开头与实现视图不得出现同一 tag 的两种尺寸
  （D-037，**破坏性变更，`1.3.0` 起**）。不透明类型的完整布局只出现在其定义单元的 `.c` 中；
  头里只有 `struct X;` 与指针 API。
- ABI：完整布局类型的字段增删 / 改序是破坏性变更；不透明类型的布局不在公开面，私有字段可自由
  调整。`ct build --lib` 的 `.abi.h` 只反映公开面。
- 历史定性更正：LANG-9 原文把“不透明句柄”记为能力缺口、不算缺陷；D-037 推翻该判断。不透明句柄
  是有效的 ABI 策略，“有定义但字段不全”才是缺陷。

### 4.11.3 链中物化 `expr$name`（v0-PH-76）

方法调用之后可以写 `$name`，把这一跳的返回值**物化到已声明变量**，链继续以该变量为接收者：

```ct
M x;
N y;
a.m()$x.n()$y;        /* 等价于：x = a.m(); y = x.n(); */
```

- 只允许出现在**语句表达式**的链中；条件、实参、下标、声明初始化式与 `return` 暂不支持（v1）。
- `$name` 只允许紧跟方法调用；目标必须是同一函数内已声明的简单变量（不要求初始化），类型必须等于该跳返回类型，`ct check --types` 在 `$` 处报 `'$' target: expected ...`。
- 同一链可多次物化，按顺序覆盖；每个调用只求值一次（生成 `{ x = call; ... }`）。
- **拒绝**：`own`/`borrow`/`const` 目标、可选链之后（`?.`）、type-host 与 `.m.ct` recipe（v1 范围外）。
- 不改变所有权/装箱/AutoDrop；**不修复 SH-73**（临时接收者仍被拒，变量接收者只是绕法）。

### 4.12 函数指针（ct-ast）

声明位置支持 `ret (*name)(params)`：参数、struct 字段、全局与局部。生成 C 与源码同形，名字留在类型内部。

```c
int (*p)(int);
struct Box { int (*op)(int); };
static int apply(int (*fn)(int), int v) { return (*fn)(v); }
```

- `typedef` 可用：`typedef int (*BinOp)(int, int);` 发射为 `typedef int (*BinOp)(int, int);`，
  别名可作局部、参数与 struct 字段；typedef 一个函数指针数组同理（`typedef int (*Table[2])(int, int);`）。
- 函数指针数组把维度写进声明子内部：`int (*tbl[2])(int, int);`。全局可带初始化器
  （`static int (*tbl[2])(int, int) = { plus, minus };`），局部可逐元素赋值，struct 字段同样支持
  （`int (*cb[2])(int);`）；`tbl[i](x)` 直接调用。
- 文件作用域的初始化器可以命名本单元的函数（`static int (*gp)(int, int) = plus;`）：原型先于全局发射。
- 赋值接受 `p = handler;` 与 `p = &handler;`；函数名作为右值时发射其 C 名。`#include` 引入的库函数
  同样可用（`p = strcmp;`）：Ct 符号表里没有的名字原样发射，由 C 编译器按原型校验；普通调用一直如此。
- 调用接受 `p(args)` 与 `(*p)(args)`，两种写法统一发射为 `(*p)(args)`。函数指针字段可以直接调用：
  `c.add(2, 3)`（`.`）与 `p->add(2, 3)`（`->`）分别发射为 `c.add(2, 3)` 与 `p->add(2, 3)`。
- 限制：不返回函数指针；不支持嵌套函数指针（`int (**f)(int)` 报
  `nested function pointers are not supported`）；函数指针数组不能作参数（报
  `function-pointer arrays are not supported as parameters`）；一条声明只写一个名字
  （`int (*a)(void), (*b)(void);` 报错）。

### 4.13 `switch` 与 `do-while`（ct-ast）

```c
switch (key) {
case 1:
    out = 10;
    break;
case 2:
case KIND_B:                  /* 两个标签共享下一段语句 */
    out = 20;
    break;
default:
    break;
}

do {
    total = total + i;
    i = i + 1;
} while (i < 4);
```

- 一个标签拥有从自身到下一个标签（或 `}`）之间的语句，因此 `case` 与它后面的 `break` 同处一级缩进；
  连续的 `case 1: case 2:` 共享下一段语句，中间可以没有语句。
- `case` 的取值是任意整数常量表达式：数字、字符字面量、枚举成员、`#define` 常量、括号与算术 / 位运算、
  一元 `- ! ~`、`sizeof`、`offsetof`，一律原样发射并由 C 折叠，因此 `case (1 << 2):` 与 `case 1 + 2:` 都合法。
  表达式里出现普通变量（`case key + 1:`）报 `a case label must be an integer constant`；
  整棵树就是单个名字（宏名或已声明全局）时始终放行。
- `switch` 体可以直接写声明，但**不能**紧跟在标签之后（C 的标签不构成作用域）：
  `case 1: int x;` 报 `a declaration cannot follow a case label; wrap it in a block`；
  标签后直接就是 `}` 报 `a case label needs a statement`。
- `switch` 体内的 `own` 被拒绝（`own is not supported inside a switch`）：一个 case 可能被跳过、也可能贯穿，
  按顺序块假设的释放点不成立，留待所有权分析支持 case 可达性。
- `do-while` 的体可以带花括号，也可以只写一条语句；`while (...)` 之后必须写 `;`，否则报
  `a do statement must be followed by while (...)`。
- `case` / `default` 出现在 `switch` 体之外（包括 `switch` 体内的嵌套块）报
  `a case label is only allowed inside a switch`。
- 重复的 case 值原样发射，由 C 编译器报错；`case 1 ... 5:` 范围标签见 §4.25。

### 4.14 `enum`、常量表达式与 `offsetof`（ct-ast）

```c
enum Color { RED, GREEN = 5, BLUE, };

typedef enum Mode { Fast, Slow } Mode;

struct Point { int x; int y; };
typedef struct Pair { int a; int b; } Pair;

int off = (int)offsetof(struct Point, y);
```

```c
enum Color {
    RED,
    GREEN = 5,
    BLUE
};

typedef enum Mode {
    Fast,
    Slow
} Mode;

/* struct Point / Pair 的定义不变；offsetof 原样发射 */
int off = (int)(offsetof(struct Point, y));
```

- 顶层 `enum Tag { … }` 的标签必填（缺标签报 `expected an enum name`），花括号紧跟其名，没有前置声明形式；
  允许尾逗号。同一命名空间内重复的标签报 `duplicate enum 'Color'`。
- `typedef enum [Tag] { … } Alias;` 两种写法都接受：有标签时 `enum Tag` 与 `Alias` 都是类型名。
- 类型名与 struct 同规则：`enum Color c;` 与裸名 `Color c;` 等价，前者发射 `enum <C 名>`，裸名由编译器补回 `enum` 前缀。
- 每个成员都是文件作用域的 `int` 常量，命名空间 mangling 与全局变量相同（`namespace a::b;` 里的 `RED` 发射为 `a_b_RED`）。
- 成员初值必须是整数常量表达式，否则报 `an enum value must be an integer constant`。初值不做折叠，
  `GREEN = RED + 1` 原样发射；无初值的成员不发射 `= …`，自增语义交给 C。
- `pub enum` 的声明进入依赖单元的生成头文件，成员作为常量导入消费单元：裸名 `Mid` 与限定名 `app::High` 都能用。
- `offsetof(<struct 类型>, <字段>)` 是**内建**（Ct 没有预处理器，无法把它当宏）：第一个参数接受 `struct S`
  与 typedef 别名；编译器校验结构体存在且字段存在，否则报 `offsetof needs a struct type` /
  `struct 'S' has no field 'f'`（前向声明的结构体字段未知，放行交给 C）。
- 生成物按原样发射 `offsetof(struct S, f)`，因此**源文件必须自己写 `#include <stddef.h>`**——
  生成物只透传源文件里的 `#include`，不会替它补。

### 4.15 `union`（ct-ast）

```c
union Value { int i; char c; long long ll; };

typedef union Tagged { int i; char c; } Tagged;

typedef union { int a[2]; long long ll; } Wide;

struct Holder { int tag; union Value v; };
```

- `union` 与 `struct` 是同一套记录文法：标签必填的前置声明形式相同（`union Value;` 也接受），
  `typedef union [Tag] { … } Alias;` 两种写法都接受，允许尾逗号，`};` 与 `}` 都可收尾。
- 标签与 struct 标签共享一张表但**类型类别不同**：`union Value v;` 与裸名 `Value v;` 等价，
  前者发射 `union <C 名>`，裸名由编译器补回 `union` 前缀。命名空间 mangling 同 struct。
- `pub union` 的声明进入依赖单元的生成头文件，消费单元按裸名引用。
- **没有 `use` 子句**：union 的成员共享同一块存储，追加 vptr 字段会与用户成员冲突，因此
  `union Value { … } use Greeter;` 报 `a union cannot use a trait`。同一标签的第二个函数体报
  `duplicate union 'Value'`。
- `offsetof` 同样接受 union 类型（`offsetof(union Value, c)`），字段校验与 struct 共用一套代码；
  字段缺失报 `union 'Value' has no field 'd'`。
- 既无标签也无别名的**顶层**记录定义（`union { int a; float b; };`）没有可引用的类型名，
  不在本文描述的范围内；作为**成员**出现的匿名 struct / union 见 §4.18。

### 4.16 `goto` 与标签（ct-ast）

```c
static int find(int n) {
    int i;
    int found;

    found = -1;
    for (i = 0; i < n; i++) {
        if (i * i == 9) {
            found = i;
            goto done;
        }
    }
done:
    return found;
}
```

- 语句层接受两条 C 的跳转形式：`goto <label>;` 与 `<label>:`。生成物同形：标签独占一行，
  `goto` 原样发射。
- 标签是**函数作用域**：同一函数内重复的标签报 `duplicate label '<name>'`（即使分处不同的块）；
  `goto` 的目标必须出现在同一个函数里，否则在函数体解析结束时报
  `label '<name>' is not defined`（位置指向那条 `goto`）。不同函数可以复用同名标签。
- 标签拥有语句链，规则与 `case` 相同：从标签到下一个标签（`goto` 标签 / `case` / `default`）或 `}`
  之间的语句都属于它，发射时整条链缩进一级。连续的标签（`again: done:`）允许，第一条标签拥有第二条：
  发射为嵌套标签，语义不变。因此 `goto` 既可以向后跳（手写循环），也可以向前跳出
  多层循环或 `switch`。
- 标签后不能直接跟声明（C 的标签不构成作用域）：`again: int x;` 报
  `a declaration cannot follow a label; wrap it in a block`，把声明包进块即可。
- 标签不能直接碰 `}`（C99 要求标签后面必须有一条语句）：`again: }` 报 `a label needs a statement`。
  最省的写法是空语句 `again: ;`（见 §4.21）。
- `goto` 可以跳入 / 跳出块与循环（C 允许）。跨出 / 跨入带 `own` 的块是硬错 `a goto cannot cross a block with own`（M4 / LANG-62）；不跨该块时释放仍在块尾、`return`、`break` / `continue` 前注入。
- 标签与 `goto` 表从初始各 64 行按需倍增到 `CAP_LIMIT`；旧的 64 条功能上限已退役（S1a-0 C4）。
- 已知边界：`out:` 直接接 `case 2:` 不在子集内——标签链在 `case` / `default` 处终止，链空即按上面
  的「标签需要一条语句」报错。

### 4.17 位域（ct-ast）

```c
struct Flags {
    unsigned a : 3;
    unsigned b : 5;
    unsigned : 4;            /* 填充位：无名 */
    unsigned c : 8;
};

typedef struct {
    unsigned kind : 2;
    unsigned size : 6;
} Header;
```

- 字段可以带位宽：`<type> [name] : <宽度>;`。`struct`、`union`、`typedef struct { … }` 的匿名体
  以及 `pub` 版本都支持。
- 宽度是整数常量表达式，规则与 `case` 取值相同：数字、字符字面量、枚举成员、宏名、括号与算术 /
  位运算、一元 `- ! ~`、`sizeof`、`offsetof`。宽度**不做折叠**，原样发射，因此
  `unsigned nib : NIBBLE;`（宏为 `(1 << 2)`）与 `unsigned m : (2 + 2);` 都成立。表达式里出现
  变量（`a : (w + 1)`）报 `a bit-field width must be an integer constant`；整棵树就是单个名字时
  始终放行（可能来自 `#define`）。缺宽度报 `expected a bit-field width`。
- 名字可以省略：`unsigned : 4;` 是填充位。空名不进成员查找，不影响同 struct 的其它字段。
- 位域必须是整数类型：指针（含函数指针）与显式 `struct` / `union` 类型报
  `a bit-field must have an integer type`；typedef 别名放行，由 C 编译器判断。
- 不能是数组：`int a[2] : 3;` 报 `a bit-field cannot be an array`。
- 一条声明可写多个声明符：`unsigned a : 3, b : 5;`，与普通字段的 `int lo, hi;` 同一文法。
- 位域不写入 `structs[]` 的维度槽，因此成员访问的类型推断、普通字段的 `offsetof` 与 vptr 追加
  都不受影响；带 `use` 的 struct，vptr 字段排在该 struct 的所有位域之后。
- `offsetof` 取位域在 C 里是未定义行为，不做特殊处理。

### 4.18 匿名成员（ct-ast）

```c
struct Outer {
    int tag;
    union {
        int i;
        struct {
            short lo;
            short hi;
        };
    };
    unsigned bits : 4;
};
```

- 记录体内直接写 `struct { … };` 或 `union { … };`（**无名字**）就是匿名成员（C11）。它的成员名
  **提升**进外层记录：`o.i`、`o.lo`、`o.hi` 都按提升后的名字访问，`sizeof(struct Outer)` 由 C 计算。
- 可以嵌套：匿名 `union` 里再放匿名 `struct`，名字逐层提升。匿名成员里可以有位域，`use` 的
  vptr 字段仍排在外层记录的最后。
- 提升后的名字在解析期写进外层记录的字段表，因此成员访问的类型推断、`offsetof(struct Outer, i)`
  的字段校验、以及 trait 字段的 vptr 初始化（`.obj.__x_vptr`）都不需要第二套代码。
- 提升后重名（与已有具名字段同名，或两个匿名成员之间同名）报 `duplicate member '<name>'`。
- 两条拒绝的形态：`union { int i; } u;`（无名记录类型的**具名**字段）报
  `an anonymous record member cannot have a name; tag the record instead`；
  空的 `union { };` 报 `an anonymous record needs a member`。
- 匿名成员是 C11 语法：生成物照原样发射嵌套记录，用 C99 编译时需要编译器把它当扩展接受
  （`cc -std=c99` 下 clang / gcc 都不告警）。

### 4.19 `static` 局部变量（ct-ast）

```c
static int next_id(void) {
    static int n = 0;
    n = n + 1;
    return n;
}

static const char *greeting(void) {
    static const char *msg = "hi";
    return msg;
}
```

- 函数体内可以写 `static <type> name[dims] [= init] (, name …)*;`：对象具有静态存储期，
  跨调用保持取值，未写初始化器时按 C 规则零初始化。生成物原样发射 `static` 前缀。
- 初始化器不做折叠：是否常量由 C 编译期判断（`initializer element is not constant`）。
- 声明本身与普通局部变量相同（`declare_var` 照常登记），因此成员访问、数组下标、方法调用
  的类型推断都不变；带 trait 的 struct 仍由编译器补 vptr 初始化器
  （`static struct Pair p = { .__named_vptr = &Pair_Named_vtable };`，常量地址，合法）。
- 静态对象不归作用域管，因此：`static own …` 报 `a static local cannot be 'own'`；
  static 声明**不**进入泄漏分析，`static T *p = malloc(...)` 这种刻意的单例不会被报泄漏。
- `static` 后面必须是声明：`static;` 报 `expected a declaration after 'static'`。
- 范围外：`static` 直接跟在 `case` / goto 标签之后仍按「声明不能跟在标签后」拒绝；
  `for (static int i = 0; …)` 见 §4.21。

### 4.20 复合字面量（ct-ast）

```c
struct Point { int x; int y; };

p = (struct Point){ 1, 2 };
total = sum_point((struct Point){ 3, 4 });
tail = (struct Point){ .y = 9, .x = 8 }.y;

static struct Point make(int x, int y) {
    return (struct Point){ x, y };
}
```

- `(type){ … }` 是 C99 的复合字面量：一个**临时对象**。它可以用在赋值右侧、实参、`return`，
  也可以直接接 `.field` / `[i]` 后缀。
- 花括号里的内容按声明的初始化器处理：位置式、指定式（`.y = 9`）、嵌套花括号、字符串字面量都原样发射；
  ct-ast 不折叠初始化器，是否常量由 C 判断。
- 带 trait 的 struct 由编译器补 vptr 项：
  `(struct Pair){ 10, 20 , .__named_vptr = &Pair_Named_vtable}`。
- 类型必须是**对象类型**：`(struct P *){ … }` 报 `a compound literal needs an object type`。
- 范围外：数组类型 `(int[]){ … }`（类型文法不读 `[]`，报 `unexpected token`）；
  对复合字面量直接调 trait 方法（`((struct Pair){ … }).val()`）仍不支持——SH-110 只新增了
  **方法调用结果**（物化后，§4.5）这一种动态接收者，复合字面量仍不在白名单；先赋给变量再调用。
  类型宿主（§4.10）不受动态接收者形态限制，recipe 直接把接收者替换一次。
- 存储期由 C 决定：函数内是自动存储期，文件作用域是静态存储期，ct-ast 不做区分。

### 4.21 空语句与 `for` 首句的 `static`（ct-ast）

```c
for (i = 0; i < 3; i++) ;

if (n == 0) ;
else n = 1;

switch (i) {
case 3:
    ;
    break;
default:
    break;
}

for (static int i = 0; i < 2; i++) {
    total = total + 1;
}
```

- `;` 是空语句：`for (...) ;`、`while (c) ;`、`if (c) ; else …` 都可以写，
  也是「标签后必须有语句」的最省写法（`case 3: ;`、`done: ;`）。空语句不发射任何字符，
  外层块的 `{` `}` 照常输出。
- `for` 的首句可以写 `static` 声明：初始化只执行一次，变量跨调用保持取值，
  因此第二次进入同一 `for` 时直接以余值判断条件。
- 标准 C 的 `for` 首句只允许 `register` 或无存储类（C99 6.8.5.3），`static` 在那里是 GNU 扩展；
  ct-ast 因此把它提到一个自带的块里发射——`{ static int i = 0; for (; i < 2; i++) … }`：
  初始化仍只跑一次、名字的作用域不变，生成的 C 是标准 C99，gcc 与 clang 都接受。
- 空语句与 `for` 首句的 static 都不新增诊断；`static` 后面不是声明时沿用
  `expected a declaration after 'static'`。

### 4.22 变参函数（ct-ast）

```c
#include <stdarg.h>

static int sum_all(int n, ...);

static int sum_all(int n, ...) {
    va_list ap;
    int total;
    int i;

    total = 0;
    va_start(ap, n);
    for (i = 0; i < n; i++) {
        total = total + va_arg(ap, int);
    }
    va_end(ap);
    return total;
}
```

- 参数表末尾可以写 `...`。**自由函数与 `static` 方法**要求 `...` 前面至少有一个显式具名参数
  （`int f(...)` 报 `'...' needs a named parameter before it`）；**实例方法与动态 trait 方法**
  另见 §4.83——它们的 `self` 就是那个具名参数，因此 `void show(...)` 合法。声明与定义都支持，
  原型与 vtable 槽同样带 `...`。
- `va_list` 是内置类型词，`va_list ap;` 是普通声明，原样发射。
- `va_arg(ap, <类型>)` 是内建（第二个实参是类型，不能按普通调用解析），发射为同形调用；
  它的类型就是括号里写的类型，因此可以直接参与运算或赋给同类型变量。
- `va_start` / `va_end` 是普通调用：Ct 不声明它们，与 `printf` 一样按未知被调函数发射，
  由源文件的 `#include <stdarg.h>` 提供声明。
- struct 固有方法与动态 `trait` 方法**可以**变参（LANG-32 S3 / D-035）：trait 声明写 `...`，
  vtable 槽是 `ret (*)(void *, <具名参数...>, ...)`，impl 必须写出同样的 `...`
  （不一致报 D035-7）。实例方法允许零个显式具名参数，`self` 作 `va_start` 锚点；可变段不做
  类型与个数检查，责任在调用方（D035-W1 每 callee 一次原始 stderr）。详见 §4.83。
- `.m.ct` 里的静态 trait 仍走自己的转发规则：方法签名以 `...` 结尾时，对应 map recipe 也必须带
  `...` 把其余实参原样转发（缺任一侧分别报
  `a variadic trait method must forward '...' in its binding` /
  `this binding forwards '...' but the trait method is not variadic`）。

### 4.23 内置类型词与 `inline`（ct-ast）

```c
#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>

static volatile int ticks;

static inline int twice(int v) { return v + v; }

inline static int thrice(int v) { return v + v + v; }

static int first(int *restrict p, int n) { return p[0] + n; }

static bool positive(int32_t v) { return v > 0; }
```

> 该示例需在 `--c-boundary=allow` 下编译：strict `.ct` 禁止 `#include`，因此 `bool` / `true` /
> `false` 需由 shim 提供（或改用 `_Bool` 与 `0` / `1`）。

- 类型关键字与 C11 / C99 对齐：`void` / `char` / `short` / `int` / `long` / `float` /
  `double` / `signed` / `unsigned` / `_Bool` / `bool` / `const` / `volatile` / `restrict` /
  `struct` / `union` / `enum` / `size_t` / `ssize_t` / `ptrdiff_t` / `wchar_t` /
  `int8_t`–`uint64_t` / `FILE` / `DIR` / `va_list`。声明**原样发射**，语义由 C 与对应头文件负责。
- `volatile` / `restrict` 是类型的一部分，因此 `volatile int x;`、`int *restrict p`、
  `volatile unsigned char *reg;` 在全局、局部、字段、参数、返回值上都成立。
- `inline` 是函数说明符：顶层接受 `static inline` 与 `inline static` 两种顺序，发射为
  `static inline ` / `inline `。生成的**原型**不带 `inline`（C 允许原型与定义不同）。
- `inline` 后面不是函数（`inline int value = 1;`）报 `'inline' can only declare a function`。
- 范围外：无（`_Static_assert` 见 §4.26；`_Alignas` / `_Alignof` / `_Generic` 见 §4.35；
  `__attribute__((…))` 见 §4.36；浮点字面量见 §4.24）。

### 4.24 浮点字面量（ct-ast）

```c
double d = 1.5;
float f = 2.25f;
long double ld = 3.5L;
double tiny = .5;
double big = 1.5e3;

n = (int)9.99;              /* 截断为 9 */
```

- 支持 `<digits>.<digits>`、以点开头的 `.5`、带指数的 `1e9` / `1.5E-3`，以及后缀
  `f` / `F` / `l` / `L`。字面量按**原文**发射，因此后缀与指数写法都不会丢。
- 整数不受影响：`0x1F` / `0755` 仍按十六进制 / 八进制读成数值，并按十进制发射；
  `1...5` 里的三连点仍是范围 / 变参记号，不会被当成小数点。
- 数字字面量后**紧跟** `.` 时按 C 词法归入浮点：`5.foo()` 里 `5.` 是浮点字面量，
  `foo` 只是相邻 token，**不是**方法调用；要调方法须写 `5 . foo()`。解析器在该形态
  报 `a numeric literal followed by '.' is a float; add a space for a method call`
  （LANG-8）。
- 浮点字面量**不是**整数常量表达式：`case 1.5:` 报 `a case label must be an integer constant`
  （位域宽度、枚举值同理）。
- 范围外：十六进制浮点（`0x1p3`）；`printf` 的格式串与实参类型匹配由用户负责，与 C 一致。

### 4.25 `case` 范围标签（ct-ast）

```c
switch (score) {
case 0 ... 59:
    return 1;
case 60 ... 89:
    return 2;
case 90 ... 100:
    return 3;
default:
    return 0;
}

switch (c) {
case 'a' ... 'z':
    return 1;
case 'A' ... 'Z':
    return 2;
default:
    return 0;
}
```

- `case <low> ... <high>:` 按原样发射。两端都是整数常量表达式，规则与单值标签相同
  （`const_ok`，或整棵树是单个名字时放行）；任一端出现变量报
  `a case label must be an integer constant`。
- 范围标签与单值标签可以混排在同一个 `switch` 里；区间重叠、上下界颠倒不检查，交给 C 编译器。
- 缺下端（`case ... 5:`）在表达式位置报 `expected an expression`。
- 范围是 GNU 扩展（C23 正式化）：`cc -Wall -Wextra -std=c99` 下 clang 与 gcc 都接受且不告警，
  这是本特性的编译期依赖。

### 4.26 `_Static_assert`（ct-ast）

```c
struct Pair { int a; int b; };

_Static_assert(sizeof(int) == 4, "int is four bytes");
_Static_assert(sizeof(struct Pair) >= 8, "a pair holds two ints");

static int check(int v) {
    _Static_assert(sizeof(char) == 1, "char is one byte");
    return v;
}
```

- 文件作用域与函数体内都可以写 `_Static_assert(<条件>, "<消息>");`，生成物同形。
- 条件必须是整数常量表达式（规则同 `case` 标签），否则报
  `a static assertion needs a constant condition`；消息必须是字符串字面量，否则报
  `a static assertion message must be a string literal`。消息可以省略（C23 放宽）。
- 文件作用域的多条断言统一在「类型之后、原型之前」发射，因此断言里引用本单元上面
  定义过的 struct / enum 仍然成立；引用**后面**才定义的类型则不行。
- 判定的最终结果仍由 C 编译器给出（断言失败时是它的错误消息）。
- 范围外：无（`_Alignas` / `_Generic` 见 §4.35；`__attribute__((…))` 见 §4.36）。

### 4.27 一条声明多个字段（ct-ast）

```c
struct Buf {
    char name[8];
    unsigned len, cap;
    int *data, count;
    unsigned a : 3, b : 5;
    struct Range first, second;
};
```

- 记录体内的一条声明可以写多个声明符，共享同一类型：`int lo, hi;`、`unsigned len, cap;`。
  第一个声明符的拼写作为共享类型，后续声明符各自补上自己的星号、维度与位宽。
- `*` 只属于带它的那个声明符：`int *data, count;` 里 `data` 是 `int *`，`count` 是 `int`，
  与局部声明的规则一致。
- 位域可以成列：`unsigned a : 3, b : 5;`，每个声明符各自检查宽度与类型。
- 函数指针仍是一声明一个名字：`int (*a)(int), (*b)(int);` 报
  `a function pointer declares one name`。
- 字段表按名字逐个登记，因此成员访问、`offsetof`、匿名成员提升、vptr 追加都不受影响。

### 4.28 数组长度表达式（ct-ast）

```c
#define WIDTH 4
#define SLOTS (WIDTH * 2)

static int g_tbl[WIDTH * 2];

struct Box {
    int cells[SLOTS];
    char name[(1 << 3)];
    short pairs[WIDTH + 1];
};

int main(void) {
    int local[WIDTH + 1];
    return local[0];
}
```

- 方括号里除了数字、单个名字与空之外，还可以写**表达式**：宏乘倍数、位移、括号求和等，
  一律按源码原文发射，因此 `[MAX_NAME * 2]` 与 `[(1 << 3)]` 都成立，长度由 C 折叠。
- 单个名字若解析为枚举成员，仍按其 C 拼写（命名空间 mangling 后的名字）发射；多 token 的
  表达式不做这种归一化，原样保留。
- 维度只用于发射与「是不是数组」的判定，因此数组长度是表达式还是字面量，对成员访问、
  `sizeof`、`offsetof` 与 vptr 初始化没有区别。
- 运行期长度（VLA）同样原样发射，由 C 判断；维度里的字符串字面量不做特殊处理。

### 4.29 前缀 `++` / `--`（ct-ast）

```c
while (n && s[n - 1] == 0) s[--n] = 9;
i = *(--p);
j = ++i;                       /* j 取更新后的值 */
k = i++;                       /* k 取更新前的值 */
```

- 前缀自增 / 自减与其它一元运算符同级：操作数是再一个一元表达式，因此
  `s[--n]`、`*--p` 与独立的 `--n;` 都按 C 的读法成立。
- 值是**更新后**的值，与后缀形式相反；ct-ast 只按原顺序发射运算符与操作数。
- 没有额外限制，也不需要类型推断（与后缀形式处境相同）。

### 4.30 初始化器的长度（ct-ast）

```c
static const char *kw[] = {
    "void", "char", "short", "int", "long", "float", "double", /* ... 一整张表 */
};

static const char *notes[] = {
    "单个列表项也可以是长字符串，整项保留",
    "short"
};
```

- 花括号初始化器不再受节点的 160 字节 `text` 字段限制：捕获、单个列表项与重写后的
  文本各用按需缓冲（初值分别为 4 KiB / 4 KiB / 16 KiB，倍增到形式上限 `TEXT_LIMIT`
  = 65536 字节），最终文本存进 arena 的字符串池。
- 因此关键字表、消息表这类长列表，以及由长字符串组成的列表项，都能完整保留。
- 单个初始化器文本超过形式上限报 `error: initializer text exceeds 65536 bytes`
  （资源保护，可增长到 65536）；初始化器本身不静默截断。arena 字符串池写满时仍报
  `error: initializer is too long`，同样不截断。
  表达式位置的字符串字面量同样在超过形式上限时报硬错
  `string literal exceeds 65536 bytes; split it`；相邻字面量会先拼接。

### 4.31 变参函数指针（ct-ast）

```c
typedef int (*logger_fn)(const char *fmt, ...);

struct Sink {
    const char *name;
    logger_fn log;
};

static logger_fn g_log = say;
static logger_fn tbl[2] = { say, say };

p = counts;                 /* 局部变量同样可以指向变参函数 */
r = p(2, 3, 4);
s.log("sink %s %d\n", s.name, r);
```

- `...` 属于函数指针**签名拼写**的一部分：它连同其余参数一起写进 `(*)(…)`，因此
  typedef、结构体字段、指针数组与局部声明都自动带上它（§4.22 已说明 `...` 的含义）。
- 函数指针的 `...` 前面必须至少有一个具名参数：`(...)` 与 `(void, ...)` 都报
  `a variadic function pointer needs a named parameter before '...'`。这与 §4.22 对自由函数 /
  `static` 方法的要求一致；§4.83 的实例方法与动态 trait 方法额外满足它，因为它们的 vtable 槽
  把 `void *self` 写成第一个具名参数（`ret (*)(void *, <具名...>, ...)`）。
- 通过指针调用就是普通调用，多余实参原样透传；Ct 不检查实参类型（与 `printf` 一致）。

### 4.32 逗号表达式（ct-ast）

```c
i = 1, j = 2;
for (i = 0, j = 10; i < 3; i++, j--) sum = sum + j;

bump(&i), bump(&j);
x = (i++, j * 2);              /* 取值位置要加括号 */
```

- 一个完整表达式可以是若干「赋值表达式」用 `,` 连成的列表：从左到右求值，值是最后一项。
- 接受的位置：
  - 表达式语句、以及 `for` 的初始化子句与步进子句（三者共用同一个解析入口）。每个操作数
    按赋值表达式解析，所以 `i = 1, j = 2` 就是 `(i = 1), (j = 2)`，与 C 的读法一致；
  - **括号内的取值位置**：`x = (a, b);`、`f((a, b))`、`while ((a, b))`。此时列表就是一个
    普通表达式，值取最后一项；括号里的操作数也可以是赋值（见 §4.34）。
- 生成物把列表写成 `(a, (b, c))`：右结合只是解析产物，求值顺序仍是左到右。
- 仍然不做：`for` 条件子句里**不带括号**的逗号（`for (; a, b; )`）。实参之间的 `,` 永远是
  分隔符，要写取值逗号必须加括号。

### 4.33 头文件里的类型名（ct-ast）

```c
#include <time.h>

static time_t g_base;

struct Stamp {
    time_t when;
};

static void show(time_t t) { printf("%ld\n", (long)t); }

int main(void)
{
    time_t now;                /* 未知类型 + 名字 */
    time_t *ref;               /* 未知类型 + `*` + 名字 */
    now = 7;
    ref = &now;
    show(*ref);
    return 0;
}
```

- Ct 不展开 `#include`，头文件里的 typedef 对解析器就是未知名字。在声明位置上，
  「未知标识符 + 声明符名」的序列按类型处理，拼写原样发射，是否真是类型交给 C 编译器判断。
- 判据：该名字既不能是已登记的类型（struct / union / enum / trait / typedef），也不能是
  已声明的变量或函数，还不能是语句关键字。所以 `return found;`、`goto done;`、
  `own Box *b` 仍按语句解析，`a * b;`（`a` 是变量）仍是表达式。
- 转换与 `sizeof` 里同样可用：`(time_t)raw`、`(time_t *)&t`、`sizeof(time_t)`。
  判据比声明位置更严——括号里的名字必须紧跟 `)`（可隔着若干 `*`），并且既不是
  已声明的变量 / 函数，也不是全大写宏常量。因此 `(f(x))` 仍是被括号包住的调用，
  `(MAX) + 1` 仍是表达式。
- 头文件里的 `enum` 常量不走这两条判据：`enum` 的定义不解析，普通表达式里会被当作未声明变量
  （全大写拼写除外），见 §4.43。

### 4.34 表达式里的赋值（ct-ast）

```c
while ((c = getchar()) != EOF) { … }
if ((n = parse(line)) > 0) { … }

x = (a = b = 0);          /* 右结合 */
y = (arr[0] = 4) + 1;     /* 下标目标 */
z = (p->n = 7);           /* 成员目标 */
w = (a += 2);             /* 复合赋值 */
```

- 括号里，以及 `if` / `while` / `do … while` / `switch` / `for` 的条件里，赋值可以当作
  取值使用：`(c = getchar())` 的值就是赋进去的值；`a = b = 0` 右结合；`+=` 等复合赋值同样可用。
- 语句层的赋值完全不变：`x = 1;` 仍由语句解析，生成物不加括号。
- 目标必须是变量、成员、下标或解引用，否则报 `assignment target is not assignable`。
- 目标是 `own` 变量时拒绝：`an 'own' variable can only be assigned in a statement`。
  所有权（AutoDrop / 泄漏分析）只在语句层记账，值位置的赋值会绕过它，所以宁可报错。

### 4.35 C11 对齐与泛型选择（ct-ast）

```c
_Alignas(16) int g_a;            /* 文件作用域 */
static _Alignas(16) int g_b;

struct Frame {
    _Alignas(8) int kind;
    int size;
};

int main(void)
{
    _Alignas(16) int local;      /* 块作用域 */

    printf("%d\n", (int)_Alignof(double));   /* 只接受类型名，不接受操作数 */

    int n = 0;
    double d = 0.0;
    int kind_n = _Generic(n, int: 1, double: 2, default: 3);   /* 1 */
    int kind_d = _Generic(d, int: 1, double: 2, default: 3);   /* 2 */
    return 0;
}
```

- `_Alignas(…)` 是类型拼写的一部分：解析器把它**原样**放到声明类型之前，全局、局部、字段、
  参数、`typedef` 五个入口因此自动生效，不需要额外语法。生成物写成
  `_Alignas ( 16 ) int x`，是否合法由 C 编译器判断。其他说明符仍写在前面
  （`static _Alignas(16) int g;`）；`_Alignas(16) static int g;` 这种顺序不在子集内。
- `_Alignof(type)` 与 `sizeof(type)` 共用一个节点，只接受**类型**形式：写 `_Alignof x`
  报 `_Alignof needs a type in parentheses`（C11 本来也只允许类型）。
- `_Generic(…)` 整段透传：控制表达式与每个分支都交给 C 编译器（各 token 之间补一个空格），
  类型匹配与分支选择都由它完成。Ct 不读分支，所以分支里的 trait 调用、装箱等重写
  **不会发生**——分支要写成 C 编译器自己能接受的代码。
- 三者都由 ct-ast 解析并重新发射。生成的 `.c` 保留 C11 拼写，
  因此构建它的 C 编译器需要接受该写法（clang 与 GCC 都可以）。

### 4.36 GNU `__attribute__((…))`（ct-ast）

```c
static void trace(const char *fmt, ...) __attribute__((format(printf, 1, 2)));

int g_tick __attribute__((aligned(16)));

struct Frame {
    int kind __attribute__((aligned(8)));
    int size;
} __attribute__((packed));

typedef int word __attribute__((aligned(8)));

static int twice(int n __attribute__((unused))) { return 2 * n; }
```

- `__attribute__((…))` 是 GNU 扩展，Ct 只负责把它**原样带进生成物**：属性列表（含
  `format(printf, 1, 2)`、`aligned(8)` 这类嵌套实参）按 token 原文捕获，连续的多个
  `__attribute__` 组一起捕获，在声明的**同一尾部位置**重新发射；语义完全交给 C 编译器。
- 接受的位置：函数声明与定义（参数表之后、`;` 或 `{` 之前）、形参（名字/维度之后）、
  结构体字段（名字/维度之后；位域的宽度之后）、全局变量（声明符之后、`=` 之前）、
  `typedef` 别名之后、`struct` / `union` / `enum` 定义体的 `}` 之后，以及**声明符之前的前缀写法**
  （`__attribute__((unused)) static int x;`）与**局部变量**（前缀或尾部写法）。
- 边界：`impl` 方法与 trait 方法上的属性仍不在子集内。未闭合的属性列表报
  `unterminated __attribute__`；同一声明同时写在两个捕获位置报
  `duplicate __attribute__ on one declaration`。
- 生成的 `.c` 保留属性原文，因此构建它的 C 编译器需要认识它（clang 与 GCC 都接受）。

### 4.37 整数字面量后缀与其余 C 拼写（ct-ast）

```c
_Noreturn void stop(void);
static_assert(1 + 1 == 2, "arithmetic works");

unsigned long a = 0xFFu;      /* 大小写不限 */
long b = 0777L;
unsigned long long c = 1ULL;  /* 写法顺序不限：uLL / LLu / lL 都成 */

static int mix(const int *__restrict a, int *__restrict__ b) { return *a + *b; }
```

- 整数字面量接受 `U` / `L` / `UL` / `LL` / `ULL` 及其任意大小写与顺序（十进制、十六进制、
  八进制同路径）。后缀只影响**数值与类型**，不保留原拼写：发射时按数值重新写成十进制
  （`0xFFu` → `255U`、`16l` → `16L`、`0777L` → `511L`），不要依赖生成物里出现原字面量。
- 非法组合（`U` 多于一个、`L` 多于两个）报 `an integer suffix may be U, L or LL`。
- 值仍存放在 `long` 里：超过 `LONG_MAX` 的 `ULL` 字面量会按 `long` 回绕，这是既有的容量
  边界（与浮点字面量按拼写保留的做法不同）。
- `static_assert` 是 `_Static_assert` 在 C23 / `<assert.h>` 下的同义拼写，两者都接受，
  生成物统一写 `_Static_assert`。
- 函数声明的 `_Noreturn` 以**第一处声明**为准：`_Noreturn void f(void);` 之后的
  `void f(void) {}` 不会把它抹掉。
- `__restrict` / `__restrict__` 与 `restrict` 同义，原样保留在类型拼写里。

### 4.38 头文件里的写法顺序（ct-ast）

```c
_Atomic(int) counter;                          /* 也可写 _Atomic int */
_Alignas(16) static int aligned;
__attribute__((aligned(32))) static int tagged;

__attribute__((unused)) static int helper(int n);   /* 原型在前，定义不带属性 */

int main(void)
{
    _Alignas(8) static int local;
    __attribute__((unused)) int spare = 7;
    int trailing __attribute__((unused));

    printf("%d\n", (int)sizeof(_Atomic(int)));
    return 0;
}
```

- `_Atomic(type)` 与裸 `_Atomic` 都作为类型拼写原样保留，声明、块作用域、cast 与 `sizeof`
  都能识别；原子语义完全由 C 编译器负责。
- `_Alignas(…)` 可以写在存储类**之前**（文件与块作用域都接受）。发射统一为规范顺序
  `static _Alignas ( 16 ) int aligned;`；同一声明写两次报
  `duplicate _Alignas on one declaration`。
- GNU `__attribute__((…))` 可以写在**声明符之前**：全局变量、函数原型 / 定义、局部变量；
  局部变量也接受尾部写法。无论源里写在哪一侧，发射都放在声明尾部（局部变量的 `=`
  之前）。同一声明两侧都写报 `duplicate __attribute__ on one declaration`；属性后面
  不是声明时报 `an attribute must prefix a declaration`。
- `_Atomic(type)` 的括号未闭合报 `unterminated _Atomic`。
- 边界：`typedef` / `trait` / `impl` / 记录定义上的属性仍不在子集内；`_Alignas` 的语义
  （能否用于某个对象）由 C 编译器判断。

### 4.39 trait 默认方法（第三十六批，仅 ct-ast）

```ct
trait Logger {
    int write(char *buf, int len);                 /* abstract */

    int write_all(char *buf, int len) {            /* default */
        int sent = 0;
        while (sent < len) sent = sent + self->write(buf + sent, len - sent);
        return sent;
    }
}

struct Conn { int fd; } use Logger;                /* 全 default：impl 整块可省 */

impl Logger for Conn {
    int write(char *buf, int len) { return send(self->fd, buf, len); }
}
```

- 展开语义：默认体在**每个采纳点**各展开一份，函数名仍是 `<Struct>_<Trait>_<method>`，
  vtable 槽与普通 impl 方法一致；`self->other()` 沿用既有派发规则生成
  `_self->__<trait>_vptr->other(_self, …)`。不共享一份，也不新增派发路径。
- `self` 在默认体里是 `struct <S> *`：可读字段、可派发兄弟方法、可调自由函数。采纳的 struct
  由 `use` 决定，所以同一 trait 被两个 struct 采纳时生成两份实现。
- 覆盖优先级：impl 显式方法 > 默认方法。抽象方法仍必须实现，缺失仍报
  `trait method 'x' is not implemented for struct 'S'`；全 default 的 trait 只写 `use` 即可
  （外来类型写空 `impl T for S { }`，见 D-3）。
- 诊断：默认体互相派发成环、没有抽象叶子时报
  `trait 'T' has no non-default method to break the cycle`（位置在 trait 声明行）；默认体在某个
  struct 上不成立（例如用了 `self->fd` 而该 struct 没有 `fd`）时报
  `trait T::m (declared at <path>:<line>) cannot be expanded for struct S: <reason>`，
  指回 trait 声明而不是采纳点。
- 边界：不做字段注入、不做 supertrait、不做 trait 层共享默认体；`Drop` 不受影响。

### 4.40 `borrow` 与 `Handback`（Phase 5 续，仅 ct-ast）

`borrow` 与 `own` 一样是**上下文关键字**：只在参数列表或语句行首被识别，其它位置仍是普通标识符
（函数名 `borrow` 不受影响）。它表达「这个指针是借来的：出口归还，绝不释放」。`Handback` 是
**内建 trait**（照 `Drop` 处理：无 vptr、无 vtable，只发 `<S>_Handback_handback`），用户不自己声明。

```c
struct Conn { int fd; int in_use; } use Handback;

impl Handback for Conn {
    void handback() { self->in_use = 0; }      /* 归还：对象仍活着 */
}

void render(borrow struct Conn *c)             /* 阶段一：参数注解，代码生成零变化 */
{
    printf("%d\n", c->fd);
}

int main(void)
{
    borrow struct Conn *c = acquire(0);        /* 阶段二：声明 + 出口自动归还 */
    render(c);
    return 0;                                  /* → if (c) { Conn_Handback_handback(c); c = 0; } */
}
```

| 源码形态 | 处理 |
| --- | --- |
| 参数 `void f(borrow Request *r)` | 去掉 `borrow`；参数登记为借用（代码生成不变） |
| `borrow Conn *c = expr;` | 去掉 `borrow` 后照常声明；登记为借用 |
| 声明作用域的闭合 `}` / **每个** `return` 之前（分支内、行内均可，无位置要求） | 插入 `if (c) { Conn_Handback_handback(c); c = 0; }`（与 `own` 共用一张表，按声明逆序） |
| `delete c;`（`c` 是借用） | 编译错误：借用对象不归本作用域 |
| `g = c;` / 外层局部 `x = c;` | 编译错误：借用的生命期比目标短 |
| `c = other;`（借用句柄重新赋值） | 编译错误：会静默丢失归还动作 |

约束与限制：

- 参数与声明都必须是**结构体指针**；数组、`static` 局部、`switch` 体内一律报错；文件作用域直接用
  `borrow` 报 `'borrow' is only allowed inside a function body`。
- 借用句柄**不可重新赋值**，也**不可存入** `static` 局部或文件作用域变量（一律编译错误）——
  这三条都会让归还动作静默丢失。
- 声明必须带初始化式，且类型须 `use Handback` 并已有 `impl Handback for S`；缺失即报错
  （不提供默认空体，否则「归还」会静默变成空操作）。
- 出口注入与 `own` 同构：**不释放内存**，只调 `handback` 并置空——归还后对象仍在池里，可能被他人借走。
- `return c;`（局部借用逃逸）报 `warning: a borrowed pointer escapes through 'return'` 并**取消注入**；
  `return r;`（借用参数逃逸）只警告。
- `Handback` 实现在**被借出的对象**上（出口时编译器只有 `T *c`），与 `Drop` 一致。
  但结构体表按**翻译单元**重建：`impl Handback for S` 必须与 `borrow` 同单元，跨单元借用会报
  `struct '<S>' uses trait 'Handback' but this unit has no impl`（与 `Drop` 的跨单元限制同源）。
- 已知限制（诚实标注）：`store(c)`（实参未标 `borrow`）与字段级 `s->p = c` 不检查；`goto` 跨过声明
  静默失效；不区分池对象与栈对象。**不要宣称「有了 borrow 就不会悬垂」**。

诊断文本（英文、小写、无句号、标识符单引号）：

```text
'borrow' is only allowed inside a function body
'borrow' requires a struct pointer parameter
'borrow' requires an initialiser of struct pointer type
struct '<S>' does not use trait 'Handback'
struct '<S>' uses trait 'Handback' but this unit has no impl
a borrowed pointer cannot be deleted
a borrowed pointer cannot be reassigned
a borrowed pointer cannot be stored in '<name>' (its scope outlives the borrow)
'borrow' is not supported inside a switch
'borrow' does not support arrays
a static local cannot be 'borrow'
warning: a borrowed pointer escapes through 'return'
```

设计与实现说明见 [design/borrow.md](history/design/borrow.md)。

### 4.41 raw 透传（`#ct-raw`，Phase 17.3，仅 ct-ast）

ct-ast 逐节点重新生成 C，因此它无法重写的 C 片段（宏、手写函数、`#pragma`）需要一个显式的
原样通道：`#ct-raw` 与 `#ct-endraw` 之间的一切**逐字节**进入生成的 `.c`，从不经过词法/语法分析。

```c
#include <stdio.h>

#ct-raw
#define TRIPLE(x) ((x) * 3)
static int raw_helper(int n)
{
    return n + 1;
}
#ct-endraw

int main(void)
{
    printf("%d\n", TRIPLE(raw_helper(2)));
    return 0;
}
```

| 形态 | 处理 |
| --- | --- |
| `#ct-raw` 单独一行且**位于第 1 列** | 打开块；块内容按源顺序插入顶层声明的流中 |
| 块内任何文本 | 原样复制到字面量池，发射时逐个字节写出（不 token 化、不补空格） |
| `#ct-endraw` 单独一行且位于第 1 列 | 关闭块；生成的 `.c` 在块后写 `#line <块后第一行>`（仅 `--line` 或驱动要求时） |
| `--no-line` | 块文本照旧原样发射，只是不写 `#line` 重锚 |
| `.h.ct` 单元 | 块只进 `.c`，不进 `.h` |

约束与诊断：

- 一个块最多 **65536 字节**（形式上限 `TEXT_LIMIT`，超限报 `raw block exceeds 65536 bytes`）。
  块字节本来就写进可增长的 arena 字面量池，没有定长缓冲；65536 是资源保护，不是语言上限。
- 标记必须在**第 1 列**（`  #ct-raw` 报 `#ct-raw must start at column 1`），其后只允许空白。
- 未闭合在**起始行**报 `unclosed #ct-raw (expected #ct-endraw)`；孤立的 `#ct-endraw` 报
  `#ct-endraw without #ct-raw`；关闭行后跟非空白文本报 `unexpected text after #ct-endraw`。
- 只在普通 `.ct` / `.h.ct` 单元可用：`.m.ct` 的 prologue 白名单仍只放行 `#include` / `#define`。
- 退役代际按行透传会原样输出块内容；本规定只约束 ct-ast。编译器**自身源码**
  （`selfhost/ct-ast/**`）不得使用块，由 `selfhost/check-ast.sh` 的护栏检查。

### 4.42 类型别名 `type`（Phase 20，仅 ct-ast）

映射单元常需要给自己映射的 C 类型起一个可读名字。过去这个只能在 `.shim.h` 里写 `typedef`
（于是名字变成真实的 C 类型）；`type` 声明把它变成**纯编译期同义词**：

```c
namespace png;

pub type PngReader = struct ct_png_reader *;

pub trait Reader { int width(); }
map trait Reader for type PngReader { width(r) -> ct_png_width(r); }
```

每次出现 `PngReader` 都展开成底层拼写（这里 `struct ct_png_reader *`），生成的 C 里只有底层
类型，**不发射任何 typedef**。

- **星号归属**：别名只替换源码中写的那个名字，名字后手写的 `*` 原样保留。因此
  `pub type T = struct S;` 让 `T *` 与 `struct S *` 同键；`pub type T = struct S *;` 让裸 `T`
  与 `struct S *` 同键。用别名替换 shim 里的 `typedef struct S S;`（源码到处写 `S *`）时必须用
  前一种，否则每个使用点都会多出一层指针。
- **允许的位置**：只有 `.h.ct` 与 `.m.ct`。普通 `.ct` 不可被 import，别名无法传播，故报
  `a type alias is only allowed in a .h.ct or .m.ct unit`。`.m.ct` 里的别名必须是 `pub`，
  否则报 `a type alias in a .m.ct unit must be 'pub'`（映射单元没有私有接口）。
- **语法**：`[pub] type Name = <类型>;`。`type` 是上下文关键字，只有 `type IDENT =` 这一形状
  进入别名分支，`type` 作类型名或变量名的旧写法不受影响。右侧走与普通声明相同的类型读取器，
  因此 `struct` / `enum` / `union` 限定、指针与整型同义词规范化都会发生。
- **目标可以是不透明的 C 类型**：右侧出现本单元没声明过的名字（`sqlite3_stmt`、`FILE`）时按
  不透明 C 拼写保留。这是用别名替换 shim typedef 的地基。
- **在 host key 之前展开**：接收者的静态类型与 `for type` 的主机拼写都先展开别名，再做 §4.10
  的规范化文本比较。于是 `map ... for type SqliteStmt` 与 `map ... for type sqlite3_stmt` 是
  **同一个宿主**，不会产生两条平行映射。两者与同一 trait 的同名方法同时存在时，声明期不报错，
  调用点报 `ambiguous type-host map for method '<m>' on type '<key>': '<p1>' and '<p2>'`
  （与现有 map 的懒失败行为一致）。
- **可见性**：与 `map` 和 C 头文件一致，走 **import 传递闭包**——import 了 `a`，则 `a` import
  的单元导出的别名都可见；只导出 `pub` 别名，私有别名不跨单元。
  - 本单元使用但未 import：`type alias 'Text' is declared in <path>:<line> but this unit does not import it`。
    只有 `pub` 别名会给出这条诊断；其它单元的私有别名按不透明 C 拼写处理。
  - 两个可达单元导出同名不同目标：`type alias 'X' is exported by both <p1> and <p2>`；同名同目标
    视为同一个同义词，不报错。
- **声明顺序**：同一单元内先声明后使用。使用点早于声明：
  `type alias 'Text' must be declared before it is used`。解析器在单元开头预扫描顶层
  `type IDENT =`，因此这条诊断针对的是别名而不是“未知类型”。
- **循环**：`pub type A = B; pub type B = A;` 报
  `type alias cycle: 'B' -> 'A' -> 'B'`（在形成闭环的那条声明上报，链从该声明开始）。
- **与已有名字冲突**：与 struct / trait / typedef 同名报
  `type alias 'X' conflicts with an existing type`；同单元重复声明报
  `duplicate type alias 'X'`；与 `import a::b::C as D;` 的 `D` 同名同样按冲突处理。
- **目标不能是 trait**：类型宿主需要具体拼写，别名指向 trait 报
  `type alias 'X' cannot name a trait`。
- **与 `import ... as` 的分工**：`import a::b::C as D;` 给**已导出的类型名**换一个本地引用名；
  `type D = C;` 给**任意类型拼写**（包括不透明 C 类型、指针）起同义词。前者只能指向被导入单元
  导出的名字，后者不看导出表；两者同名时按上一条报冲突。v1.6.0 起 `as` 还可绑定静态 map trait
  （type class），见 §4.42.1。
- **不产生 C**：别名不发射 typedef、不进 `--emit-map`、不改变生成的 `.h`；消费者的 `.h` / `.c`
  里看到的始终是底层拼写。单文件编译（不解析 import）只能看到同一单元内的别名。

诊断一览：

| 情形 | 消息 |
| --- | --- |
| 普通 `.ct` | `a type alias is only allowed in a .h.ct or .m.ct unit` |
| `.m.ct` 非 `pub` | `a type alias in a .m.ct unit must be 'pub'` |
| 使用早于声明 | `type alias 'X' must be declared before it is used` |
| 未 import 的 `pub` 别名 | `type alias 'X' is declared in <path>:<line> but this unit does not import it` |
| 两个单元导出同名异目标 | `type alias 'X' is exported by both <p1> and <p2>` |
| 与已有类型 / 导入别名重名 | `type alias 'X' conflicts with an existing type` |
| 同单元重复 | `duplicate type alias 'X'` |
| 循环 | `type alias cycle: '<first>' -> … -> '<first>'` |
| 目标为 trait | `type alias 'X' cannot name a trait` |

### 4.42.1 `import ... as` 的目标与两条 import 路径（v1.6.0）

`import a::b::C as D;` 的 `C` 可以是导入单元导出的任何可导入名字：struct / union / enum /
typedef / trait / `.m.ct` 静态 map trait。别名行保存 `D -> {C 的 C 名, 目标源全名, 种类}`，
种类取 type / trait / static trait。

- **类型位置**：只换本地引用名，行为同 §4.42；
- **静态 trait 的 `D.m(...)`**：还原为限定静态 trait 调用——宿主 `a::b::C`、方法 `m(...)`
  （§4.10 的 namespace host 形态），不产生 iface / vtable。目标没有 namespace host（如 `CharStr`）时给
  固定文案 `a static trait alias has no host to call '<m>'; call it on a concrete value`；
- **动态 trait**：仍只作 iface 类型，别名不做运行时多态。

**两条 import 路径**。一个 import 路径有两种合法布局，解析器都探测：

| 布局 | 例 | unit |
| --- | --- | --- |
| 整条路径是 unit | `std::io::Stdout` | `std/io/Stdout.m.ct` |
| 父路径是 unit、最后一段是导出名 | `app::model::Point` | `app/model.h.ct` |

两条都存在时报 `import '<path>' is ambiguous: both '<A>' and '<B>' are units`；都不存在时
保留 `cannot resolve import '<path>'`，`<path>` 是整条源码路径（不再是被截断的 `std/io`）。
`core/` 只按整条路径走内置层（§4.81），不参与父路径探测。

诊断（固定文案，不新增 `E-*`）：

| 情形 | 消息 |
| --- | --- |
| 两条路径都缺 | `cannot resolve import '<path>'` |
| unit 与整条路径 unit 同名 | `import '<path>' is ambiguous: both '<A>' and '<B>' are units` |
| `as` 目标是函数 / 全局 | `import alias target '<X>' is a function, not a type or static trait` |
| `as` 目标未导出 | `the imported unit does not export that name` |
| 同一别名两个目标 | `one alias names two imports` |

### 4.43 外部 C 符号：Ct 认识哪些、不认识哪些（DOC-64）

Ct 没有预处理器：`#include` 只按整行透传到生成物，头文件内容不参与解析。因此一个来自 C 头文件的
名字能否在 Ct 源码里使用，取决于 Ct 自己的判据，而不是头文件写了什么：

| 头文件里的东西 | Ct 的判据 | 典型用法 |
| --- | --- | --- |
| 全大写标识符（`MAX_SIZE`、`EOF`、`SEEK_SET`） | 按宏放行：不展开，原样发射 | `buf[MAX_SIZE]`、`x == EOF` |
| `typedef` 类型名（`time_t`、`size_t`） | 按类型放行（§4.33） | `time_t now;`、`(time_t)raw` |
| 函数声明（`getchar`、`strlen`） | 按普通函数调用 | `c = getchar();` |
| `stdin` / `stdout` / `stderr` | 三个特例名字直接放行 | `fputs(s, stdout)` |
| `errno` | **不放行**，需自己写 `extern int errno;` | 声明后 `return errno;` |
| `struct` / `union` / `enum` 的**类型名** | 只认识 Ct 自己定义或登记的标签（§4.33） | `struct tm *t;` |
| **`enum` 常量**（`Fast`、`Severity_Warn`） | **不认识**（恰好全大写的除外，见下） | `x == Fast` → `error: use of an undeclared variable` |
| 小写 `#define`（`#define limit 4`） | 不展开、不放行，同样是未声明变量 | 换成全大写名或走 shim |

- 全大写是**纯拼写启发式**：`SEEK_SET` 能过，只是因为它长得像宏，被原样发射、交给 C 编译器求值——
  这不代表 Ct 解析了那个 `enum`。同一头文件里若有 `enum Mode { Fast, Slow };`，`x == Fast` 立刻报
  `error: use of an undeclared variable`（解析期诊断，`ct build` / `ct check` 都失败）。
- 数组长度是例外：`int a[Fast];` 里的单个裸名按常量放行并原样发射（§4.28）；**普通表达式与 `case`
  标签不放行**——`case SEEK_SET:` 能过只因为它是全大写，`case Fast:` 会报未声明变量。
- 想让 Ct 侧直接调用 enum 常量，用映射单元 + 伴生 C shim 包一层（五行即可）：

```c
/* posix/seek.shim.h —— 与 seek.m.ct 同目录、同基名 */
#include <fcntl.h>
static inline int ct_seek_set(void) { return SEEK_SET; }
```

```c
/* posix/seek.m.ct */
namespace posix;

pub trait Seek { int set(void); }

map trait Seek for namespace posix {
    set() -> ct_seek_set();
}
```

消费者 `import posix::seek;` 之后写 `posix::Seek::set()`，生成物里展开为 `ct_seek_set()`；`ct build`
会自动补 `-I posix/`（§4.10、tutorial §9.2）。把 `static const int` 直接放进 shim 头不够：声明在
头文件里，Ct 看不见；在 Ct 源码里再声明一次又与定义重复。所以推荐函数包装（或全大写 `#define` 别名）。

### 4.44 闭包（Phase 21，仅 ct-ast）

**语法**：闭包字面量 = 带类型的参数列表 + 箭头 + 表达式或块体。

```c
int apply(int base) {
    int n = 3;
    int (*add)(int x) = (int x) => x + n + base;                    /* 表达式体 */
    void (*dump)(int x) = (int x) => { printf("%d\n", x + n); };    /* 块体 */
    return add(5);
}
```

- **表面类型复用函数指针声明**：返回类型由左侧声明给出，不推断；不引入 `auto`（D21-1）。
  参数必须带类型；无参写 `()`；`void` 返回就声明 `void (*f)(…) = …`。
- 箭头只在「`)` 之后、表达式起始位置」被识别；`>=`、`==`、`->` 不受影响。
- 字面量可直接作实参（D21-14）：它必须落在被调方相邻的 `ret (*fn)(void *env, …)` + `void *env`
  参数对的起点；返回类型与逐参类型取宿主 `fn` 的签名，arity 按两项计。

**捕获语义**（D21-2）：

- 捕获集合 = 闭包体内自由出现的**外层函数 / 外层闭包的局部变量与参数**；全局变量、函数名、
  枚举常量、类型名不捕获。
- **按值捕获、创建点求值**：每个捕获在生成的 env 结构里占一个同名字段；创建时拷贝当前值。
  指针按值拷贝是浅拷贝，通过 `*p = …` 写回是允许的。
- **捕获名只读**：体内写捕获名（`=` / `++` / 复合赋值）报
  `a captured variable cannot be reassigned inside a closure`；取地址 `&n` 报
  `the address of a captured variable cannot be taken inside a closure`。
- 捕获 `own` / `borrow` 变量报 `a closure cannot capture '<name>' (it is 'own' or 'borrow')`；
  捕获另一个闭包变量报 `a closure cannot capture another closure`。
- 捕获数组报 `a closure cannot capture the array '<name>' (capture a pointer to it instead)`：
  C 的数组没有值语义，env 里的一次赋值无法完成拷贝。
- 嵌套闭包：内层从外层 env 字段读值再拷贝，不建立 env 之间的指针链。

**闭包变量是绑定，不是值**（D21-13 / D21-16）：

- 闭包变量在声明处创建，之后可以**调用**（`add(5)`），也可以把绑定本身整对交给一个 `(fn, env)`
  参数（`ring_each(add)`）：填进去的是它的 trampoline 与环境地址，参数表必须与宿主尾部一致。
  `(fn, env)` 是传输形态，不是值。
- 拷贝 / 重赋值 / 作字段或数组元素报 `this closure is a binding, not a value (inline it or use a
  struct + trait)`；作返回值报 `a closure cannot escape through 'return'`；传给不是 `(fn, env)` 对的
  位置报 `a closure argument must fill a '(fn, env)' parameter pair`，参数表不匹配报
  `this closure's parameter N is '…', but the expected type is '…'`。
- 闭包变量只能声明在函数体内；`.h.ct` 里的函数指针只是普通函数指针，不承载闭包绑定。
  全局（含 `.h.ct` 的 `pub` 全局）的初始值不能是闭包字面量，报
  `a closure cannot be stored in '<name>' (its scope outlives the closure)`。

**ABI 与生成物**：`(fn, env)` 两词，`env` 是第一个参数，与档① `impl` 的 `(void *self, …)` 同形
（D21-4）。生成物 `__ct_cl_env_<N>` / `static __ct_cl_tramp_<N>` / `__ct_cl_env_v_<N>` 发在本单元
`.c` 的文件作用域、不进 `.h`；零闭包单元逐字节不变（D21-15）。命名、`#line` 重锚与诊断的完整约定见
[closure-conventions.md](closure-conventions.md)。

**静态映射调用（Phase 25，仅 ct-ast）**：静态映射调用（类型宿主 / 命名空间宿主的静态 trait）与普通
调用同口径接收闭包实参，展开形态与四条诊断（L25-1–L25-4）见 §4.10。区别只在落位：recipe 按 `fn` /
`env` 两个槽位分别引用这个实参，必须各引用一次；环境仍是栈上的复合字面量，shim 必须在本次调用里
同步消费（见 [closure-conventions.md](closure-conventions.md)）。

**限制清单**：

| 限制 | 表现 |
| --- | --- |
| 不能进 `.h.ct` | 头文件里只有普通函数指针；闭包变量只在函数体内声明；全局 / `pub` 全局的初始值不能是闭包字面量 |
| 不能捕获数组 | C 数组没有值语义：`a closure cannot capture the array '<name>' (capture a pointer to it instead)` |
| 不能作返回值 | `a closure cannot escape through 'return'` |
| 不能作字段或元素 | `a closure cannot be stored in a field, an element or a container` |
| 闭包变量只在声明处可用 | 可以调用，或整对交给 `(fn, env)`；不能拷贝 / 重赋值 / 交给普通变量 |
| `qsort` 类 API 接不了 | 这类 C 回调没有 `void *` 环境槽，闭包无处放 env |

**`(fn, env)` 回调约定**：容器 / 算法接受闭包时，回调只有一种形态——
`ret (*fn)(void *env, …)` 且 `void *env` 紧跟其后；`env` 必须是第一个参数，容器不得保存它
（env 活不过调用它的栈帧）。没有 env 槽的 C API（`qsort`）两档都接不了；需要持久化上下文就走档①
（`struct` + `trait`；ct-pkg 的 `Callable` 签名族随该仓发布，本仓未内置）。

**未防护面**（诚实标注）：env 以 `void *` 交给不透明接收方后被保存（E8）、`goto` 跨过闭包声明
（E9），编译器都不分析。

## 5. 命名规则（稳定契约）

命名空间前缀属 ct-ast 正式支持的特性（本文不描述其语法）。

**trait 命名原则**（USER 2026-12-17，D-37）：trait 必须描述**特征**（如 `Comparable`、
`Iterable` 式的能力契约），**禁用 `XxxOps` 操作打包式命名**——一串操作的集合不是特征；
单实现接缝应使用固有 `impl S { }`（成员方法与 `static` 静态方法均可直接挂载，无需
经过 trait）。**trait 随第二实现诞生**（USER 2026-12-17，D-39）：禁止为单实现立
trait——单实现 = 固有 impl；**第二个实现真实出现的那一刻，才把接缝提升为 trait**。

| 产物 | 规则 | 示例（trait `Greeter`，struct `Person`，方法 `greet`） |
| --- | --- | --- |
| vtable 类型 | `<Trait>_vtbl` | `struct Greeter_vtbl` |
| 接口值类型 | `<Trait>_iface` | `struct Greeter_iface`（胖指针 `{ self, vt }`） |
| vptr 字段 | `__<trait 全小写>_vptr` | `__greeter_vptr` |
| 方法实现 | `<Struct>_<Trait>_<method>` | `Person_Greeter_greet` |
| vtable 变量 | `<Struct>_<Trait>_vtable` | `Person_Greeter_vtable` |
| 隐式参数 | 固定为 `self`，函数体内强转目标固定为 `_self` | — |
| 数组循环变量 | 固定为 `__ct_i`，包在自己的块内 | — |

### 5.1 源码命名约定（语言 + 标准库 + ct-pkg，稳定契约）

> 适用范围：Ct 语言自身暴露的名字（内置类型、`lib/core` 内置层）、`std` 包，以及所有 ct-pkg 包。
> 目标：同一生态不出现 `read_file` / `readFile` / `ReadFile` 三种写法。

| 类别 | 规则 | 正例 | 反例 |
| --- | --- | --- | --- |
| 函数 / 方法 | 必须 `snake_case`，以动作动词开头 | `read_file`、`to_lower`、`has_prefix` | `readFile`、`ReadFile`、`file_reader` |
| 类型（struct / union / enum / trait / 类型别名） | 必须 `PascalCase`，首字母大写；缩写按词处理 | `Vec`、`Map`、`Str`、`HttpEntry` | `vec`、`http_entry`、`HTTPEntry` |
| 小驼峰 | 任何标识符位置都不使用 | — | `readFile`、`httpEntry`、`parseJSON` |
| 变量 / 字段 / 常量 | 不得用小驼峰；默认 `snake_case` | `line_count`、`http_entry` | `lineCount`、`httpEntry` |

补充：

- 类型参数允许单大写字母（`T`、`K`、`V`），不要求拼成单词。
- 「动作动词开头」按评审判断；`get_` / `set_` / `has_` / `is_` / `to_` / `from_` 等前缀视为动词。
- **保留名（封闭清单，只豁免「动词 / 前缀开头」一条，不豁免大小写规则）**：
  - 内置层：`Vec.len`、`Vec.has`、`Vec.at`、`Map.len`、`Map.has`（`Str` 只有字段 `len` 与自由函数
    `str_len`，**没有 `len` 方法**，因此不进保留名）；
  - `std` 包：`std::str::CharStr.len`（即 `std::str.len`）、旧 `std::vec` 的 `len` / `at`、
    旧 `std::map` 的 `len`、`std::num` 的 `max` / `min`（`int` / `long` / `long long` 三个宿主）。
  这些是存量豁免（`std::num` 的两个名字是 std `0.2.0` 的既有名），不因本条改名；
  **新增查询方法不得加入本清单**，仍按动词 / 前缀规则。
- **映射层 trait 不是值类型**：`std::str::CharStr`、`std::io` 的 `Path` / `File` 挂在宿主
  （`char *` / `IoFile *`）上提供方法，名字按 trait 的 PascalCase 规则，但不得当 struct 或类型别名使用；
  `std::str` 的 `String` → `CharStr` 改名已由包侧在 0.20.0 完成（D-025）；Ct 不替包保留或改名。`Path` / `File`
  分别映射 `char *` 与 `IoFile *`，与内建 `Str` / `Vec` 无关。
- **不设「数学惯用词」类例外**：`max` / `min` 是按名字登记的存量豁免，不是一类新前缀；
  新的数学接口（`abs` / `clamp` / `sum` 等）不得据此免检，确需例外时逐个登记并留决策记录。
  理由：类别例外无法机械判定，闭名单可审计；libc 例外已有精确边界（同名直映射），不再开第二个
  模糊口子。
- 名词开头不合规：`last_error` 这类名字必须改为 `get_last_error`；`std` 已按此改。
- 小驼峰存量名（如 `findChar`、`startsWith`、`readFile`、`codepointCount`）**不进入保留名**：
  它们只适用下文的「存量按包节奏清理」，不豁免大小写规则。

**libc 直映射例外**：只有把 libc 同名函数零成本映射进来的接口，才保留 libc 拼写
（`printf`、`puts`、`fflush`、`sqrt`、`fabs` 等）。边界：

- 必须与 C 库函数同名，且展开为同名调用，不额外改变语义；
- 包装函数（增加校验、默认值、错误转换、命名空间前缀）一律 `snake_case`；例如 `print_line`
  内部调用 `puts`，该包装不得命名为 `puts`；
- 用户包不得为了规避本条把自有函数命名为 libc 名；例外只适用于 libc 映射单元。

**存量处理**：

- **新代码强制**：新增或重命名的声明必须符合上表；不合规的改动在评审阶段拒绝。
- **存量按各包自身节奏清理**：不要求一次性重命名；包维护者在自己的破坏性版本里逐步改。
- 公开 API 重命名属破坏性变更，按包版本规则升主版本并给迁移说明；涉及 ABI/生成符号的改名
  （如 `ct_buf`）单独评估，不在本条强制窗口内。
- 编译器本轮不做自动 lint；判据由评审按上表与下列规则核对。

**判据（评审用）**：

1. 函数 / 方法名匹配 `^[a-z][a-z0-9_]*$`，且首词为动词或上列查询前缀（保留名清单除外）；
2. 类型名匹配 `^[A-Z][A-Za-z0-9]*$`，缩写作 `Http` 不写 `HTTP`；
3. 任何标识符不匹配小驼峰形态（首词小写后紧跟大写，如 `readFile`）；
4. libc 例外仅限同名单映射调用；包装层不得占用 libc 名；
5. 存量文件未触碰的旧名不判失败，改动行必须合规。

## 6. 语义约束与已知问题

### 6.1 会被诊断的约束

| 约束 | 违反时 |
| --- | --- |
| `use` 引用的 trait 必须已定义（且出现在该 struct 之前） | `error: struct 'S' uses undefined trait 'T'` + `exit 1` |
| `impl` 的 trait 与 struct 必须已定义 | `error: impl for undefined trait/struct 'X'` + `exit 1` |
| struct 必须 `use` 了对应 trait 才可 `impl` | `error: struct 'S' does not use trait 'T'` |
| impl 不得出现 trait 未声明的方法 | `error: method 'm' is not declared in trait 'T'` |
| impl 必须实现 trait 的**每一个**方法（ct-ast：带默认体的方法可不写） | `error: trait method 'm' is not implemented for struct 'S'` |
| ct-ast：默认体互相派发成环、没有抽象叶子 | `error: trait 'T' has no non-default method to break the cycle` |
| ct-ast：默认体在某个采纳 struct 上不成立 | `error: trait T::m (declared at <path>:<line>) cannot be expanded for struct S: <reason>` |
| 大括号/圆括号必须配对 | `error: unterminated '{'` |
| `trait` / `impl` 头部必须完整（名字、`{`、`for`） | `error: expected trait name` / `expected '{' after trait 'X'` / `expected trait name after 'impl'` / `expected 'for' in impl of 'T'` |

**签名检查分入口**：`ct check` / `ct compile` 不比对 impl 方法签名（参数类型、个数、返回类型都原样搬运）；
`ct build` 在生成头之前比对，参数类型 / 个数 / 返回类型不一致按 L45-1 / L45-2 **硬错**（v0.45.0 起）。
普通函数调用实参的元数 / 类型：默认路径只报警告，`ct check --types` 才把类型不一致升为错误（§4.53）。
**v0.53.2 起例外**：至少一侧是**按值 `struct`** 的不一致（`char *` 传给 `Str` 形参、两个不同 struct 按值传递）
在默认路径就是**硬错**（`error: type mismatch: '<callee>' argument <n>: expected '<T>', got '<U>'`），
因为 C 无法转换、只会把同一条错误再报一次；`struct P *` ↔ `struct Q *` 这类指针不一致与算术类宽松规则保持不变。
trait / struct **重名**不是静默接受：ct-ast 报 `duplicate trait '<name>'` / `duplicate struct '<name>'`。

### 6.2 已知限制

- 变量表无类型信息；变量按**花括号块作用域**回滚（`{` 压栈、`}` 恢复），同一作用域内出现同名时取**最先**登记者（`find_var` 首命中）。
- **登记顺序 = 源码顺序**：在变量声明之前出现的方法调用不会被重写。
- **ct-ast 不保留源码注释**：整段注释连同其中的代码一起丢弃，生成物只带溯源 banner
  （若要保留需单独立项）。
- **文件作用域的对象 / 数组**：ct-ast 把 vptr 写进静态初始化式，不生成 `__ct_init` 构造器。
- 数组支持声明初值与变长数组（`int a[] = {…};`、`int a[n];`）；ct-ast 逐元素补 vptr。
- **堆对象自动初始化**（Phase 1，D1=A）：`T *p = malloc(sizeof(struct T));` / `calloc` 在声明后自动写 vptr（含嵌套字段）。
- **接口多态（ct-ast v0.53.1）**：接口**数组**支持（`T a[2]; a[0] = s;`、`T *p = a;` 按元素派发）；
  接口值 / 指针字段的**指定初始化**与语句赋值都会自动装箱；返回局部接口值已改堆复制（SH-75）。
  仍不支持的是：接口作接收者的 `into`（§4.52）、接口值元素的 `foreach` 拷贝（L29-15）、
  以及**右值表达式直接装箱**——`T t = mk();` 现在是编译期硬错（v0.53.1），
  提示 `cannot box an rvalue struct; assign it to a variable first`；不再静默发射坏 C。
- 不完整的 `struct` 头部（缺 `{`）不作为构造，按原样透传。`trait` / `impl` 是 Ct 独有关键字：行首出现且其后紧跟标识符或 `{` 即视为构造声明，头部畸形一律报错（其后是其它 token 的行，如 `impl[n] = 0;`，仍透传）。
- 顶层构造不支持嵌套。
- **生成物里「声明了但没用到」的 `static` 实体**：一个 `impl` 总会发射 `<S>_<T>_vtable`，一个
  `use Drop` 的 struct 总会发射 `<S>_Drop_drop`，即使本单元从不调用该 trait 的方法、也不 `delete`
  （ct-ast 不做跨过程可达性分析）。compile 模式下这些符号带 `__attribute__((unused))` 的 `static`
  形态；v0-PH-48 起 build 模式的 Drop 体由 owner 单元以非 `static` 发出（头文件带真原型），因此不会
  因「未使用」告警。属性与既有的 `__ct_init` 的 `__attribute__((constructor))` 同源，需要
  GCC / clang。它们**不影响**语义与运行。
- **闭包**（Phase 21，仅 ct-ast）的限制是语言规则，不是实现缺口：不能进 `.h.ct`、不能作返回值 /
  字段 / 元素、闭包变量只能调用不能搬走、`qsort` 类无 env 槽的 C API 接不了；另有 E8 / E9
  两个未防护面。见 §4.44 与 [closure-conventions.md](closure-conventions.md)。
- **「方法调用当接收者」两侧不一致**（原记「留待 Phase 24」；Phase 24 已定为**数组 range 初值**，
  本项改记「留待后续未编号阶段」）：类型宿主（§4.10）接受任意静态类型已知的
  接收者，包括方法调用结果（`s.trim().len()`）；动态派发（impl）当前拒绝接收者本身是方法调用的
  形态（`a.m().n()`），只接受变量 / 元素 / 调用 / 字段链。这是两条 lowering 的差异，不是设计意图；
  本轮只收紧类型宿主侧的误判，未放宽 impl 侧。
- **AutoDrop 的 `break` / `continue` 出口（仅 ct-ast）**：ct-ast 在 `break` / `continue` 前释放
  循环体（含嵌套块）登记的 `own`，`case … break` 只作用到 switch 基线。

### 4.45 `loop(n)` 计数循环（Phase 22，仅 ct-ast）

`loop(<count>) { … }` 是原生 `for` 的语法糖，展开恰好是：

```c
for (int i = 0, __ct_loop_n_K = (<count>); i < __ct_loop_n_K; i++) { … }
```

- **`loop` 是上下文关键字**（D22-4）：它不进关键字表，只有语句位置、且紧跟 `(` 时才特殊。
  `int loop = 3;`、`loop:` 标签、`goto loop;`、`x = loop + 1;` 仍是普通标识符。
- **计数只求值一次**：表达式绑定到私有临时量 `__ct_loop_n_K`（`K` 是发射器进程级单调的计数器），
  条件读该临时量，不会重复求值。`loop(0)` 与 `loop(-2)` 都零次迭代，不报错。
- **隐式计数器是 `int i`**：`loop` 体自成一个作用域，`i` 在解析期进入符号表，所以名字解析、
  闭包按值捕获（每轮一个快照）与遮蔽判定都和手写 `for` 一致。体内可以 `break` / `continue`、
  读或写 `i`、`i++`；体内声明的 `own` 变量在块尾、`break` 与 `continue` 前释放——正常走完
  一轮和提前跳出都会释放（与原生 `for` / `while` 相同）。
- **边界是硬错误**：`loop()` 报 `loop needs a count expression`；`loop(3) printf("x");` 报
  `loop body must be a block`；`loop(3, x)` 报
  `loop takes exactly one count; use a native for to name the counter`。
- **遮蔽只判 `loop` 套 `loop`**（D22-5）：内层 `loop` 遮蔽外层隐式 `i` 时，编译模式打印
  `warning: loop shadows the outer 'i'; use a native for to name the inner counter`，
  `ct check` 下记为 `loop_shadow` 错误。体内手写 `int i` 或原生 `for` 是普通 C 遮蔽，不诊断。
- **静态可判定的非整数计数**按实参类型规则（kind 5）告警：编译模式
  `warning: type mismatch: 'loop' count must be an integer (got 'double'); the value is converted to int`，
  `ct check` 下为错误；仍然按 C 规则转成 `int` 运行。类型判不准时保持沉默。
- 生成物是**单行** `for`，不新增逐语句 `#line`，因此生成行号与源行号不保证逐行对齐。
- 双界形式 `loop(a..b)` 见 §4.46（Phase 23）；AST 里 `b == -1` 是单界哨兵。

### 4.46 `loop(a..b)` 半开区间循环（Phase 23，仅 ct-ast）

`loop(<start>..<stop>) { … }` 是显式起点的计数循环，展开恰好是：

```c
for (int __ct_loop_n_K, __ct_loop_hi_K,
         i = ((__ct_loop_n_K = (<start>)), (__ct_loop_hi_K = (<stop>)), __ct_loop_n_K);
     i < __ct_loop_hi_K; i++) { … }
```

- **区间左闭右开** `[a, b)`：`i` 从 `a` 起、取到 `b - 1`。`b <= a` 零次迭代，不报错、不告警。
  不做反向、不做步长、不做闭区间。
- **两个边界各求值一次，先 `a` 后 `b`**。两个赋值写在 `i` 的**同一个**初始化器里，由逗号运算符
  保证从左到右求值（C99 §6.5.17）；上界存进私有临时量 `__ct_loop_hi_K`，循环中改 `a` / `b`
  读的变量不影响本轮次数。这里**不依赖**同一声明内多个声明符初始化器的求值次序——C99 §6.7.8
  并未规定该次序。
- **`i` 仍是单个可写 `int`**，作用域、`break` / `continue` / `return`、`i--` / `++i`、`own` 的
  释放（块尾、`break` / `continue` 前）全部与 `loop(n)` 相同。闭包在体内按值
  捕获 `i`，每轮一个快照。
- **`loop(0..b)` 与 `loop(b)` 等价**（D23-2）：下界是字面量 `0` 时在解析期折成单界形态，
  生成物逐字节相同。折叠只看 `N_NUM == 0`，不看后缀：`0L..n`、`0x0..n` 也会折叠；
  `-0..n` 与 `0+0..n` **不**折叠（等价于前者，但规则是纯语法的，不做常量折叠）。
- **`..` 是单个 token**：`2..8` 不会被切成浮点 `2.` + `.8`；`...` 仍是三连点 token。
  `loop` 仍是上下文关键字，`int loop = 3;`、`loop:`、`goto loop;` 不受影响。
- **边界必须是整数**：`loop(..b)` / `loop(a..)` 报 `a loop range needs both bounds`；
  `loop(1..2..3)` 报语法错误；指针、数组、`struct` / `union` 值、函数指针作为边界是硬错误
  （`a loop bound must be an integer (got 'int *')`，数组变量为 `(got the array 'a')`，
  数组字段等其他数组形式给出类型串，例如 `(got 'int[2][3]')`）。
  这条对 `loop(n)` 同样生效——Phase 22 里 `loop(arr)` 曾静默通过。
- **静态可判定的非整数标量**（`float` / `double` / `void`）沿用 L22-5：编译模式一条
  `type mismatch` 警告、`ct check` 下为错误，仍按 C 规则转成 `int` 运行。两条边界各报一次。
- **边界存进 `int`（D23-7）**：`i` 与临时量都是 `int`，`size_t` / `long` 超出 `INT_MAX` 的边界
  按 C 的转换规则截断，属已发布语义，本相不改；需要大范围计数的场景请写原生 `for`。
- 生成物是**单行** `for`，不新增逐语句 `#line`。

### 4.47 数组 range 初值 `a..b($)`（Phase 24，仅 ct-ast）

`int a[] = <start>..<stop>(<表达式>)` 把半开区间按元素表达式展开成花括号初始化列表，
展开**恰好**是把 `$` 依次换成 `((int)k)`：

```c
/* 输入 */  int odd[] = 0..3($ * 2 + 1);
/* 输出 */  int odd[] = { ((((int)0) * 2) + 1), ((((int)1) * 2) + 1), ((((int)2) * 2) + 1) };
```

括号形态由既有 `emit_expr` 决定（每个二元 / 一元运算各加一层括号），本相不另立规则。

- **区间左闭右开** `[start, stop)`：元素个数 = `stop - start`。`stop <= start` 报
  `an empty range has no elements`；个数超过 1024 报 `too many range elements (limit 1024)`。
- **边界只收整数字面量**（可带一元 `-`，十进制 / `0x` / 八进制，后缀仅 `U` / `L`）：
  `0..n($)` 报 `a range bound must be an integer literal (got 'n')`，`0..0x($)` 的文案带
  `got '0x'`（不静默按 0 处理），超出 `long` 报 `a range bound is out of range`，
  `..` 之后直接 `(` 报 `a range initializer needs both bounds`。因为边界是字面量，表达式解析器
  根本不参与边界，`0..13(` 不会被读成函数调用。
- **`$` 是当前成员的占位，不是下标**：在 `a..b(expr)` 里，`$` 绑定为当前序列成员的值 `k`
  （`k` 从 `a` 起，不是 0 起偏移），按元素展开成 `((int)k)`。因此 `2..5($)` 产出 `2 3 4`，
  `1..6($ * $)` 产出 `1 4 9 16 25`；只有 `0..b` 这类从 0 开始的区间，成员值才恰好等于
  0 起偏移。出现在数组维度里
  （`int a[$];`）报 `'$' cannot be used in an array dimension`；被取地址或自增（`&$`、`$++`、`++$`）
  报 `the range index '$' is not a variable`——这是 Phase 24 发布时的**历史措辞**，`$` 并非标识符，
  文案已发布且被精确断言，本文不改诊断文案。在 range/into 之外的表达式位置（`int x = $;`）仍走既有的
  `unexpected token`；语句首的 `$ = …` 按 Phase 40 的 L40-10 报 `'$' is read-only and only valid in
  the trailing block`。**`$` 不是标识符**：不进符号表，也不会与 `loop` 的隐式 `i` 撞名。
  尾随声明块里的 `$` 是声明名的只读别名（§4.58），与 range 的 `$` 按上下文区分。
- **声明必须带 `[]`**：`int x = 0..3($);` 报 `a range initializer declares an array`；
  写了字面量维度就必须等于元素个数（`int a[4] = 0..3($);` 报
  `the array size '4' does not match the range (3 elements)`）。
- **元素限标量**：`struct` / `union` / 接口值 / 数组元素报
  `a range initializer cannot initialize '<type>' elements`。数组元素、接口值的判定与既有
  「可作初值」的规则一致，不走 boxing / vptr 分支。
- **不求值、不循环、不留 `$`**：产物是初始化列表，没有 `for`、没有临时量、没有逐元素节点，
  所以可以用在文件作用域的 `static const` 表上——这是本相的核心收益。
- **元素表达式里不要写副作用**：C99 §6.7.8 不规定同一初始化列表内各初始化器的求值次序，
  本相按元素顺序写出，但不保证运行时求值次序，编译器不诊断。
- **只加这一种初值形态**：不是新类型、不是新表达式、不是新关键字；`ct check` 的 kind 表与
  `--diagnostics=json` 的形状都不变（L24-8「内层 `$` 遮蔽」随 `$` 的引入而撤销，编号不复用）。

### 4.48 泛型函数（Phase 26，仅 ct-ast）

本节只记述**泛型函数**（Phase 26）的形态；泛型 struct、有界泛型、泛型 trait 与类型参数上的 bound
分别见 §4.51、§4.54、§4.55、§4.50：

```c
T id<T>(T x) {
    return x;
}

int main(void) {
    int a = id<int>(42);
    char *p;
    p = id<char *>("hi");
    printf("%d %s\n", a, p);
    return 0;
}
```

- 声明写作 `T name<T>(形参列表) { 体 }`：返回类型与形参里的 `T` 是占位符，不是注册过的类型名。
- 调用必须在 `< >` 里给出具体类型：`name<int>(...)`。类型实参按 `parse_type` 读取；`void` 以及在
  非泛型上下文把 `T` 自身当类型实参会被拒绝（`'<type>' cannot be a generic type argument`）。
  函数指针与数组类型实参由类型解析先拒绝（分别报 `expected a name in the function-pointer declarator`
  与 `expected '>' after the generic type argument`），不会伪装成 L26-4。
- 同一 `(模板, 具体类型)` 只登记一份实例，C 名为 `<name>__ct<N>`（`N` 从 1 起，按源码中首次出现的
  次序编号）。实例是 `static`，不进入生成的头文件，也不跨单元可见。
- 模板本身**不生成任何 C 符号**：生成物只含实例。实例体内的返回类型、形参、局部声明、`(T)` 转型、
  `sizeof(T)` / `_Alignof(T)`、`sizeof T` / `_Alignof T` / `alignof(T)`、`offsetof(T, ...)`、
  `va_arg(ap, T)` 都按实例的具体类型写出；无括号的类型操作数只吃一个类型名（`sizeof T * 2` 是
  `(sizeof T) * 2`，不是 `sizeof(T *)`）。`struct T` / `union T` / `enum T` 里的 `T` 是标签名，
  不随类型参数替换。
- 只有名字已经是符号表里的模板时，`<` 才被当作类型实参的开头；变量的 `a < b` 仍是比较。
- 诊断：`L26-1` 忘记类型实参 `generic function '<name>' needs a type argument`；`L26-2` 已于 Phase 34
  解禁（`pub T f<T>(T)` 合法，模板体须写在 `.h.ct` 中；旧文案 `generic functions cannot be pub` 仅作历史）；
  `L26-3` 多个类型参数 `only one type parameter is supported`
  （空列表 `<>` 由类型参数解析报 `expected a type parameter name`）；`L26-4` 非法类型实参
  `'<type>' cannot be a generic type argument`；`L26-5` 泛型体内调用泛型
  `recursive generic calls are not supported`。
- 不支持：泛型 union / enum、类型推导（`id(42)` 不会推成 `int`）、泛型函数多个类型参数、递归或嵌套
  泛型调用、跨单元实例共享、类型参数用于数组维度。这些都在源码处硬报错，不静默降级；被替换的类型
  位置（上一条）若拼写不完整，同样在解析期报错而不是原样发射。
  `_Generic(...)` 的选择体是原样透传，因此模板体内 `_Generic` 出现裸类型参数会硬报错
  `type parameter cannot be used inside _Generic`，绝不把它发射成未声明的名字；紧邻 `struct` / `union` /
  `enum` 的标签选择器（`_Generic(x, struct T: 1, default: 0)`）是合法标签，放行。类型参数是类型而非值：
  `return T;`、`h(T)`、`sizeof T * T`、`sizeof T + T` 等值位置一律硬错
  `type parameter 'T' cannot be used as a value`，不会退出 0 发射裸 `T`。数组维度不参与替换，
  维度里出现类型参数一律硬错 `type parameter 'T' cannot be used in an array dimension`；
  模板名离开 `<type>` 作值使用（`int (*p)(int) = id;`）报与 L26-1 相同的
  `generic function '<name>' needs a type argument`，不发射没有 C 符号的名字。

## 7. 容量上限

ct-ast 不再有“语言上限”表。计数表从初始容量开始、按需倍增，到形式上限才停；单条文本 / 路径 / 命令按需分配，到 `TEXT_LIMIT` 才停。形式上限只作 OOM / 资源保护，**不是语言语义**：真实程序不应触到它，触到只报资源错误，绝不静默截断。容量表里只有递归深度与错误恢复保留固定值；各特性语法自带的形状上限（如 range 初值 1024）仍见其小节。

| 类别 | 初始值 | 增长 | 形式上限 | 超限行为 |
| --- | --- | --- | --- | --- |
| 计数表（函数、变量、类型、struct、trait、方法、参数、ADT、map、import、unit、label、call…） | 各自的 `MAX_*` 初始值（如 `MAX_FUNCS` 512、`MAX_PARAMS` 16、`MAX_ADTS` 64） | 满时 2 倍 | `CAP_LIMIT` = 65536 行 | OOM / 资源保护报错 |
| 单条文本 / 路径 / 命令 / 键 | 0（按需） | 精确长度或 2 倍 | `TEXT_LIMIT` = 65536 字节 | 资源保护报错 |
| AST 节点池 | `MAX_NODES / 64` = 4096（SH-129） | 2 倍 | `NODE_LIMIT` = 16777216 | OOM 报错 |
| 递归深度（别名链、布局、包依赖、块嵌套、闭包嵌套） | 固定 | 不增长 | 如 `MAX_ALIAS_CHAIN` 32、`MAX_LAYOUT_DEPTH` 32、`MAX_PKG_DEPTH` 8 | 报错 |
| 错误恢复 | 固定 | 不增长 | `MAX_ERRORS` = 20 | 报 `too many errors` |

- **初始值不是功能上限**：它只决定第一次分配的大小，满后倍增；任何“超过初始值就报错”的旧契约都已退役（S1a-0 C4）。
- **`MAX_FUNCS` 是整程序累计预算**：`build` 模式共用一张符号表，`nfunc` 跨单元累加（builtin 层经 `nfunc_base` 扣除），增长后仍按 `CAP_LIMIT` 封顶。
- **TEST-9 契约（S1a-0 C4）**：旧的“too many …”夹具改为“增长成功”（`test/ast/cap_*.sh` 与 `check-ast.sh` 的 capacity 段）；负例只保留形式上限与深度 / 错误恢复，例如 65537 字节标识符 / 字面量、`blocks are nested too deeply`、`too many errors`。`p35_capacity.sh` 的“第 65 条 trait 必须被拒”也改为“增长成功”。

## 8. 明确不支持

可见性修饰符的完整集合（`pub readonly` / `setter`）、继承、默认编译路径上的全量类型检查、嵌套定义、
模板参数推导、单参数多约束与 supertrait。泛型**函数**（§4.48）、**约束泛型**（§4.50）、
**泛型 struct**（§4.51）、**有界泛型 struct**（§4.54）与**泛型 trait**（§4.55）均已落地，
类型参数的个数按需增长（初始 2，倍增到形式上限 `CAP_LIMIT`，S1a-0 C3；泛型函数仍只支持一个），但都不做推导。

另有三类已知边界，写代码时按此规避：

- **自定义下标按「名字 + 参数个数 + 实参类型」匹配**（§4.64，v1.2 / D-028）。同类型可并存
  `get(char *)` 与 `get(int)`，`v["k"]` / `v[0]` 各选其版；无匹配、歧义、推不出下标类型都是
  编译期硬错并列出候选签名，不再有静默 `get(0)`。多级连写 `v["a"]["b"]` 仍由包层承担。
- **表达式位置的超长字符串**（超过形式上限 65536 字节）是编译期硬错，拆成相邻字面量或写入初始化器；
  不再静默截断。
- **`?.` / `?[` 只接受指针接收者**，结果必须有 `0` 表示（struct 值 / 含 Drop 的值拒绝，L53-3/4）；
  不支持 `T?` / `Maybe<T>`、可选方法调用与 `p?.b = 1`。
（ct-ast 会先收集多个错误再报告，见 §9。）

## 9. 诊断与退出码

- **错误**：格式 `<file>:<line>:<col>: error: <message>`，输出到 `stderr`；ct-ast 先收集多个错误再报告。
- **警告**：ct-ast 输出泄漏警告与签名不一致告警，`--diagnostics` 可切 JSON（本文 §10 的标题为兼容
  既有链接保留，现行诊断行为以本节为准）。
- **JSON 覆盖（v1.1）**：warning / type-check 通道与 **parse 错误**都输出 JSON；
  parse 错误为 `{"errors":[{"severity":"error","file":…,"line":…,"col":…,"message":…}]}`，
  compile / check 走 stdout，build 走 stderr；缺省 text 模式逐字节不变（LANG-10）。
  稳定诊断码 registry 归 v1.2（LANG-25），不在 v1.1 混入。
- **语义类记录的严重级**：调用点 arity / 实参类型 / trait 方法歧义 / impl 签名漂移中，
  `ct build` 只把 **impl 签名漂移**当硬错（退出 `1`、不写 `.c`），其余记录仍是 `warning:`、不改变退出码；
  `ct compile` 全部保持 `warning:`；`ct check` 把同一批记录升为 `error:`，有任何一条即退出 `1`。
  **例外**：静态映射调用点的实参类型（SH-60）是硬错——
  映射单元通常被 `import`，而 `ct check` 只吃单单元，看不到这些调用点；recipe 又会把实参直接拼进
  生成的 C 调用，放行等于把类型错误留给 C 或运行期。
- **运行期契约（Phase 37）**：`ct build --runtime-checks` 在接口派发前检查 vtable；空则带
  `<file>:<line>: runtime check: null vtable in call to '<method>'` abort。默认关闭，关闭时产物不变。
  guard 要求接收者稳定：`--runtime-checks` 下，索引/基址子树含 call/post/pre/assign 或接收者为未物化 call 时，
  编译器以 `error: runtime checks need a stable receiver; bind it to a local first` 拒绝（`arr[0]` / `arr[i]` /
  已 hoist 的 `make()` 放行）；列号沿用 `fail_from` 的 1。详见 [D-003](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-003.md)。
- 退出码：`0` 成功；`1` 语法 / I/O 错误、`ct check` 下的语义发现，或 `ct build` 的 impl 签名漂移。

## 10. L2 独有：模块系统与诊断（本文不描述其语法）

> 本节标题与锚点为兼容既有链接保留。现行 ct-ast 的模块系统（多文件 `ct build`、`namespace`、
> `import`、`pub`）、`Drop`、`#line`（含 `--line` / `--no-line`）、泄漏警告与 `--diagnostics`，
> 以及语义诊断（重复定义 / 签名不一致）都是主线能力，分别见 §1、§4.11、§4.56、§9。
> 退役 L2 行重写管线独有的模块系统叙述见文末
> [附录 A](#附录-a历史编译器代际已退役仅追溯)。

### 4.49 `foreach` 语句形态（Phase 27，仅 ct-ast）

`foreach (<数组>) { … item … }` 在一维数组上迭代，块内隐式绑定 `item` 为当前元素的**值拷贝**；
展开恰好是一个普通 `for`，零运行时对象：

```c
/* 输入 */  foreach (nums) { total += item; }
/* 输出 */
{
    int __ct_foreach_n_0 = (int)(sizeof(nums) / sizeof((nums)[0]));
    for (int __ct_foreach_i_0 = 0; __ct_foreach_i_0 < __ct_foreach_n_0; __ct_foreach_i_0++) {
        int item = (nums)[__ct_foreach_i_0];
        (void)item;   /* keeps -Wall -Wextra clean when the body ignores item */
        total += item;
    }
}
```

- **下标绑定**：数组 / `Vec` 在块内绑定只读 `i`（当前元素下标）；`Map` **不绑定 `i`**，
  用 `item.key` / `item.value`；写 `i` 不回写容器。
- **`foreach` 是上下文关键字**（D27-1）：不进关键字表；只有语句位置、且紧跟 `(` 时才特殊。
  `int foreach = 3;`、`foreach:` 标签、`goto foreach;`、`x = foreach + 1;` 仍是普通标识符。
- **集合只收一维数组变量**（D27-3 / D27-11）：元素类型取声明时的元素类型，`item` 按值初始化，
  写 `item` 不回写容器（D27-5）。`item` 在解析期进入符号表，所以名字解析、闭包捕获、遮蔽都看得见它；
  它在集合表达式求值之后才入作用域，`foreach (item)` 引用的是外层同名绑定。
- **长度只求值一次**（D27-7 / D27-9）：`sizeof(x) / sizeof((x)[0])` 赋给私有临时量
  `__ct_foreach_n_K`（`K` 是发射器进程级单调计数器，嵌套天然是 `_1`、`_2`），
  `[5]`、`[]`（初值推导）、`[MAX]`、VLA 都成立；外层加块，两个临时量不泄漏。
- **`break` / `continue` / `return`** 是普通 C 跳转；`break` / `continue` 前释放体内登记的
  autodrop 变量，与 `loop` 同一套机制。
- **遮蔽只判 `foreach` 套 `foreach`**（D27-10）：内层遮蔽外层 `item` 时编译模式打印
  `warning: foreach shadows the outer 'item'; use a native for to name the binding`，
  `ct check` 下升为错误。体内手写同名局部变量与原生 `for` 是普通 C 遮蔽，不诊断。
- **不可迭代形态一律硬错，绝不发射坏 C**：裸指针 / 非数组值报
  `foreach needs an array; '<name>' is not iterable`；多维数组（含 typedef 隐藏的数组元素）报
  `foreach does not support multidimensional arrays ('<name>')`；数组形参在 C 里已是指针、
  长度已丢失，报 `foreach cannot iterate the array parameter '<name>' (its length is lost)`；
  未定长的文件作用域数组报 `foreach needs an array with a known length ('<name>')`；
  数组成员与非标识符集合报 `foreach needs a plain array variable`；函数指针数组等非朴素声明符报
  `foreach cannot iterate '<name>'; its declarator is not a plain array`；接口值元素报
  `foreach cannot copy interface values ('<name>')`。
- **边界**：`foreach ()` 报 `foreach needs a collection expression`；两个集合报
  `foreach takes exactly one collection`；`foreach (a) printf(…);` 报 `foreach body must be a block`。
  `item` 只在该块内可见，块外引用走普通的未声明标识符诊断。
- **不做**（D27-4）：`in` 形式、显式绑定名、迭代器、容器协议（`len()` + `get(int)`）——
  本仓没有 std 容器，协议留给有真实消费者的阶段；非数组容器按上面的 L27-2 拒绝。

### 4.50 约束泛型（Phase 28，仅 ct-ast）

在 §4.48 的单类型参数上可以写**一个 trait 约束**，模板体内即可直接调用该 trait 的方法：

```c
trait Compare { int cmp(void *other); }

T max2<T: Compare>(T a, T b) {
    if (a.cmp(&b) > 0) { return a; }
    return b;
}

struct Point { int x; } use Compare;
/* impl Compare for Point … */
max2<struct Point>(p, q);     /* → Point_Compare_vtable.cmp(&a, (&b)) */
```

- 语法 `T name<T: Trait>(…)`：单类型参数、单约束、显式实例化；`T: A + B` 报
  `only one trait bound is supported`。约束必须是真实的 `.ct` trait：未声明报
  `unknown trait '<x>' in a generic bound`，`.m.ct` 静态 trait 与内建 `Drop` / `Handback` 报
  `trait '<x>' cannot bound a type parameter`。
- **模板体内派发**：接收者类型等于类型参数时（`x.m(…)`、`p->m(…)`、`arr[i].m(…)`，含 trait 默认方法），
  按约束的方法表解析，arity / 实参按该方法签名检查；约束里没有该方法报
  `trait '<t>' has no method '<m>'`。节点记为「约束调用」，发射期不复制 AST。
- **实例化**：`T` 必须是 struct 或指向 struct 的指针（`struct Point` / `struct Point *`）；
  `int`、`void`、接口等报 `type argument '<x>' cannot satisfy trait '<t>' (not a struct)`；
  没有 `use Trait` 也没有 `impl Trait for S` 报
  `type argument '<s>' does not implement trait '<t>'`。检查在单元解析完成后做，因此 `impl`
  写在调用点之后也算数；`ct check` 与 `ct build` 同文案。
- **落码**：约束调用发成 `<S>_<Trait>_vtable.<m>(&recv, …)`（值接收者）或
  `<S>_<Trait>_vtable.<m>(recv, …)`（指针接收者）——裸 C 调用，不读 `__<trait>_vptr`、不装箱、
  不改结构体布局。实例仍是 `static`，与 §4.48 的命名与可见性一致；跨单元时依赖单元的生成头只新增
  `extern struct <Trait>_vtbl <S>_<Trait>_vtable;`。
- 不支持：多约束、`Self`、约束方法签名里出现类型参数、泛型函数 `pub`、跨单元实例共享、装箱；
  参数化 trait 作约束由 §4.55 承接。**`char *` 不能直接满足约束**（`impl` 只对 struct 生效）；
  需要字符串语义时用一个 `struct` 包住指针，见 `examples/21_generic_bound` 的 `Word`。
  泛型 struct 见 §4.51。

## 4.51 泛型 struct、固有方法与内置容器（Phase 29）

- **声明**：`struct Name<T, U, V, …> { … }`，类型参数个数按需（初始 2，倍增到形式上限 `CAP_LIMIT`，
  S1a-0 C3；不再有“最多两个”的语义上限）。类型参数可以出现在字段类型的任意位置
  （裸 `T`、`T *`、`T items[N]`），也可以出现在泛型类型应用里：模板体内自引用写
  `Node<T> *next;`，嵌套应用写 `Vec<Tree<T>> children;`；模板行在字段体解析前登记，
  递归泛型实例 (`Tree<int>` / `Vec<Tree<int>>`) 在同一个命名单元内按依赖顺序发射并可运行。
- **实例化**：使用点写 `Name<Arg[, Arg]>`（`struct` 前缀可有可无）。每个 `(模板, 实参组合)`
  生成一个独立的 C struct，标签是编码拼写 `<Name>_<arg1>[_<arg2>[_<arg3>…]]`：`*`→`_p`、空格→`_`、
  `_`→`__`、`<`→`_l`、`>`→`_r`、`,`→`_c`。
  实参个数必须与声明的类型参数个数一致，不一致报
  `generic struct '<Name>' takes <n> type arguments, <m> given`。类型位里的 `>>` 自动拆成两个闭合
  （`Box<Box<int>>` 合法）。嵌套应用的类型实参若仍是泛型应用（`Vec<Tree<int>>`），其实参在实例行里
  记录为解析后的 C 标签（`struct Tree_int`），字段与调用点只看这一个具体拼写。只发射**可达**实例：源文件里出现过的实例才落码；同一实例在整个
  构建里只有一份定义，由**能给出完整布局的属主单元**发布；某个头无法给出完整布局时，该头只能放
  `struct X;`（tag），不得放字段不全的定义（D-037）。`1.3.0`（LANG-51）起，属主头在导出 struct
  之前发出完整布局（`MapEntry` 先于 `Map`、内层实例先于外层），实例的布局、元素胶体与方法定义
  只在属主单元落一份，方法原型由属主头发布；不可闭合与递归形态在 Ct 阶段硬错（固定文本见
  §4.11.2），不再落到 `cc`；指针字段只需前向声明，不受影响。
- **固有方法**：`impl<T> Name<Args> { … }` 给实例加方法，落码 `<Instance>_<method>`，调用点
  **静态派发**（`v.push(3)` → `Vec_int_push(&v, 3)`），不生成 vtable、不装箱；同一实例可同时有
  多个 `impl` 块。实参元数始终检查；类型判定（L32-6）在 `ct check --types`、`ct build` 与
  `ct compile` 默认路径上都执行（`v1-PH-2` S7-c；默认 `error`，`--check-level` 可降级/关闭）。
- **`.` 与 `->`（v0-PH-51，仅 ct-ast）**：结构体指针作为方法接收者必须用 `->`；`.` 是硬错 L51-1
  （`'.' cannot call method 'f' through a pointer receiver; use '->f()'`），不会再发射 `S_f(&p)` /
  `Vec_int_push(&p, …)`。值接收者的 `.`、接口指针的 `.`（`Show *p; p.m()`，按接口值派发）与
  类型宿主（`map … for type`，含 `char *`）的 `.` 都不受影响。
- **带 `use` 的泛型 impl**：`impl<T> Stack<T> use Show { … }` 落码 `<Instance>_<Trait>_<method>`
  与 `<Instance>_<Trait>_vtable`，沿用既有 trait / vptr 路径；固有方法优先于 trait 方法。
- **静态固有方法与 range 初值构造（Phase 29；v1.5.0 起统一为 `::`）**：`impl` 体内可写
  `static Ret name(params)`，落码 `<Instance>_<name>` 且**没有** `self` 参数。类型路径静态调用只有
  一种书写形式——`::`，三种形态都按类型路径解析：`Type::name(args)`（非泛型与泛型实例同名）、
  `Type<Args>::name(args)`（泛型实例）、`ns::Type::name(args)`（带命名空间）。接收者按与类型
  解析相同的规则解析：`namespace lib;` 里声明的 `Box` 在单元内写 `Box::make(...)` 即可，跨单元
  `import lib::lib;` 后同样写裸名 `Box::make(...)`（落码 `lib_Box_make`）；不存在的类型名仍是硬错。
  `Vec<T>` 因此有 `Vec<T>::from(T *items, int n)`（复制 `n` 个元素）。
  **破坏性变更（v1.5.0，无兼容窗）**：旧点形态 `Type.name(...)` / `Type<Args>.name(...)` /
  `ns::Type.name(...)` 全部是硬错，分别给固定文案（不新增 `E-*` 码）：
  `'.' is not the static call form; write 'Type::name(...)'`、
  `generic static methods use '::'; write 'Type<Args>::name(...)'`、
  `write 'ns::Type::name(...)'`。`ct migrate` 不处理语法，仓外项目用下面的 `sed` 配方自行迁移
  （先跑 `grep` 确认命中，再按需执行；只改 `.ct` 源文件，不改生成物）：
  ```sh
  grep -nE '\b[A-Z][A-Za-z0-9_]*(<[^<>]*>)?[[:space:]]*\.[[:space:]]*[a-z_][A-Za-z0-9_]*[[:space:]]*\(' --include='*.ct' -r .
  # Type.name( -> Type::name(
  perl -pi -e 's/\b([A-Z][A-Za-z0-9_]*(?:<[^<>]*>)?)[[:space:]]*\.[[:space:]]*([a-z_][A-Za-z0-9_]*[[:space:]]*\()/$1::$2/g' $(git ls-files '*.ct')
  # ns::Type.name( -> ns::Type::name(
  perl -pi -e 's/\b((?:[a-z_][A-Za-z0-9_]*::)+[A-Z][A-Za-z0-9_]*)[[:space:]]*\.[[:space:]]*([a-z_][A-Za-z0-9_]*[[:space:]]*\()/$1::$2/g' $(git ls-files '*.ct')
  ```
  `static` 只能进固有 impl，带 `use` 的泛型 impl 与经典 `impl Trait for Struct` 里都是硬错
  （vtable 槽位没有接收者）。`Type::Member`（ADT 变体 / 枚举值 / 关联常量）不是静态调用，
  不受本条影响。声明初值
  `a..b { expr }` 与 Phase 24 的 `a..b(expr)` 同义；当声明类型是 `Vec<T>` 时，range 是
  「产物为静态数组」的表达式，降级为 `Vec_<enc>_from((T[n]){ … }, n)`，因此
  `Vec<int> v = 4..8 { $ * $ };` 合法。编译器只知道入口名与元素 C 类型，**不认识 `Vec` 的字段**
  （`docs/phases/v0-PH-29/card.md` §11）。
- **内置容器下标与字面量（Phase 31 起）**：`v[i]` 发射为 `v.get(i)`、`v[i] = x` 发射为
  `v.set(i, x)`；`m["k"]` 发射为 `m.get("k")`（取元素值，越界/缺键得零值或空指针），
  `m["k"] = x` 发射为 `m.put("k", x)`；`Map<K,V> m = { "a": 1, "b": 2 };` 发射为
  `Map_<enc>_from((struct MapEntry_<enc>[2]){ … }, 2)`。三者都受上面的容器语义约束；
  不再有「Vec/Map 不可下标」的硬错。
- **自定义类型的 `[]`**：见 §4.64（v1.2 起按实参类型分派，D-028）。同一类型可并存
  `get(char *)` / `get(int)`，实参类型与所有候选都不匹配时是编译期硬错并列出候选签名；
  `Vec` / `Map` 的内建下标糖不受影响。
- **内置层**：`Vec<T>`、`Map<K,V>`、`MapEntry<K,V>` 写在 `lib/core/Vec.h.ct`，编译模式在输入前
  自动预解析，`ct build` 也把它作为一个单元自动加载，**两种模式都不需要 `import`、不需要 `-I`**。
  三个拼写是保留名，用户不能再声明同名 struct；旧项目里 `import std::vec` 带来的 `Vec` 定义会与
  内置名冲突（`'Vec' is a built-in type and cannot be redeclared`），须升级 `std` 包或删掉该 import。
- **内建单元判活是近似**：构建器按源码文本（词边界标识符 + `str_` 前缀 + `new` / `Box<` 形态，另认 `box<` 弃用别名）
  决定加载哪些内建单元，不是语义引用图。词边界已消除 `Vec`/`String`/注释这类误命中，
  但小写导出函数名仍可能漏判；v1.1 用正负例锁住边界（SH-113），语义引用图归 v1.2（SH-112）。
- **`pub` 泛型函数（Phase 34）**：`pub T f<T>(T x)` 合法（L26-2 已解禁），模板体必须写在 `.h.ct`
  头单元里；消费方的每个 `f<int>(…)` 在本单元发一个 `static` 实例（`f__ct<N>`），生成 `.h`
  只放类型、不放函数原型。`.ct` 单元里的 `pub` 声明仍不可被 import（`only a .h.ct unit can be
  imported`）。
- **非泛型固有 `impl Name { … }`（Phase 34）**：`impl` 后面既没有类型参数、也没有 `for`，就是给
  非泛型 struct 加固有方法；方法落码 `<Struct>_<method>`、调用点静态派发。属主单元发一次定义
  （外部链接），消费方从生成的 `.h` 取 `int Counter_get(struct Counter *);` 原型，自己不重复定义。
  跨单元重复定义不在解析期检测，落到链接期的重复符号（R34-4）。
- **`Option` / `Result`（Phase 34）**：`lib/core/Option.h.ct` 提供 `Option<T>`（`int has; T value;`），
  `lib/core/Result.h.ct` 提供 `Result<T, E>`（`int ok; T value; E err;`）；两者都是普通泛型 struct，
  编译器没有专门分支。构造用字面量：`{ 1, v }` / `{ 0 }`（`Result` 是 `{ 1, v, 0 }` / `{ 0, 0, e }`）。
  `Option` 的方法是 `is_some` / `is_none` / `unwrap_or` / `unwrap` / `set` / `clear` / `release`；
  `Result` 是 `is_ok` / `is_err` / `unwrap_or` / `unwrap_err_or` / `unwrap` / `unwrap_err` /
  `set_ok` / `set_err` / `release`。`unwrap` / `unwrap_err` 在错误一侧 `abort`，不返回零值；
  成功读取按值返回载荷的 retain 副本，调用方的值在本 `Option` / `Result` 释放后仍有效。
  当实参是消费方单元里的 struct 时，`Option<X>` / `Result<X, …>` 的布局与方法都由**能给出完整
  布局的属主单元**（唯一非内建 plain-struct 实参的单元）完整发射，属主头发布布局与原型；层头对该
  实例只放 tag，不得放字段不全的定义（D-037）。需要按值使用该实例的单元从属主头拿到完整布局；
  拿不到时只能按指针，按值在 Ct 阶段硬错。全部实参是标量 / 指针 / 内建核心类型的实例仍完整定义
  在层头文件里（所有权规则见 §4.11.2）。
  **值载荷自动释放（LANG-43 / D34-8 档3）**：`Option` / `Result` 的载荷按元素协议
  （`T` 的 retain/release 对；`String`、用户 ADT、容器实例均适用）持有自己的引用。一个
  `Option` / `Result` **值**局部在其作用域出口自动调用自身的 `release()`：释放载荷并把载荷置零，
  因此显式 `impl Drop` 宿主的胶体、`release()` 之后的第二次释放都是 no-op，不会二次释放。
  `clear()` 释放载荷一次（`has` 置 0）；`set` / `set_ok` / `set_err` 先释放旧载荷，再把实参的
  引用**移入**载荷（调用方此后不得再释放该实参）；`ok` / `err` 工厂 retain 新载荷。
  静态泛型工厂（`Type<Args>::name(...)`）的 by-value owning 形参走普通方法的
  所有权协议：调用方保留自己的引用并在作用域出口释放，被调方入口 `retain`、
  出口 `release`；实参是临时值时先物化为 `_ct_argtmpN`，调用后释放（SH-151）。
  宿主的 `Drop` 胶体对 `uses_drop` 字段无条件调用 `Drop_drop`，置零纪律保证 none / 已释放载荷安全。
  把值转手（赋给字段、按值传出、取地址、存全局、返回视图）的形态保守地**不自动释放**（漏放优于
  错放，spec §682-683）；`unwrap` 的载荷副本由 D-013 retain。**非零字面量聚合初始化**
  （`Option<String> o = { 1, x };` / `Result<String,int> r = { 1, x, 0 };`）保守地**不登记**自动释放
  （可能别名，按漏放处理）。聚合初始化里直接写方法调用载荷（如 `{ 1, s.to_string() }`）时：
  **自动存储期的局部、非数组、非 `static` 的扁平位置列表**走结构化通道（LANG-45 S1b）——先按
  `{0}` 零初始化，再按源顺序逐字段求值写入；owning 字段的 RHS 是命名 place 时复制并 retain 一次，
  是 fresh 调用结果时直接 move，`unwrap()` 只在自身函数体内 retain 一次（目标字段外不得再套
  retain）。列表含 `?`、条件或逗号表达式、嵌套 / 数组 / designated 聚合、compound temporary、
  文件作用域 / `static` / `new`、容器或接口 / 结构体字段，或接收者本身是调用结果（如
  `s.to_string().to_string()`）时，仍由前端以 `E-TYPE-002` 拒绝并给出安全改写建议（改写成扁平位置
  初始化，或 `{0}` 后逐字段赋值）；这些形态不会把源码点调用送给 C。
- **`Map` 的键类型**：类型实参只接受 `int` / `long` / `char *` / `String`，其他类型在类型实参处硬错（L29-8 / L47-1，文案列出四类键）。`int` / `long` 按键的字节比较，`char *` 走 `strcmp`（**借用**调用方指针）；`String` 是 owning 键：`put` / `get` / `has` / `remove` 接受 `Str` 视图，按 `len` + `memcmp` 比较恰好 `len` 字节（内嵌 `\0` 不截断、不碰撞），`put` 时由 map 持有一份键，覆盖写 / `remove` / `release` 各释放一次。`Str` 不能作类型实参（`Map<Str,V>` 硬错，见本节末）；`Map<char *,V>` 是 C 指针键，不复制字符串。键类 `impl` 块在 `lib/core/Vec.h.ct`，不靠 `sizeof` 猜测键的类别；`foreach` 暴露的键是**借用**，**不得 release 键**（条目仍拥有它，D47-6）。
- **容器语义**：`Vec` / `Map` 是引用计数的句柄（共享 `ct_buf`），`retain` 增加、`release` 减少并
  返回剩余计数，归零时释放。`release` 之后该句柄即失效：对同一句柄再次 `release` 是硬错（`abort`），
  即使共享缓冲还被 `retain` 出的兄弟句柄持有，也不会把计数再减一次。`Vec.get` / `Map.get`
  越界或未命中返回零值 / 空指针；`set(i, v)` 的负下标或 `i > 1073741823` 是 `abort()`，`i >= len` 时先以零值补到 `i+1` 再写入（零扩展），不是 no-op。`Map` 按**插入序**遍历，重复键原位改值，
  `remove` 让后继条目左移。
- **局部句柄自动释放（LANG-44 / D34-8 档4）**：一个按值声明的局部 `Vec` / `Map` / `Box` 句柄
  在作用域出口自动调用自身的 `release()`（无初始化器时声明为 `{ 0 }`，空句柄释放是 no-op），
  因此 `Vec<String> v; v.push(…)` 的块尾不泄漏元素。**转手即不释放**（静态泛型工厂
  `Type<Args>::name(...)` 的 owning 实参除外，它按普通方法协议保留调用方引用）：句柄被赋给字段或全局、
  按值传给函数、取地址、或作为视图/闭包被带走时，编译器保守地**不**注入作用域出口释放
  （spec §682-683 漏放优于错放；容器二次 `release` 是 `abort`）。`get` / `entry` / `foreach item`
  得到的借用视图本来就没有自己的引用，不登记。显式 `release()` 的句柄不再自动释放。
  泛型实例体内的局部容器保持旧形态（保守不释放）。
- **`has` / `at`（Phase 50，D50-1/2/3）**：`Vec<T>::has(i) -> int` 与
  `Vec<T>::at(i) -> T *`，`Map<K,V>::has(k) -> int`（`int` / `char *` / `Str` 三份键实现）。
  `has` 只判存在（`at` 是否非 `0` 与它一致）；`at` 命中返回**借用指针**，未命中返回 `0`，
  不用零值哨兵——因此「元素值恰好是 0」与「越界/缺键」可区分。**`get` 的签名与语义不变**。
  借用指针不复制元素、不增加引用，在容器被修改或 `release` 后失效；调用方不得 `release` 它，
  容器只认元素自己的 `retain`/`release` 协议，`release` 不额外递归释放元素。
- **`foreach` 容器协议**：数组与 `Vec` 同时绑定 `item`（元素的值拷贝）与只读 `i`；`Map` 只绑定
  `item`，它是 `MapEntry`，用 `item.key` / `item.value` 读写。长度在循环开始前取一次。对 `i`
  赋值 / 自增 / 取地址是硬错（L29-16），循环体内重声明 `item` 或 `i` 是硬错（L29-17），
  在 `Map` 体内使用 `i` 是硬错（L29-18）；容器元素与接口值不能按值拷贝（L29-15）。
- **`Map` 键类型**：键必须是 owning / 值类型；借用视图（`Str`、切片）不能作键，
  `Map<Str,V>` 硬错（`Map key type 'Str' is a borrowed view; use 'String' (owning)`），
  改用 `Map<String,V>`；`Map<char *,V>` 是 C 指针键，不复制字符串。
- **本节不涉及**：默认类型实参、显式实例列表；参数化 trait 见 §4.55，类型参数上的 bound 见 §4.54。
  已知偏差（`Map` 线性扫描、无哈希
  索引）见 `docs/phases/v0-PH-29/card.md` §10.2。

## 4.51.1 内置层命名空间 `core`（DOC-87 Stage 2，仅 ct-ast）

`lib/core/` 的八个内置单元（`Vec` / `Option` / `Result` / `Str` / `String` /
`utf16/U16Str` / `utf16/U16String` / `Box`）中，UTF-8 与容器单元声明
`namespace core;`，UTF-16 对声明 `namespace core::utf16;`；源文件的**规范拼写**是
`core::Vec` / `core::Map` / `core::MapEntry` / `core::Option` / `core::Result` /
`core::String` / `core::Str` / `core::utf16::U16String` / `core::utf16::U16Str` /
`core::Box`。`core::` 与根拼写指向同一个类型、同一份实例：

```ct
core::Vec<int> v;
v.push(1);
core::String s = "hi";
core::Box<Node> b = new Node { 1 };
```

- **兼容窗（一个 MINOR）**：根拼写 `Vec` / `Map` / `MapEntry` / `Option` / `Result` /
  `String` / `Str` / `U16String` / `U16Str` / `Box` 仍可用，本阶段不告警；`core::U16String` /
  `core::U16Str` 也是别名。窗口结束后由清理 issue 删除根拼写与旧别名，C 符号改写另立 issue。
- **SH-120 单元布局**：`String`（+ 辅助 `ct_str_hdr`）在 `lib/core/String.h.ct`，`Str` 在
  `lib/core/Str.h.ct`；`U16String` / `U16Str` 在 `lib/core/utf16/`。依赖单向：
  `String -> Str`，`U16String -> String / Str / U16Str`，`Str` / `U16Str` 无出边。
  U16 的公开名是 `core::utf16::U16String` / `core::utf16::U16Str`（破坏性命名变更，
  带一个 MINOR 兼容窗，见 [lib/core/README](../lib/core/README.md)）。
- **生成物**：兼容窗内 `core::` 是**源级命名空间别名**，内置层的 C 符号保持根拼写
  （`Vec_int` / `String` / `Box_P`），因此没有 ABI、`--emit-model` 或 golden 变化；
  存量语料逐字节一致，旧→新符号映射是恒等映射。`core_` 前缀的 C 名字改写不在本阶段。
- **不是包、不重叠**：`core::*` 是编译器内置层；外部 ct-pkg `std` 包仍占 `std::*`
  （如 `std::str::CharStr`），两者命名空间不重叠，可以在同一个构建里共存。
- **不是保留关键字**：`core` 只作为内置层的源级命名空间；用户按 §4.10 声明自己的
  `namespace core` 不会被拒绝（内置名 `Vec` 等仍是保留名，见本节开头）。
- **只影响查找**：`CT_CORE_DIR` / `lib/core` 只决定文件位置，不改变 `namespace`、文件名
  或生成物（§1.2 的兼容窗）。

## 4.52 接收者上下文块 `expr into { … }`（Phase 30，仅 ct-ast）

`into` 是**上下文关键字**：`int into = 1;` 仍是普通变量，只有「表达式 + `into {`」才起块。

```c
struct ServerConfig *cfg = config_new();
cfg into {
    .host = "0.0.0.0";
    .port = 8080;
    report($);              /* $ = 接收者 */
};
int port = cfg into { .backlog = 64; } ->port;   /* 后缀属于整个表达式 */
struct ServerConfig copy = live into { .port = 9090; };  /* 左值：直接改 live，再把结果赋给 copy */
```

- **接收者**：任意值或指针表达式；块内 `.field = expr;` 是字段赋值，`$` 指代接收者本身。
- **指针接收者**：直接修改原对象，块的值仍是指针；`cfg into { … }` 之后 `cfg->port` 已变。
- **值接收者**：若接收者是**左值**（变量 / 字段 / 元素），`into` 直接改这个左值本身，结果是它，
  因此 `live` 与 `copy` 都会变成 9090；若接收者是**右值**（函数返回、字面量），ct-ast 先落
  `__ct_recvN` 临时量再改，原对象不受影响。需要保留原值时先显式复制一份再 `into`。
- **后缀**：`into { … }` 后可接 `.field`、`->field`、`[i]`、`(args)`、`++`、`--`，作用于整个块的结果。
- **字段检查**：`.name` 必须是接收者类型的直接字段；拼错报 L30-5。嵌套字段请写后缀链
  （`.a` 后再 `->b`），块内不写 `.a.b`。
- **禁止**：接口值或 `own` 变量作接收者（L30-4）；同一块内再写 `into`（L30-7）；
  `a + b into { … }` 只有紧邻的那个表达式能作接收者（L30-2）；`f(x into { … })` 需给接收者加括号（L30-1）。
- 空块合法，返回接收者本身（左值即该对象；右值即临时量）。

## 4.52.1 内置容器方法速查

| 容器 | 方法（`Type<Args>::` 为静态调用；其余为实例方法） |
| --- | --- |
| `Vec<T>` | `Vec<T>::from(T *items, int n)`、`len()`、`get(int) -> T`、`has(int) -> int`、`at(int) -> T *`、`set(int, T)`、`push(T) -> int`、`pop() -> T`、`clear()`、`retain() -> Vec<T>`、`release() -> int` |
| `Map<K,V>` | `Map<K,V>::from(MapEntry<K,V> *items, int n)`、`len()`、`put(K, V) -> int`、`get(K) -> V *`、`has(K) -> int`、`remove(K) -> int`、`entry(int) -> MapEntry<K,V>`、`clear()`、`retain() -> Map<K,V>`、`release() -> int` |

`get` 返回指针（未命中为 `0`）；下标糖 `v[i]` / `m[k]` 取的是元素值，越界 / 缺键得零值。

`Map::entry(i)` 按**插入序**返回第 `i` 个条目的 `MapEntry<K,V>` **借用视图**（`O(1)`；容器修改/
`release` 后失效，不得 `release`）；越界或空 Map 返回零条目，不 abort。它与按键的 `get(k)` /
`at(k)` 不同；`Vec` 侧对应 `get(i)` 值 / `at(i)` 指针。

**聚合体元素（LANG-36）**：`T` / `K` / `V` 是含 owning 字段的按值聚合体时，容器照常实例化并可用：

- 支持面：`struct` 字段含 `String` / `U16String`，或含按值容器 / `Box` / owning ADT / 嵌套同类
  聚合体；`Option<String>` 这类普通泛型 struct 实例同样适用。指针字段不拥有；数组字段留给显式
  `Drop` 体。
- 生命周期：元素类型声明了自己的 `retain` / `release` 对时，元素胶水绑定该对；没有时编译器按
  字段生成 `<Inst>__elem_retain` / `<Inst>__elem_release`。`push` / `set` / `put` retain，
  `pop` 把容器自己那一份引用交给调用方（调用方负责 `release`），`get` / `at` / `entry` /
  `foreach` 是借用（不得 `release`），`release()` 逐元素释放。
- 别名边界：用户整结构拷贝仍是硬错 `E-LANG-001`——`b = a`、声明初始化 `N b = a`（含
  `for` 的声明初始化器）、赋值型 `for (b = a; …)`、成员 / 解引用目标（`h->n = a` /
  `*out = a`）、以及从形参 / 全局 / 字段 / 解引用 / 下标 place 直接 `return` 整结构值都拒绝；
  右值 / 返回值的 place 判定是递归的：条件表达式取两臂（`c ? a : b`，任一臂是 place 即拒绝）、
  逗号表达式取末项（`(a, b)`）、`(N)a` 取操作数。唯一豁免是内置 `Vec` / `Map` 的**实例方法体**
  （SH-102 的容器 glue 协议；按方法作用域判定，不扩散到同单元或后续单元），用户泛型实例不豁免。
  局部变量 `return a` 是按 move（局部不再释放），仍允许；条件 / 逗号的臂上没有这个 move 豁免。
  可执行替代：从调用结果初始化或返回（移交），或逐字段显式复制（`dst.s = src.s.copy()`）。

## 4.53 可选类型检查 `ct check --types`（Phase 32）

- **开关（v1-PH-2 S7 起默认）**：三类粗粒度类型校验——声明初值 / 赋值（含 `into` 块里的
  `.field = expr`）、`return`、容器与泛型固有方法的实参——在 **`ct build` 与 `ct compile`
  （含裸 `ctc <file>`）的默认路径**上执行，默认严重级 `error`：发现即在写任何 `.c` / 可执行
  文件之前失败。`--check-level=warn` 降为 `warning:` 并继续写产物，`--check-level=off` 完全
  关闭（逃生口；产物与接入前的编译逐字节相同）。`ct check` 仍需显式 `--types`，其判据、文案
  与退出码不变；`--types` 与别的子命令组合报 `ctc: --types is only valid with 'ct check'`
  并退出 1（CLI 诊断 L32-7，不是源码诊断）。
- **同一判据**：`ct check --types`、`ct build` 与 `ct compile` 走同一个判定内核，同一处
  `file:line:col` 与同一句文案；三条路径的差别只在「谁开启」与「多严」。默认路径按
  **普通赋值 → `return` → 容器实参** 三片独立落地、每片自带 FP=0 证据与独立回滚点
  （`v1-PH-2` S7-a / S7-b / S7-c，见 [s7-evidence-baseline](planning/s7-evidence-baseline.md)）。
- **判定时机与优先级**：默认路径在解析期判定，所以一条同时违反专用规则的非法语句可能先报
  本节文案（例如把 `Str` 视图当 `String` 返回、`own` 初值同时类型不匹配），专用规则不再先报
  自己的措辞；判红与退出码不变，合法程序与生成产物不受影响。
- **判定内核**：复用 19.2 的 `arg_class`。两侧都是指针时比较**基类型与层数**：同层不同基类型、
  不同星数是硬错；`void *` ↔ 任意对象指针、裸 `0`、typedef、数组、闭包、函数指针仍跳过。
  算术类内部一律兼容（`int x = 1.5`、`long n = 1` 不报）；接口槽仍走既有装箱路径；
  不同 struct 之间、算术类与实际为指针之间是硬错。
- **判不出就跳过**：数组、函数指针、`void` 实际值，以及 `sizeof` / `_Generic` / 宏等
  静态类型判不出的位置一律静默；闭包块体内的 `return` 按 §4.53 契约静默（闭包没有自己的
  `ret_type`，不按外层函数判）；跨单元函数体与 `import` 单元不检查。
- **文案**（统一 `file:line:col`，列指向表达式起点；L32-6 指向出错实参的起点）：

  | 编号 | 文案 |
  | --- | --- |
  | L32-1 | `initializer: expected '<T>', got '<U>'` |
  | L32-2 | `assignment: expected '<T>', got '<U>'` |
  | L32-3 | `return: expected '<T>', got '<U>'` |
  | L32-4 | `return: missing a value (function returns '<T>')` |
  | L32-5 | `return: a value is not allowed in a void function` |
  | L32-6 | `argument <n>: expected '<T>', got '<U>'` |

- **容器实参**：固有方法调用先按接收者实例行把 impl 的类型参数绑定到具体 C 实参，再对形参做
  受限替换（裸 `T` / `U` 与 `T *` / `U *`），不按 `Vec` / `Map` 名字分支；用户泛型
  `Pair<A, B>` 走同一条路径。
- **严格模式**：新诊断经 `ct_type_warn` / `ct_type_class_warn` 记录。`ct check` 的 strict
  模式把 warning 升级为 `error` 并让退出码非 0；默认路径由 `--check-level` 决定（默认 2
  error、1 warn、0 off）。`ct build` 对既有四族（`loop` 遮蔽、非 immortal `Str` 视图、
  `loop` 计数、trait 方法歧义）的严重级保持原样，本节的升级只作用于上述三类判定。

**能力边界（REQ-HW-022）：Ct 不保证完整类型安全。**

上面是 `ct check --types` **能**做的；下面明确它**不做**什么，避免把它当成完整类型系统：

| 维度 | 实际情况 |
| --- | --- |
| 覆盖面 | **部分**且 **opt-in**——只覆盖 4.53 列出的三处：声明初值、赋值、`return`、容器/泛型实参 |
| 判不出的位置 | 数组、函数指针、`void` 实际值、`sizeof` / `_Generic` / 宏等**一律静默** |
| 跨单元 | 跨单元函数体与 `import` 单元**不检查** |
| 算术类 | 内部一律兼容（`int x = 1.5` 不报） |
| 闭包 | 块体内的 `return` 静默（闭包没有自己的 `ret_type`） |
| 其余程序点 | 局部变量窄化、指针生命周期、数组越界、未初始化读、别名分析、并发竞态——**均不检查** |

**因此，Ct 的类型检查不是安全保证**，而是一层「早发现常见错写」的辅助。对可靠性、
内存安全或安全敏感的代码（尤其**硬件代码**：ISR、DMA buffer 生命周期、寄存器访问、
Cache/MPU），仍必须叠加：

1. **目标 C 编译器的告警**（至少 `-Wall -Wextra`，硬件项目建议 `-Wconversion`
   `-Wshadow` `-Wcast-align`）；
2. **静态分析**（如 MISRA C 检查器、`clang-tidy`、`cppcheck`）；
3. **人工审查**——尤其是 Ct 不建模的域：中断上下文、DMA 与 CPU 的可见性、内存屏障；
4. **运行时验证**——sanitizer（主机侧）、真板上的断言与逻辑分析仪。

这条边界在 `v1-PH-8` 期间由 [REQ-HW-022](https://github.com/samxxu/ct-governance/blob/main/docs/planning/hardware-readiness-requirements.md)
明确要求写入；P0 pilot 的验收因此包含 `-Wall -Wextra` 编译与静态分析，见
[test/hardware/p0](../test/hardware/p0/README.md)。

## 4.54 有界泛型 struct 与嵌套 impl pattern（Phase 33）

- **声明**：`struct Box<T: Show> { … }` 给类型参数一个 trait 约束，约束与参数按位置对齐；每个参数
  最多一个，`T: A + B` 报 `a struct type parameter cannot carry more than one bound`。约束名在声明期
  只是拼写，不要求本单元可见；`Drop` / `Handback` 与 `.m.ct` 静态 trait 按名拒绝（沿用
  `trait '<x>' cannot bound a type parameter`）。
- **实例化校验**：写出实例的单元在解析完整单元后逐实例校验。实参要么在 `use` 列表里，要么有
  `impl Trait for <实参>`（`impl` 写在实例之后也算数）；实参本身是模板实例时，其模板 tag 上的
  `impl` 同样算数。不满足报一条 `instance argument '<arg>' does not satisfy the bound '<trait>'`，
  位置指向实例化处的实参。
- **约束可见性**：实例创建单元看不到约束 trait 时报 `unknown trait '<trait>' in a generic bound`，
  不静默通过、不落到链接错；只声明不实例化的 `struct Box<T: Nope>` 仍退出 0。
- **impl 继承约束**：`impl<T> Box<T>` 的方法体按位置继承 struct 的约束，`self->v.show()` 在编译期
  静态派发为 `<实参>_<Trait>_vtable.show(…)`；约束不引入 vptr、不装箱、不改结构体布局。impl 上
  再写 `impl<T: Show> Box<T>` 报 `impl type parameter 'T' cannot repeat the bound 'Show'`。
- **嵌套 impl pattern**：`impl<T> Box<Box<T>>`、`impl<T> Pair<int, Box<T>>`、
  `impl<T> Pair<T, Box<T>>` 按结构递归匹配，自内向外绑定；同名类型参数在 pattern 里出现两次必须
  绑到同一实参（`Pair<int, Box<long>>` 不匹配）。pattern 里的裸类型参数不经过 `parse_type`、不登记
  伪实例：`Box<Box<T>>` 不会产生 `struct Box_T`。
- **深度与形态**：depth = pattern 里 `Box` 的个数 − 1；`depth > 4` 报
  `impl pattern nesting exceeds 4 levels`，位置指向最内层 `<`。通配 `_`、数组 `T[2]`、指针尾缀
  `T *`、函数指针与 `&` 实参报 `unsupported impl pattern '<pat>'`；具体指针实参（既有的
  `impl<V> Map<char *, V>`）不受影响。`depth ≤ 4` 的 pattern 只在 impl 语法里成立，不是可实例化的
  具体类型（`type_depth > 4` 仍拒绝）。
- **跨单元单态化（Phase 31 T31-2）**：消费方单元实例化 `Vec<T>` / `Map<K, V>` 且元素 owner 与容器
  模板 owner 不同时，该单元的 `.c` 发射私有的 `static` 元素 helper 与实例方法副本；`.h` 只保留类型，
  vtable 与实例数据留在 owner 单元，所以两个消费方不会在链接期撞名。
- **元素完整性（Phase 46）**：`Map<K, V>` 的 `V` 是用户 struct 时，嵌套的
  `struct MapEntry_<K,V>` 完整定义下沉到实际使用该 `Map` 的翻译单元；层头只留
  `struct MapEntry_<K,V>;` 前置声明，`ct build` 不再因 incomplete type 失败。`Map` API、
  `MapEntry` 字段与布局不变，且不产生新的链接符号。
- 泛型 trait 由 §4.55 承接；本相只支持非泛型 trait 作约束。

## 4.55 泛型 trait（Phase 35，仅 ct-ast）

- **声明**：`trait Iter<T, U, V, …> { T next(void); }` 类型参数个数按需（初始 2，倍增到形式上限 `CAP_LIMIT`
  65536，S1a-0 C3），参数可各带一个 bound（`trait Seq<T: Show>`）；一个参数写多个 bound 报 `a type parameter supports one trait bound`。泛型 trait 不支持默认方法体，报 `a generic trait cannot carry a default method body`。
- **单态化命名**：实例名一律 `<Trait>_<ct_inst_encode 输出>`，产物随之变成 `Iter<int>` → `Iter_int_vtbl` / `Iter_int_iface` / `__iter_int_vptr` / `Circle_Iter_int_next` / `Circle_Iter_int_vtable`；`Iter<char *>` → `Iter_char_p_*`；嵌套实参按转义（`Iter<Vec<int>>` → `Iter_Vec_lint_r_*`）；编码达到 64 字符时退化为 40 字符前缀 + 8 位哈希。非泛型 trait 的产物命名与布局逐字节不变。
- **impl 与使用**：`impl Iter<int> for Circle { … }`；接口值、字段、形参与 `T: Iter<int>` 约束都按实例行处理，实例的方法签名在创建实例时把 `T` 换成实参的 C 拼写，派发仍走既有 vtable 槽。
- **约束**：`trait Seq<T: Show>` 在实例创建单元校验实参的 `use` / `impl`（与 §4.54 同一套判据），不满足报 `'int' does not satisfy the bound 'Show' of 'Seq'`。
- **泛型 trait × 泛型 struct**：只支持参数一一对应的 `impl<T> MyVec<T> use Iter<T>`，其它形态报 `unsupported generic trait implementation shape`。
- **跨单元边界**：泛型 trait 实例只能在模板属主单元创建；消费方可以命名该类型，但创建实例即报 `a generic trait instance must be created in its owner unit`（L35-4）。
- **冲突与容量**：编码名与已声明的 trait、`struct <I>_vtbl` 或 `struct <I>_iface` 撞名时报 `trait instance name '<I>' collides with a declared type`；模板行与实例行共用同一 trait 表（初始 64 行，按需倍增到 `CAP_LIMIT`，S1a-0 C4）；旧的“第 65 条报 `too many traits`”已退役。
- **不做**：supertrait / 接口组合（开放项与触发条件见 [phase35 卡](phases/v0-PH-35/card.md) §10.2 / §10.3）、默认方法体、多 bound、关联类型、`Self`、方法级泛型与泛型 enum。

## 4.56 `Drop` 与长度前缀字符串 `Str`（Phase 36，仅 ct-ast）

- **可见声明（LANG-23）**：`Drop` / `Handback` 是**保留名内建 trait**。`lib/core/Vec.h.ct`
  提供 `pub trait Drop { void drop(); }` 与 `pub trait Handback { void handback(); }`
  的声明，供阅读与编辑器跳转到定义；声明只是契约，**不建可派发的 trait 行**：
  不计入 `MAX_TRAITS`、不生成 vtable / vptr，`use Drop` / `impl Drop` / `borrow`
  仍走按名的内建路径（生成 C 与 v0.88 逐字节一致）。用户单元写 `trait Drop` /
  `trait Handback` 仍是硬错 `'Drop' is a reserved built-in trait and cannot be defined`；
  **`AutoDrop` 不是 trait**（§4.9），不得为它生成声明。

- **`Drop` trait**：`use Drop` 只置位、不进 `use[]` 列表；`delete p` 调用 `<S>_Drop_drop(p)`，无 vtable/vptr。无显式 `impl Drop` 时，编译器按字段**声明顺序**为每个 `uses_drop` 字段和每个 by-value `Vec` / `Map` 值字段递归生成释放胶水；写了显式 `impl Drop for S`（或 `impl<T> Drop for Box<T>`）即**自负全责**，不再生成字段胶水，需在体里手动释放资源。
- **字段胶水的准入**：内置容器 `Vec` / `Map` 的**值字段**按类型名进入胶水（LANG-27）：宿主 `use Drop` 且无显式 `impl Drop` 时，胶水在该字段的声明位置写 `if (_self->f.h != 0) (void)<Inst>_release(&_self->f);`。元素释放沿用容器自己的协议：`<Inst>_release` 遍历元素并调用每实例的 `__ct_elem_release`（嵌套容器元素自带 `h == 0` 守卫），因此空句柄、空元素、越界 `get` 的零值都不会 abort；`release()` 对零句柄仍 abort 的契约不变（§4.51、§4.70）。其他 struct 字段仍以 `uses_drop` 为准：只有字段的 struct 类型置位 `uses_drop` 才递归。
用户 ADT（`enum`）的 by-value 字段按该 ADT 自己的 `_release` 级联（SH-145，v1.4.1）：
`ct_<ADT>_release(&_self->f)`，零值由 tag 分派与容器守卫吸收。显式 `impl Drop` 还会整体关闭自动胶水，容器字段也由作者释放。指针字段或数组字段里的容器没有单一值句柄，不自动递归，由显式 impl 负责。
- **指针字段胶水（v0-PH-48）**：自动胶水对指针字段写 `if (_self->f) Child_Drop_drop(_self->f);`——判空、把子对象传给它的 Drop，**不取字段地址、也不 `free` 子指针**；所有权仍归显式 `impl Drop`。值字段仍是 `Child_Drop_drop(&_self->f)`。多星指针与带维度的指针数组不递归（没有单一子对象可传），由显式 impl 负责。
- **跨单元 `Drop`（v0-PH-48，D48-2 / U-2 A）**：Drop 体只由**声明该 struct 的单元**发射一次，链接性独立于 `pub`（默认可见）；该单元的生成头文件发布真原型 `void <S>_Drop_drop(void *);`，消费单元只发 `extern` 声明并调用它。`impl Drop for S` 必须写在 struct 的同一单元：写在别的单元时类型头没有原型，构建在写任何 `.c` 之前硬错 L48-2（`Drop body for 'struct Res' is not visible through its header`），不再生成静默空桩。显式 `impl` 仍负责释放子指针。
- **泛型 Drop**：`impl<T> Drop for Box<T>` 每实例单态化出一个 `Box_int_Drop_drop` / `Box_Str_Drop_drop`，不产生模板态 `Box_Drop_drop`；声明在首次使用之后仍生效（impl 在 emit 阶段解析）。容器元素协议（Phase 31）对普通 struct 同样生效：`Vec<Str>` / `Vec<Probe>` 的 `release()` 会调用元素的 `release()`。
- **重复释放诊断**：`drop()` 体内同一 `self` 字段不得 `release()` 两次，报 `field 'X' is released more than once in drop()`。
- **`Str`**：借用视图内建于 `lib/core/Str.h.ct`（SH-120 起）；会分配 owning `String` 的 `impl Str { String to_string() / String concat(Str) }` 在 `lib/core/String.h.ct`，避免 `Str -> String` 的反向边。布局 `{ const char *ptr; int len; }`（LANG-47 起 `ptr` 为 `const char *`；字段偏移与 16 字节 LP64 布局不变），`len` 是契约（保留内嵌 `\0`，不依赖结尾 NUL）。API：`str_slice(s, start, n)` / `str_compare(a, b)`（`Str.h.ct`）；方法 `to_string()`（独立副本）、`concat(Str)`（新 owning `String`，单次 malloc，空串 / `\0` / refs 语义与旧自由函数逐字节一致）、`retain()`（共享缓冲 `refs + 1`）、`release()` 释放并置 `ptr=0,len=0`。LANG-38 删除了旧自由函数 `str_dup` / `str_dup_len` / `str_concat`（无兼容别名）：`str_dup(s)` → `s.to_string()`、`str_dup_len(p, n)` → `ct_str_alloc(p, n)`、`str_concat(a, b)` → `a.concat(b)`。`impl Drop for Str` 释放 buffer；`free(0)` 是 no-op，故零值 `Str` 可安全 drop。
- **所有权形态**：`Str` 是值句柄，按值传递浅拷贝指针（不自动深拷贝，需显式 `retain()`）；`own Str *p = malloc(sizeof(struct Str)); ...; delete p;` 由 `Drop` 释放 buffer 再 free 结构体并置空指针。`Option<T>` / `Result<T,E>` 已加 `use Drop`，其 `none()` / `ok()` / `err()` 工厂零初始化未使用的 payload，使无条件胶水安全释放。
- **与 std 包 `CharStr` 的关系**：`std::str::CharStr` 是挂在 `char *` 上的方法层 trait（由外部 `std` 包提供 `CharStr.m.ct`；
  std 0.20.0 起旧名 `String` 已删除，见 [D-025](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-025.md)），
  不是 `Str` 的子类型、别名或构造器；本仓内建 `Str` 是长度前缀的低层值句柄，二者不重复、无继承关系。
  `String` → `CharStr` 归 ct-pkg `std` 侧处置，Ct 侧不改 `Str`。

## 4.57 C ABI 静态库（`ct build --lib`，Phase 39，仅 ct-ast）

- **入口**：`ct build --lib [-o <archive>] [--outdir <dir>] <root.h.ct>`；`--lib` 只允许 `build`，与 `--emit-c` 互斥，`compile` / `check` 下报 usage 错误。
`--emit-c` 在 `build` 下有两种取值：默认 `multi`（用户 TU + `ct_runtime.c/.h`），
`--emit-c=single`（单文件，用户代码在前、运行时段后置）；非法取值非零退出并列出两种形态。
- **导出面**：只取根 `.h.ct` 单元内有定义、带 `pub` 的函数。签名只允许内建标量、`void`、指针（含具名 struct 指针 / 函数指针）、数组参数（decay 成指针）；按值 struct/union、trait/接口值、`Vec`/`Map`/`Option`/`Result`/`Str`、`own` 报 `'<name>' cannot be exported: <reason>`（L39-1）。泛型模板不导出，报 `'<name>' not exported: generic template has no external symbol`（L39-1w），构建继续。
- **硬错**：根不是 `.h.ct` 或没有候选（L39-2）；含 `main`（L39-3）；含 `pub` 全局（L39-4）；含带 C shim 的 `.m.ct`（L39-5）。L39-1/2/3/4/5 都带 `文件:行:列`，不写 `.a` / `.abi.h`。
- **非根 `pub`**：被 import 单元的 `pub` 与根内 `pub extern` 不进入 ABI，只给 `<n> pub function(s) are not part of the ABI surface (imported or extern)` 汇总警告（L39-6）。
- **产物**：`<outdir>/<base>.abi.h` 含 banner、`<BASE>_ABI_VERSION 1`、导出名排序后的 FNV-1a `<BASE>_ABI_HASH`、导出签名用到的 `struct X;` 前置声明与 C 符号原型；`-o` 指定归档，缺省 `<outdir>/lib<base>.a`。ABI 头不出现 `_iface` / `_vtbl` / `Vec_` / `Map_` / `Str_`。
- **可见性**：`--lib` 下非 `pub` 顶层函数/全局发 `static`；根导出定义前恰一个 `__attribute__((visibility("default")))`；中间对象以 `-fvisibility=hidden` 编译。
- **契约边界**：归档 `nm -g` 面可能大于导出面（内建 `Str_*`、vtable 等内部符号）；**只有 `.abi.h` 的声明是 ABI**。归档确定性由 `ar rcsD` / `ZERO_AR_DATE=1 ar rcs` 回退保证。

### 4.57.1 trait 方法的 C ABI 适配（v1.4.0）

> 本节是 §4.57 的 **additive** 扩展：既有 `pub` 导出面、既有 `.abi.h` 声明与
> `ABI_VERSION` 不变；未写 `ABI` 的项目生成面不变。完整决策与实现边界见
> [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md)。

**标记形式。** `ABI` 只写在 **impl 方法定义** 的第一个 token：trait impl 与固有 impl
都可以；`pub` / `static` 仍按既有顺序跟在 `ABI` 之后。`ABI` 不是保留字：它只在方法头
位置、且后续 token 能组成 `<type> <name> (` 时才是标记；解析器先按普通方法解析，失败
后才回退为标记。因此返回类型恰好叫 `ABI` 的既有方法（`ABI f()`）仍按普通方法解析；
要标记它必须写 `ABI ABI f()`。trait 声明、impl 块头、自由函数、字段、形参、局部声明、
`Drop` / `Handback` / `index` 方法、泛型方法/泛型 impl 都不得写 `ABI`。

**与 `pub` 的关系。** `pub` 的既有行为不变：根 `.h.ct` 的 C 兼容 `pub` 自由函数仍自动
进入 `.abi.h`，固有 `pub` 方法仍进单元 `.h`，被 import 单元的 `pub` 仍只汇总警告。
`ABI` 是独立出口，不授予 Ct 的 `pub` 可见性。固有方法允许 `ABI pub` 同时出现：`pub`
已给出 `<Type>_<method>` 符号，ABI pass 复用它并把它加进 `.abi.h`，不再生成同名
wrapper。trait impl 仍不能写 `pub`（L42-2）。**`pub` 不再兼任 C ABI 导出**是未来 MAJOR
的方向，不在 `1.4.0` 实施。

**产物。** 一个项目至多一个公共 `<root-base>.abi.h` 和一个中间
`<root-base>.abi.c`。只有存在需要 wrapper 的 `ABI` 方法或 B 分派时才写 `.abi.c`；
只有 `ABI pub` 方法或没有 `ABI` 方法时不写，保持既有产物集合不变。ABI pass 扫描本次
构建加载的用户单元（不含内置层）中的 `ABI` 方法；不要求方法在根单元。L39-2/3/4/5 的
既有硬错不变；“至少一个导出”扩为「`pub` 自由函数 ∪ `ABI` 方法」。`.abi.c` 不是公共头，
不要求安装，不允许手改。

**A：单实现。** Ct（v1.4.0 目标语法；在 S2 实现落地前不可构建）：

```ct
pub trait Step {
    int step(int n);
}

pub struct Counter {
    int n;
}

impl Counter {
    ABI static struct Counter *new(int n)
    {
        struct Counter *p = malloc(sizeof(struct Counter));
        if (!p) return 0;
        p->n = n;
        return p;
    }

    ABI static void free(struct Counter *p)
    {
        free(p);
    }
}

impl Step for Counter {
    ABI int step(int n)
    {
        return self.n + n;
    }
}
```

生成的 C 面：

```c
struct Counter;                                  /* 不透明，不暴露布局 */
struct Counter *ct_Counter_new(int n);
void ct_Counter_free(struct Counter *self);
int  ct_Counter_step(struct Counter *self, int n);
```

`ABI` 实例方法的 C 名是 `ct_<Type>_<method>`（沿用 §4.57 的 `ct_` 前缀），receiver 是显式
`struct <Type> *self` 第一参数；静态方法没有 receiver。名字使用该类型的 C 侧
tag/命名空间拼写。重载方法、与既有 `pub` 导出或其它生成名撞车都是硬错，不自动加后缀。

**生命周期。** ABI pass 不合成构造/析构，也不替作者分配对象。上面的 `Counter_new` /
`Counter_free` 来自作者标了 `ABI` 的静态方法（推荐方法名 `new` / `free`），不是编译器
生成。构造失败返回 `NULL`；析构必须接受 `NULL` 且为 no-op。wrapper 不分配、不 retain、
不 release receiver，`self` 是借用；`self == NULL` 是调用方违反前置条件（未定义行为），
wrapper 不做隐式空指针检查。wrapper 没有错误通道；失败用返回值/`out` 参数/哨兵表达。
没有公开构造入口的类型仍可导出方法，但 C 只能使用从其它导出函数取得的对象。

**B：多实现。** 同一个 trait 有 ≥2 个参与 impl（每个至少一个 `ABI` 方法）时，额外生成
不透明 `StepObj` 分派；单实现不生成。B 只暴露所有参与 impl 都标了 `ABI` 的方法交集：

```c
struct ct_StepObj;
struct ct_StepObj *ct_StepObj_from_Counter(struct Counter *self);
struct ct_StepObj *ct_StepObj_from_Other(struct Other *self);
int  ct_StepObj_step(struct ct_StepObj *self, int n);
void ct_StepObj_free(struct ct_StepObj *self);
```

`ct_StepObj` 的定义只在 `.abi.c` 内（`{ int tag; void *self; }` 一类），C 看不到布局；
`ct_StepObj_step` 按 tag 调用对应 A wrapper，**不生成或暴露 vtable**。factory 只分配
wrapper、不拥有 `self`，失败返回 `NULL`；`ct_StepObj_free` 只释放 wrapper，不释放底层对象；
底层对象的创建/销毁仍由 A 的生命周期函数负责。

**不可导出。** `ABI` 方法的参数/返回必须满足 §4.57 的 C ABI 白名单。以下一律硬错，
不进入 `.abi.h`/`.abi.c`，且错误带 `文件:行:列`：泛型方法、泛型 impl、泛型 receiver；
trait/接口值；`Box<T>`；按值 struct/union/ADT；`Vec`/`Map`/`Option`/`Result`/`Str`/
`String`/`U16Str`/`U16String`；`own`；变参方法；函数指针返回；ADT/泛型 receiver。
诊断文本形状为 `'<name>' cannot be ABI-exported: <reason>`（receiver/重载/撞名各有
专用文本，见 [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md) §2 D8）；诊断码在 S2 实现时登记，ADR 不预先
编造未实现的码。

**bridge 与 `.abi.h`。** 每个非 `pub` 的 `ABI` 方法在定义单元生成 hidden bridge
`ct_abi_bridge_<Type>_<trait>_<method>`（固有方法省略 trait 段），external linkage +
`visibility("hidden")`；bridge 直接调用具体方法（不经过 vtable），只出现在 `.abi.c` 的
`extern` 声明里，不写进任何公共头。`ABI pub` 方法复用既有符号，不生成 bridge。
`.abi.h` 只含：banner、guard、`<BASE>_ABI_VERSION 1`、按 C 符号名升序的
FNV-1a `<BASE>_ABI_HASH`、排序后的 `struct X;` 前向声明、排序后的原型；不得出现
`_iface` / `_vtbl` / `__vptr`。`.abi.c` 的定义与 `.abi.h` 同序，bridge 声明按 bridge 名
排序；公共 wrapper/B 函数定义带 default visibility（该文件以 `-fvisibility=hidden`
编译）。hash 只覆盖导出符号名（沿用 v0-PH-39 的既有口径：折叠的是去掉统一 `ct_` 前缀后的名字），
不覆盖签名、bridge 或路径；没有 `ABI` 方法的既有项目符号集合与 hash 不变。`ABI_VERSION` 在 `1.4.0` 保持 1；改变头格式时才升版本。

**迁移边界。** `1.4.0` 无需迁移既有源码：不写 `ABI` 的项目生成面不变。要暴露方法给 C，
在 impl 方法上加 `ABI` 即可，不需要改成 `pub`，也不需要改 `.h.ct`。既有手写 adapter 可以
保留；与生成名撞车时按硬错改名或删除。既有 `.abi.h` 消费者看到的原声明与
`ABI_VERSION` 不变；`ABI_HASH` 只在该项目新增 `ABI` 方法时变化。`ABI` 是新语法，旧
编译器会在方法头报错，这是版本边界，不提供兼容层。

## 4.58 `errdefer`、`err:` 错误出口与尾随声明（Phase 40，仅 ct-ast）

- **错误出口**：`return err: expr;` / `return err:;`（仅 void）/ `break err:;` / `continue err:;`。`err:` 只在 `return` / `break` / `continue` 之后识别；其它位置 `err` 仍是普通标识符。非 void 写 `return err:;` 报 `an error return needs a value`（L40-1），void 写值报 `a void function cannot return a value`（L40-2），循环外报 L40-3，`switch` 内 `break err:` 报 L40-4。
- **errdefer**：`errdefer { … }` 与 `defer` 共用同一条块栈；条目带 `on_error`，只在错误出口执行。普通 `return` / `break` / `continue` / 落出只跑 `defer`，丢弃 `errdefer`。`return err` 跑函数内全部活跃条目，`break err` / `continue err` 只跑退出到的那层块；单栈 LIFO（不按种类分段）。**触发只看出口形态，不看返回值**：`return err: 7;` 触发，`return 7;`（Ok 路径）与 `return -1;`（普通返回）都不触发——后者不是错误出口。
- **边界**：`switch`、文件作用域禁止 errdefer（L40-5）；errdefer 内禁止控制转移和嵌套 `defer` / `errdefer`（L40-6）；`own` 变量出现在 errdefer 或 errdefer 内声明 `own` 都报 L40-7；`goto` 跨带 errdefer 的块报 L40-8。**v0.53.2 起** `.h.ct` 单元的函数体内允许 `errdefer`（原 L40-5 的后缀限制已撤销，见 §4.9）。
- **尾随声明**：`Type name = expr defer { … };` / `errdefer { … };` 只允许单声明符；`$` 是 `name` 的只读别名，块内可直接写名字。赋值形式、多声明符、`for` 初始化报 L40-9；语句首 `$ = …` 或对 `$` 赋值报 L40-10，range/into 之外的其它表达式位置仍沿用既有 `unexpected token`。尾随块在初始值之后注册，初始值可能失败时由作者在块内 guard（如 `if ($) …`）；尾随块内声明与 `$` 同名变量会报 `a trailing block cannot shadow the '$' name`。
- **不做**：`Result` / `?` / 异常、`goto err:`、错误传播、函数级错误标志、赋值形式尾随、多声明符尾随（开放项 T40-1…T40-5）。

## 4.59 `atomic` 原子修饰符与 `ct_atomic_*`（Phase 41，仅 ct-ast）

`atomic` 是**上下文类型修饰**：只有后跟 `int` / `long` / `void *` / `bool` 时才是类型；`int atomic = 1;`
和单独的 `atomic;` 仍是普通标识符。四种写法映射到 C11 `_Atomic(T)`：

| Ct | 生成 C |
| --- | --- |
| `atomic int` | `_Atomic(int)` |
| `atomic long` | `_Atomic(long)` |
| `atomic bool` | `_Atomic(_Bool)` |
| `atomic void *` | `_Atomic(void *)` |
| `atomic int *` | `_Atomic(int) *`（指向原子 int 的普通指针） |

原子操作是内建名 `ct_atomic_load` / `ct_atomic_store` / `ct_atomic_cas`，一律 seq_cst：

```ct
atomic int hits = 0;
int expected = 0;

ct_atomic_store(&hits, 1);
int v = ct_atomic_load(&hits);
if (!ct_atomic_cas(&hits, &expected, v + 1))
    return 1;
```

- 第一实参的静态类型必须是 `_Atomic(T) *`；`&x` 与 `_Atomic(T) *p` 都接受。
- `ct_atomic_cas(&x, &expected, desired)` 的 `expected` 必须按地址传入；失败时写回实际值。
- 生成物带 Ct 自带的 12 个 `static inline` 助手（仅在实际用到原子操作时发射），内部调用
  `__atomic_*`；不注入 `<stdatomic.h>`。
- **C11 要求**：`_Atomic` 是 C11 类型。`ct build` 在存在原子单元时使用 `-std=c11`；`ct compile`
  的用户需自行以 `-std=c11` 编译生成的 C。
- `atomic_load` / `atomic_store` / `<stdatomic.h>` 仍按普通 C 调用直通，不被占用；`atomic` 不是
  无条件关键字，`atomic char` 报 L41-1，`atomic _Atomic(int)` 报 L41-8，原子返回类型 / typedef
  目标报 L41-6，`own atomic` 报 L41-3，by-value CAS 报 L41-5。
- 原子类型只支持上述四种基类型；`atomic struct` / 原子容器元素 / 原子返回类型是开放项。

## 4.60 `impl` 方法可见性：方法级 `pub`，默认私有（Phase 42，仅 ct-ast）

`methods` / `impl` 块里的固有方法默认**私有**；写 `pub` 才进 `.h`、才有外部链接、才允许跨单元调用：

```ct
pub struct Counter {
    int n;
}
methods Counter {
    pub int get() { return self.n; }
    pub static Counter make(int n) { Counter c; c.n = n; return c; }
    static pub int zero() { return 0; }
    int secret() { return self.n; }       /* 私有：同单元可调 */
}
```

- `pub` 只允许在 `.h.ct` 单元的 `pub struct` / `pub enum` ADT 固有 `impl` 方法上；
  `.ct` 单元 / 私有类型报 L42-1。
- **enum ADT 的固有方法（LANG-29 S3 / B2，仅 ct-ast）**：`impl N { … }` 也适用于 payload
  形态的 enum ADT。方法落码 `<N>_<method>`、接收者 `struct N *`，无 vtable；方法体内可用
  `match (self)`（按值匹配，发射器解引用一次）、构造变体、读取普通结构体字段。跨单元的
  `pub` 规则与 struct 相同：属主 `.h.ct` 的头文件导出原型，消费者按符号调用。
- trait impl（`impl Trait for S`）的方法写 `pub` 报 L42-2；块级 `pub impl` 报 L42-3。
- 私有方法：不进 `.h`，定义发 `static __attribute__((unused))`；同单元调用允许，跨单元调用 L42-4（实例）/ L42-5（静态）。
- 模板固有方法同规则：`exported = 模板 pub && 属主 .h.ct && 方法 pub`；foreign-element 副本恒 `static`。
- 元素协议 `retain` / `release` 不按名字自动公开；跨单元/foreign 元素调用未 `pub` 的方法报 L42-6。
- `drop` / `handback` 是 trait impl / static，不参与方法可见性；字段可见性仍随 struct。

## 4.61 `return err:` 载荷类型契约（Phase 43，仅 ct-ast）

`return err: expr;` 的 `expr` 必须可赋给当前函数的返回类型；不一致是 **L43-1 硬错**，
`ct build` / `ct compile` / `ct check` / `ct check --types` 四入口一致，且 `ct compile` 不写 `.c`：

```ct
Result<int, char *> f(int n)
{
    if (n < 0) return err: 1;              /* L43-1: expected struct Result_int_char_p, got int */
    return (Result<int, char *>){ 1, n, 0 };
}
```

- 文案：`return: expected '<T>', got '<U>'`，位置在载荷表达式起点。
- 只判 `err:` 分支；普通 `return` 仍只在 `--types` 下检查（避免闭包 `ret_type` 的既有假阳性）。
- 复用 v0-PH-32 的豁免：接口槽、裸 `0` 填指针；指针基类型/层数按 §4.53 判（v0-PH-45 起）。
- 判不出的形态（数组 / 闭包 / 函数指针 / `sizeof` / `_Generic` / 宏）仍交 `cc`；闭包体
  `return err:` 的 `ret_type` 缺陷按 v0-PH-43 §0.2 另案记录。
- 发射与清理不变：仍走 v0-PH-40 的临时量、errdefer/defer 单栈 LIFO。

## 4.62 后缀 `?` 错误传播（Phase 44，仅 ct-ast）

`expr?` 要求 `expr` 是 `Result<T, E>`；外层函数必须返回 `Result<U, E>`（或 `void`）。
成功时表达式类型是 `T`，失败时立即以 `Outer::err(inner.err)` 返回：

```ct
Result<int, char *> parse(int n)
{
    if (n < 0) return err: (Result<int, char *>){ 0, 0, "negative" };
    return (Result<int, char *>){ 1, n, 0 };
}

Result<long, char *> twice(int n)
{
    long v = parse(n)?;                    /* 失败时返回 Outer::err */
    return (Result<long, char *>){ 1, v + 1, 0 };
}
```

- 消歧：`?` 后不能开始表达式（`;` `)` `,` `]` `->` 等）才是后缀；`a ? b : c` 仍是三目。
- 诊断：L44-1 外层不是 `Result`；L44-2 `E` 不同；L44-3 操作数不是 `Result`。
- 禁止位置：`if`/`while`/`for`/`switch` 条件、`&&`/`||` 右操作数、三目两侧、闭包体、`defer`/`errdefer` 块、文件作用域（L44-4）。
- 失败分支走既有清理链：`errdefer` → `defer` → `own` release；临时量 move 后清零，丢弃的 payload 调 `release`/Drop glue（ASAN 夹具 `p44_try_drop.sh`）。同一表达式多个 `?` 各求值一次，但顺序仍受 C 操作数顺序约束（v0-PH-44 §9 记录）。

## 4.63 类型契约一致性（Phase 45，仅 ct-ast）

- 闭包块体内的 `return` 不再读外层 `ret_type`；`ct check --types` 对闭包体保持静默
  （闭包返回类型推断仍是独立缺陷，见 v0-PH-43 §0.2）。
- 指针初值 / 赋值 / `return` / 容器实参与普通实参共用同一条判据：**结构体指针**同层不同基类型、
  不同星数报 L45-1 / L45-2；标量指针（`int *` ↔ `char *`）不同基类型仍跳过，`void *` ↔ 任意对象指针、
  裸 `0`、typedef、数组、闭包、函数指针也跳过。
- 文案沿用 `initializer:` / `assignment:` / `return:` / `argument <n>:`。

## 4.64 自定义类型下标（Phase 52，仅 ct-ast）

- **匹配**（D-028）：非指针的 `struct` 值接收者（含 enum ADT，B2）、且类型在固有 `impl` 里声明了
  `get` / `set` 时，按**名字 + 参数个数 + 非 `static` + 实参静态类型**选版本。类型比较用
  `type_key`（去空白、去 `const` / `volatile`、折叠整数别名）逐字相等，**不做隐式转换、不做数值
  提升**；字面量按其静态类型算（`"k"` 是 `char *`，`0` 是 `int`）。同类型可并存不同参数类型的
  `get` / `set`，C 符号去歧义见下。推不出下标类型是硬错，不回退 C 下标（D52-5）。
- **读形态**：`obj[k]` 展开为匹配的 `obj.get(k)`（复用 `N_MCALL` / `aux = 9`，与容器下标同形）。
  返回值形态由签名决定：`V get(K)` 是值，`V *get(K)` 是指针（借用视图）。
- **写形态**：语句 `obj[k] = v;` 优先展开为匹配的 `obj.set(k, v)`；没有匹配的 `set`、但匹配的
  `get` 返回 `V *` 时，展开为 `*obj.get(k) = v`（借写形态；接收者与下标各求值一次）。
  `*obj[k] = v` 也写成通用解引用赋值。只支持普通 `=`、且接收者必须是可回溯到变量的左值（D52-4）。
- **C 符号去歧义**：同一 `impl` 块内第一个同名方法保持 `<Type>_<name>`（旧语料逐字节不变）；
  第 2 个起追加 `$<enc(参数类型键)>`（`enc` 把非字母数字字节写成 `_hh`，`$` 不是 Ct 标识符字符），
  例：`int get(int)` 与 `char *get(char *)` 并存时发射 `X_get` 与 `X_get$char_2a`。
- **拒绝清单（二值化，D028-5）**：`obj[k] += v` / `obj[k]++` / `&obj[k]` 在值形态与借用形态下
  **统一硬错**（L52-6 / L52-7 原文），不引入“只求值一次”的临时；包层写法是读回再 `set`。
- **诊断**（位置一律指向 `[`；一次只报一条）：
  - L52-1 缺 `get`：`type 'X' has no subscript: declare 'V get(K)' in impl X`
    （字面量键 + 有字段的普通 struct 例外：按 §4.79 的 D031-2 报未知字段，候选列出字段名）
  - L52-2 缺 `set`（只读）：`type 'X' has a read-only subscript: declare 'void set(K, V)' in impl X`
  - L52-3 `get` 参数个数不是 1；L52-4 `set` 参数个数不是 2
  - L52-5 `get` / `set` 是 `static`
  - L52-6 `+=` / `++` / `--`：`a custom subscript supports only '='; use set(k, v)`
  - L52-7 `&obj[k]`：`cannot take the address of a custom subscript; bind it to a local first`
  - L52-8 写形态不是语句或接收者非左值
  - L52-9 右值是 `own` / `borrow` 变量
  - L52-10 `get` / `set` 在定义单元私有、消费单元不可见
  - D028-1 实参类型无匹配：`type 'X' has no subscript matching 'get(int)': candidates are 'char *get(char *)'`
    （写形态为 `type 'X' has no writable subscript matching 'set(int, V)': candidates are 'void set(char *, int)'`）
  - D028-2 歧义：`type 'X' has an ambiguous subscript: candidates are 'int get(int)', 'int get(int)'`
  - D028-3 推不出下标类型：`type 'X' has no subscript: cannot infer the subscript type; bind it to a local first`
  - 有 `set` 但键类型不匹配、且无指针 `get` 可借写，报 D028-1 的写形态；`set` 完全缺失仍报 L52-2
- **不进入协议**：`struct X *p` 的 `p[k]` 保持 C 指针算术；C 数组 / `int *` / 指针到 struct 的
  `[]` 逐字节不变；`Vec` / `Map` 的下标糖与 L31-3 / L31-4 写保护不变；trait 提供的 `get` 不算
  （只认固有 `impl`）。
- **D52-6 已收口（v1.2 / D-028）**：`v[0]` 在只声明 `get(char *)` 的类型上是编译期硬错并列出
  候选签名，不再展开成 `get(0)`；同类型并存 `get(char *)` / `get(int)` 时按键类型各选其版。
  命名调用 `.get(k)` 的重载决议不在 D-028 范围内（仍取第一个同名方法）。
- **多级链（LANG-29 S3 / B2，仅 ct-ast）**：`x[k].field`、`x[k].field.field` 与
  `x[k].m()` 可用。链根的下标表达式与 `get` 调用各只出现一次；`get` 的返回值按值落到
  临时量，再取该临时量地址调用方法（不取调用结果的地址、不落 C 指针算术）。调用结果
  `f().field` / `f().m()` 遵循同一规则。
- **范围外**：`x[k].field = v`（写穿下标）仍在编译期报错（不落 `cc`）；连写
  `v["a"]["b"]` 对容器仍是 C 指针算术的旧语义，必须由包层（如 `JsonRef`）提供多级访问。

## 4.65 可选链 `?.` / `?[`（Phase 53，仅 ct-ast）

- **读形态**：指针接收者的字段/下标访问可写成 `p?.f`、`p?[i]`，展开为
  `(p ? p->f : 0)` / `(p ? p[i] : 0)`；接收者为 `Map<K,V> *` 时 `m?["k"]` 展开为
  `(m ? <Map>_get(m, k) : 0)`。`m["k"]?.c` 的单次 `get` 结果先落临时量再判空。
- **单次求值**：简单标识符直接使用；字段链、调用、map 查找等复杂接收者先落一个
  `__ct_optN` 临时量，赋值在三目条件里，前跳为 0 时后续字段/下标/`get` 都不求值。
  条件位置的临时量声明写在 `if`/`while`/`for`/`switch`/`do` 之前。
- **结果**：指针/函数指针/标量/枚举/数组退化为 `0`；struct/union/含 Drop 的值拒绝
  （L53-3/L53-4）。`Map<K,V>` 的 `V` 必须为值类型（L53-5）。
- **诊断**：L53-1 值接收者 `?.`；L53-2 值接收者 `?[`；L53-3 / L53-4 结果无 NULL 表示；
  L53-5 map 值类型为指针；L53-6 赋值/取址；L53-7 可选方法调用。位置一律在 `?`。
- **切词**：`?.` / `?[` 是 parser 组合，不新增词法 token；`?` 后是 `T_NUM` 且以 `.`
  开头时仍按三目（`c?.5 : 1.0` → `(c ? .5 : 1.0)`），`a?.5` 是不完整三目语法错误。
- **范围外**：`T?` / `Maybe<T>`、struct 值接收者、可选方法调用、`p?.b = 1` / `&p?.b`、
  用户类型 `get` 的指针接收者协议；`struct X *p` 的 `p?.f` 之外的 `.` 规则仍按 v0-PH-51。

## 4.66 C 边界：`c-boundary` 与 shim（Phase 65，仅 ct-ast）

**全局默认 strict**（v1.2 / REQ-STRICT-1）：所有 `.ct` / `.h.ct` 都不能直接和 C 打交道；
v0-PH-65 的 pre-1.0 四目录豁免已收回，`test/**`、`examples/**` 与普通消费方（无 manifest 的
目录）仍是 strict。**内部层例外**（D-032，v1.2 窗口）：`selfhost/ct-ast/ct.pkg` 与
`lib/core/ct.pkg` 各写 `c-boundary = allow`，按下面“包根覆盖子树”的口径生效——这不是路径
特判，两处 manifest 之外没有 allow 窗口。`--c-boundary=allow`、包清单的
`c-boundary = allow`、`.m.ct` 边界单元与 `<base>.shim.h` 仍是显式出口。

**包根解析（D-032）**：`c-boundary` 与 `leaks` 共用一套作用域——从单元所在目录**向上**找最近的
`ct.pkg`，该 manifest 即单元所属包的包根，其键作用于整棵子树；向上查找止于单元的**所属根**
（`-I` 根 / 内置层根；`--show-c-boundary` 这类直接输入以工作目录为项目边界，仓库外输入退回
单元目录），不越过、不走到文件系统根。子目录自带 `ct.pkg` 时**以最近者为准**，父包的键不外溢到
子包；找不到 manifest 或键时 `c-boundary` 为 strict、`leaks` 为 warn。内置层
（`CT_CORE_DIR` / `./lib/core` 的解析结果）即其包根，所以 `lib/core/ct.pkg` 覆盖含 `utf16/` 的
整棵子树，`utf16/` 不再另放 manifest。

| 形态 | strict 下 | 出口 |
| --- | --- | --- |
| `.ct` / `.h.ct` 的 `#include` | 硬错 | `#include "<base>.shim.h"`（本单元的 shim） |
| `#ct-raw` | 硬错 | 放进 `.shim.c` 或 `.m.ct` |
| `extern` 原型 / 裸 C 声明 | 硬错 | `<base>.shim.h` 声明、`.m.ct` 映射 |
| 函数式 `#define` | 硬错 | 对象式常量宏，或 shim |
| `.m.ct` | 允许 `#include` 与对象式宏；函数式宏硬错 | `.shim.h` |

开关：`ct build --c-boundary=strict|allow` / `ct --c-boundary=...`；包在 `ct.pkg` 写
`c-boundary = strict|allow`。**缺键即 strict**（v1.2 起，不再有"有 manifest 但没这个键就保留
allow 窗口"的旧包例外）：从 v1 lock 迁移的项目由 `ct migrate` 一次性写入
`c-boundary = allow`，显式写了键的包不被改写。`.h.ct` 的姊妹 `<base>.shim.h` 会自动进公开头；
`ct build` 把每个已编译 shim 复制到输出目录（`--emit-c` 的产物因此自包含），并把 shim 目录
加入编译行；两个同名 shim 同时入构建是硬错。

strict 是**护栏**不是沙箱：shim 的内容、`--ldflags` 外链的 `.c` 仍能绕过文件边界（D65-8）。

> 宏的放置、feature-test 顺序与示例见 [C 边界宏使用](c-boundary-macros.md)。

## 4.67 libc I/O 内置例外：按直接调用补头（Phase 66，仅 ct-ast）

`printf` 这一族**不需要 `#include`，也不需要 `import`**：编译器按**直接调用**补头，
没有调用就不补（D-008）。

| 组 | 名字 | 补的头 |
| --- | --- | --- |
| 格式化/标准 I/O | `printf`、`fprintf`、`sprintf`、`snprintf`、`scanf`、`fscanf`、`sscanf`、`puts`、`putchar`、`fputs`、`fputc`、`fflush`、`perror` | `<stdio.h>` |
| 宽字符 | `wprintf`、`fwprintf`、`swprintf`、`wscanf`、`fwscanf`、`swscanf` | `<wchar.h>` |

边界：

- 只认**直接调用**；名字出现在字符串/注释里不算。取地址不是调用（但 Ct 目前不允许引用未声明函数）。
- 用户自己定义了同名函数（或宏）时**不抢**：按用户的声明处理，不补头。
- 集合外的名字（`syslog`、`open`、`fcntl`、`exec*`、`ioctl` …）**不补头**：走 `.m.ct`/shim 或显式声明。
  例：`Str.print` / `println` 的唯一内核 `ct_str_emit` 用 `vfprintf` + `fputc`，模板的
  原始字节适配器 `ct_str_emit_raw` 再转进同一内核；两者都由 `lib/core/Str.shim.h`
  **定义**（§4.78），不加入上表。
- `vprintf`/`vsnprintf` 等接收 `va_list`，不是可变参数函数，不因前缀补头。
- 每个头只补一次，位置在 banner 之后、内置层 prologue 之前。
- `--freestanding` 下**不补头**；调用未由 shim 声明时报错（`'printf' is not declared in a freestanding build`）。

这是**显式 libc 例外**，不是"C 库已被封装"：格式串与实参类型不检查，与 C 一致。

**裸机证据等级（非语言契约）**：`test/baremetal-renode` 的 STM32F407 冒烟（UART/SysTick/GDB）
与 DMA 描述符读回**不能**等同于真板验证；DMA 真搬运仍 hardware-gated（TEST-22）。
真板验证是外部里程碑，不是 v1.0/v1.1 的发布门禁；契约与证据等级见 DOC-91 / DOC-92。

## 4.68 `ref` / `out` 参数（Phase 78，仅 ct-ast）

```ct
void inc(ref int x) { x = x + 1; }
bool parse(Str s, out int len) { len = s.len; return len != 0; }

int v = 1;
int n;
inc(v);          /* 调用点不写 & */
parse("ab", n);  /* 调用点不写 out */
```

- **上下文关键字**：`ref` / `out` 只在**形参表的第一 token** 是注解；出了形参表仍是普通标识符，
  `int out;`、`time_t *ref;`、`void f(int out)` 全部合法。`ref` / `out` 不能与 `borrow` 同时写。
- **发射**：形参声明、原型、trait vtable 槽、实现定义、`--lib` 的 ABI 头一律发射 `T *`；
  函数体里对 ref/out 参数的读写发射 `(*name)`；调用点自动取地址 `&place`（Vec 元素见下）。
- **类型**：`ref int` / `out int` 的形参基类型仍是 `int`；调用点的实际实参按基类型比较，
  因此 `ref int` 接到 `struct P` 报 `type mismatch`，不靠 C 的隐式转换蒙混。
- **调用点 lvalue 白名单**：
  - 变量（不是常量、不是函数名）、字段 `s.f`、`*p`、数组元素 `a[i]`（`N_INDEX`）；
  - `Vec<T>` 元素 `v[i]`：发射为 `Vec_*_at(&v, i)`（`get` 改 `at`），不再加一层 `&`；
  - `Map<K,V>` 元素在语言里的静态类型是 `V *`（`get` 返回元素指针），因此可写的书写是
    `*m[k]`（`N_DEREF`）；裸 `m[k]` 是**指针值**，不是 `ref V` 的 place，会被拒绝；
  - 字面量、算术/比较表达式、调用结果、cast、自定义下标（`Phase 52` 的 `get/set` 协议）
    一律硬错：`ref/out argument must be an assignable place`。
- **`out` 调用方初始化**：trivial（标量、无 `Drop` 的 struct、指针）可以未初始化；owning
  （`String` / `Str`、`Box<T>`、`Vec<T>`、`Map<K,V>`、任何 `use Drop` 的 struct）必须已有值——
  声明初始化式、后续赋值、普通/`ref` 形参、文件作用域变量与 `static` 局部都算已初始化；
  未初始化的 owning 实参报 `out owning argument must be initialized`。字段/数组/容器元素作为
  实参时按"已初始化"处理（不做逐字段定值，见边界）。
- **`out` 定值分析**：`ct build` 与 `ct check` 默认硬错，`ct check --types` 不改变这条规则。
  - 顺序语句精确；`if` / `if/else` 精确（条件里的赋值也算，因为条件一定求值）；
    两边都 `return` 时后续语句不再检查；
  - 每个 `return` 在求值返回表达式后检查；函数末尾也检查；
  - `while` / `for` / `do-while` / `loop` / `foreach` 保守：循环体内的赋值**不**证明循环之后有值，
    但循环体内的 `return` 仍按进入集合检查；
  - `switch` 保守：每个 `case` 是独立入口，`break` 不掩盖后续 case 的 `return`，但 case 内的赋值
    不流到 switch 之后；
  - `goto` 保守：跳到该语句时所有 out 参数必须已赋值（线性分析看不到跳转之后再做赋值的路径）；
  - 赋值一个同名 **shadow** 局部不算给形参赋值（按符号表身份，不按名字）。
- **方法 / trait（S2b）**：trait 方法、trait 默认体、trait impl、固有方法、泛型 impl 与静态
  固有方法走同一规则；vtable 槽与 impl 定义发射 `T *`，调用点取地址。impl 的 ref/out 注解必须
  与 trait 声明一致（`ref/out annotation does not match the trait's`），否则 vtable 槽与实现
  的函数指针类型不同；调用点的 lvalue/owning 规则与自由函数一致。
- **既有语义不变**：`ref` / `out` 不改变指针、`own`、`borrow`、`defer` / `errdefer` 与 AutoDrop
  的规则；生成的只是普通 C 指针和 `(*name)`。
- **逃逸契约（J-4b）**：`ref` / `out` 在语言里就是普通 C 指针，**可以存储、可以传给更长寿命的
  位置**——字段、全局 / `static`、容器元素、ADT 负载、`return`、闭包捕获、转交给另一个
  `ref` / `out` 形参，编译器一律不拦；不做借用检查，也不做生命周期检查。作者契约：
  - 被引用的存储必须在每个逃逸点仍然存活：把 `ref` / `out` 形参保存到超出调用帧的位置后，
    调用方必须保证它指向的存储活得一样久；
  - `ref` 是别名不是所有者：不得通过 `ref` 显式 `release` / `drop`（硬错
    `cannot release through a 'ref' parameter`），旧值由赋值点释放；
  - `out` 是所有权移交：赋值点按「retain（或 move）右值 → 保留旧句柄 → 写入 → release 旧值」
    执行，别名自赋值安全；提前 `return` / `err:` 出口上已经赋的值归调用方，不撤销；
  - 类型系统能硬拦的只有把借用视图存进**禁止借用视图的位置**（`struct` 字段、`Map` 键等，
    见 §4.69 / §4.70）；其余长寿命位置只由直接 lint（`Str` 存储 lint、SH-106 逃逸 lint）与
    ASan / UBSan / `--debug-leaks` 兜底，不由类型系统证明。
- **逃逸负例（J-4b）**：`ref` / `out` 上的视图存进全局、owner 先释放再读——编译器接受该存储
  （契约级），ASan 报 `heap-use-after-free`；`ref` 上显式 release 是硬错。两者分别由
  `p80_retain.sh` 的 `asan_escape_case` 与 `neg_ref_release` 断言（证据见 J-6 台账）。
- **边界**：数组与函数指针形态的 ref/out 参数报
  `ref/out parameters cannot be arrays or function pointers`；闭包、`ref` 的跨单元高阶形态、
  Map 的自定义下标协议不作为 place；`out` 定值分析不建模短路表达式、三元分支之外的控制流与
  跨过程定值；owning 实参是字段/元素时按已初始化处理。

## 4.69 切片 `T[]`（Phase 79，仅 ct-ast）

- **拼写**：`T[]` 是唯一切片拼写；`T a[N]` 是 C 数组；`T a[] = {...}` 保留为推断长度 C 数组。
  `T a[]` 作为形参、字段或无初始化器的声明告警：`'T a[]' is deprecated; write 'T[]' for a slice
  or 'T a[N]' for an array`；v1 起改为硬错。`ct check` 按既有 strict 规则把该告警升为 error，
  迁移期请用 `ct build` 或先把形参/声明改成 `T *`、`T[]` 或 `T a[N]`。
- **多维声明不是 `T a[]`（SH-108）**：`char x[][MAX]`、`T a[N][]` 这类声明的空 `[]` 属于
  已带维度的元素类型或后续维，是合法 C，不触发该弃用告警；告警只针对**单维**空维
  `T a[]`（含形参、字段、无初值声明）。
- **表示**：切片是 `{ptr,len}` 视图；空切片 `{0,0}`；数组→切片自动补长度；子切片 `a[lo..hi]`
  为半开区间，越界在编译期可判定时硬错，否则运行期 trap。
- **下标**：`s[i]` 是带边界检查的 place，读、写、借用都作用于底层元素；越界 trap（stderr + 非零退出）。
  `s.get(i)` 是软访问，越界返回 0 指针；调用者负责判空。
- **只读**：`const T[]` 的元素写硬错（`cannot write to an element of a const slice`）；
  C 数组 `T[N]` 保持 C 下标，不做边界检查。
- **位置白名单**：切片只允许出现在参数、局部变量、表达式临时量与返回值；字段、全局、接口值、
  `Box<T>`、`Option`/`Result`、容器、数组元素、泛型实参、闭包捕获一律硬错。
- **返回**：返回局部数组或局部 owning 视图触发 lint；透传路径由作者负责。
- **边界**：`Vec.as_slice`、`s.field[i]`、`f().get(i)`、`int[] s; s = a;` 不在首轮范围。

## 4.70 `String` / `Str`：UTF-8 owning 与借用（Phase 80，仅 ct-ast）

> 命名空间：本节的 `String` / `Str` 属于内置层 `core`，规范拼写是 `core::String` /
> `core::Str`；`U16String` / `U16Str` 属于 `core::utf16`，规范拼写是
> `core::utf16::U16String` / `core::utf16::U16Str`（SH-120；类型拼写可用，工厂写作
> `U16String::from_utf8(Str)`）。工厂是静态调用，v1.5.0 起只认 `::`；旧点形态
> `U16String.from_utf8` / `Str.from_char_str` 是硬错（§4.51）。
> 根拼写（以及旧 `core::U16String` / `core::U16Str`）在一个 MINOR 的兼容窗内仍可用（§4.51.1）。

- **类型**：`String` 是 owning 句柄（`char *ptr` + `int len`，16 字节 LP64），`Str` 是同一布局的
  borrowed 视图（`const char *ptr` + `int len`，无 Drop）；`U16String` / `U16Str` 是 UTF-16 对（`uint16_t *ptr` + `int len`）。
  LANG-47 起 `Str.ptr` 为 `const char *`，所有者 `String.ptr` 仍为 `char *`；
  `String -> Str` 的视图只在内置层构造并显式收窄成只读视图，消费端的入口是
  `as_str()` / `get()` / `byte_slice()` 与下文的 `Str::from_char_str` / `Str::from_bytes`，
  只读 `Str` 参数/返回值在生成 C 中同为 `const`。布局与调用约定不变，但函数原型变化属
  **源码/头文件级不兼容**：
  旧头文件编译的 TU 必须全量重编，不得复用旧 `.o`。
  四个句柄（`String` / `Str` / `U16String` / `U16Str`）之前都有 8 字节头
  `struct ct_str_hdr { int refs; int aux; }`：`ptr - 8` 即头；
  `refs = -1` 为 immortal（字面量 / 空串），`release` 首行直接返回。refcount 是普通 `int`，
  非原子、非线程安全，作者负责同步。
- **字面量**：`String s = "x"` 绑定编译器发射的 immortal 静态块（只读区，Drop 不释放）；
  `Str v = "x"` 绑定同一段只读字节的借用视图；文件作用域初始化器与 `return "x"` 同规则。
  裸字符串字面量的值类型仍是 `char *`；显式工厂的 `Str` 形参接受字面量与 `Str` 实参，
  `U16String::from_utf8("abc")` 的实参物化为零拷贝的 immortal `Str` 视图（`refs = -1`，
  不分配、不复制），生成 C 直接传 `struct Str`。`U16String x = "abc"` 仍是硬错
  （UTF-16 没有隐式字面量）。
- **转换**：`String.as_str() -> Str`（借用）；`Str.to_string() -> String`（独立副本）；
  `String.to_string()` / `String.slice(start,n) -> String`（新 owning）；
  `Str.slice(start,n) -> Str`（视图）。
- **C 字符串视图（CORE-STR）**：`Str::from_char_str(const char *p)`（NUL 结尾；`p` 为 NULL 时
  归一为 `{ptr=0,len=0}` 空视图）、`Str::from_bytes(const char *p, int len)`（显式长度，可含
  内嵌 `\0`；`p` 为 NULL 或 `len < 0` 归一为空视图）、`char *.as_str()`（等价于
  `from_char_str`；`char *.to_str()` 是 SH-150 兼容旧拼写，新代码用 `as_str()`）。
  三者只借用、不复制、不分配，返回的 `Str` 不得越过源；需要长期持有时用
  `to_string()` 取 owning 副本。
  跨编码只走显式工厂：`U16String::from_utf8(Str)`、
  `U16String::from_utf16(U16Str)`、`String::from_utf16(U16Str)`、`to_utf8()`、`to_utf16()`；
  UTF-16 没有隐式字面量（`U16String x = "abc"` 硬错：`a UTF-16 string literal is not implicit`）。
- **方法**：UTF-8 用码点下标 + 字节 API：`len`（字节数）、`char_len`（码点数）、`byte_at(i)`（O(1)）、
  `codepoint_at(i)`（O(n)）、`get(i)`、`s[i]`、`char_at(i)`、`byte_slice(start,n)`、
  `byte_index_of(_from)`、`slice`、`as_str`、`to_string`、`to_char_str`，以及 v1-PH-2 S8c 起的
  零分配 stdout 数据出口 `print` / `println` 与格式出口 `printf`（§4.78；`String` 同名转发）。
  UTF-16 只用 JS 核心子集并统一
  snake_case：`len`（code unit 数）、`char_code_at`、`char_at`、`get` / `at` / `u[i]`、
  `code_point_at`、`index_of(_from)`、`last_index_of`、`includes`、`starts_with`、`ends_with`、
  `slice` / `substring`、`concat`、`replace` / `replace_all`、`to_upper_case` / `to_lower_case`、
  `trim` / `trim_start` / `trim_end`、`repeat`、`pad_start` / `pad_end`、`split`、`to_utf8`、
  `to_utf16`、`to_string`。`match` / `locale` / `normalize` 不在内建，走包 + shim。
- **不可变与下标**：`String` 不可变，`s[i] = ...`、`u[i] = ...` 硬错；`s[i]` 是只读单码点 `Str`
  视图（越界为空视图），`u[i]` 是只读单 code unit `U16Str` 视图。
- **视图逃逸 lint（SH-106，v0.88.2）**：沿用 §4.69 的 `slice escape` 结构，对两类 `Str` /
  `U16Str` 逃逸报 **warning**（`ct check` 按既有 strict 规则升为 error，与 E79-6 同级）：
  ① 返回局部 owning 句柄的视图（owner 在函数出口释放）；② 从临时接收者取视图并返回或绑定到
  局部（owner 在整条表达式结束时释放）。文案含 `borrowed 'Str' view escapes`，位置指向被返回 /
  绑定的表达式。不报的安全形态：immortal 字面量视图、owner 仍在作用域内、从参数 / 字段 /
  全局 / static 借用、owning 局部绑定 immortal 字面量。豁免：同一行写
  `/* ct: allow-escape */`。跨过程转手的形态仍归契约 + ASan（不承诺跨过程分析）。
- **C 边界**：`.data` 是只读原始视图，静态类型 `const char *`（UTF-8）/ `const uint16_t *`（U16），
  **不保证 NUL 结尾**；它只能下标（`s.data[i]`），不能作为值传出、不能传给任何被调方
  （`printf("%s", s.data)` 硬错：`'.data' is a read-only raw view without a NUL guarantee; index it
  byte by byte or use to_char_str(buf, cap) at the C boundary`）。`to_char_str(buf, cap)` 是唯一 C 边界出口：
  写入调用方缓冲的 NUL 结尾副本，cap 不足返回 -1；不分配、无需 `free`。`.ptr` 是实现字段，用户读写一律硬错。
- **复制 / retain**：显式协议 `copy()` / `retain()`（共享缓冲、`refs + 1`）与 `release()`
  （`refs - 1`，归零时释放）；`Vec` / `Map` 插入按容器元素 glue 自动 `retain`。含 owning 字段
  的按值聚合体可作元素（LANG-36，§4.52.1）：元素类型没有自己的 `retain` / `release` 对时，
  编译器按字段生成元素胶水；用户整结构拷贝 `b = a` 与 `N b = a` 仍是硬错 `E-LANG-001`，
  非局部整结构 `return`（形参 / 全局 / 字段 / 解引用 / 下标）同样硬错，条件 / 逗号右值
  （`c ? a : b`、`(a, b)`）按实际提供值的臂 / 末项判定；局部整结构 `return` 按 move。
  直接 `return` 构造 ADT 时，作为载荷存入的局部 owning 容器按 **move**（D-056，v1.4.1）：
  构造器不再 retain、返回值接管该容器；该容器在 `return` 后仍被使用属源码错误。
  D-013 §3 的自动半部自 v0.80.1（SH-102）起生效：按值传参在入口 `retain`、由被调方在所有
  出口 `release`；字段赋值与非局部 owning `return` `retain`；局部句柄 `return` 按 move；
  重新赋值先 `retain` 右值再 `release` 旧值；`*p = …` 与 `h->v = …` 等指针 / 指针字段目标
  同样按「保留旧值 → retain（或 move）新值 → 写入 → release 旧值」执行，自赋值先 retain
  右值；零值目标（`String.ptr == 0`、ADT 的 tag 0 / 零载荷）由类型的 release 吸收；作用域
  结束释放 owning 局部。局部绑定若是借用
  视图（`Vec.get` / `Map.get` 结果）则不 `retain` 也不 `release`；`refs = -1` 的 immortal
  字面量 / 空串在所有位置都跳过。
- **旧类型已删除（S5b）**：`lib/core/StrLegacy.h.ct` 与 `namespace std::str` 兼容单元已移除，
  `std::str::Str` 不再解析；仓内消费者已迁到 `String` / `Str` 新 API，外部消费者的 dry-run
  见 phase80 卡 §7。
- **边界**：`Box<String>` 已由 v0-PH-81 的 `Box<String>::of` 回填；`Map<Str,V>` 存储位置（借用类型不能作为容器键，用
  `Map<String,V>`）、跨仓外部工程迁移只做 dry-run。字段位置的 `String` 释放取决于宿主：
  宿主 `use Drop` 且无显式 `impl Drop` → 生成 `String` 字段胶水；`Vec`/`Map` 值字段按 LANG-27
  生成容器级联 `release`（元素走 `__ct_elem_release` 协议）；显式 impl 或非 `use Drop` 宿主由作者释放；
  全局位置无作用域出口，需显式 `release()`。
- **`Str` 存放位置（按实测）**：`Str` 不能作 struct 字段或 `Map` 键（硬错）；
  `Vec<Str>`、`Option<Str>`、ADT 负载、全局 `Str` 可编译，但存的是借用视图，
  owner 必须先于容器/值/全局的初始化源存活；字面量/immortal 来源安全。
  非 immortal 来源（局部或临时 owner）存入容器元素、ADT 负载、全局 / `static`
  自 v1.1 起报 **warning**（[LANG-22](../issues/lang/lang-22-nonimmortal-view-store-lint.md)）：
  `storing a non-immortal 'Str' view; the owner must outlive the container`；
  `ct check` 按既有 strict 规则升为 error，compile/build 继续输出 warning 且不改变
  可编译性。安全形态不报：immortal 字面量、owner 为参数 / 字段 / 全局 / static /
  `self`、owning `String`。不改硬错边界。
- **异步 / ISR / DMA 边界（非语言保证）**：编译器不追踪 `Str`/切片/句柄在回调、ISR 或 DMA
  提交后的生命周期；这些由 C Shim 契约（DOC-91）约束——提交后 buffer 归谁、完成后何时归还、
  ISR 可调用集与回调上下文。v1 冻结期不新增 `isr_safe` / `no_alloc` 关键字；
  违约由 ASan / 真板证据兜底，不由类型系统证明。

## 4.71 `Box<T>` / `new`：单对象句柄（Phase 81，仅 ct-ast）

> 命名空间：`Box` 属于内置层 `core`，规范拼写是 `core::Box`；根拼写 `Box` 在一个
> MINOR 的兼容窗内仍可用（§4.51.1）。`box<T>` 是 v1.0 的弃用别名：仍可解析、每次使用打印
> `warning: 'box<T>' is deprecated; write 'Box<T>'`，v1.1 删除（§1.2 弃用窗口表）。

- **M2 拼写别名**：`Rc<T>`（含 `core::Rc<T>`）在 1.x 是 `Box<T>` 的编译期拼写别名：
  同布局、同 C 符号、同 ABI、同显式 retain 协议，生成物不出现 `Rc_` 符号；用户同单元声明的
  `struct Rc<T>` 仍可遮蔽它。2.0 才把 `Rc<T>` 转正并把 `Box<T>` 硬切为 `Rc<T>`。
- **1.x 的 `Arc<T>` / `Weak<T>`**：在 2.0 才实现；1.x 写这两种类型报 `E-LANG-005`
  （`'Arc<T>' / 'Weak<T>' is not available in Ct 1.x; it lands in 2.0`）。
- **类型**：`Box<T>` 是单元素 owning 句柄，布局 `{ struct BoxHdr *h; T *ptr; }`
  （LP64 16 字节）；8 字节头 `struct BoxHdr { int refs; int aux; }` 在 payload 前，
  偏移 `header_size(T) = round_up(8, _Alignof(T))`。`refs` 从 1 起；Box 不使用
  `refs = -1` immortal（那是 `String` 字面量 / 空串专用）。refcount 非原子、非线程安全。
- **构造**：`new T { ... }` 是 move 构造，`T` 只能是**具名、非泛型 struct**；花括号与
  `T x = { ... }` 共享解析（位置式、指定式 `.f = e`、嵌套）。`Box<T>::of(v)` 是复制构造：
  payload 的 owning 叶各自 `retain`，`String` 参数在调用侧按值 retain、被调方出口 release，
  因此 `Box<String>` 由 `Box<String>::of(s)` 得到。`new String` / `new Str` / 标量 / 指针 /
  数组 / 容器 / 其他内建句柄一律硬错；`new` 不能出现在文件作用域或 `static` 局部的初始化器
  （运行时分配，直接报错）。
- **上下文关键字**：`new` 只在后接类型名（或错误形态 `new {`）时才是构造；`int new;`、
  `r.new`、形参 `new`、`new = ...`、`new + 1` 继续是标识符。
- **解引用**：`b.f` / `b.f = ...` 自动改写为 `b.ptr->f`（`Box<T> *p` 时为 `p->ptr->f`）；
  `.h` / `.ptr` 是实现字段，用户读写硬错。
- **生命周期**：`retain()` 共享并 `refs + 1`，`release()` 归零时按静态类型释放 payload：
  `String` / `U16String` 字段走其 Drop，容器 / 嵌套 Box 字段走 `release`，普通 struct 递归
  其 owning 字段；`use Drop` 宿主 struct 的字段 glue 调 Box Drop。采用 `Vec` 的显式协议：
  按值传参、字段赋值、容器插入不会自动 retain；容器元素 glue 会 retain。按值声明的局部
  `Box<T>` 句柄在作用域出口自动 `release()`（LANG-44）；转手给字段/全局、按值传参、取地址时
  编译器保守地不再注入出口释放，由接收方负责 `release()`。
- **借用视图 / 失效**：`b.at()` 返回 `T *` 借用视图，不 retain；`release()` 使该视图失效
  （与 `Vec.at` 的失效契约同构）。失效后的读取由 ASan 抓，不做运行期检查。
- **边界**：`Box<Str>` / `Box<U16Str>` / `Box<T[]>` 硬错；`struct Bad { Str tag; }` 在声明层
  硬错（借用字段会活过其底层数据）。引用环是作者责任：`retain()` 成环后释放句柄仍保留
  `refs >= 1`；v0.82.0 起对 `Box<X>` 字段的直接环做**编译期告警**（§4.72），运行期仍不做
  环检测/回收；`--debug-leaks`（若将来实现）只报未配对 alloc/release 计数，不叫环检测。
  `ct build` 跨单元 `Box<T>` 在 v0.81.0 不支持（实例/助手写在命名它的单元里，导出签名只有
  前向声明）；单文件 compile 模式与单单元 build 可用。
- **C 边界 / ABI**：`Box<T>` 是编译器生成的 nominal 句柄，不是 C ABI 导出类型；C 侧只用
  `T *` / 普通 struct / `void *`。句柄 16 字节、头 8 字节是 golden 断言，不是跨编译器 ABI
  承诺。
- **命名保留**：`Box` 是内建模板名。compile 模式的源文件若自己声明 `struct Box`（含泛型
  模板，v0-PH-29/33/36 的历史夹具用法），内建层不加载、用户声明优先；build 模式对入口输入
  同样处理，来自导入单元的同名声明仍按重复定义报错。新代码不应再声明同名类型。

## 4.72 泄漏防护：`leaks` 与直接环检测（Phase 82，仅 ct-ast）

`Box<T>` 的引用环是作者责任（§4.71）；本节把**直接环**从无声事故变成可见风险，不引入 GC /
weak / 跨过程分析（D-012）。

- **配置**：`ct.pkg` 新增窄键 `leaks = warn|error`，缺省 `warn`。`error` 把现有的
  `potential leak` 诊断与本节的直接环告警升为 **error**，并让 `ct build` / `ct compile`
  在写任何产物之前失败；`ct check` 仍按既有策略把所有 finding 当 error。键从输入所属包读取：
  `ct build` 取 `-I` 根的 manifest（无则入口单元目录），`ct compile` / `ct check` 取单元
  自身目录（这两种模式忽略 `-I`）。缺键、未知值与旧包一律 `warn`，存量包行为不变。`leaks`
  与 `c-boundary = strict`（§4.66）互不影响，也不改 `--debug-leaks` 的计数契约（D-011 J-4c）。
- **检测范围**：只展开 struct 的 **`Box<X>` 字段**（相邻边计 1），限深 **3 条边**：自环
  `A -> A`、`A -> B -> A`、`A -> B -> C -> A` 命中；同一环只报一次（重复的载荷字段算一条边）。
  4 条边以上的环、经 `Vec<Box<T>>` / 泛型参数 / 接口字段 / typedef 别名的间接环、泛型 struct
  与其实例、跨过程转手**不在检测范围**——不报不代表没有泄漏（R82-2）。
- **文案**：`file:line: warning: potential reference cycle: A -> B -> A; instances may leak
  unless the cycle is broken by hand`。写「可能泄漏，除非手工破环」，不写「会泄漏」；位置指向
  环里行号最小的那个 struct 声明。
- **豁免**：`/* ct: allow-cycle */` 必须与 `struct` 声明**同一行**；标记在环的任一参与者上即
  抑制该环。`ct check` 仍以 `note: reference cycle suppressed by 'ct: allow-cycle': …` 报出
  被抑制点（审计用），`ct compile` / `ct build` 静默。标记在上一行或字段行不生效；注释被
  refactor 删掉后告警重新出现是可接受代价。
- **树模式**：标准的父子结构见 [patterns §5](patterns.md#5-父子结构树)。
- **非目标**：运行期环检测/回收、`weak` 引用、句柄运行期泄漏分析；`--debug-leaks` 仍只报
  未配对 alloc/release 计数，不叫环检测。

## 4.73 最小 ADT 与 `match`（Phase 84，仅 ct-ast）

最小名义和类型，为 ct-ast 重写提供穷尽判别（D3 / LANG-21）。本轮只做名义和类型、
构造器负载、穷尽 `match` 与变量绑定；泛型 ADT 自 `v1-PH-2` S6 起支持（见「S6 泛型
ADT」）；or / 守卫自 `v1-PH-2` S5 起补齐（见「S5 模式扩展」）。表达式形式的 `match` 由 LANG-29 S4 / B5 补齐（见下），语句形式与其拼写
不变。字面量、嵌套与结构体模式自 `v1-PH-2` S4 起补齐，口径见「S4 模式扩展」小节与
[adt-patterns](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md)。

### 语法（冻结）

```ct
enum Shape {
    Circle(int r),
    Rect(int w, int h),
    Empty(),
}

int area(Shape s)
{
    match (s) {
        Shape.Circle(r) => { return 3 * r * r; }
        Shape.Rect(w, h) => { return w * h; }
        Shape.Empty() => { return 0; }
    }
}
```

- **判据（D84-1）**：`enum` 的**任一**成员带括号负载即为 ADT；所有成员都不带负载时
  保持现行 C `enum` 语义（成员是文件作用域整型常量、产物是 `enum Tag { … }`）。
  两种形态不能混用：有负载后，无负载成员或显式 `= <常量>` 都是硬错。
- **typedef 形态**：`typedef enum Tag { … } Alias;` 保留——tag 和别名都命名同一个
  和类型，产物是 `typedef struct Tag { … } Alias;`；`pub` 时布局随头发布。
- **负载字段名（必写）**：带负载变体写作 `Name(type field, …)`；只写类型（`Bool(bool)`）
  解析器报 `expected a payload field name`。字段名用于声明与构造；`match` 绑定按位置。
- **构造（D84-3）**：`Type.Variant(args)`。裸变体名（`Circle(1)`）不引入，避免与 C 枚举
  常量/宏冲突；零负载变体写作 `Type.Unit()`（括号必须有）。实参数量与负载字段数不符、
  或类型与字段不符（可判定的冲突）都是**硬错**（E84-2）。
- **语句 `match`**：每个分支是 `Type.Variant(bindings) => { … }`；绑定是**裸名**，
  类型取自负载字段，payload 按值绑定（owning 负载按 retain 副本进绑定，见下）。分支体
  必须有花括号，无 fallthrough。
- **表达式 `match`（LANG-29 S4 / B5）**：同一头 `match (subject) { … }` 是值。臂写作
  `Pattern => expr` 或 `Pattern => { …; yield expr; }`：
  - `yield <expr>;` 是臂的**唯一正常出口**；块臂必须恰好一个 `yield`，且它必须是块内
    最后一条语句（`yield` 之后还有语句是硬错）。臂以 `return` / `break` / `continue`
    结尾时按**发散**处理，不需要 `yield`；
  - 所有产值的臂必须给出**同一类型**（比较前去掉 aggregate tag 与空白）；不一致是硬错；
  - `yield` 是**上下文关键字**：只在表达式 `match` 的臂块里生效；臂外写 `yield` 报
    `'yield' is only allowed as the last statement of an expression-match arm`，
    `yield` 仍可作普通标识符；
  - 无块尾隐式取值（`{ … }` 的最后一条表达式不会自动成为值）；主语仍只求值一次，穷尽
    与 `_` 末位规则与语句形式相同；
  - 句法：`=> expr` 臂以 `,` 分隔；花括号臂在自己的 `}` 处结束，逗号可省略，也可以写。
  接受形如 `return match (n) { N.Leaf(v) => v, N.Nil() => 0 };` 的写法。
- **穷尽（E84-3）**：必须覆盖全部变体，或显式写一个 `_ => { … }`；缺分支、重复分支、
  未知变体、跨 ADT 的变体、绑定数与负载不符、绑定重名都编译错并给位置。`_` 必须写在
  最后一支，且只能有一个。
- **上下文关键字**：`match` 仍是普通标识符；只有 `match (...) {` 是语句，`match(x);`、
  `int match(int)`、`n.match(...)` 行为不变。
- **`ct check --types` lint（R84-2）**：全部变体已覆盖且仍写 `_` 时给出
  `match covers every variant of '<T>'; the wildcard arm is unnecessary`（opt-in，普通
  `ct check` 不报）。

### S4 模式扩展（`v1-PH-2` S4，仅语句 `match` 扩主语）

在既有变体模式之上增加三种模式；or / 守卫见下一小节「S5 模式扩展」。完整设计见
[adt-patterns](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md)。

```
pattern      := '_' | binder | INT | CHAR
              | type '.' variant '(' pattern (',' pattern)* ')'
              | type '{' field-pattern (',' field-pattern)* ','? '}'
              | type '{' '..' '}'
field-pattern := IDENT ':' pattern | IDENT | '..'
```

- **字面量模式**：整数字面量与字符字面量，按值比较；只接受整数族位置
  （`int` / `char` / `bool` / `short` / `long` / 定宽整数等）。`bool` 用 `0` / `1`。
  字符串字面量模式不支持（现有类型面没有字符串相等），遇到即报
  `string literal patterns are not supported (S4: int/char/bool only)`。
- **嵌套模式**：变体负载位置与结构体字段位置都可以再写任意模式，包括嵌套变体模式
  （`Some(Node.Leaf(v))`）与嵌套结构体模式（`Some(Point { x: 0 })`）。负载字段类型为
  指针时只能写 `_` 或绑定整个值。
- **结构体模式**：`Point { x: 0, y }`；`y` 是字段同名的简写绑定，`x: 0` 是显式子模式。
  `..` 表示余下字段，必须最后且只能一次；不写 `..` 又没列全字段是硬错。未知字段、
  重复字段、字段类型不符都是硬错。
- **主语**：语句 `match` 的主语可以是 ADT、结构体或整数族值。ADT 主语仍只接受
  `T.V(…)`、`_`、绑定；结构体主语接受 `T { … }`、`_`、绑定；整数族主语接受字面量、
  `_`、绑定。其它类型报
  `match needs an ADT, struct, or integer-like value, but '<T>' is not supported`。
  表达式 `match` 的主语**仍限 ADT**（非 ADT 主语不引入，避免把 `match` 变成通用
  `switch` 表达式）。
- **绑定与顺序**：arm 自上而下第一个命中即执行；绑定是该位置值的副本，同一 arm 内绑定名
  不得重复（`duplicate binding '<name>' in a match arm`）。
- **穷尽（保守判定）**：只有**不可反驳**的根模式才计入覆盖——`_`、绑定、所有子模式都
  不可反驳的变体模式、带 `..` 或列全字段且子模式都不可反驳的结构体模式。`Some(0)` 这类
  可反驳 arm 不覆盖 `Some(1)`；ADT 主语仍需每个变体各有一个不可反驳 arm 或有根 `_` /
  根绑定兜底；结构体与整数族主语必须有根 `_` / 根绑定（除非结构体模式本身不可反驳）。
  `_` 与根绑定都是“捕获全部”，必须写在最后一个 arm；`_` 只能一个。
- **重复**：同一变体的两个不可反驳根仍是
  `duplicate match arm for variant 'T.V'`；逐字相同的完整模式报
  `duplicate match arm pattern '<sig>'`。
- **诊断位置**：所有模式错误都在模式起始 token 处给出 `file:line:col: error:`；文本清单
  见 [adt-patterns](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md) §5。
- **发射**：顶层变体 tag 仍由 if/else 链判定；嵌套变体追加 `<path>.tag == k`，字面量与
  结构体字段追加 `<path> == value`。非 ADT 主语的语句 `match` 声明
  `%s __ct_matchN`（主语 C 类型，指针加 `*`），条件来自模式；最后一个 arm 是 `else`。
  绑定初始化仍是 `__ct_matchN` + 访问路径；表达式 `match` 的 `__ct_mresN` 形态不变。

### S5 模式扩展（or 与守卫）

在 S4 三种模式之上增加 **or 模式** `A | B` 与 **守卫** `pattern if expr`；口径见
[adt-patterns §9](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md)。

```
pattern      := pattern-atom ('|' pattern-atom)*
pattern-atom := '_' | binder | INT | CHAR
              | type '.' variant '(' pattern (',' pattern)* ')'
              | type '{' field-pattern (',' field-pattern)* ','? '}'
              | type '{' '..' '}'
arm          := pattern ('if' expr)? '=>' block | pattern ('if' expr)? '=>' expr
```

- **or 模式**：`|` 可出现在任何模式位置（含变体负载与结构体字段，
  `Some(A.X(n) | A.Y(n))`）。运行期条件是各分支的 OR；一个分支的测试按 AND。
- **or 的绑定一致性**：同一 arm 的所有分支必须绑定**同名集合**，且每个名字的类型相同；
  否则硬错：`or-pattern alternatives bind different names ('<n>' is missing)` /
  `or-pattern alternatives bind '<n>' as different types ('<T1>' and '<T2>')`。
  同名绑定可以来自不同负载（`Circle(r) | Square(r)`）：整数族按分支条件选择访问器；
  owning / 结构体 / 指针类型在不同路径时硬错
  `an or-pattern cannot bind '<n>' of type '<T>' at different offsets (S5: integer payloads only)`。
- **守卫**：`pattern if guard => …`。守卫在模式测试成功之后、arm 体之前求值；
  模式绑定在守卫里可见。守卫为假时**落到下一支**，不是整个 `if/else` 的 else。
  守卫是普通表达式（与 `if` 条件同语法），不引入 `true`/`false` 关键字。
- **穷尽（S5 扩展）**：or 模式按**分支**计数——每个分支的不可反驳变体根分别覆盖
  对应变体。**带守卫的 arm 不计入穷尽**：它不覆盖变体、也不构成 catch-all，因此
  每个仍缺的变体必须有**无守卫** arm 覆盖，非 ADT 主语仍必须有**无守卫**的
  `_` / 根绑定兜底。缺分支时若只有守卫 arm 提过该变体，诊断带
  `a guarded arm does not count as coverage`。`_` 末位与 `_` 唯一规则不变；
  带守卫的 arm 之间允许逐字相同的模式，也不参与完整模式重复比较。
- **嵌套仍保守**：嵌套变体/结构体/字面量子模式（含 `Some(X(n) | Y(n))`）即使覆盖内部
  全部变体，也不把根变成不可反驳；仍要 `_` 或根兜底（S4 口径的延续）。
- **诊断位置**：模式错误在 arm 的模式起始 token；漏分支在 `match` 关键字。
- **S5 边界（诚实登记）**：守卫里不能用 `?`；嵌套穷尽保守；跨变体非整数绑定不做；
  字符串字面量 / 指针负载模式仍不做；or / 守卫的 LIR 打印回退到 AST body seam
  （整函数回退，`--ir=on` 与 AST 路径逐字节一致）。语句 `match` 的守卫形状用
  `__ct_matchedN` 标志而不是 `else`，因此若穷尽 match 是函数最后一条语句且所有
  arm 都 `return`，需在 match 之后补一条 `return` 来满足 C 的 `-Wreturn-type`
  （表达式 `match` 不受影响）。

### S6 泛型 ADT（`v1-PH-2` S6）

`enum` 的 tag 可以带类型参数；声明、实例化、构造与模式都走同一条具体 ADT 路径，
下游（穷尽、`match` 发射、布局）不引入第二套判别。

```
enum Opt<T> {
    Some(T v),
    None(),
}
enum Res<T, E> {
    Ok(T v),
    Err(E e),
}

Opt<int> a = Opt<int>.Some(7);
Opt<char *> b = Opt<char *>.None();
Res<int, char *> r = Res<int, char *>.Err("bad");
```

- **声明**：`enum Name<T[, U]> { … }`，参数可带一个 trait bound（规则同泛型 struct）；
  任一成员带括号负载即为 ADT，否则仍是 C enum —— 泛型 C enum 保持 L34-3 的硬错
  `generic enums are not supported`。
- **实例化**：`Name<int>` 在类型位实例化，每个 `(模板, 类型实参)` 只有一份实例行；
  同一实参重复书写不重复布局。类型实参的合法性与泛型 struct 相同（`void` / 切片 /
  未知元数被拒）。
- **构造**：`Name<int>.Variant(args)`。在 `impl<T> Name<T>` 体内可写
  `Name<T>.Variant(args)`；实参类型按替换后的负载字段检查。
- **模式**：`Name.Variant(pat)` 从主语类型推断实例（`match (a)` 中 `a: Opt<int>`）；
  也可显式写 `Name<int>.Variant(pat)`。变体序号、绑定顺序与模板声明一致。
- **布局**：实例的 C 标签是编码名（`Opt_int`、`Res_int_char_p`），布局仍是
  `int tag; union { … } u;` 加四条 `_Static_assert`；嵌套实例（`Opt<Opt<int>>`）的
  内层布局先于外层写出。`impl<T> Name<T>` 的固有方法/下标与非泛型 ADT 相同。
- **递归**：按值自引用或互引用（`Cons(T v, List<T> next)`）是布局硬错
  `ADT '…' is recursive by value; store a pointer or a container instead`；指针或容器
  可以递归。
- **容器互操作**：`Box<Opt<int>>`、`Vec<Opt<int>>` 直接可用；元素的 retain/release
  按具体实例的负载判定。
- **上限**：ADT 表、模板表、实例表都倍增到 `CAP_LIMIT`（65536），旧 64/128 初始容量
  不再是硬错。
- **遮蔽内置 `Option` / `Result`（`v1-PH-2` S6b）**：一个 unit 自己声明
  `enum Option<T>` / `enum Result<T, E>` 时，该 unit 内所有 `Option` / `Result`
  拼写（类型、构造器、模式、`impl<T>` 方法）都解析到用户的泛型 ADT，内置的泛型
  struct 在该 unit 内被遮蔽；未声明的 unit 继续用内置 `has` / `value` / `ok` / `err`
  布局与 `{1, v}` / `{1, v, err}` 初始化，语义与字节级输出不变。跨单元时，声明为
  `pub` 的模板经 import 进入消费者（导入名优先于内置），未导入的 unit 仍用内置。
  `?` 仍只接受内置 `Result`；对用户的 `Result` 值写 `?` 报 `'?' needs a Result operand`。
  其余内置泛型名（`Vec` / `Map` / `MapEntry` / `Box` 等）不可遮蔽。
- **C 标签去歧义（ABI 边界）**：内置实例保持 `Option_int` / `Result_int_char_p`；
  被遮蔽模板的实例改用编译器生成的 `ct_adt_<模板 C 标签>_<实参>`，例如
  `ct_adt_Option_int`、`ct_adt_Result_int_char_p`；命名空间模板保留其 mangled 前缀
  （`ct_adt_app_Option_int`）。两套布局同名实参可以在同一程序里并存（一个 unit 用
  内置、另一个用用户 ADT），C 侧无重定义。用户 ADT 的 `enum Option<T>` 自身标签仍是
  源码名（`Option`），实例标签才是编码名；`?` 的判别、`Box`/`Vec` 胶水的 owning 判定
  按实例模板是内置还是用户 ADT 区分，不靠名字前缀。
- **边界（诚实登记）**：内置 `Option` / `Result` 是泛型 **struct**，用户 ADT 与其
  布局不同（tag + union vs `has`/`value`），二者不互相赋值、不互相 `match`；泛型
  typedef ADT 与非泛型一样只支持具体别名。

### LANG-79 Wave 0 工效（E1/E2/E3/A1/A3/A5）

- **E1 内建 `Option` / `Result` 虚拟 ADT 桥**：保留既有 `struct Option<T>` /
  `Result<T, E>` 布局与 `?` 降级，不引入新 ABI；`match` 把它们视为双变体
  ADT：`Option.Some(v)` / `Option.None()`（判别 `.has`，载荷 `.value`），
  `Result.Ok(v)` / `Result.Err(e)`（判别 `.ok`，载荷 `.value` / `.err`）。
  语句与表达式 `match` 均支持，穷尽性要求两臂或 `_`；单元若声明用户
  `enum Option<T>` / `Result<T, E>`，遮蔽规则（S6b）优先。
- **E2 switch 发射**：无 guard、各臂只测顶层 `.tag` 或标量整数/字符字面量
  （含 `or` 模式）、且臂内没有 `break` / `continue` 的 `match` 发射
  `switch (_ct_matchN.tag)`（指针主语用 `->_`）；穷尽 ADT 的尾缺省为
  `default: { extern void abort(void); abort(); }`；非 switchable 路径不再
  发射冗余 `if (1 && (...))`。
- **E3 简写与主语**：模式可写前导点 `.Variant(...)`；零负载变体可省略
  `()`（`.Unit`）；`match (ar->node(i)->kind)` 这类方法调用 / 解引用链可直接
  推断主语静态类型；方法体内复合字面量与初始化器中的 `self` 改写到 `_self`。
- **A1 `T::from_tag(int)`**：返回 `T` 值（亦可写 `T.from_tag(int)`），越界
  tag 运行时 trap（stderr 点名类型与值并 `abort()`）；`ct check --types`
  对手写 `(T){ .tag = ... }` 视图报 `hand-written ADT view`。
- **A3 表达式 match 臂类型统一**：整数字面量臂沿用已确立的整数类型；
  ternary 分支与整数字面量可统一推断。
- **A5 `match-wildcard-over-kind` lint**：`ct check --types` 对 ≥8 变体 ADT
  上的 `_` 臂告警，`/* ct: wildcard-ok <reason> */`（本行或上一行）豁免；
  普通 `ct check` 不告警。
- **E3c 挂起**：臂内早退（labeled break vs match 表达式化）不在本波实施，
  不重载裸 `break`。

### 布局与 ABI（冻结）

```c
struct Shape {
    int tag;
    union {
        struct { int r; } Circle;
        struct { int w; int h; } Rect;
    } u;
};
```

- **标签**：`int tag` 在偏移 0，值为变体在声明中的序号（`0..n-1`）；无变体常量名进入
  用户命名空间。
- **负载 union**：每个**有负载**的变体对应一个匿名 struct 成员；零负载变体不占 union
  成员（只有 tag）。C 的规则给出 union 的最大成员对齐与 struct 的最大成员对齐，因此
  `tag`/union 的顺序与对齐是确定的，不引入 padding 逻辑。
- **`_Static_assert`**：编译器在定义所在产物写四条断言——tag 在 0、payload union 在 tag
  之后、tag 结束于 union 之前、`sizeof` 至少容下 union；`pub` ADT 的断言随布局一起进
  `.h`（E84-5）。断言用 `offsetof`，需要 `<stddef.h>`，由产物在需要时补 include。
- **不引入 vtable**：ADT 是值类型，不是 trait 接口；没有 vptr、没有 vtable、没有分配。
- **构造的 C 形态**：复合字面量，例如
  `((struct Shape){ .tag = 0, .u = { .Circle = { .r = (expr) } } })`；零负载变体为
  `((struct Shape){ .tag = 2 })`。不生成辅助函数（避免未使用 static 告警）。
- **`match` 的 C 形态**：主语求值一次存进 `__ct_matchN` 临时量，分支发射为
  `if (…tag == k) … else if … else …`（最后一支是 `else`，穷尽已由解析期证明）。不用 C
  `switch`：分支里的 `break` 必须仍表示**外层循环**的 break，且 if/else 链天然无
  fallthrough（E84-4）。表达式形式整体是一个 GNU statement expression：
  `({ struct T __ct_matchN = (subject); R __ct_mresN = (R){0}; …; __ct_mresN; })`，
  每个产值臂把 `yield` 表达式赋给 `__ct_mresN`；`R` 是解析期统一的臂类型。
- **绑定语义**：arm 绑定是该臂块内的普通局部量，初值取自 `__ct_matchN.u.<Variant>.<field>`；
  绑定是**副本**（值语义），修改绑定不改变被 match 的值。owning 负载（`String` / 容器 /
  `Box` / 嵌套 ADT）按 **retain 副本**绑定：绑定持有自己的一份引用，臂块结束时释放；
  ADT 值按 retain/release **浅共享**——构造、拷贝、按值实参与 `return` 各取一份引用，
  作用域出口与最后一个值释放（LANG-29 S2 / B3）。
  绑定是**拥有副本**，不得手动 `release()`/`drop()`：那会把绑定自己的引用提前交还，
  之后再使用该绑定属未定义；编译器按转手处理、不会在臂尾重复释放。要借用请用显式视图
  或后续 ADR，不要依赖 arm 绑定（LANG-56）。
- **主语**：ADT 值或 `ADT *` 指针都接受；指针主语用 `->` 读 tag/payload。`match (*p)` 与以
  解引用为根的字段链（`(*p).f`、`p->f.g`）按解引用后的静态类型参与匹配；类型可推断即接受。
  若主语表达式的静态类型仍不可推断（例如条件表达式 `c ? a : b`），报固定诊断
  `E-TYPE-004`（`cannot determine the type of the match subject`），先把主语赋给中间值再
  `match`：`T v = c ? a : b; match (v) { … }`。

### 实现上限与边界

- **计数按需增长（S1a-0 C3）**：ADT 表、单 ADT 的变体表、单个变体的负载字段表
  都从初始容量（64 / 96 / 8）倍增，形式上限 **`CAP_LIMIT` = 65536**（只作 OOM 保护，不是语言语义上限）。
  旧 64 ADT / 96 变体 / 8 负载的数字不再作为承诺或硬错；真实程序不应触到形式上限。
  负载字段不能是数组或 `void`（错误带位置）。
- ADT 必须**先声明后使用**（与 struct 一致）：`match`/构造时 tag 必须已在类型表中。
- 跨单元：`pub` ADT 经 `.h.ct` 的生成头发布布局，消费者可构造/匹配；变体表在 build 内
  全局登记，故同一 ADT 只读一次。`--emit-model` 的 `enums` 列表本轮不含 ADT。
- **payload 生命周期（LANG-29 S2 / B3 起）**：ADT 的 owning payload 由编译器生成的
  `<T>_retain` / `<T>_release` 持有与释放；裸 `Str` 不能作 payload（存 `String`，取视图用
  `as_str()`），声明处即硬错。
- **简化（诚实登记）**：ADT 不能带显式枚举值；泛型 ADT 自 S6 起支持（见上）；字符串字面量模式不支持；
  模式不穿透指针负载；非 ADT 主语只在语句 `match` 开放。or / 守卫自 S5 起支持，
  S5 自身的三条边界见「S5 模式扩展」末尾。
  `offsetof(<ADT>, tag)` 在源码层不接受（布局断言由编译器产物负责）。
  表达式 `match` 的当前切面另有三条边界（LANG-29 S4 / B5）：臂块内不允许 `defer` /
  `own`（`yield` 必须在清理之前求值），`yield` 不能出现在臂块里嵌套的内部块中，
  且不实现块尾隐式取值。

### 冻结清单登记（v0-PH-84 范围）

| 项 | 冻结内容 | 改动授权 |
| --- | --- | --- |
| `enum` 两形态判据 | 有负载 = ADT，无负载 = C enum；不得混用 | 语言变更提案 + 新 phase |
| 构造与 `match` 拼写 | `Type.Variant(args)`、`Type.Variant(bindings) => { … }`、`_` 末位 | 同上 |
| 穷尽判据 | 全部变体或显式 `_`；漏/重/未知均硬错 | 同上 |
| 布局 | `int tag` 在 0，payload union 紧随，C 对齐规则 | ABI 变更提案（R84-3 不承诺跨版本 ABI） |
| 静态断言 | 四条 `_Static_assert` 随 `pub` 布局进 `.h` | 同上 |
| 诊断文本 | §4.73 与 `test/ast/p84_*` 钉住的文案与位置 | 同 T-7/门禁变更流程 |
| `ct check --types` lint | “可穷尽却用 `_`” 的文案与 opt-in 属性 | 同上 |

> 本表是 v0-PH-84 自己的冻结面；v1.0 的**全局**稳定子集清单仍归 DOC-79（REQ），本阶段不代写。

### C enum 不变（E84-1 / E84-8）

无负载 `enum` 的语法、成员常量、`enum Tag` / `typedef enum … Alias` 形态、`case` 取值、
生成产物（`enum Tag { … }`）与既有行为全部不变；ADT 只走 payload 分支。既有
`test/ast/30_enum`、`examples/c-superset/s04_enum`、`examples/c-superset/s01_switch`
的产物与运行输出在 v0-PH-84 前后一致（版本 banner 除外）。


## 11 文档与实现一致性（缺口登记，2026-11-15）

**现状（2026-11-28 修订）**：`check-docs` 已从“只校验相对链接”扩到 19 条不变量——相对链接与
`#fragment` 锚点、版本串、硬门禁数量、phase 状态、design 窗口、spec 目录、行号锚点 ratchet、
`stable-subset` 结构、能力→spec 节号、诊断码 registry、README 片段来源等都在内；`check-ast` /
`check-goldens` 校验编译器产物与诊断。**仍不会编译本文的代码块，也不会比对本文的断言**，
因此本次审计发现的 P0/P1（§2 字符串截断、§6.2 右值装箱、§4.51 容器下标、§4.63 指针基类型）
仍可能在门禁全绿时存在。

**已登记给 harness 的缺口**（不在本仓自行加门禁）：

1. 加一项「spec contract」作业：抽取本文标了 `c` 的可运行代码块，按节编译 / 运行并对关键输出做断言；
   失败即视为文档漂移或实现回归。
2. 对高频断言（下标糖、接口装箱、Drop、`?.`、`into`）各保留一条最小探针，与 `check-ast` 同跑。
3. 本文页首只写「ct-ast，以 `ct -v` 为准」，**不钉死版本号**（DOC-63 口径）；复核历史写在依据里，
   不写进页首。`check-docs` 的版本钉死规则会拦「页首钉版本号」，但**页首版本与 `ct -v`
   的一致性仍无门禁**（DOC-72 B3-1 待落地），行为断言仍无门禁。

在上述作业落地前，本文的「已知缺陷」段落就是外部使用者的规避依据；发现新偏差时先改本文并登记，
不要直接改 `selfhost/` 或门禁实现（边界见负责人 2026-11-15 的决定）。

## 4.74 解析器/检查器的判别式切片（v0-PH-87，实现内部）

> 本节描述的**不是**用户可见语法，而是 ct-ast 自身实现的组织约束；语言语义不变。

ct-ast 的节点池是扁平 `struct Node { int kind; … }`，`kind` 是手编号的 `int`
（`N_*` 宏，跨单元各写一份）。v0-PH-87 把解析器与检查器的 kind 判別改成**单一判别 +
按 kind 切片**：

- `Expr::static_ctype`（静态 C 类型）：14 个 kind → 13 个 `ctype_*` 函数；
- `TypeCheck::expr_type`（检查器的类型推断）：20 个 kind → 15 个 `tc_expr_*` 函数；
- 判别式只读一次 `nodes[n].kind`，不再在每个分支重复读；分支体逐字保留在切片函数里。

**为什么不是 `match`（诚实登记）。** `match`（§4.73）只接受 ADT 值；`kind` 是
`int`，要把它变成 ADT 主语就得改整棵节点树，属 v0-PH-88（发射器 + 自举）范围。
v0-PH-87 当时还有一条引导链前置（ct-ast 源码由已退役的 L2 引导编译），
原始输出与处置见附录 A.4；seed cutover 后引导链以 `bootstrap/ct-ast` 为准。
因此本版只落地可验证的切片，`switch → match` 的字面拼写移交 v0-PH-88；
切片与变体 1:1，届时是机械替换。

**等价判据（D-017 A1）。** v0-PH-87 收口时测试语料 66 个文件逐字节不变、345 条诊断
exit+stderr 逐字不变；现行语料清单与数量见 `test/probes/p85_corpus_sha.tsv`（85 个），
诊断码见 [diagnostics/codes.md](diagnostics/codes.md)（47 个）。自举不动点（ct-ast 与
自编译 ct-ast2 的 `--emit-c` 目录 `diff -r` 为空）通过；编译器自身产物允许差异。

**漏分支的保证。** 探针 `p87_parser` / `p87_checker` 核对切片清单，并自测
“删掉一条切片 → 探针必须变红”；语言级负例
`test/ast/p87_checker/missing_arm.ct` 钉住
`error: match does not cover variant 'Shape.Rect'`。

## 4.75 发射器的判别式切片与自举不动点轮数（v0-PH-88，实现内部）

> 本节与 §4.74 同类：描述 ct-ast 自身的组织约束与门禁，**不是**用户可见语法；
> 发射格式、命名契约与 ABI 均不变。

v0-PH-88 把发射器的五个 kind 判别函数改成与 §4.74 同形的**单一判别 + 按 kind 切片**：

| 判别函数 | 切片前 | 切片后 | 切片数 |
| --- | --- | --- | --- |
| `emit_node`（语句） | 980 行 | 40 行 | 26 |
| `emit_expr`（表达式） | 1162 行 | 41 行 | 34 |
| `emit_type_decl`（顶层声明） | 199 行 | 13 行 | 6 |
| `emit_inline`（语句形表达式） | 154 行 | 15 行 | 8 |
| `emit_field`（字段） | 46 行 | 9 行 | 2 |

切片函数是文件级 `static`（`em_node_*` / `em_expr_*` / `em_decl_*` /
`em_inline_*` / `em_field_*`），不是 trait 方法：`EmitOps` 的方法数已接近
`MAX_METHODS`（64），而顶层函数预算 `MAX_FUNCS`（512）仍有余量（425 → 501，余 11）。
判别式 `self->arena->nodes[n].kind` 只读一次，值以 `nk` 传入切片；切片体内
不得再读同一结点的 `kind`。`p88_emit` 核对 76 条切片清单、自测“删一条判别 →
探针变红”，并保持语料逐字节一致（D-017 A1 第 1 层；v0-PH-88 时为 66 个，
现行清单见 `test/probes/p85_corpus_sha.tsv`）。

**一个例外形状。** `emit_node` 的 `N_DECL` 前处理在未处理时原本会落回后面的
“表达式语句”分支（`N_DECL` 也在该分支的条件里）。该切片用三态返回：`2` 表示
“继续判别”，`0`/`-1` 原样透传；除此之外所有切片都是单一 kind 的完整分支体。

**自举不动点轮数（D-017 / S88b）。** §9.6 的不动点段改为**轮数参数化**：
日常 `CT_FIXPOINT_ROUNDS=2`，v1.0 tag 候选 `CT_FIXPOINT_ROUNDS=3`。轮数是唯一
参数——`check-ast.sh` 只有一个 `fixpoint_stage`（一次 `diff -r`），第 1 轮发射，
之后每轮用上一轮产物编出的编译器重发，逐轮与第 1 轮比较；不新建脚本、不分叉
比对逻辑。轮数不在 {2,3} 内直接报错退出，不静默钳位。

**v1-PH-0 S0.5 已落地（2026-11-24，seed cutover 后）。** 五个判别函数改为对
`NodeKind` 视图（`(NodeKind){ .tag = nodes[n].kind }`；`Arena.h.ct` 按 `N_*` 数值
1:1 声明 84 个变体）的穷尽 `match`：一 kind 一臂、无 or 模式、判别式只读一次，
76 个 `em_*` 切片各占一臂。`expr_ctype` / `maybe_box` / `chk_type` 同步改造。漏臂
由编译器报 `match does not cover variant`（`p88_emit` / `p88_helpers` 的变异自测），
66 语料逐字节、345 条诊断逐字、2 轮自举逐字节复核（v0-PH-88 时点口径；
现行语料与诊断码见 `test/probes/p85_corpus_sha.tsv` 与
[diagnostics/codes.md](diagnostics/codes.md)）。`Node.kind` 仍是扁平 `int`；
视图是过渡拼写，v1.2 的 Typed IR 把节点树本身改成 ADT 后可直接匹配。背景见
[battle/p88-emit-match](../battle/p88-emit-match/verdict.md)。

## 4.76 绑定点转换（LANG-26 / D-020，v1.1 切片）

> **状态：v1.1 切片（绑定点总表 + 开关；LANG-48 加入 ADT 构造 payload）。** 本节记录已经落地的部分；
> 自动派生（字段映射）与 `decode<T>` 的实现不在本切片内，见文末“未覆盖”。

绑定点转换让一个值在**绑定点**上转换成目标类型，而不是在表达式内隐式转换。
转换的来源有三处，按 D-021 §4 的顺序查找：

1. 源类型的固有方法 `as`（宽松档）或 `to`（严格档）；
2. 已 import 的 **`map binding`**（编译期 `(Source, Target) -> recipe` 注册表）；
3. 已 import 的映射 trait（`.m.ct` 的 `map trait T for type <源类型>`）。

**`map binding` 注册表（LANG-29 S4 / B4）。** 一个映射单元（`.m.ct`）可以声明
一条类型对到 recipe 的转换：

```ct
map binding struct Node -> struct Num {
    from(x) -> node_to_num(x);
}
```

- 查找键是 **(源类型, 目标类型)** 对，不是方法名；`from(x)` 只给 recipe 一个形参名，
  `x` 在展开时替换为绑定点的实际值（只替换一次；同一 recipe 里多次出现会要求先
  落局部量，与静态 map 的规则相同）。
- **import 可见**：只有当前单元 import 闭包内声明的 binding 参与查找；未 import 时
  按“缺转换”诊断并提示 import，而不是“未声明标识符”。
- **一跳**：只做 `Source -> Target` 的直接查找，不串 `A -> B -> C`；需要两跳时写两条
  binding 并由源码显式转两次。
- **歧义硬错**：同一对由两个已 import 的 binding 提供时编译失败，诊断并列两个
  声明单元的文件名；不按声明顺序静默取第一个。
- **查找序**：固有 `as` 命中时 binding 不参与；binding 命中时已 import 的
  `map trait` 不参与。*严格档 `to<T>()` 仍只由固有 `to` / 映射 trait 提供，binding
  只服务宽松档与裸绑定点*（本切片的诚实边界）。
- **生成 C / 零成本**：使用点直接展开 recipe（如 `node_to_num((node))`），没有
  wrapper、vtable、运行时注册表；`.m.ct` 不产生产物，import 但未使用的 binding
  不贡献任何代码。
- **开关**：`CT_BINDING_CONVERSION=0` 关闭上表全部绑定点（含 ADT 构造 payload）的隐式转换，binding 随之不参与；
  显式 `.as<T>()` 仍可命中 binding（显式调用从来不受该开关影响）。

**宽松档 `as<T>`。** `x.as<T>() -> T`：失败时由方法自己给出零值/缺省值。
绑定点上**裸写**一个值也走宽松档：只要目标类型与源类型的固有 `as` 或映射
trait 的 `as` 结果一致，编译器就把它改写成同一次显式调用。

**严格档 `to<T>`。** `x.to<T>() -> Option<T>`：失败由调用方读 `Option`
判别式，不静默兜底。`<T>` 会与声明结果 `Option<T>` 对照，不符即报错。

**绑定点总表（本切片全覆盖）。**

| 位置 | 例子 | 本切片 |
| --- | --- | --- |
| 声明初始化 | `Num n = node;` | 支持 |
| 赋值 | `n = node;` | 支持 |
| `return` | `return node;` | 支持 |
| 显式调用 | `node.as<Num>()` / `node.to<Num>()` | 支持 |
| `out` 实参写回 | `f(out n)` | 支持（双向可转换时经临时量） |
| ADT 构造 payload（owning） | `Msg.Text("hi");` | 支持（字面量物化 + `as` 转换） |

**ADT 构造 payload（LANG-48）。** `Type.Variant(args)` 的 owning payload 与声明初始化同规则：
字符串字面量物化为编译器发射的 immortal `String`（`refs = -1`，Drop 不释放），已声明的
`as` / `map binding` 转换也在这一位生效。`Str` / `U16Str` 裸视图仍按 LANG-22 / LANG-29 S2
在 ADT 声明处直接硬错，不因该绑定点放宽；非 owning 的算术、条件、下标与自由函数/方法的普通
形参实参仍不转换（§4.76 表达式禁令；§4.78 参数位借用方向的 `String`/`CharStr`→`Str`
转换除外）。`CT_BINDING_CONVERSION=0` 同时关闭该位，恢复 v1.0 的
`expected/got`。

**`out` 实参写回（D-020 §6.1）。** 自由函数、固有方法与 trait 方法的
`out` 形参走同一规则。当形式参数的基类型与实参类型
**双向**都有 `as` 转换时，调用点先以宽松档把实参当前值转成形式类型，放入
一个形式类型临时量，把 `&temp` 传给 callee；调用返回后，仅当 callee 在
各条返回路径上已写该 `out`（`out` 定值规则要求如此），再把 `temp` 转回实参
类型并写入实参。临时量的生命周期覆盖调用，`defer` / `errdefer` 的顺序不变。
`false`、`err:` 与提前 `return` 都**不撤销**已写临时：写回照常执行。任一侧
转换缺失或歧义是编译期硬错，不会生成部分写回；未写 `out` 的程序由 `out` 定值分析直接
拒绝，因此“callee 未写时保留实参原值”不是合法程序的运行态。生成 C 是一个
GNU 语句表达式（编译器的 `?` 已使用同一扩展）：
`({ Num t = Node_as(&n); r = f(&t); n = Num_as(&t); r; })`；void 返回时省略
`r`。

**回退开关（D-020 §6.3）。** 编译期环境变量 `CT_BINDING_CONVERSION=0`
关闭**全部绑定点（含 ADT 构造 payload）**的隐式转换，行为回到 v1.0：声明/赋值/`return`
恢复 `expected/got` 文案（`Msg.Text("hi")` 同样恢复
`expected 'struct String', got 'char *'`），`out` 恢复普通类型不匹配，表达式禁令也不再触发。
显式 `.as<T>()` / `.to<T>()` 不受开关影响（它们从来不是隐式转换）。默认值（未设置
或非 `0`）为开。

表达式内（算术、条件、下标，以及除 §4.78 参数位借用方向转换外的自由函数/方法普通
形参实参）**不转换**：算术与其余普通实参会给出 “conversion is only allowed at a binding site …” 的定位错误；ADT 构造 payload
是上表的绑定点，不属于“普通实参”；其余位置保持 C 原有行为。

**查找缺失与歧义。**

- 显式 `as<T>()`/`to<T>()` 找不到候选：`no conversion from 'S' to 'T'; add an
  inherent 'as' method on 'S', import a mapping trait that declares 'as', or import
  a mapping unit with a 'map binding' for this pair`；
- 两个已 import 的映射 trait 同时声明同一 `as`：硬错，列出两个候选的
  `<namespace>_<Trait>::<method>`，不按声明顺序静默取第一个；
- 映射 trait 不可见（未 import）：报“no conversion … import the mapping trait …”，
  不是“未声明标识符”。

**生成 C。** 裸绑定点的产物与显式调用逐字节一致：固有方法展开为
`<Type>_as(&x)`，映射 trait 展开为 recipe 文本。`--types` 把转换结果类型写入
类型流；全语料 FP=0 由 `check-ast.sh` 的 p32 段与 LANG-26 probe 守住。

**`decode<T>` 边界（D-020 §6.2）。** 本切片**不实现** `decode<T>`；它归
v1.1 映射层。绑定点裸写只查 `as` / `to`，绝不会回退到 `decode`：一个只声明
`decode` 的源类型在绑定点上仍是 “no conversion” 硬错，同时声明 `as` 与
`decode` 时绑定点也只调用 `as`。`decode` 的解析错误由映射层
`Result<T, DecodeError>` 承担，不静默零值。

**未覆盖（诚实登记）。** 自动字段映射、`decode<T>` 的实现、诊断码
（LANG-25）留到后续阶段。`map binding` 的当前切面只服务宽松档与裸绑定点，
严格档 `to<T>()` 不查 binding；`--emit-map` 的 JSON 也不列 binding（B4 范围外）。

## 4.77 函子签名糖 `(A, B) => R`（v1-PH-2 S3，仅 ct-ast）

> **状态：D-029 已定，S3 落地。** 本节是签名糖的权威语法；实现与零成本判据见
> [D-029](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-029.md)。本节不放宽函数指针的既有边界。

**语法。** 在类型位置，`(A, B) => R` 是 `R (*)(A, B)` 的另一种书写：

```ct
(int, int) => int add;              /* int (*add)(int, int); */
(int x, int y) => int add;          /* 同一类型；x / y 只作文档 */
(void) => int tick;                 /* int (*tick)(void); */
(char *s) => void sink;             /* void (*sink)(char *); */
(const char *fmt, ...) => int logf; /* int (*logf)(const char *, ...); */
```

- 参数类型用既有类型文法；参数名可选且被丢弃，不进入类型、符号键、诊断或生成 C。
- 零参数写 `()` 或 `(void)`；末位 `...` 是变参尾部，规则与函数指针相同
  （前面必须至少有一个参数，`(void, ...)` 非法）。
- 返回类型 `R` 可为 `void`；不能是函数指针或另一个函子（沿用
  「不返回函数指针」，嵌套报 `nested function pointers are not supported`）。
- `=>` 是既有词法器已认识的独立记号（闭包也用），不新增关键字，不影响
  `>=` / `==` / `->`。

**展开。** 解析器把它展开成同一个抽象声明符，声明名、数组维度与初始化器照常跟在类型后：

| 糖 | 规范拼写 |
| --- | --- |
| `(A,B) => R` | `R (*)(A, B)` |
| `() => R` / `(void) => R` | `R (*)(void)` |
| `(A, ...) => R` | `R (*)(A, ...)` |
| `(A x, B y) => R` | `R (*)(A, B)` |

**出现位置。** 与函数指针类型相同：局部/全局声明、形参、struct/union 字段、
`typedef` 目标、函数指针数组、`.h.ct` 的 `pub` 声明。它不是表达式，也不是调用
语法；`(int) => int f;` 之后写 `f(1)` 仍是普通调用。

**与闭包 / trait / 函数指针的关系。** 糖与手写函数指针是**同一类型**，可互相
赋值、作字段/数组元素、按同一签名直调。闭包规则不变：非捕获闭包可在声明处绑定
到该类型并调用；捕获闭包仍是绑定、不能存储/返回/拷贝。`(fn, env)` 回调对不是
自动生成的——闭包作实参仍要求宿主声明相邻的 `ret (*fn)(void *env, …)` +
`void *env`。trait 接口值仍是 `struct X_iface`，与函子类型不能隐式互转，也不做
动态派发。

**ABI 与生成物。** 与 `R (*)(A, B)` 逐字节相同：没有隐藏 `self` / `env`，没有
wrapper、vtable 或分配；`.h` / `.abi.h` 发射同一个抽象声明符。同一程序把糖换成
手写指针，生成的 `.c` 逐字节相等（D-029 §11）。

**诊断。** 缺 `)`/`=>`/`R`、`(void, …)` 混用、嵌套函数指针、把糖用作函数返回
类型都有定位错误；声明初始化、赋值与全局初始化在签名可判定时比较元数与返回类型
（`function pointer arity mismatch` / `function pointer type mismatch: …`），
参数拼写留给 C 编译器（typedef 别名不由解析器展开）。

**IDE 展开。** 编辑器把 `(` … `)` 参数表与 `=>` 作为一个类型片段高亮；hover /
签名帮助显示规范拼写 `R (*)(A, B)`，参数名不进入展开。插件在 `ct-vscode` 仓，
其 `npm test` 覆盖两个 scope；本仓只保证编译器展开与本节一致
（[editors/README.md](../editors/README.md)）。

## 4.78 字符串出口：`print` / `println` 数据通道，`CharStr.printf` C 互操作

> **状态：v1.3（LANG-52），2026-12-19 修正。** LANG-30 建立出口；LANG-35 把三种
> 字符串类型统一为变参出口；LANG-52 拆成数据通道 `print` / `println` 与格式通道
> `printf`。2026-12-19 USER 决定：**删除 `Str.printf` / `String.printf` 成员**，
> 格式化统一走模板（§4.82）或 `CharStr`（`const char *`）的 C `printf` 互操作。

**签名。** `Str` / `String` 提供数据通道；`CharStr`（`const char *`）提供数据通道与 C
`printf` 映射：

```ct
impl Str {
    pub void print();          /* 数据：ptr[0..len) */
    pub void println();        /* 数据 + 恰好一个 '\n' */
}
impl String {
    pub void print();          /* 经 as_str() 借用自身 */
    pub void println();
}
trait CharStr {                /* map trait CharStr for type const char * */
    void print();
    void println();
    void print_to(void *out);
    void println_to(void *out);
    void printf(...);          /* C 互操作：直接映射 C printf */
}
```

`print` / `println` 没有显式参数，也不接受额外实参。`Str` / `String` 没有 `printf`
成员；需要格式化时用字面量模板 `.format()`（§4.82）或显式 C 互操作。`CharStr.printf`
是 `char *` 的 C `printf` 映射，`char *` 运行时变量也按 C 语义作为格式串。

**数据语义（`print` / `println`）。**

- 写出 receiver 的 `ptr[0..len)` 全部字节；`%` 是普通数据，内嵌 `\0` 也是数据。
- `println` 在数据后写恰好一个 `'\n'`；空 receiver 的 `print` 写 0 字节，
  `println` 只写 `'\n'`。
- `Str` / `String` 用 `fwrite`，因此内嵌 `\0` 保留；`char *` 用 `fputs` /
  `fprintf("%s\n", ...)`，因此首个 `\0` 截断（C 字符串本身没有长度）。
- 数据通道不做格式解释，没有 32 KB 阈值；不可信文本可以安全地走这两个出口。

**格式语义（仅 `CharStr` / `const char *` / `char *`）。**

- `CharStr.printf(...)` 直接映射 C `printf`：receiver 是 C 格式串，`%s` / `%d` /
  `%ld` / `%%` 等按 C 解释，尾参原样透传；实参个数与类型不检查，错误在运行期暴露，
  责任在调用方（§4.83 的 D035-W1）。
- `printf` **不**自动换行；需要换行时把 `'\n'` 写进格式串。
- 运行时 `char *` 变量也直接进入 C `printf`；这是 C 互操作语义，不是
  `Str` / `String.printf` 的运行时格式化通道。
- 模板原始字节适配器 `ct_str_emit_raw` 保留给模板；`ct_str_emit` 是低层 sink，
  不再是 `Str` / `String` 的用户方法。

**长度前缀与 `\0`。**

| 调用 | 写入字节 |
| --- | --- |
| `Str s = "a\0b"; s.print()` | `a\0b`（3 字节；数据通道保留 NUL） |
| `String o = "a\0b"; o.print()` | 同上 |
| `char *c = "a\0b"; c.print()` | `a`（`fputs`，首个 NUL 截断） |
| `"a\0b".printf()` | `a`（C `printf`，NUL 截断） |

数据通道按长度写；C `printf` 按 NUL 终止字符串写。二者分工明确。

**零分配与错误面。** 数据通道不分配；`String` 经 `as_str()` 借用，不复制缓冲区。
`CharStr.printf` 直接展开为 C `printf`，不经过 `ct_str_emit`。写入结果被忽略（与
`printf` 一致），错误出口不在本节。

**C 边界与平台。** `stdout` / `fwrite` / `fputs` / `fprintf` / `printf` / `vfprintf` /
`fputc` / `va_list` 由 `Str.shim.h` 的 `#include <stdio.h>` / `<stdarg.h>` 提供
（§4.66 的 shim 出口），调用方不需要 `#include`，也不需要 `--c-boundary=allow`；
`--freestanding` 下没有 stdout 概念，本 API 不适用。Windows 文本模式可能把 `'\n'`
写成 `"\r\n"`；`println` 的规范字节契约只覆盖 `'\n'` 本身。

**三类型分工与命名（SH-225）。**

| 类型 | 角色 | 视图入口 | 拥有/复制入口 | C 边界 |
| --- | --- | --- | --- | --- |
| `Str` | 借用视图（接口/传递） | `slice` / `as_` 视图 | `to_string`（新 `String`） | `to_char_str(buf, cap)` |
| `String` | 拥有/存储句柄 | `as_str()` | `to_string()`（深拷贝；`copy()` 共享） | `to_char_str(buf, cap)` |
| `CharStr`（`const char *` 的 map trait） | C 互操作出口（只读） | `as_str()` | `to_string()` | `printf`（自身即 C 串） |
| `MutableCharStr`（`char *` 的 map trait） | 缓冲区原地写入 | — | — | `copy_from` / `move_from` / `fill`（均标 `mut`） |

`Str` 是借用视图（接口/传递）、`String` 是拥有/存储句柄、`CharStr`（`const char *` 的 map trait，只读）是 C 互操作出口。命名约定：`as_` 产出借用视图（零拷贝），`to_` 产出新的拥有副本（one copy）；`to_char_str(buf, cap)` 是栈缓冲 C 出口（容量不足 -1）。旧拼写例外：`CharStr.to_str()`（SH-150）保留为 `as_str()` 的兼容别名（同样返回借用视图）；新代码用 `as_str()`，该旧拼写计划在后续 MINOR 删除。Ct 代码优先把 `Str` 用作形参；拥有方向（`Str`→`String`/`CharStr`）必须显式——隐式分配会架空 SH-150 的借用视图契约（D-59）。参数位的借用方向（`String`/`CharStr`→`Str`）由类型层自动插入视图转换；返回值、赋值和存储位不隐式转换。

**`CharStr` / `MutableCharStr` 分工（LANG-75）。** `CharStr` 宿主为 `const char *`，收纳全部
只读方法（字面量、intern 文本、比较与 C 互操作读）；三个原地写方法 `copy_from` /
`move_from` / `fill` 归 `MutableCharStr`，宿主为 `char *`，并标 `mut`（SH-60 / D-60-1）：
const 变量接收者在 `ct build` 是警告、在 `ct check` 是硬错，字面量接收者在 `ct check` 是硬错。
宿主 key 仍剥 `const`/`volatile`，可变性隔离靠方法分家与 `mut` 标注而不是类型 key；
两 trait 方法名不相交，未限定调用无歧义，需要时用 `Trait::method` 消歧。生成的 C 仍只出现
宿主指针，ABI 零改动。

**`char *` 禁用口径（SH-227，D-66）。** Ct 源码面（`selfhost/ct-ast` 与 `lib/core` 的
`.ct`）不写裸 `char *` 拼写：签名、字段、局部变量按 `Str`（借用视图、接口传递）→
`CharStr`（C 互操作出口）→ `String`（拥有存储）优先；C API 调用点直接传 `CharStr`
（与 `char *` 同一表示、降层零成本，C ABI 义务只落在生成物）。全库唯一合法的 `char *`
拼写是 `lib/core/CharStr.m.ct` 的两条绑定声明 `map trait CharStr for type const char *`
与 `map trait MutableCharStr for type char *`；存量由 `tools/check.sh charstr-ratchet`
棘轮只降不升地约束。

**与模板字面量的关系（LANG-37）。** 模板只有一个入口：字面量接收者的 `.format()`
（§4.82），它返回 owning `String`；要写流时用数据通道或 `print_to` / `println_to`。
模板不解析花括号之外的 C 格式；`ct_str_emit_raw` 适配器保留，但数据通道不引用它。

**与既有 API 的关系。** `to_char_str(buf, cap)` 取代旧 `cstr()`：写入调用方缓冲的 NUL 结尾副本，
cap 不足返回 -1，不分配、调用方无需 `free`，只用于 C 互操作；`printf` 与 `%s` 的行为不变；
`printf("%s", s.data)` 仍是硬错（§4.70）。
`"x=%d".println(x)` 必须迁移为模板或显式 C 互操作；`Str` / `String` 的 `.printf` 不再是
可用迁移目标。

**IDE。** `print` / `println` / `printf` 是普通方法名，不是关键字；编辑器不需要新增
scope，按既有「标识符 + `.` + 方法名」高亮即可（[editors/README.md](../editors/README.md)）。

## 4.79 常量键折叠（v1-PH-2 S8a，仅 ct-ast）

> **状态：已冻结（v1.2）：ARCH 技术审定 2026-11-28、EDITOR 签收 2026-11-28（附条件 C1–C4
> 见 [D-031](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md) §8）。** LANG-31 实现已落地并经 REQ 验收（2026-11-28）。
> 本节是触发条件、优先级、诊断与 C 形态的权威定义；裁定与备选见 D-031。

**触发。** 读形态 `recv["name"]` 在同时满足下列条件时折叠为 `recv.name`：

- `recv` 的静态类型是**非指针的用户 struct 值**；指针、数组、切片、`Vec` / `Map`、
  内建句柄（`Str` / `String` / `U16Str` / `U16String` / `Box<T>`）、ADT 与接口值不折叠；
- `recv` 可回溯到变量或字段链（变量、字段 / 箭头链、数组或切片元素、解引用）；
  调用结果等临时量不折叠，交回既有规则；
- 键是**单个、无转义、无拼接**的字符串字面量，其内容与字段名逐字相等；`'x'` 字符字面量
  与变量键都不进入本节。

**优先级。** 字面量键**先查字段**：

1. 字段命中、且不存在匹配且可见的实例 `get` → 折叠；
2. 字段命中、且存在匹配的实例 `get` → 歧义硬错（D031-1），不静默选择；
3. 字段未命中、类型有 `get` 声明 → 完全交回 §4.64 的 `get` 解析与诊断；
4. 字段未命中、类型没有任何 `get` → 未知字段硬错（D031-2），候选只列字段名。

“匹配”沿用 §4.64：方法名 `get` + 参数个数 1 + 非 `static` + 字面量键的静态类型
（`char *`）与形参类型键逐字相等；私有 / `static` / 参数类型不同的 `get` 都不算匹配。
前向声明的字段表未知，不折叠也不报未知字段。

**C 形态。** 折叠后的 AST 节点与手写 `p.x` 同形；TIR / LIR 走既有字段路径，默认 LIR
与 `--ir=off` 产出同一 `recv.field`。生成物中**没有 `get` 调用、没有 `__ct_*` 临时、
没有新增分配**。接收者的求值次数不变；字段访问对值、字段链与数组元素都成立。

**诊断**（位置一律指向 `[`，一次只报一条）：

- D031-1 并存歧义：
  `type 'P' has an ambiguous constant-key subscript: both field 'x' and 'get(char *)' match; write the field access or 'get("x")'`
- D031-2 未知字段：
  `type 'P' has no field 'nope': candidates are 'x', 'y'`；类型没有字段时省略
  `: candidates are …`。

**写形态不在本节。** `p["x"] = v`、`p["x"] += v`、`p["x"]++` / `--` 都不折叠，仍走
§4.64 的写形态与 L52-2 / L52-6 文案。`&p["x"]` 是读位置，可折叠为 `&p.x`。

**兼容边界。** 既有 `get` 类型（无同名字段）的生成 C、诊断与求值次数逐字节不变；
`Vec` / `Map` / C 数组 / 指针下标不变；非字面量键的诊断不变。唯一的行为细化是：
字面量键 + 无 `get` 的普通 struct 从 L52-1 改为 D031-2（把“没有下标协议”细化为
“没有这个字段”），见 §4.64 的 L52-1 条。

**不做。** 写形态、嵌套常量键（`p["a"]["b"]`）、数组 / 切片 / 容器的常量键折叠、
接口值下标（I2 / Q-8，`D-034` 另卡）、变量键与运行期键、字符串到字段的映射表、
其它运算符重载。

## 4.80 接口值下标（v1.2 / D-034，仅 ct-ast）

> **状态：已冻结（v1.2）：ARCH 起草 2026-11-28、EDITOR 签收 2026-11-28。**
> 语义权威是 [D-034](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-034.md)；实现形状、诊断落点与夹具命名见
> [i2-implementation-notes](https://github.com/samxxu/ct-governance/blob/main/docs/design/i2-implementation-notes.md)。阶段一（只读）对应
> `E-V3-9e`，阶段二（写入）对应 `E-V3-9f`，两阶段都在 v1.2 落地。

**`index` 是上下文修饰词，不是保留字。** 它只在一个位置被识别：动态 `trait` / `pub trait`
的方法声明里，参数列表 `)` 之后、`;` 或默认体 `{` 之前，且只出现一次，如
`int get(char *k) index;`——语法位与 §4.10 的后置 `mut` 同型。前缀写
（`index int get(…)`）、写在 `;` 之后、重复写（`index index`）都是硬错（D034-7）。
`impl` 侧不写标记，写了是硬错（D034-3，“标记属于 trait 声明”），不做两处取并集。
`.m.ct` 的静态 `map trait` 不产生接口值，不识别本标记。其它位置全部保持普通标识符：
`int index`、`c.index`、字段 `index` 与方法名 `index`（`int index(Str k);`）都不变。

**接口值只读 `o[k]`。** 接收者的静态类型必须是接口值（`struct <Trait>_iface`）。解析只看
**trait 声明**，不看 `impl`：在标了 `index` 的 `get` 里，按“名字 + 参数个数 1 + 非
`static` + 键的静态类型与形参 `type_key` 逐字相等”选版本（与 §4.64 同一条规则，不做
隐式转换、不做数值提升）。同 trait 可并存多个键类型（`get(char *)` / `get(int)` 都标
`index`），按键分派。未标 `index` 的 `get` 不参与 `[]`，仍是普通方法（`o.get(k)` 可调用）。
同 trait 内**同名且参数 `type_key` 完全相同**的声明（参数个数相同、每个参数 `type_key` 逐字
相等）一律硬错，与是否标 `index` 无关：两条都标 `index` 由 D034-5 报；indexed + 未标、
未标 + 未标由声明期通用文案 `trait 'T' declares duplicate method 'm' with the same parameter
types` 报（不占 D034-1…8 编号）。未标 `index` 的 `get` 不参与 `[]`；它“不构成歧义”只
适用于**不同签名**（参数个数或任一参数 `type_key` 不同）。匹配成功后 `o[k]` 在解析期改写成与显式
`o.get(k)` 同形的既有方法调用节点，TIR / LIR / 发射器没有新增分支；该同形 / 逐字节一致只
承诺**唯一名（单键）trait**（多键见本节“零 vtable 槽”段）。

**字面量键是 `char *`，不是 `Str`。** `"name"` 的静态类型是 `char *`（§4.64、§4.70），
所以 `o["name"]` 只命中 `get(char *k) index`；`Str get(Str k) index` 对字面量键**不命中**，
按 D034-2 报键类型不匹配。需要 `Str` 键时先把键绑定为变量（`Str k = "name"; o[k]`）。
不存在 `char * → Str` 的隐式匹配，也不为字面量键放宽 `type_key` 逐字相等的规则。

**阶段二写入 `o[k] = v`。** 仅当接收者的静态 trait 声明了与键匹配的
`void set(K, V) index` 时合法；trait 没声明则**编译期**硬错 D034-8，不落运行期检查。
`set` 必须返回 `void`（否则 D034-6），参数恰好 2 个（否则 L52-4），不能是 `static`
（L52-5）。分派只按键类型（`set` 首参）选版，值类型按既有实参兼容性检查，不是选版维度。
写入值所有权按签名（D-013）：`V` 值形参按值传入（标量即复制；`String` / 按值 struct 按
§4.70 / D-013 的规则 retain，**不是**深拷贝），`V *` 形参是视图（不 retain、不复制，调用方
保留所有权）。`o[k] = v` 是语句，没有结果值；失败语义（`Result` / 缺省返回）不在本协议。
复合写 `o[k] += v`、`o[k]++` / `--` 与 `&o[k]` 仍按 §4.64 的 L52-6 / L52-7 硬错；右值是
`own` / `borrow` 变量仍是 L52-9；写形态必须是语句且接收者可回溯到左值（L52-8）；`get` /
`set` 在定义单元私有、消费单元不可见时按 L52-10 拒绝。

**“只读实现被写入”在类型层不可能存在。** trait 完整性（§6.1）要求 impl 实现每个抽象方法：
trait 声明了 `index set` 而某个 impl 没写，是既有硬错（`trait method 'set' is not implemented
for struct 'S'`），不是运行期缺实现。编译器不合成空实现（静默丢写入），也不在调用点插运行期
报错——这两种做法都会让写入丢失或让同一语法多出失败通道。

该句只覆盖 `o[k] = v` 的 set 协议。若 `get` 返回 `V *`，`*o[k] = v` 是普通指针解引用写：
沿用 §4.64 中 `*get(k) = v` 的既有指针 / 借用语义，**不需要** trait 声明 `index set`，也不受
D034-8 约束；只读性由 `get` 的返回类型决定。要禁止这种写法须另立规则，不在本节范围。

**与 §4.64 的分裂（D-034 选 (i)）。** 具体类型（非接口值）的 `[]` 仍只认固有 `impl` 的
`get` / `set`；trait 里标 `index` 的方法**只服务接口值**。两套派发模型不共用解析：具体类型
是静态直调 `<T>_get`（零 vtable、零间接），接口值是 vtable 槽调用；统一会在同一语法上并存
两套求值与所有权路径，并让 §4.64“唯一名 `get` / `set` 的生成 C 逐字节不变”无法保持。
可观察结果：`struct JsonStore` 即使实现了带 `index` 的 `Store`，`j["x"]` 仍按 §4.64 报
“没有固有下标”（无固有 `get` 时是 L52-1），**不提示** trait 的 `index get`；要用接口值
下标就写 `Store s = j; s["x"]`。若未来要统一（(ii)），必须单独立 ADR 扩 D-028，不在本节内改。

**零 vtable 槽。** `index` 只是给**已有** `get` / `set` 槽加“可作为 `[]`”的编译期属性：
槽数、槽序、槽偏移与不加标记时完全相同，不新增槽，也不改变同名方法之间的声明顺序。唯一
`get` 的 trait 下 `o[k]` 与 `o.get(k)` 的生成 C 逐字节一致；同 trait 有多个同名 `get`
（不同键类型）时，同名槽**全部**按参数类型键追加 `$<enc>` 后缀（与 §4.64 同一编码），由
键类型选中对应槽，符号互不相同。多键下显式 `o.get(k)` 仍按既有命名调用规则取**第一个**同名
方法（不看键类型），因此 `t[5]` 走 `get$int`、`t.get(5)` 走 `get$char_2a`；`[]` 与显式调用
不承诺同槽 / 逐字节一致，A2 只要求各键命中正确槽。下标在解析期静态落到已有槽，不建“字符串
键 → 方法”的运行期表、不做反射。**不承诺 vtable 槽位 ABI**：只保证同一次构建内一致，不承诺跨版本
布局；接口库仍以源码分发。标记随 `pub trait` 进入 `.h.ct` 公开头，跨单元时调用方能看到它；
`ct build` 全量重编保证声明、实现与调用三者一致。

**与 I1 的边界。** §4.79 的常量键折叠只作用于**非指针用户 struct 值**的读形态；接口值上的
字面量键明确不折叠（接口值没有静态字段表），仍走本节的下标协议。两卡共用 §4.64 的解析表，
但互不改写：`p["x"]`（struct 值）折叠为 `p.x`，`s["x"]`（接口值）落到 `index get` 槽。

**诊断**（位置规则：下标形态一律指向 `[`；标记形态指向 `index` 记号；D034-5 指向第二个
标记；D034-6 指向 `set`；一次只报一条）：

```text
D034-1  trait 'T' declares no indexed get; 'o[k]' is not available
D034-2  trait 'T' has no indexed 'get' matching key type 'int': candidates are 'char *'
D034-3  the 'index' marker belongs to the trait declaration, not the impl
D034-4  interface subscript is read-only in this phase; declare 'void set(K, V) index' (stage 2)
D034-5  trait 'T' marks more than one indexed 'get' for key type 'char *'
D034-6  an indexed 'set' must return void: 'int set(char *, int)'
D034-7  the 'index' marker goes after the parameter list and before ';'
D034-8  trait 'T' declares no indexed set; 'o[k] = v' is not available
```

- `D034-1…8` 是 D-034 的**本地标签**，不是 §9 / `docs/diagnostics/codes.md` 的 registry 码；
  实现直接使用上述文案，不新增 `E-` 码（registry 要求源码字面量与表行同集合，理由见
  D-034 §2）。
- 写入形态把文案里的 `'get'` 换成 `'set'`（`trait 'T' has no indexed 'set' matching key type
  'int': candidates are 'char *'`）。候选只列该 trait 中**参数个数相符且标了 `index`** 的
  方法的键类型，按声明顺序、单引号、逗号加空格；trait 没有任何 `index get` 时先命中
  D034-1，不列空候选。
- D034-5 的重复**判定**用 `type_key`（去 `const` 等），文案**展示**用声明拼写（`'char *'` /
  `'const char *'`），与 D034-2 候选同风格；只影响文案，不影响判定。
- 既有 L52-4 / L52-5 / L52-7 / L52-9 文案逐字保留，只是把作用对象从“固有下标”扩到接口值
  的同名检查点；不新增“接口值专用”的重复文案。
- `D034-3` / `D034-7` 共用“标记位置”语义：impl 重复写、前缀写、重复两次、写在 `;` 之后
  都归这一类，不产生多条诊断。
- D034-4 是**阶段一的过渡诊断**（当时写入整体拒绝）；阶段二落地后不再产生，写入由 D034-8
  接管。它保留在这里只为对齐冻结的 ADR 文案，不是现行行为；D-034 §8 E4 已登记该退场。

**不做。** `o[k].field` / `o[k].m()` / 多级链、`$[k]`（`into` 块内）、其它运算符重载、
缺失 / 越界语义（编译器不加检查，由 `get` / `set` 自己决定）、`Result` 等失败语义、
trait 继承 / 关联类型 / `Indexable` 这类专用 trait 名、编译器合成的默认 `set`、预编译
接口库与跨版本槽位 ABI。`struct T *p` 的 `p[k]` 仍是 C 指针算术；容器 `v[i]` / `m[k]`
仍按 §4.51 / §4.53 只读。样例：[examples/71_iface_subscript](../examples/71_iface_subscript/prog.ct)；
正负例：[test/ast/i2_index.sh](../test/ast/i2_index.sh)、
[test/ast/i2_index_write.sh](../test/ast/i2_index_write.sh) 与 `test/ast/errors/i2_*`。


---

## 4.81 内置层宿主映射与 `CharStr`（LANG-33 / D-036，仅 ct-ast）

> **状态：v1.2。** 语义权威是 [D-036](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-036.md)；本窗口的实现切片是
> [LANG-33](../issues/lang/lang-33-charstr-into-core.md) S1–S3。`core` 仍不是保留字
> （§4.51.1）。

内置层（§4.51.1）除八个 `.h.ct` 单元外，还可以带**一个** `.m.ct` 宿主映射单元。本窗口里它是
`core::CharStr`：给 `const char *` 提供只读零成本方法（同单元 `core::MutableCharStr` 给 `char *`
提供 `copy_from` / `move_from` / `fill` 三个 `mut` 原地写方法）。它的加载与可见性按**层根的 provenance**
（`find_builtin` 实际解析出的目录），不按 import 可达性。

**加载。** `ct build` 与 `ct check`（走 build 路径时）按固定九槽加载：前八槽是
`Vec` / `Option` / `Result` / `Str` / `String` / `U16Str` / `U16String` / `Box` 的 `.h.ct`，
第九槽是 `CharStr.m.ct`；文件不存在时跳过。`ct compile` 仍是八槽：`.m.ct` 不参与单 TU，
所以**零 import 的 `char *` 方法只承诺 `ct build` / `ct check`**；compile 模式维持
`no method '<m>' for type 'char *'`，由负例钉住（D-036 U4）。层整体不在不是错误；层在场而
`Str.h.ct` 声明了 `#include "Str.shim.h"` 而该文件缺失是硬错（D036-5）。

**import `core::<Unit>`。** 解析顺序仍是 importer 目录 → `-I` 根；都没命中且 `rel` 以
`core/` 开头时，才尝试层根，并把 `core/` 段吃掉（`core::CharStr` → `<root>/CharStr.m.ct`，
`core::utf16::U16Str` → `<root>/utf16/U16Str.h.ct`）。层根命中**只接受已加载单元**：命中即
幂等 import，不产生第二个单元、不改生成 C、不改 `--emit-map`；文件存在但不在加载集（或不存在）
报 D036-2。`--freestanding` 下在 import 行直接报 D036-3。

**可见性与激活。** 内置映射对任意单元的调用都可见（provenance，不是 import 边）。一个单元
**真的解析到**它的某个绑定时，才给该消费者发 prologue（`#include "Str.shim.h"`）并把 `-I <层根>`
加进 cc 行；没有解析到时不发 prologue、不占 `-I`、不出现在 `--emit-map`，生成 C、cc 行、缓存键
与产物集与没有这个映射时逐字节相同。第 9 槽的 liveness 记为“有消费者用过”。

**同名宿主 trait。** 同一次调用命中内置映射与包内映射（宿主类型键与方法名相同）时，取内置映射，
不报 `ambiguous type-host map`；包内单元加载后打印一条
`ctc: warning: 'std::str::CharStr' has moved into the built-in layer 'core'; ...`（原始 stderr，
不计入语义 warning，不使 `ct check` 变红）。限定写法 `std::str::CharStr::<m>(...)` 仍只选该
trait 的 map，是迁移期逃生口；core 不注册 `std::str::CharStr` 别名。两个非内置包之间的同名冲突
仍是既有歧义。

**`CharStr` / `MutableCharStr` 方法集。** `length()` 保留；新增 `len()`（core 规范拼写，与 `Str` / `Vec` / `Map`
一致）。两者都按 NUL 终止返回字节数（`NULL` → 0）。既有方法签名与语义不变
（零分配、缓冲不足 -1、缺失 -1、布尔 0/1）。LANG-52 起：
`print()` / `println()` 是**数据通道**，分别映射 `fputs(s, stdout)` /
`fprintf(stdout, "%s\n", s)`，`%` 与 NUL 都按数据（首个 NUL 仍截断）；
`printf(...)` 是**格式通道**，直接映射 C `printf`，`%` 按 C 解释、不自动换行。

**一份 C 基座。** `Str` / `String` / `CharStr` 共用 `lib/core/Str.shim.h`：数据通道是
`fwrite` / `fputc`（`char *` 是 `fputs` / `fprintf`），模板原始字节适配器是
`ct_str_emit_raw`（`ct_str_emit` 是其低层 sink，不再挂 `Str` / `String.printf`）；其余共享原语是
`ct_str_len` / `ct_str_find_n` / `ct_str_compare_n`。`ct_str_emit_cstr` /
`ct_str_write_cstr` 已删除。其余 `ct_str_*` 是 std 0.20.0 同名 recipe 的机械改名。
**不建 `CharStr.shim.h`**：`CharStr.m.ct` 的 prologue 直接 `#include "Str.shim.h"`，
因此 std 的 `CharStr.shim.h` 与本基座可以出现在同一个 TU。`D-036` 的改名理由是
`static inline` 没有导出符号、没有 ABI，而保留旧前缀会让两份 shim 在迁移窗口重定义同名函数。

**字节语义（LANG-52 起按通道分工）。**

| 调用 | 写入字节 |
| --- | --- |
| `Str s = "a\0b"; s.print()` | 3 字节（`fwrite`；数据通道保留 NUL） |
| `char *c = "a\0b"; c.print()` | 1 字节（`fputs`，首个 NUL 截断） |
| 各族 `println()` | 对应数据输出 + 恰好一个 `'\n'`（空输入只写换行） |

数据通道不解释 `%`；`CharStr.printf` 按 C `printf` 解释 `"100%%"` → `100%`，实参不检查，
责任在调用方；`Str` / `String` 已无 `printf` 成员。详见 §4.78。

**比较。** `CharStr.compare` / 自由函数 `str_compare` 按 `unsigned char` 字节序返回 -1 / 0 / 1
（C `strcmp` 契约）。旧 std recipe 按 `char` 比较，在有符号 `char` 平台对 ≥ 0x80 字节给出相反符号；
这是本窗口**唯一允许的语义修正**（D-036 U3）。`compare_ignore_case` 用写死的 ASCII 折叠替代
`strcasecmp`，不依赖 POSIX 特性宏。

**`--freestanding`。** 内置层不加载；`core::` import 报 D036-3，`char *` 方法没有候选时报 D036-6
（不是崩溃、不是静默空）。其它层类型名维持既有 unknown-type 诊断。

**诊断（本地标签，不新增 `E-` registry 码）。**

| 标签 | 触发 |
| --- | --- |
| D036-2 | `core::<Unit>` 在层根存在但不在加载集，或层根没有该单元 |
| D036-3 | freestanding 下的 `core::` import |
| D036-4 | 迁移期：包内映射与内置映射同名，load 时一条原始 stderr warning |
| D036-5 | 内置层成员 include 了同目录缺失的 `<base>.shim.h` |
| D036-6 | freestanding 下 `char *` 方法没有候选 |

v1.6.0 起 `CharStr` 还可按 **静态 type class** 在局部声明处物化；LANG-75 起宿主为
`const char *`（`CharStr cs = "...";` → `const char *cs`），并在字段声明处物化（见 §4.84）。
它仍不是运行时类型。

**不做。** `CharStr` 宿主之外的隐式 `char * ↔ Str` 转换、`Map<char *>` 键语义、
宽字符、vtable / ABI（静态映射零 vtable）。方法变参与模板字面量见 §4.82 / §4.83。

## 4.82 模板字面量：唯一入口 `.format()`（LANG-32 / LANG-37 / D-035，仅 ct-ast）

> **状态：v1.2。** LANG-32 建立模板；LANG-37 按所有者裁定把**唯一模板入口**收口到
> 字面量接收者的 `.format()`（返回 `String`），`print` / `println` 回归纯透传。
> 签名、渲染表与错误面以本节为准；裁定与备选见 [D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md)。

**触发。** 只有**普通字符串字面量**接收者上的 `.format()` 进入模板解析；字面量含占位或不含
占位均可（不含占位时等价 `to_string()` 的拷贝）。`print` / `println` / `printf` 不再解析
花括号：字面量里的 `{` / `}` 是普通字符；前两者按数据写出，`printf` 按 §4.78 的 C 格式通道。
变量接收者上的 `.format()` 不存在
（报 `no method`，D-035 A1）。

```ct
struct User { int age; String name; }

int main(void)
{
    char *who = "Ct";
    int n = 3;
    struct User u;
    u.name = "ann";
    u.age = 30;
    String s = "hi {who}, {u.name} is {u.age}, n={n}.".format();
    s.println_to(ct_str_stdout());
    s.release();
    "hi {who}".println();        /* 透传：输出 hi {who} */
    return 0;
}
```

输出：`hi Ct, ann is 30, n=3.`；随后一行 `hi {who}`——`print` / `println` 不展开。

**占位词法（本版）。**

| 形态 | 含义 |
| --- | --- |
| `{ident}` | 当前词法作用域的变量 / 参数 / 字段根 |
| `{a.b.c}` | 字段路径；只写 `.`，指针接收者先绑局部变量再用 `.` |
| `{{` / `}}` | 字面花括号（转义，仅在 `.format()` 语境生效） |
| `\{` / `\}` | **不是转义**，报 D035-4（提示改用 `{{` / `}}`） |
| `%` | 普通字符；`.format()` 的文本与占位值都不做 printf 解析 |

本版**只接受名字与字段路径**：调用、运算符、下标、字面量、`?.` / `->` 一律按 D035-4 拒绝
（`{1+}`、`{a b}`、`{xs[0]}`）。完整 `{expr}` 是 MVP 的有意收窄，扩展触发条件见 D-035 §2 D2.2
与 §11 errata。

**类型白名单与渲染。** 占位的静态类型按 `type_key` 归一后只接受下表；其它类型报 D035-2 并提示
先转换（如 `.as_str()`），不做隐式数值提升、不做 `char * ↔ Str` 互转：

| 类型 | 渲染 | 追加内核 |
| --- | --- | --- |
| `Str` | 按 `ptr` / `len` 全量字节（数据，不解析 `%`；`len` 权威，`\0` 不截断） | `ct_str_append(&sink, e.ptr, e.len)` |
| `String` | 同 `Str`（同一布局，不复制缓冲；`ptr == 0` 追加 0 字节） | `ct_str_append(&sink, e.ptr, e.len)` |
| `char *`（含 `const char *`） | `ct_str_len(e)` 字节（NUL 终止测量；首 `\0` 截断） | `ct_str_append(&sink, e, ct_str_len(e))` |
| `int` / `long` | 十进制（`long` 承接 `int` 提升） | `ct_str_append_int(&sink, (long)(e))` |
| `bool` / `_Bool` | `true` / `false` | `ct_str_append_bool(&sink, (int)(e))` |

NULL `char *` 的 `ct_str_len(NULL) = 0`，追加 0 字节，不崩（跨平台确定）。

**求值与展开。** 占位在当前词法作用域按源码顺序各求值一次；`.format()` 是**值表达式**，
展开为一个 GNU statement expression，结果为 owning `String`：

```c
/* "a {x} b"（x: int）展开示意 */
({ struct String __ct_fmtN = ct_str_alloc("a ", (int)((sizeof("a ") - 1)));
   ct_str_append_int(&__ct_fmtN, (long)(x));
   ct_str_append_lit(&__ct_fmtN, " b", (int)((sizeof(" b") - 1)));
   __ct_fmtN; })
```

- 首段字面量作为 `ct_str_alloc` 的初值；模板以占位开头（或无占位）时 alloc 空串。
- 后续段各一次追加；**单点分配**在首段，追加只 `realloc` 增长 payload（`refs` 不变，
  `ct_str_live` 不重复计数）。D2.7 的“零分配”承诺随 LANG-37 废止：模板路径必然分配
  `String`，这是 ARCH 登记的代价。
- OOM 时追加内核返回 -1 且不改 `dst`，展开序列保留已成功的前缀（与 `ct_str_alloc` 失败
  返回空句柄的既有降级一致，不 abort、不新增诊断）。
- `ct_str_alloc` 来自 `String` 单元；`ct_str_append*` 是 `Str.shim.h` 的 `static inline`
  内核（`ct_` 前缀、零导出）。纯字面 / 纯标量 / 纯 `char *` 的 `.format()` 也会把
  `String` / `Str` 层与 shim 带进产物。

**写出出口（纯写出，不解析）。** `.format()` 只产值；要写流，用 `Str` / `String` / `CharStr` 的
`print_to(out)` / `println_to(out)`：

```ct
pub void print_to(void *out)      /* 全量 ptr/len 字节；不解析 % 与花括号 */
pub void println_to(void *out)    /* 同上 + 一个 '\n' */
/* core::CharStr（char *）同签名：NUL 终止，映射 fputs / fprintf */
```

- 参数类型是 **`void *`**（不是 `FILE *`）：strict C 边界下 `FILE` 类型名不可见，`void *`
  两界通用；selfhost 侧传 `FILE *` 由 C 隐式转换承接。
- `Str` / `String` 的 `print_to` / `println_to` 用 `ct_str_write(out, p, n, newline)`
  （`Str.shim.h`，`fwrite` + 可选 `fputc`）；`core::CharStr` 直接映射
  `fputs((s) ? (s) : "", (FILE *)out)` / `fprintf((FILE *)out, "%s\n", ...)`；
  `out == NULL` 直接返回、不崩；错误被忽略（与 `print` 一致）。
- 标准流句柄 `ct_str_stdout()` / `ct_str_stderr()`（返回 `void *`），strict 下无需 include。
- `.println_to` 写出的是**数据**：`.format()` 结果里的 `%` / `%n` 原样落盘。
  `println` / `println_to` 都是数据通道；只有 `printf` 会再次解释 `%`。

**消歧（硬错，不猜用户意图）。**

| 字面量接收者 | 被调方 | 结论 |
| --- | --- | --- |
| 任意（含/不含花括号） | `.format()` | 模板展开 → `String`；实参必须为 0，否则报错 |
| 含花括号 | `print` / `println` / `printf` | 花括号按普通字符；前两者写数据，`printf` 走 §4.78 的格式通道 |
| 不含花括号 | 变参方法 | §4.83 的透传路径 |
| 不含花括号 | 非变参方法 | 普通调用；字面量接收者按编译期长度物化为 `Str`（`char *` 候选优先） |
| 任意 | 变量接收者 `.format()` | `no method`（模板只发生在编译期字面量上） |

**字面量接收者的 `Str` 兜底（R2）。** 仅当方法调用的接收者是**普通字符串字面量**、且可见的
`char *` 宿主（`map ... for type char *`，§4.81）没有该方法时，才把字面量物化为编译期定长 `Str`
视图；`char *` 候选优先，所以 `"a\0b".print()` 在加载内置层时仍是 1 字节（§4.81）。变量、参数、
返回值、字段、调用结果与任意 `char *` 指针表达式**一律不做** `char * → Str` 隐式转换。

**错误（本地标签，不新增 `E-` registry 码；位置指向字面量的 `"`）。**

| 标签 | 触发 |
| --- | --- |
| D035-1 | 占位根名字不在作用域（含字段路径无法解析） |
| D035-2 | 占位类型不在白名单 |
| D035-3 | `.format()` + 多余实参（`format() takes no arguments`） |
| D035-4 | 非法占位：`{}` / 未闭合 / 单个 `}` / 不是名字或字段路径 / `\` + 花括号 |
| D035-5 | 字面量接收者：`Str` 在但没有该方法，且没有可见 `char *` 绑定 |
| D035-6 | freestanding：字面量接收者需要 `Str` 视图（第二行）；`.format()` 需要 `Str` / `String` 层（第一行） |

D035-3b（模板语句不产值）随入口迁移**废止**：`.format()` 本来就是值位置用法。

**freestanding。** 不加载内置层时 `.format()` 报“needs the built-in 'Str' / 'String' layer”；
普通字面量接收者在没有任何 `char *` 候选时报 D035-6 第二行。不改 `print` / `println` 的零参
语义与变参内核。

**迁移（v1.2 tag 前）。** 一句话：**要格式化 → `.format()`；要打印 → 直接 `print` / `println`
（printf 语义）**。旧写法 `"…{…}".println()` 在新语义下打印字面花括号，属有意迁移；
旧模板里的 `%` / `%n` 作为数据由 `.format()` 保留，写出时用 `print_to` / `println_to`。

**不做。** `fmt` 前缀、`%s` / `%d` 作为源级模板语法、宽度 / 精度 / 进制、任意 `char * → Str`
隐式转换、通用 `String` 值插值（`String s = "x{n}";`）、`print` / `println` 之外方法的模板语义、
`format_into` 组合变体（单一职责：只有 `.format()`）。

## 4.83 方法可变参数（LANG-32 / D-035，仅 ct-ast）

```ct
#include <stdarg.h>

trait Sink { int add(int a, ...); }

struct Log { int base; } use Sink;

impl Sink for Log {
    int add(int a, ...) {
        va_list ap;
        int b;
        va_start(ap, a);
        b = va_arg(ap, int);
        va_end(ap);
        return self->base + a + b;
    }
}

int main(void)
{
    struct Log l;
    l.base = 40;
    Sink s = l;
    printf("%d\n", s.add(1, 1));      /* 42，经 vtable 派发 */
    return 0;
}
```

**允许的实体。**

| 实体 | `...` | 具名参数 |
| --- | --- | --- |
| 自由函数 | 已有（§4.22） | 至少一个 |
| struct 固有方法（`impl S`，含泛型实例） | 允许 | `self` 就是具名参数，故 `void show(...)` 合法 |
| 动态 `trait` / `pub trait` 方法（有 vtable） | 允许 | 同上（`self` 是锚点） |
| 泛型 trait 方法 | 允许 | 同动态 trait（实例化复制该标志，无特例） |
| `static` 方法 | 允许 | **仍要求至少一个显式具名参数**（没有 `self`） |
| `.m.ct` 静态 trait | 保持原状（§4.22） | recipe 必须原样转发 `...` |

**vtable 槽与定义。** 变参 trait 方法的槽拼写是 `ret (*)(void *, <具名参数...>, ...)`；impl 方法
定义与默认方法展开同样在最后一个具名参数后追加 `, ...`。槽顺序、偏移、vtable 数量与不加 `...`
时相同；`.m.ct` 的 wrapper 与 recipe 不变。

**签名一致。** trait 与 impl 的 `...` 必须一致，不一致报 D035-7（两个方向同一文案）。

**检查豁免（精确）。**

- **豁免**：`ct compile` / `ct build` / `ct check` / `--types` 对**变参方法的可变段**（实参序号
  `>= nparams`）不做 arity 上限、不做类型检查、不做 `ref` / `out` 检查；arity 下界是
  `got >= nparams`。
- **不豁免**：接收者类型、方法是否存在、具名参数的 arity 下界与类型、`ref` / `out` 注记、闭包
  实参的配对规则；`.m.ct` 的 forwarding 规则同样不豁免。非变参方法仍逐字做既有 arity / 类型检查。
- **闭包**：闭包实参不能出现在 `...` 尾部（C 变参与 `(fn, env)` 配对没有定义），报 D035-8。
- **提示**：第一次（每次编译器运行、每个被调方法名一次）把实参送进**方法**的变参尾部时，打一条
  **原始 stderr**（`ctc: warning: the '...' arguments of '<callee>' are passed through unchecked;
  types and count are the caller's responsibility`）。它不计入 `ct_diag_nwarn()`、不受
  `--check-level=error` 影响、不进 `--diagnostics=json`；自由函数与 `.m.ct` 静态 recipe 维持
  今天的静默。**这一段的错误在运行期才暴露，责任在调用方。**

**零具名参数与 `va_start`。** `void show(...)` 合法：impl 与默认体都发射为 `void *self, ...`，
所以 `self` 是 `va_start(ap, self)` 的锚点，不是「无法写」。泛型实例的方法按实例化复制该标志，
无特例。

**freestanding。** 方法变参只需要 C 变参，不依赖内置层；freestanding 下可用，D035-W1 照常。

---

## 4.84 静态 type class：`CharStr` 的局部推断（LANG-60 / D-058 / v1.6.0）

静态 mapping trait（`map trait T for type H`）是**约束（type class）**，不是运行时类型。
物化位置有两处：**局部声明 + 初始化式**（宿主从初始化式静态类型匹配，单宿主作回退；
[D-058](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-058.md) / [D-059](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-059.md)）与**字段声明**（LANG-75：单宿主由
声明直接取宿主，无需初始化式；多宿主字段为固定硬错）：

```ct
import core::CharStr;

struct Node {
    CharStr text;               /* 单宿主 type class：发射 const char *text; */
};

int main(void)
{
    CharStr cs = "some char";   /* 推断宿主 const char * */
    printf("%d\n", cs.len());     /* map trait CharStr for type const char * */
    struct Node n;
    n.text = "hi";
    return n.text.len();
}
```

生成 C 是 `const char * cs = "some char";`、`const char * text;` 与 `ct_str_len((cs))`：
不生成 struct / iface / vtable / 装箱，C ABI 只看到宿主类型。宿主从初始化式的静态类型匹配
该 trait 的 type-host 行；只有一个宿主时作回退。别名同样可用（§4.42.1）：
`import core::CharStr as cs; cs s = "x";`。

**可写拆分（LANG-75）。** `CharStr` 宿主为 `const char *`，收纳全部只读方法；三个原地写方法
`copy_from` / `move_from` / `fill` 归 `MutableCharStr`，宿主为 `char *`，方法签名带 `mut`
后缀（§4.46 SH-60 机制）：const 变量接收者调用可变方法在 `ct build` 是警告、在 `ct check`
是硬错，字面量接收者在 `ct check` 是硬错。同宿主多 map trait 的机制已支持，方法名不相交，
未限定调用无歧义，需要时用 `Trait::method` 消歧。

**字段位形态。** `struct Node { CharStr text; }` 合法，发射 `const char *text;`（同一降层，
发射器零新增）。一个 type class 有多个宿主（多条 `map trait T for type ...` 行）时，
字段声明无法唯一确定宿主，必须给固定硬错，不得静默默认第一个宿主。

固定诊断：

| 写法 | 诊断 |
| --- | --- |
| `CharStr cs;` | `the type class 'CharStr' needs an initializer to infer its host type; declare a concrete type instead` |
| `CharStr *p;`（局部或字段） | `a type class constrains a value; it cannot be a pointer` |
| `CharStr cs = 1;` | 初始化式与宿主不兼容（`initializer:` 类） |
| `CharStr f(CharStr s)` / 返回值 | `a static trait has no interface value`（参数 / 返回值不物化，另立卡） |
| 多宿主 type class 作字段 | `the type class '<T>' has more than one host type and cannot be a field; declare a concrete type instead` |
| `Vec<CharStr>` | `a static trait has no interface value`（容器元素不物化；异构容器不支持） |
| trait 无 type-host 行 | `the type class '<T>' has no host type; no static map binds it` |
| 多宿主且初始化式不匹配 | `cannot infer the host type of type class '<T>' from this initializer` |

**不做。** 动态接口值、fat pointer、异构 `Vec<CharStr>`、未初始化推断、隐式泛型参数、
参数 / 返回值的泛型物化（另立卡）。

## 4.85 显式 `unsafe` 边界（LANG-77 / M3，仅 ct-ast）

`unsafe` 是**调用边界标记**，不是 provenance 检查器（[memory-model](memory-model.md) §8.3）。
**关键字是上下文关键字**：`unsafe { … }` 在语句位置后接 `{` 时为区域；`unsafe` 写在函数/固有方法
定义声明位（`pub` 之后、`static`/返回类型之前）时修饰函数；其余位置仍是普通标识符
（`int unsafe = 3;` 合法）。`unsafe` 符号用于审计：`grep -n unsafe` 列出全部标记点。

- **区域透明**：`unsafe { … }` 不开新作用域，不新增清理层，不改变生成的 C；`own`/`defer`/
  `errdefer` 仍归外层块并在外层出口执行。空区域与嵌套合法。
- **函数修饰**：函数体整体是 unsafe 区域；调用方必须在 unsafe 区域/函数内调用它。
- **braceless 硬错**：`unsafe` 块只能出现在语句列表；`if`/`else`/`for`/`while`/`do`/`loop`
  的无花括号 body 直接报 `E-PARSE-024`（`an unsafe block cannot be the body of a brace-less
  '<kw>'; add braces around the body`），不补 `{}` 也不改 AutoDrop。
- **强制面只在 strict 单元**（默认 `c-boundary = strict`）：`c-boundary = allow` 的包是单元级
  隐式 unsafe，不要求逐点标记。
- **U1–U3（strict 单元，必须在 unsafe 块/函数内）**：
  - U1 调用 `.m.ct` 静态映射方法（如 `char *p; p.len()`）；
  - U2 调用声明为 `unsafe` 的 Ct 函数/固有方法；
  - U3 `void *` 或整数 → 指针类型的 cast（字面量 `0`/`0L`/`0x0` 是空指针常量，除外）；
    `T *` → `void *` 是安全方向，不算 U3。
- **safe 仍 safe**：Ct 自有 `T *` 解引用/下标/取字段、`own`/`delete`、容器 API、`*`/`&` 普通
  指针操作、`printf` 族；`T *` 解引用不要求 `unsafe`。
- **strict 既有硬错不豁免**：`#include`（本单元 shim 除外）、`extern`/裸 C 声明、函数式宏、
  `#ct-raw`、调用未声明 C 函数（含 shim 与 `malloc`/`calloc`/`realloc`/`free`）在
  unsafe 区域里仍是硬错。
- **诊断与迁移窗**：默认 `--unsafe-level=warn` 报 `W-LANG-002`（U1）/`W-LANG-003`（U2）/
  `W-LANG-004`（U3）；`--unsafe-level=error` 把同一诊断升为 `E-LANG-002/003/004`；
  `ct check` 不升级本族（显式例外）。2.0 默认硬错。

## 附录 A：历史编译器代际（已退役，仅追溯）

> **仅追溯，不作为当前差异模型。** 安装与构建只使用 §1.1 的两层：ct-ast 安装入口与
> `bootstrap/ct-ast` 冻结 seed。L0（`selfhost/l0/ctc.c`）、L1（`selfhost/l1/ctc.ct`）、
> L2（`selfhost/l2/**`）已在 SH-119 删除，v1.0.0 tag 可取回历史源码；本节保留它们的行为差异，
> 供读旧 issue、旧 battle 与历史 tag 时对照。当前行为一律以正文为准。

### A.1 三代模型与差异表

| 维度 | L0（`selfhost/l0/ctc.c`） | L1（`selfhost/l1/ctc.ct`） | L2（`selfhost/l2/**`） |
| --- | --- | --- | --- |
| 解析方式 | 单趟、行首关键字、按行透传 | 同一编译器的单文件 Ct 版，行重写 | 多单元行重写管线 |
| 定义顺序 | 必须先定义后使用 | 同 L0 | 旧管线规则 |
| 模块语法 | 不认 `namespace` / `pub` / `import` / `ct build` | 不认 | 认 |
| 接口数组 / 构造点装箱 | 不支持 | 不支持 | 支持（相对 L0 扩展） |
| `map` | 不支持 | 不支持 | 不支持 |
| `Drop` / `#line` / 泄漏诊断 | 不支持 | 不支持 | 支持 |
| 容量上限 | 固定上限表 | 固定上限表 | 旧管线额度 |
| 用途 | 差分 oracle / 引导种子 | 冻结种子（Phase 2 能力） | 回归 oracle（只修 bug） |

L0 命中不认识的构造时直接报错（`'namespace' is not supported by this compiler` 一类）；写种子
兼容代码时按「定义先于使用、构造与语句不同行、不用模块语法」约束。L2 是 Phase 3–8 的旧多单元
管线，能力冻结、只修 bug。

### A.2 接口多态的历史限制

- **L0 限制**：接口**数组**不支持，声明即 `die`；接口字段**不参与**构造点递归，`Node lhs;`
  声明后为空（`vt == NULL`），需自行赋值；装箱仅覆盖**语句赋值**（`s.lhs = v;`），**指定初始化式**
  （`Pair p = { .lhs = v };`）中的接口字段**不装箱**；**指针**接口字段（`struct T *x`）只支持派发，
  赋值保持原样（需要已有胖指针的地址，如 `s.x = &some_iface;`）。
- **L2 相对 L0 的扩展**：`selfhost/l2/**` 放开上一条的全部限制，并给出统一的「接口值 / 指向接口值
  的指针 / 接口值数组 / 接口指针数组」模型；装箱规则在赋值、构造点、`return`、实参四处完全一致。
  该形态表已移入 §4.8，作为 ct-ast 的现行行为。
- **struct 类型的数组字段**（`struct Duo { Num ab[2]; }`）L0 / L2 不支持；ct-ast 已支持
  （逐元素写 vptr，见 §6）。

### A.3 AutoDrop 在 L0/L2 的位置要求

- L0（`ctc.c`）不认识 `own`，会原样透传。
- L2 要求闭合 `}` 与 `return` 位于**行首**；行内形式（`b->n = 1; }`、`if (p) return 0;`）编译期
  报错——逐行注入无法把释放语句安全地放进条件分支。
- ct-ast 只对 `}` 保留行首要求，`return` 无位置要求（现行规则见 §4.9）。

### A.4 行重写管线与引导链（仅 L2）

- 跨行的方法调用语句不重写（按行处理）；函数签名的**参数列表**跨多行时同样不识别。
- 跨行的块注释 `/* … */` 只保护第一行：续行会被当作普通代码行处理，其中的 `self`、方法调用等
  照常改写（单行 `/* … */`、`//` 与字符串 / 字符字面量不受影响）。
- 单行函数体（`int f() { … }` 与函数头写在同一行）不处理，与 Phase 0 的按行改写一致；与构造
  **同处一行**的语句也不会被重写（`impl` 构造例外：方法体由块匹配整体抽取）。
- 文件作用域的对象 / 数组在 L2 用 `__attribute__((constructor))` 在 `main` 前补写 vptr。
- **引导链前置（v0-PH-87）**：当时 ct-ast 源码由 L2 引导编译，L2 不实现 v0-PH-84；把
  `pub enum NodeKind` 写进源码会让 L2 发射非法 C 而断链。原始输出见
  [battle/p87-kind-match](../battle/p87-kind-match/verdict.md) 与
  [证据](../test/probes/p87_l2_adt_evidence.txt)。v1-PH-0 的 seed cutover 后引导链改为
  `bootstrap/ct-ast`，该前置不再适用。

### A.5 链式构建器的 0.44.1 边界

0.44.1 时完整三段不能原样写出：第 2 段被单元矩阵挡住，第 3 段被 SH-73 与「返回局部接口值悬垂」
挡住。冻结的 L0 / L2 管线保持 0.44.1 的限制（`c.inc()->inc()` 在 L0/L2 上仍拒绝）；ct-ast 自
SH-75 / SH-110 起解除，现行规则见 §4.10.1。

### A.6 L2 的模块系统与诊断（原 §10 正文）

多文件模式（`ct build`）、`namespace`、`import`、`pub`、`Drop`、`#line`（含 `--line` / `--no-line`）、
泄漏警告与 `--diagnostics`，以及语义诊断（重复定义 / 签名不一致）都由 L2 / ct-ast 支持，L0 不接受。
这些语法的定义与实现记录见 [roadmap](roadmap.md) 的 Phase 2–5 与
[design/restore.md](history/design/restore.md)；归档的测试 fixture 见 `test/archive/`，
特性完整的旧实现见 git tag `overreach-oracle`。

### A.7 诊断与错误恢复的代际差异

- L0 **遇错即 `exit(1)`**，且**不产生任何警告**。
- L2 / ct-ast 先收集多个错误再报告，并输出泄漏警告与签名不一致告警。

### A.8 零散历史边界

- `namespace` / `pub` / `import` 在 L0 里才会被拒绝。
- 语句与构造分行：L0 才有按行限制。
- `static` 初始化：L0 走 `__ct_init` 构造器。
- 类型名改写：L0 种子不改写 `sizeof(Person)`。
- 命名空间前缀：曾移出 L0，Phase 2 在 `selfhost/l2/**` 恢复。
- `#ct-raw`：L0 / L1 按行透传，本来就会原样输出块内容。
- `out` 定值：L1 不做逐字段定值，也不建模短路表达式与跨过程定值。
- `String` 字面量：L1 发射 immortal 静态块。
