# 通用树/节点机制支持评审（2026-12-02）

| 项 | 值 |
| --- | --- |
| 基线 | `bc436270`（`ct v1.2.2`） |
| 日期 | 2026-12-02 |
| 席位 | REV（独立评审；未改代码、未改卡状态） |
| 对象 | Ct 对「通用树/节点机制」的支撑能力：递归结构、异构节点、容器嵌套、跨单元导出 |
| 方法 | 三个只读单元：A 历史卡与提案、B 机制/规范验证、C 黑盒多单元 PoC；构建与实验全部在 `/tmp`，断网 |
| 结论 | **设计与工程欠债兼有**；“泛型/递归本身做不了”不成立；跨单元泛型实例布局是主阻塞 |

> 本报告不针对 JSON。JSON 只是用户举出的参照物，实际诉求是**任意树形结构 + 异构节点 + 容器嵌套 + 导出给其他单元使用**。同样的墙会挡住 AST、DOM、配置树、表达式树。

---

## 1. 问题陈述与范围

用户多次尝试用 Ct 表达「树/节点」，每次都在临门一脚失败。需要回答：

1. 历次失败分别卡在哪一步，是语言能力不足还是工程未完成？
2. 这些失败是否指向同一处设计缺陷？
3. 一个语言要真正支撑通用树，最小必须满足什么？Ct 现状如何？

范围限于语言与编译器（`selfhost/ct-ast`）、核心库（`lib/core`）、规范（`docs/language-spec.md`）、相关 issue 卡与提案；不含 JSON 库实现本身。

---

## 2. 历次失败时间线

| 日期 | 载体 | 计划 | 卡点 | 性质 | 状态 |
| --- | --- | --- | --- | --- | --- |
| 11-19 | LANG-9 | 字段级 `pub` 与私有布局进 ABI | 解析器把 `pub int fd;` 原样发射，`cc` 报 unknown type，`ct` 却 rc=0 | 工程欠债 | 已修 |
| 11-23 | LANG-27 | Vec/Map 进入 Drop 胶水 | 两者是普通泛型 struct、无 `use Drop`，胶体退化为 `(void)_self;` | 语言缺口 | 已修 |
| 11-24 | LANG-28 | 树存储方案 B（B1–B8：预发射实例壳、payload glue、固有方法、`map binding`、表达式 `match`、外部 `ct-gen`） | 方案 B 的存储取舍在 P-4 重评中维持 A（arena + 索引）；B1/B3（预发射壳、ADT glue）未实现，递归 ADT 生成顺序与 payload UAF 因此在 B 下不可用 | 设计取舍 + 工程欠债 | 未修 |
| 11-24 | LANG-29 | 承接 LANG-28 的语言面，补 B1–B5 | 全部交付并 verified | 语言缺口 | 已修 |
| 11-30 | LANG-36 | owning 聚合体作容器元素 | 泛型实例方法体整段发射导致浅拷贝误报/UAF 漏报 | 工程欠债 | 已修 |
| 12-01 | LANG-43/44 | Option/Result 载荷、局部容器 autodrop | D34-8 推迟；字面 `{1, s.to_string()}` 仍不可编译 | 工程欠债 | 已修 |
| 12-01 | LANG-45 | 聚合初始化内方法调用 | `{}` 走 `N_RAW` 原样吐 C，clang 报 `no member named 'to_string'` | 工程欠债 | 已修 |
| 12-01 | LANG-46 | 接口值逃逸诊断 | 借用视图无寿命追踪，静默 UAR | 工程欠债（诊断） | 已修 |
| 12-01 | LANG-47 | `Str.ptr` 加 `const` | ABI/源码破坏面（非树） | 工程欠债（ABI） | 未修 |
| 12-02 | LANG-48/49 | ADT payload、静态工厂 `Str` 形参绑定 | 被当普通实参，§4.76 四类绑定点未含 payload | 工程欠债（实现 bug） | 已修 |
| 12-02 | LANG-50 | 导出头不完整实例应报 Ct 诊断 | 现在只到 `cc` 才失败，`ct check` 假绿 | 工程欠债 | 未修 |
| 12-02 | LANG-51 | 导出头泛型按值字段完整布局 | 模板单元归属、首次提及发射、头只前向、`inst_visible/host_hidden` | 工程欠债 + 设计缺陷（owner 规则自相矛盾）+ 规范例外（§4.51 把不完整头合法化） | 未修 |
| 12-02 | 外部提案 `2026-12-02-ct-lang-exported-generic-field-order.md` | 实例定义先于使用 / 独立实例头 / 至少 Ct 期诊断 | 与 LANG-51 同因，未受理 | 工程欠债（建议） | 未修 |

