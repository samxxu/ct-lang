# REF-4 R4-0 · `pub` 声明清单

| 项 | 值 |
| --- | --- |
| 编号 | `REF-4` R4-0（不占 phase、不 bump、不打 tag） |
| 日期 | 2026-12-08 |
| 基线 | `222b11ef0`（v1.4.0 收口） |
| 性质 | **只读清单**：只扫描 `selfhost/ct-ast/**`，不改源码、不改版本 |
| 依据 | [REF-4 计划](ref4-pub-declaration-elision.md) · [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pub-declaration-elision.md) |
| 清单 | [`ref4-r0-pub-declarations.tsv`](ref4-r0-pub-declarations.tsv)（1,471 行，逐行分类） |
| 生成器 | `python3 tools/ref4_pub_inventory.py .`（只读；输出即上表 TSV） |

## 0 结论

| # | 分类 | 计数 | 处置 |
| --- | --- | ---: | --- |
| A | `dup_pub`：同文件定义同签名且定义也带 `pub` | **793** | 可删；27 条声明上方有文档，需先搬运或明确丢弃 |
| B | `dup_pub_sigdiff`：定义带 `pub` 但签名与声明不同 | **3** | TBuilder 的 `ct_tir_*`；删除前需确认（见 §3） |
| C | `pub_source`：同文件定义不带 `pub`，声明是唯一导出标记 | **654** | **不删**；删了 `is_pub` 丢失，`.h` 少原型、定义转 `static` |
| D | `pub_source_sigdiff` | **0** | — |
| E | `xunit_pub`：同文件无定义，另一 unit 的 `pub` 定义靠此声明发布 | **20** | **不删**；删了跨 unit 消费者看不到原型（B1） |
| F | `no_def`：全树无定义 | **1** | `LModule.h.ct:465 lmod_report_printed`；保留，另行立案清理 |
| G | `pub extern`（ABI-only） | **0** | — |
|   | 合计 | **1,471** | 可机械删除 793（文档/属性另计） |

字段含义：`cls` 见上表；`def_file:def_line` 是同签名定义；`sig_match` 是否同签名；
`attr` 声明是否带 `__attribute__`；`doc` 声明正上方是否紧贴注释块。

> R4-4 实测修正：786 条 `dup_pub`（R4-2 已删 `CallTemps` 7 条）中 254 条承载
> 定义前调用、自递归或跨 unit 门面签名，不可删；实际删除 532 条 + 3 条
> `dup_pub_sigdiff`。见 [R4-4/R4-5 执行报告](ref4-r4-r5-execution.md) §1。

## 1 扫描范围与排除项

- 对象：`selfhost/ct-ast/**/*.ct` 中**顶层、以 `pub` 开头、以 `;` 结尾、声明的是函数**的语句；
  顶层判定为花括号深度 0，忽略注释、字符串与预处理行。
- 排除 1：`pub trait` / `pub struct` 体内的方法声明（14 个 trait、若干 struct），按计划
  「`pub trait` 方法保留」不动；清单不把它们算作可删声明。
- 排除 2：12 条非函数 `pub` 声明——8 条 `pub struct X;` 前置标签、3 条全局
  （`g_plan` / `g_slice_used` / `g_pkg`）、1 条函数指针全局（`g_body_hook`）。
- 排除 3：`static` 函数的前向声明（R4-3 单独处理，清单只覆盖 `pub`）。

## 2 按目录

| 目录 | `dup_pub` | `dup_pub_sigdiff` | `pub_source` | `xunit_pub` | `no_def` | 小计 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `ast` | 18 | 0 | 2 | 0 | 0 | 20 |
| `build` | 27 | 0 | 79 | 0 | 0 | 106 |
| `cli` | 0 | 0 | 2 | 0 | 0 | 2 |
| `diag` | 6 | 0 | 33 | 2 | 0 | 41 |
| `emit` | 232 | 0 | 76 | 2 | 0 | 310 |
| `grammar` | 132 | 0 | 176 | 0 | 0 | 308 |
| `lex` | 57 | 0 | 1 | 0 | 0 | 58 |
| `lir` | 161 | 0 | 15 | 0 | 1 | 177 |
| `pkg` | 0 | 0 | 95 | 0 | 0 | 95 |
| `program` | 0 | 0 | 23 | 0 | 0 | 23 |
| `semantics` | 99 | 0 | 110 | 16 | 0 | 225 |
| `source` | 11 | 0 | 21 | 0 | 0 | 32 |
| `symbols` | 1 | 0 | 21 | 0 | 0 | 22 |
| `tir` | 49 | 3 | 0 | 0 | 0 | 52 |
| 合计 | 793 | 3 | 654 | 20 | 1 | 1,471 |

`emit` 与 `grammar` 占可删声明的 46%（364/793）；`semantics`、`lir`、`lex` 次之。
`pkg` / `program` / `cli` 没有一条 `dup_pub`：这些 unit 的 `pub` 声明都是唯一导出标记。