两轴说明：**性质**=失败归属（语言缺口 / 工程欠债 / 设计缺陷）；**状态**=截至 `ct v1.2.2` 是否已修。LANG-28 的“未修”仅指方案 B 未落地，其语言面阻塞已由 LANG-29 承接并 verified。

**流程欠债（已验证）**：LANG-51 标注 `blocked-by LANG-28 的 B1/B3`，但 B1/B3 已由 LANG-29 交付并 verified；该失效阻塞长期无人复跑，已由 `496321da` 纠正。这说明“卡状态”本身缺少复核机制——属于流程欠债，不是能力问题。

---

## 3. 根因分析

### 3.1 判定总表

| 候选 | 判定 | 证据 | 性质 |
| --- | --- | --- | --- |
| ① 实例定义归属（模板单元 vs 消费单元） | **成立（设计层最上游；非单点主因）** | 规范 §4.51 写“由模板所在单元发布到生成头”，但消费方才知道实参；LANG-51 §2.1 原话“模板单元无法知道 `Foo`”。但 `Pair<int>` 跨单元 rc=0，说明 owner 并非普遍失效；普通单元内嵌套实例失败（见 ⑧）只能由发射拓扑解释，故 ① 与 ⑧ 构成复合主因，分属设计层与工程层 | 设计缺陷 |
| ② 实例壳与布局分离 | **成立** | `x.h` 先 `struct Vec_String;` 再 `struct Holder { struct Vec_String v; };`，cc 报 `field has incomplete type`，`ct check` rc=0 | 工程欠债 |
| ③ 递归/自引用无法有限闭合 | **部分成立，但不是本质** | 非泛型 `Tree{Vec<Tree>}`、`enum Json{Arr(Vec<Json>)}` 均可编译运行；失败的是 `Node<T>*`（`expected a field name`）、`Vec<Tree<T>>`（`expected '>'`）与嵌套实例发射顺序 | 语言/parser + 工程 |
| ④ Drop 胶体依赖实例可见性 | **成立** | `Vec<String>` 的 helper 在消费方是 `static`，消费方仍调 `Vec_String_len`；导出 ADT 头里是 `static` 原型、`value.c` 是外部定义，`ld: _Value_release not found` | 工程欠债 |
| ⑤ 导出 ABI 与公开/私有布局切分 | **成立（有意妥协）** | `pub` 字段进头、全量在 `CT_UNIT_PRIVATE`；消费方 `sizeof(Vis)=4`、生产方 8，程序返回 252 | 设计缺陷 |
| ⑥ Option/Result 例外固化“头不完整” | **成立（设计层）** | 规范 §4.51 明写层头字段不完整、只留前向声明；实测 `Option.h` 生成 `struct Option_Foo { Foo value; }` 而 `Foo` 仅前向 | 设计缺陷 |
| ⑦ 类型应用语法不全（新增） | **成立** | `Node<T>*`、`Vec<Tree<T>>` 直接 parse 失败，与布局无关 | 语言缺口 |
| ⑧ 发射拓扑与去重（新增） | **成立（工程层并列主因）** | `struct C_int { struct P_int p; }` 先于 `struct P_int`；先 build q 再 build s，`p.h` 与 `r.h` 各一份 `Pair3_int` → `redefinition` | 工程欠债（进程内去重、无持久 owner 标记；具体触发待单步追踪） |

### 3.2 关键证据

**（1）导出头自相矛盾（已验证）**

```c
struct Vec_String;                        /* x.h:18 */
struct Holder { struct Vec_String v; };   /* x.h:20 */
```

`cc`：`x.h:20:23: error: field has incomplete type 'struct Vec_String'`；同一份源码 `ct check` 返回 0。这说明问题不在“能不能算布局”，而在“头文件把未定义的类型当成完整类型用”。

**（2）嵌套实例发射无拓扑（已验证）**

```c
struct C_int { struct P_int p; };   /* 先 */
struct P_int { int a; };            /* 后 */
```

`cc`：`field has incomplete type 'struct P_int'`。即使在普通 `.ct` 单元、无导出、无递归，只要实例嵌套就复现——所以“递归”不是根因，**实例布局的发射顺序**才是。

**（3）实例归属与去重（行为已验证；触发路径待单步追踪）**

- 单次 clean build：`Pair<int>` 只在模板单元 `p.h` 出现，跨单元使用 **rc=0**——说明 owner 规则并非普遍失效，问题集中在“实例作元素 / 导出按值 / 增量”这些边界。
- 先 `ct build q.ct`、再 `ct build s.ct`：`r.h:20 redefinition of 'Pair3_int'`（`p.h:18` 已定义）。源码核对：`ct_inst_find` / `ct_inst_add` 只在进程内 `ct_insts` 内存表去重（`selfhost/ct-ast/frontend/sym/Symbols.h.ct:800-825`、`3572-3630`），`emitted` / `carried` 是运行时字段、不跨进程；`shell_owned_here` 已有“模板属主头已定义则不再发”的判断（`selfhost/ct-ast/backend/emit/EmitDecl.h.ct:1980-2001`）。因此准确表述是：**进程内去重 + 缺持久化 owner 标记**；“缓存命中导致 `emitted` 未置位”的说法不准确，具体触发仍需单步追踪。
- `Vec<Pair<int>>`：`Vec.c` 只前向声明 `struct Pair_int` → incomplete。**实例作容器元素没有 owner**。

**（4）胶体：可见声明、找不到定义（已验证）**

导出 ADT 时，头里发 `static Value_retain/release` 原型，`.c` 里是外部定义，链接报 `_Value_release not found`。`inst_visible_in_unit` / `host_hidden` 让不可见实例的胶体退化为空，可见性一变化就断链。

**（5）ABI 双尺寸（已验证）**

`pub` 字段进公开头，私有字段只在 `CT_UNIT_PRIVATE` 下出现；消费方按 4 字节布局，生产方 8 字节，`sizeof` 与运行结果（252）都不一致。这不是“布局算错”，是**同一 tag 被允许有两种尺寸**。

**（6）规范把例外写成常态（已验证）**

§4.51 两处原文分别规定“由模板所在单元发布”与“层头文件里字段不完整，只留前向声明”。前者与消费方实例化矛盾，后者把“头不完整”合法化——`Option`/`Result` 正是靠这条豁免长期存活。

---

## 4. 通用性判据与 Ct 现状

| # | 判据 | Ct 现状 | 落档 |
| --- | --- | --- | --- |
| A1 | parser 类型应用：`Node<T>*`、`Vec<Tree<T>>` 可写 | **不满足**：分别报 `expected a field name`、`expected '>'` | 语言/parser |
| A2 | 递归/自引用布局可闭合（指针与容器两种形态） | **部分**：非泛型可；泛型实例跨单元不可 | 工程（布局） |
| B | 任何按值字段的布局处处闭合（含导出头） | **部分**：单单元可；导出头不可 | 工程 |
| C | 每个实例唯一定义、消费方可见 | **部分**：`Pair<int>` 跨单元可；实例作容器元素不可 | 工程 + 设计 |
| D | retain/release/drop 跨单元可链接 | **部分**：非泛型 Drop 可；ADT/泛型实例不可 | 工程 |
| E | 异构 ADT 含 owning payload 可跨单元导出 | **部分**：单文件可；跨单元不可 | 工程 |
| F | 容器可嵌节点/实例任意嵌套 | **部分**：`Vec<plain>` 可；`Vec<Instance>` 不可 | 工程 |
| G | 导出 ABI 自足、同 tag 同尺寸 | **不满足** | 设计 |
| H1 | 失败必须 fail-closed（构建期报错，而非交给 `cc`） | **不满足**：`ct check` 假绿 | 工程 |
| H2 | 诊断可行动（指出头/TU、实例名与下一步） | **部分**：现有只回传 `cc` 原文，无 Ct 侧归因 | 工程 |
| I | 增量/重复构建幂等 | **不满足**：二次 build 出现 `redefinition` | 工程 |
| J | 头文件自包含（include 依赖齐全、可独立编译） | **不满足**：`x.h` 引未定义实例；`x.c` 缺 `String_.h` | 工程 |
| K | owning 语义正确（retain/release/drop、ASan 干净） | **部分**：非泛型可；ADT/泛型实例胶体缺失 | 工程 + 设计 |