## 3 三类“看起来可删、其实不能删”

**B1：声明是多文件 `.h` 的原型来源。** `pub` 定义与声明在符号表里合并成一行，
`is_pub` 是**粘性**的（`ParseSupport.h.ct` 的 `ps_add_func`：声明带 `pub` 后，后续
不带 `pub` 的定义沿用 `is_pub=1`）。删掉声明后定义重新登记为 `pub=0`：
生成的 `.h` 少一个原型，生成的 `.c` 给该定义加 `static`。R4-1 用
`test/modules/split/impl_dog.h.ct` 与临时夹具复现了这一路径。

**B2：跨 unit 声明是头文件的发布点。** 20 条 `xunit_pub` 里，16 条是
`TypeCheck.h.ct:53-68` 的窄门面：定义在 `TypeInfer.h.ct` / `TypeInitRewrite.h.ct`，
消费方（如只 import `TypeCheck` 的 `TBuilder.h.ct`）靠 `TypeCheck.h` 里的原型编译。
删声明会把原型移到定义所在 unit 的头文件，只 import 门面 unit 的消费者不会跟着
拿到新头文件。R4-1 §3 给出静态证据。

**B3：签名漂移。** 3 条 `dup_pub_sigdiff` 全在 `TBuilder.h.ct:361-367`：
声明写 6/2 个参数，定义写 7/3 个（后者多 `void *symp`）。基线生成的
`bootstrap/ct-ast/TBuilder.h` 用的是**定义**签名，说明当前符号表行已被定义覆盖；
声明是陈旧源。它们可以删，但按「同签名」规则归入需确认一档，留到 R4-4 的
TBuilder 批次处理，R4-3 只动 `static` forward。

## 4 属性与文档

| 项 | `dup_pub` | `dup_pub_sigdiff` | `pub_source` | `xunit_pub` | 合计 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 带 `__attribute__` | 0 | 0 | 0 | 0 | **0** |
| 正上方紧贴注释块 | 27 | 1 | 121 | 3 | **152** |

- 当前全树 **0** 条 `pub` 声明带 GNU 属性；R4-1 V4 证明属性会原样进生成 C 的原型，
  所以这条为零是「可机械删除」的前提之一，后续新增属性声明必须重新扫描。
- 文档只在源文件里；注释不进生成物（R4-1 V5）。删声明会丢掉这 152 块中的对应文字，
  因此 R4-4 每批必须先搬运注释、或由 REVIEW 明确同意丢弃，再删声明。
- `CallTemps` 的 7 条（R4-2 样板）文档/属性均为 0，可直接删。

## 5 抽样核对（`file:line`）

| 声明 | 类 | 依据 |
| --- | --- | --- |
| `ast/CallTemps.type.ct:60-66` | `dup_pub` | 定义在 `:75-118`，7 条同签名同 `pub`；R4-2 样板 |
| `ast/Arena.type.ct:181` `arena_get` | `pub_source` | 定义 `:296` 不带 `pub`；删了 `Arena.h` 少原型 |
| `ast/Arena.type.ct:188` `arena_node` | `pub_source` | 定义 `:265` 不带 `pub` |
| `semantics/TypeCheck.type.ct:53` `tc_is_iface_type` | `xunit_pub` | 定义 `semantics/TypeInfer.type.ct:103`；声明签名少 `self` |
| `lir/LModule.type.ct:465` `lmod_report_printed` | `no_def` | 全树无定义、无调用；先保留 |
| `tir/TBuilder.type.ct:361` `ct_tir_shadow_unit` | `dup_pub_sigdiff` | 定义 `:2874` 多一个 `void *symp` |

## 6 复现

```console
$ python3 tools/ref4_pub_inventory.py . > /tmp/ref4-r0.tsv
$ wc -l /tmp/ref4-r0.tsv
1472 /tmp/ref4-r0.tsv
$ awk -F'\t' 'NR>1{c[$4]++} END{for(k in c) print k,c[k]}' /tmp/ref4-r0.tsv | sort
dup_pub 793
dup_pub_sigdiff 3
no_def 1
pub_source 654
xunit_pub 20
```

（TSV 首行是表头，故 `wc -l` 比清单多 1。）

## 7 对 R4-2/R4-3/R4-4 的输入

1. R4-2：`CallTemps` 7 条均 `dup_pub`，`attr=no`、`doc=no`，可整块删。
2. R4-3：`TBuilder` 的 4 个 `static` 前向不在本清单；按 R4-1 的调用图规则单独判定。
3. R4-4：只从 793 条 `dup_pub` 里按 unit 取；先跳过 27 条带文档的，直到注释处理完；
   每批都要用 R4-1 V6 的顺序检查（声明顺序与定义顺序不同的 unit 会改 `.h` 原型顺序，
   `.abi.h` 已排序、hash 不变）。