**`lib/core` 的假象（已验证）**：`Vec`/`Map` 内部是 `ct_buf *` 句柄，布局天然可闭合，所以单单元与核心容器一直“看起来没问题”。一旦用户定义自己的泛型实例并按值放进导出结构，问题立刻暴露。`Option`/`Result` 的“只前向”是规范主动豁免（⑥）。

---

## 5. 最小修复集合（按依赖排序）

1. **规范口径裁定**：明确实例 owner（消费方实参属主或独立实例头），重写 §4.51 的“模板单元发布”，并取消“不完整头合法”的例外（§4.51 的 Option/Result 条款）。
2. **ABI 决策**：公开/私有同 tag 同尺寸，或私有布局一律不透明句柄。
3. **fail-closed 诊断 + 无限环硬错**（LANG-50）：构建期失败必须由 Ct 报出，并给出实例名、所属头/TU 与下一步。
4. **（可与 1–3 并行）parser 类型应用**：支持 `Node<T>*` 与 `Vec<Tree<T>>`。
5. **定实例 owner**：按第 1 步规则实现唯一 owner 与发布路径。
6. **头发射拓扑 + 头自包含**：实例布局先于任何按值使用；补齐 include 依赖，保证每个头可独立编译。
7. **增量去重**：每实例 include guard 或持久化 owner 标记，跨进程/跨增量有效。
8. **胶体与可见性同源**：跨单元 `extern`，或同单元 `static` 副本；禁止“静态原型 + 外部定义”。
9. **门禁贯穿**：跨单元矩阵（Node/Tree/ADT payload/实例作元素/增量二次构建）进 `check-ast`，并跑 ASan。

**为什么 ABI 与诊断必须前置**：ABI 决定后面每个修复“按哪种布局收口”，先改发射顺序会在双尺寸前提下返工；fail-closed 诊断把“到 `cc` 才发现”变成“Ct 当场发现”，没有它，第 5–8 步每次都要靠人工读 `cc` 输出验证。parser 与 owner 可并行，因为前者只决定“能否写出类型”，后者决定“布局归谁”。

**可以不做（取舍）**

- JSON 专项支持：不需要，树机制通了 JSON 自然落地。
- 重开 arena/B 方案：单单元已证明泛型可用，问题在跨单元。
- COW/GC/反射、表达式 `match`/`yield`、跨线程 refcount、Map 性能优化。
- 生成 C 逐字节不变：LANG-51 §4 已声明不要求。
- 私有布局按值导出：可用不透明句柄（`Vec` 本身即此形态），不必为每种树强求按值。

---

## 6. 结论

**设计缺陷与工程欠债兼有，“泛型/递归本身做不了”不成立。**

- 语言核心能力（递归、异构 ADT、payload、容器级联）在 11-24 至 11-30 已基本补齐；单文件 `Json{Arr(Vec<Json>)}` 可编译、可运行、ASan 干净。
- 真正未建模的是**跨单元泛型实例的布局生命周期**：owner 规则自相矛盾（设计）、头依赖拓扑与去重缺失（工程）、胶体可见性不一致（工程）、ABI 允许同名双尺寸（设计）、Option/Result 例外把不完整头合法化（设计）。
- 此外还有两类独立问题：**parser 类型应用语言缺口**（`Node<T>*`、`Vec<Tree<T>>` 连写法都不成立，不能归入布局或 owner）与**流程欠债/状态漂移**（LANG-51 的失效阻塞长期无人复跑，已由 `496321da` 纠正，说明卡状态缺少复核机制）。
- 因此“屡次走不通”不是玄学，而是**每次都在同一个未建模的边界（实例归属 + 导出布局 + 发射拓扑）上翻车**；换任何树形需求都会重复。

---

## 7. 复现步骤与关键输出

环境：macOS + Apple clang、`ct v1.2.2`、`CT_CORE_DIR=<repo>/lib/core`、cwd 在 `/tmp`、断网。

```
sh selfhost/seed-ct.sh build /tmp/rc/ct
```

**PoC-1 单文件递归 ADT（已通过）**

```ct
enum Value { Null, Num(double), Text(String), Arr(Vec<Value>) }
```

`ct build` rc=0，打印 `num/arr`，ASan 无报告。

**PoC-2 非泛型递归树（已通过）**

```ct
struct Tree { int value; Vec<Tree> children; }
```

rc=0，运行正常。

**PoC-3 泛型自引用（失败）**

```ct
struct Node<T> { T value; Node<T> *next; }
```

parse 报 `1:31 expected a field name`。

**PoC-4 泛型树（失败）**

```ct
struct Tree<T> { T value; Vec<Tree<T>> children; }
```

parse 报 `expected '>'`。

**PoC-5 导出泛型按值字段（失败）**

```c
/* x.h 实际生成 */
struct Vec_String;
struct Holder { struct Vec_String v; };
```

`cc`：`field has incomplete type 'struct Vec_String'`；`ct check` rc=0。

**PoC-6 实例作容器元素（失败）**

```c
struct Vec_Pair_int;              /* Vec.c 仅前向 */
```

`cc`：`incomplete type 'struct Pair_int'`。

**PoC-7 导出 ADT 含 owning payload（失败）**

头里 `static Value_retain/release` 原型、`value.c` 外部定义；链接：`ld: _Value_release not found`。

**PoC-8 公开/私有布局双尺寸（失败）**

消费方 `sizeof(Vis)=4`，生产方返回 8 字节布局，程序退出码 252。

**PoC-9 跨单元 `Pair<T>`（通过，作为对照组）**

a 定义 `pub struct Pair<T> { pub T a; pub T b; }`，b 使用 `Pair<int>`/`Pair<String>`：rc=0，输出 `3 x`。说明**用户泛型 struct 本身可跨单元**，失败集中在“实例作元素/导出头闭合/胶体”。

**PoC-10 增量去重（失败）**

先 `ct build q.ct`、再 `ct build s.ct` → `r.h:20 redefinition of 'Pair3_int'`（`p.h:18` 已有）。

**PoC-11 非泛型带 String 的导出节点（通过）**

`pub struct Node { String value; int tag; } use Drop` 跨单元 rc=0，ASan 无 UAF（macOS 的 `detect_leaks` 不支持，泄漏维度未测）。

---

## 8. 本次评估未能验证的部分

- **未做**跨进程/跨语言（C 宿主）链接测试；`nm` 与 `ld` 只在单次构建范围内观察。
- **未单步追踪**增量重复定义的具体触发。已核对：`ct_inst_find` / `ct_inst_add` 仅做进程内 `ct_insts` 去重（`Symbols.h.ct:800-825`、`3572-3630`），`shell_owned_here` 有“模板属主头已定义则不再发”判断（`EmitDecl.h.ct:1980-2001`），`emitted` / `carried` 不跨进程；但“哪一步漏掉持久化标记”未逐帧验证。
- **未验证** gcc/Linux、`-O2`、裸机/freestanding 下的同类行为。
- **未验证** 泛型 enum（规范称不支持）与表达式 `match`/`yield` 的交互。
- **未做**性能评估（大量节点、深树、宽树）与泄漏检测（macOS ASan 不支持 leak）。
- **未复跑** LANG-29 的全部 B1–B5 证据；仅依据其 verified 状态与当前行为交叉验证。
- **未修改**任何代码、脚本或 issue 卡状态；所有生成物与日志在 `/tmp`。
