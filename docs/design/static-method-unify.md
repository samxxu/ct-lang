# CT 静态方法调用统一为 `::` —— ARCH 方案设计

| 项 | 值 |
| --- | --- |
| 仓库 | `/Users/samxx/dsh-ws/ct-lang` |
| 基线 | `HEAD 7393010c4`（tag `v1.4.0` 已发布；`CTC_VERSION "1.4.0"`，`selfhost/ct-ast/main.ct:60`；发布记录 `CHANGELOG.md:5`） |
| 性质 | 破坏性语言语法变更 + 首个试点（Arena） |
| 状态 | 设计稿；**未修改仓库任何文件**；原型与命令全部在 `/tmp` |
| 被测编译器 | 由冻结 seed 现场构建：`cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctseed/ct`，0 warning，`ct v1.4.0` |
| 决议落点 | [D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md)（2026-12-09）：`v1.5.0` MINOR、直接改名（无仓外 C 消费者）、恢复 `v1-PH-5`（PN-7 登记偏离）；§7 的 Q1/Q2/Q3/Q5/Q6/Q7 已裁定；**`arena_node` 不保留，改为实例方法 `a->node(i)`（2026-12-09 所有者改判）**；**删除 `pub trait ArenaOps`（`alloc` 并入 `make_node`），公开方法面正好 5 个固有方法（2026-12-09 所有者确认）** |
| 使用注意 | 本报告基线为 `7393010c4` / `v1.4.0`；落点工作树为 `main@dc2c11799`（`v1.4.1` 收口前），行号可能漂移。迁移计数与夹具名以 v1-PH-5 卡 §2/§3.1 为准（`arena_node` 4915/42；卡内夹具为 `330_static_colon` / `static_colon.sh` 等，本报告 §6.4 的 326/327/328 为草案名） |

---

## 0. 结论摘要

1. **语法可以统一，且不引入新文法形状**：`Type::name` / `Type<Args>::name` / `ns::Type::name` 全部落在现有 `parse_qual_path` 的段扫描上；泛型形态 `Type<Args>::name` 今天**已经是** `::`（`selfhost/ct-ast/grammar/Expr.h.ct:2594-2596`），不需要改。
2. **真正的设计冲突只有两处**：
   - 2 段 `X::name(...)` 现在已被“类型名→其命名空间自由函数”占用（`Point::size(p)` → `app_size`，测试 `test/modules/ns_qual/src/main.ct:9` 钉住）。静态固有方法必须在这条规则**之后**兜底，而不是并列。
   - 3 段 `ns::Trait::method(...)` 现在已被 P20-01 的“receiver 显式”形态占用（`a::ALen::len(s)`，`test/modules/p20_qual_arity/ok.ct:10`）。必须用 `.m.ct` 的宿主种类（`ns_host` / `type_host`）区分“无 receiver 的命名空间宿主调用”和“有 receiver 的类型宿主调用”；实测 `probe::Q::g(42)` 现在会被当成 receiver 显式调用并报 `arity mismatch`。
3. **Arena 试点被一条现行规则整体挡住**：private struct 上的 `pub` 方法在声明处就被拒（`selfhost/ct-ast/grammar/Parser.h.ct:6463-6468`、`:6687-6692`）；非 `pub` 方法跨单元调用又被拒（`Expr.h.ct:2608-2613`、`:2747-2752`）。S0 已用当前编译器逐项复现（§4.1）。**Arena 试点要么先放宽这条可见性规则，要么不能做**——这是本方案唯一必须由所有者/EDITOR 拍板才能继续的前置。
4. **ABI 面“零增减”，5 项全部方法化（Option A）**：把 `arena_get/arena_alloc/arena_nnode/arena_truncate/arena_node` 全部改写成 `Arena::get` / `a->make_node` / `a->nnode` / `a->truncate` / `a->node`，并**删除 `pub trait ArenaOps`**（`alloc` 的逻辑并入 `make_node`）。生成头仍恰好 5 个外部声明（D-045 的 Arena cap 5 不变），且 5 个名字**全部**是 `ct_ast_Arena_*`，不再有 `ct_ast_arena_node`，也不再有 `ArenaOps_iface` / `ArenaOps_vtbl`。`arena_node` 的 4915 处 / 42 单元调用点全部迁移到 `a->node(i)`；实测接收者是函数返回/临时量的点为 **0**，见 §5.2。
5. **`--opaque` 的旧计数不能当“达标”证据**：实测 `Arena methods 1 (cap 5)`，而头里有 5 个外部函数；原因是 `tools/module_check.py:78` 的 `IMPL_RE` 只认 `impl Trait for Type`，固有 `impl Arena {}` 的方法完全不计。修复分两步：工具加 `INHERENT_IMPL_RE`，并**删除 `ArenaOps`**，使 Arena 变成 5 个固有 `pub` 方法 + 0 个 trait 原型 = **5 (cap 5)**（见 §3.3、[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md):48,53）。
6. **版本落点**：不能进 `v1.4.1`（该版明文“不改语言语法、不改 C ABI”，`docs/planning/v141-json-p4-fixes.md:7`）。建议新开 `v1-PH-5`，收口 `v1.5.0`（破坏性 MINOR；先例 `v1.3.0`，`CHANGELOG.md:121-125`），并由所有者签一条 decision 明确“不升 MAJOR”。排期与 bootstrap 的先后顺序见 §6。

---

## 1. 现状锚点（逐条给精确位置）

### 1.1 非泛型静态调用（`Type.name(args)`）

| 项 | 位置 | 说明 |
| --- | --- | --- |
| 入口 | `selfhost/ct-ast/grammar/Expr.h.ct:2673` | `pp_struct_static()` 函数头；由 `pp_ident()` 在 `Expr.h.ct:3876-3879` 调用 |
| 识别形状 | `Expr.h.ct:2729` | `if (tok == ".")`，随后必须是 `T_ID`（`:2731`）和 `(`（`:2739`） |
| 接收者解析 | `Expr.h.ct:2687-2710` | 裸 token 先 `bares.resolve_type_text()`（`:2701`），再 `adt.find_struct()`（`:2704`）；LANG-2 的 namespace 解析就在这里 |
| 方法查找 | `Expr.h.ct:2745` | `inst_static_method("struct <sres2>", sm2)` |
| 可见性拒绝 | `Expr.h.ct:2747-2749` | `smi2 == -2` → `static method is private to its unit` |
| 不存在拒绝 | `Expr.h.ct:2750-2752` | `'%s' has no static method '%s'` |
| 节点形状 | `Expr.h.ct:2783-2792` | `N_MCALL`，`aux = 11`，`text = "struct <Type>"`，`text2 = method` |
| 解析器实现 | `selfhost/ct-ast/grammar/ExprInstantiate.type.ct:744-800` | `inst_static_method()`；`:750` 要求 `"struct "` 前缀；`:790` 只接受 `c`（static）标记；`:792-796` 再次做单元可见性判定 |
| 声明侧 | `Parser.h.ct:6446-6454` | `pub` / `static` 的读取顺序；`static` 只能进固有 impl |

### 1.2 泛型静态调用（`Type<Args>::name`）

| 项 | 位置 |
| --- | --- |
| 入口 | `Expr.h.ct:2582` `pp_tmpl_static()`；`pp_ident()` 在 `:3871-3875` 先走它 |
| 形状判定 | `selfhost/ct-ast/grammar/ExprInstantiate.type.ct:802` `static_call_ahead()` |
| `::` 强制 | `Expr.h.ct:2594-2595`：`expected '::' after the instance type` |
| 节点 | `Expr.h.ct:2660-2668`，`N_MCALL aux = 11` |

**结论**：泛型形态已经是目标形态；`Vec<int>::from(...)` 实测可用（§4.1 的对照；`Vec<int>.from(...)` 报 `use of an undeclared variable`）。

### 1.3 静态 trait 宿主与 P20-01（`Trait::method(recv, ...)`）

| 形态 | 位置 | 说明 |
| --- | --- | --- |
| `Trait::method(recv,...)`（receiver 显式，type host） | `Expr.h.ct:7149-7196` | 要求 `traits[st].is_static`（`:7173`）；`form = 5`（`:7192`） |
| `ns::Trait::method(recv,...)`（带命名空间） | 同上，`nseg != 2` 分支 `Expr.h.ct:7167-7172` | 也走 form 5 |
| form 5 的落地 | `Expr.h.ct:2977-3088` `pp_qual_recv()` | 第一个实参是 receiver（`:2986-2990`），节点 `aux = 6`（`:3012`） |
| 现有正例 | `test/modules/p25_static_argtype/ok.ct:9`、`test/modules/p20_qual_arity/ok.ct:10` | `probe::P::probe_find(...)`、`a::ALen::len(s)` |

### 1.4 命名空间形态

| 形态 | 位置 | 说明 |
| --- | --- | --- |
| `ns::func(...)` | `Expr.h.ct:7123-7127`，`:7251-7254` | `find_func("<qpath>_<last>")`，`form = 1` |
| 类型名当命名空间（2 段） | `Expr.h.ct:7130-7148` | `Point::size(p)`：取 `Point` 的 C 名到最后一个 `_` 作前缀，得 `app_size` |
| `ns::Trait.method(...)`（命名空间宿主） | `Expr.h.ct:7095-7122`，builder 在 `:2858-2923` `pp_qual_trait_ns()` | 只接受 `.`（`:2865-2866` 否则 `a static trait has no interface value`）；`form = 3` |
| `ns::method(...)`（trait 段省略） | `Expr.h.ct:7197-7249`，builder 在 `:2924-2975` `pp_qual_elided()` | 唯一命中才放行，`form = 4` |
| `Trait::ns` 取值 | `Expr.h.ct:7259-7330` | `form = 2` |
| `Type::Member` 取值（LANG-15/SH-18） | `Expr.h.ct:3123-3147` | 非调用路径走 `find_qualified_global`（`:3125`），`form = 0` |

### 1.5 三条错误路径（精确文案与位置）

| 文案 | 位置 | 触发 |
| --- | --- | --- |
| `no function of that name in that namespace` | `Expr.h.ct:7248` | `::` 调用走完 form 1/4/5 都没命中；实测列号指向方法名后的 `(` |
| `no variable of that name in that namespace (qualified type names are not supported; use the bare name or an alias import)` | `Expr.h.ct:3140-3142` | `ns::Type.member`（点形态）；`qf == 0` 且全局变量解析失败 |
| `use of an undeclared variable` | `Expr.h.ct:3813`；诊断码 `E-PARSE-004`（`selfhost/ct-ast/diag/DiagRegistry.type.ct:33`） | `pp_name_value()` 兜底：名字既不是函数值也不是宏 |
| LANG-7 补充 | `Expr.h.ct:2847-2851` | receiver 是类型名但 `.method(` 不能解析：`static method '%s' cannot be resolved: '%s' is a type name, not a variable` |

### 1.6 Arena 的现状

| 项 | 位置/值 |
| --- | --- |
| 结构体 | `selfhost/ct-ast/ast/Arena.type.ct:170-179`：`struct Arena { struct Node *nodes; int nnode; int nodecap; } use ArenaOps;`（**非 `pub`**；现状，试点删除 `use ArenaOps`，见 §4.3） |
| trait | `Arena.h.ct:160-166`：`pub trait ArenaOps { int alloc(int kind, int line); }`（**现状；试点删除**，`alloc` 并入 `impl Arena::make_node`，见 §4.3） |
| 单例 | `Arena.h.ct:181`、`:291-296`：`pub struct Arena *arena_get(void)`，`static struct Arena g_arena` |
| 节点读取 | `Arena.h.ct:188` `pub struct Node *arena_node(...)`；`NodeRef.h.ct:14-17` |
| 自用包装 | `Arena.h.ct:284-286`：`arena_nnode` / `arena_truncate` / `arena_alloc`（现状；`arena_alloc` 的 2 个调用者迁到 `a->make_node`） |
| 生成头 | `bootstrap/ct-ast/Arena.h:435-439`：5 个 `ct_ast_arena_*` 声明（**现状**；试点后全部变 `ct_ast_Arena_*`，见 §4.3） |
| 模块清单 | `selfhost/ct-ast/ast/module.toml`：`exports = ["Arena", "NodeRef"]` |
| 类型分类 | `selfhost/types.tsv:34`：`ast Arena session`（`--two-instance` 要求夹具） |

---

## 2. 统一语法设计

### 2.1 目标文法

```
static-call := type-path "::" IDENT "(" args ")"
type-path   := IDENT ( "::" IDENT )*            // ns::Type 或 Type
             | IDENT "<" type-args ">"          // 泛型实例（保持现状）
```

- 非泛型：`Type::name(args)`、`ns::Type::name(args)`。
- 泛型：`Type<Args>::name(args)`（现状不变）。
- **不把** `Type.name` 作为兼容形态；命中时给迁移诊断（§2.3）。
- **不改** 值位置限定名 `Type::Member`（无 `(` 时仍走 form 0）。
- **不改** ADT 构造 `Shape.Circle(...)`（见 §7-Q2；它不是静态方法，且 `adt_ctor_ahead()` 在 `ExprAdtCtor.h.ct:68-119` 里只认 `.`，在 `parse_postfix()` 的 `Expr.h.ct:6819` 先于一切表达式解析被认领）。

### 2.2 解析优先级与二义规则

实现位置：`Expr.h.ct:7004` `parse_qual_path()`。它已经负责收集任意长度段、`qpath`（下划线形）、`cname` 和 `form`（`Expr.h.ct:7040-7090`）。新增一个 `form = 6`（类型静态方法），并把“命名空间宿主的 `::` 调用”并入 form 3 的 builder。

`X::name( ... )`（`is_call == 1`，`nseg >= 2`）的判定顺序**必须**固定为：

| 序 | 规则 | form | 证据/理由 |
| --- | --- | --- | --- |
| 1 | 自由函数：`find_func("<qpath>_<name>")`；`nseg == 2` 时再按“类型→其命名空间前缀”重试 | 1 | `Expr.h.ct:7123-7148`；`test/modules/ns_qual/src/main.ct:9` 依赖它（`Point::size` → `app_size`） |
| 2 | **类型静态固有方法**：把 `seg[0..nseg-1)` 解析成 struct，且 `inst_static_method` 命中且 `c`（static） | **6（新）** | `inst_static_method` 在 `ExprInstantiate.h.ct:744-800`；本方案唯一新增分支 |
| 3 | **命名空间宿主的静态 trait**：`seg[nseg-2]` 解析成 static trait，且该 trait 的 map 行 `ns_host == 1`，且方法名匹配 | **3**（`::` 入口） | `MapTable.ns_host`（`selfhost/ct-ast/program/MapTable.type.ct:54`）；builder 复用 `pp_qual_trait_ns`（`Expr.h.ct:2858-2923`） |
| 4 | 命名空间宿主省略 trait 段：`ns::method` 唯一命中 | 4 | `Expr.h.ct:7197-7249`；现有 `probe::apply(...)`（`test/modules/p25_static_closure/q4.ct:8`） |
| 5 | 类型宿主的 receiver 显式：static trait 且 `type_host == 1` | 5 | `Expr.h.ct:7149-7196`；`a::ALen::len(s)`、`probe::P::probe_find(...)` |
| 6 | 否则 | — | `no function of that name in that namespace`（`Expr.h.ct:7248`） |

三条二义规则：

1. **类型静态方法 vs 同名自由函数（2 段）**：`X` 是类型时，序 2 命中即取方法；序 1 只在序 2 未命中时回退。也就是说，类型自己的同名静态方法**遮蔽**“通过类型限定到达的同命名空间自由函数”。逃生写法是显式写命名空间 `ns::name(...)`（序 1 对 2 段命名空间限定直接命中）。这条规则必须在 spec 里写死，否则 `Point::size` 与 `Point::stat` 两种语义无法共存。
2. **命名空间宿主 vs 类型宿主（3 段）**：只看 map 行的 `ns_host` / `type_host`，**不看实参个数**。实测反例：`probe::Q::g(42)` 在现状下被 form 5 抢走并报 `arity mismatch: 'g' takes 1 argument(s), 0 given`（§4.1 原始输出），说明仅靠 arity 无法区分。
3. **trait vs struct 同名（3 段）**：序 2（struct）先于序 3/5（trait）。若同一 C 名同时登记为 struct 和 trait（理论可能），struct 胜出；需在 spec 注明。禁止静默二选一之外的第三种行为：只要序 1 与序 2 同时“有声明”，当前规则已给出确定结果（序 2 胜），不新增歧义错误。

**接收者解析（序 2 的具体算法）**：

```
若 nseg == 2:  t = resolve_type_text(seg[0])          // 裸名 / import alias
否则:          t = join(seg[0..nseg-1), "_")            // ns::Type -> ns_Type
              若 t 不是 struct: t = resolve_type_text(seg[nseg-2])
ibase = "struct " + t
m = inst_static_method(ibase, seg[nseg-1])
```

注意 `core::utf16::U16String::from_utf8` 会被 `parse_qual_path` 在 `Expr.h.ct:7087-7089` 去掉 `core_utf16_` 前缀；新分支必须基于 `seg[]` 重新拼类型名，**不要**复用被改写的 `qpath`。

### 2.3 `Type.name` 硬切后的诊断

三种旧形态都要报错，但文案要能直接给出迁移写法（全部在 `pp_struct_static` / `parse_qual_path` 内，不落到 C 编译器）：

| 旧写法 | 现状 | 硬切后建议文案（固定文本） | 插入点 |
| --- | --- | --- | --- |
| `Type.name(args)`（非泛型，方法存在） | 编译通过，落 `ct_<ns>_<Type>_<name>` | `'.' is not the static call form; write 'Type::name(...)'` | `Expr.h.ct:2729` 分支，在 `inst_static_method` 命中后改为 `ct_sem_error`（而不是构造 N_MCALL） |
| `Type.name(args)`（方法不存在） | `'%s' has no static method '%s'` | 保持原文案（它已准确） | `Expr.h.ct:2750-2752` |
| `Type<Args>.name(args)`（泛型） | `use of an undeclared variable`（实测列号指向 `.`） | `generic static methods use '::'; write 'Type<Args>::name(...)'` | `static_call_ahead()`（`ExprInstantiate.h.ct:802`）返回“点形态”信号，或 `pp_ident` 在 `Expr.h.ct:3871` 前做一次同类 lookahead |
| `ns::Type.name(args)` | `no variable of that name in that namespace (qualified type names are not supported; ...)` | 若 qualifier 能解析成类型且 `name` 是静态方法：`write 'ns::Type::name(...)'`；否则保留原文案 | `Expr.h.ct:3123-3142` 的 `!is_call` 分支 |
| `Type<Args>.name(...)` 解析失败但泛型模板名 | 同上 | 同上 | 同上 |

硬切口径：**只有** `Type<Args>::name` 这种本来就正确；其余旧写法一律是硬错，不保留 warning 过渡期（所有者已定）。

### 2.4 是否影响 `Type::Member` 取值（LANG-15 / SH-18）

不影响，且必须写进判据：

- `parse_qual_path()` 只在 `is_call`（`Expr.h.ct:7090`）为真或后面紧跟 `(` 时才进入新增分支；`Type::Member` 无 `(`，继续走 `pp_qual()` 的 form 0（`Expr.h.ct:3123-3146`）。
- 现有正例必须零回归：`test/ast/271_qualified_enum/prog.ct:10`（`Code::CODE_BAD`）、`test/ast/272_qualified_enum_xunit/prog.ct:7`、`test/ast/273_qualified_type/prog.ct:7`、`test/ast/p72_qualified.sh`。
- 新增负例：`Type::CONST (`、`Type::method`（不带调用）——后者应保持“不是变量”的既有诊断，不新增“方法值”语义。

### 2.5 实现切片（避免三份重复逻辑）

现状把同一段“静态调用构造”写了三遍：

- `pp_tmpl_static`：`Expr.h.ct:2582-2671`
- `pp_struct_static` 的点分支：`Expr.h.ct:2739-2793`
- 新增 form 6 还要一份

建议先抽一个 `pp_static_call(const char *ibase, const char *sm, int line, int col)`，承载：

1. `inst_static_method` + 可见性 `-2`/`< 0` 诊断；
2. `str_formal_present` → `strview_rewrite`（`Expr.h.ct:2618-2624`）；
3. `check_refout_arg`（`:2627-2638`）；
4. 变参尾 `vararg_closure_tail` / `vararg_warn`（`:2642-2653`）；
5. `map_arity`（`:2656-2659`）；
6. `N_MCALL aux=11` 节点（`:2660-2669`）。

然后 `pp_tmpl_static`、form 6、以及“点形态→迁移错误”的旧分支都只调用它。这样 Arena 试点与 `U16String::from_utf8` 的 `Str` 形参绑定行为完全一致，不会出现“泛型能绑、非泛型不绑”的分裂。

### 2.6 `docs/language-spec.md` §4.51 需要修改的段落清单

§4.51 标题在 `docs/language-spec.md:2630`。必改项：

| 行 | 现文（摘要） | 改为 |
| --- | --- | --- |
| `:2656-2659` | “泛型实例的调用面是 `Type<Args>::name(args)`；**非泛型 struct 的静态方法用 `Type.name(args)`**（`Counter.make()`），写 `Counter::make()` 会报 `no function`。” | 非泛型用 `Type::name(args)`；删除“写 `::` 会报 `no function`”；补一句 `.` 形态为硬错及迁移文案 |
| `:2659-2660` | “`static` 只能进固有 impl…” | 保留；补“私有 struct 的可见性规则见新 decision”（若采纳 §4.2 的放宽） |
| `:2661-2663` | “v0.53.2 起接收者按类型解析…`Box.make(...)` … 跨单元同样写裸名 `Box.make(...)`” | 改为 `Box::make(...)` 与 `lib::Box::make(...)`；保留“不存在的类型名仍是硬错” |
| `:2646-2649` | 固有方法静态派发（实例方法） | 不改 |
| `:2664-2668` | `Vec<T>::from` | 不改（已是 `::`） |

同批必须改的**非 §4.51** 行（它们把点形态写成了语言事实）：

| 文件:行 | 现文 | 动作 |
| --- | --- | --- |
| `docs/language-spec.md:3434` | “工厂仍用点形式 `U16String.from_utf8(Str)`” | 改为 `U16String::from_utf8(Str)`，删“点形式”限定 |
| `docs/language-spec.md:3450` | `U16String.from_utf8("abc")` | `::` |
| `docs/language-spec.md:3455-3456` | `U16String.from_utf8` / `from_utf16` / `String.from_utf16` | `::` |
| `docs/language-spec.en.md:3282,3286-3287,4270,4291,4297` | 同上英文版 | 同步 |
| `docs/tutorial.md:585,624,1729,2572,2579,2590`、`docs/tutorial.en.md:651,693,1935,2902,2909,2920` | 教程示例 | 同步 |
| `lib/core/README.md:90` | “`U16String.from_utf8(Str)`（点形式；`类型::静态方法` 的限定调用不在本语言面内）” | **必须删掉“不在本语言面内”**，改 `::` |
| `lib/core/README.en.md:107` | 同上 | 同步 |
| `docs/glossary.md:62` | `libc::Env.get("HOME")` | `libc::Env::get("HOME")` |
| `docs/proposals/defect-namespaced-static-method.md:157-159` | “不放宽限定类型名（`lib::Box.make`）” | 加“已被 v1-PH-5 取代”的注记（历史提案不改正文） |
| `docs/proposals/pointer-free-v2.md:325` | `U16String.from_utf8` | 同步或加注 |
| `examples/55_c_boundary_shim/README.md:10` | `lib::Io.clear()` | `lib::Io::clear()` |
| `docs/phases/v0-PH-80/card.md:47,379`、`docs/phases/v0-PH-30/card.md:264` | 历史冻结卡 | **不改**（冻结卡），在新 phase 卡里登记“历史文本保留” |

---

## 3. ABI / 发射

### 3.1 发射名

- 静态/实例固有方法沿用 `<ns>_<Type>_<method>`，发射时由 `EmitterCore.h.ct:44/66` 统一加 `ct_` 前缀。
- 实测（`/tmp/s0arena`，`pub struct PBox` + `pub static PBox *make`）：生成头与 C 都是 `struct pub_PBox * ct_pub_PBox_make(int n);`、`int ct_pub_PBox_get(struct pub_PBox *);`。
- 因此 Arena 试点的符号变化是确定的：`ct_ast_arena_get` → `ct_ast_Arena_get`，`ct_ast_arena_alloc` → `ct_ast_Arena_make_node`，`ct_ast_arena_nnode` → `ct_ast_Arena_nnode`，`ct_ast_arena_truncate` → `ct_ast_Arena_truncate`，`ct_ast_arena_node` → `ct_ast_Arena_node`。**5 个名字全变、数量不变**（仍是 5）。

### 3.2 生成头原型

- 方法原型由 `selfhost/ct-ast/emit/EntryWriter.h.ct:1320-1347`（`ct_shell_plan_add_inprots`）挑选：只挑“非模板、`pub` 固有 impl”的块；`:1337-1342` 还要求 struct 本身 `ct_decl_is_pub`。`selfhost/ct-ast/emit/DeclWriter.type.ct:413-439` 逐方法渲染，`:438` 只渲染 `d == 1`（`pub`）的方法。
- 所以私有 struct 的试点**不能只改 parser**：必须同时放宽 `EntryWriter.h.ct:1337-1342` 的“struct 必须 pub”判定，否则消费方头里没有方法原型，最终由 `cc` 报未声明。
- 头的 tag 形态不变：`bootstrap/ct-ast/Arena.h:89` 已有 `struct ast_Arena;`；`test/ref1/w2_opaque.sh` 要求 `struct ast_Arena;` 存在且 `struct ast_Arena {` 不存在——试点必须保持这两条。

### 3.3 `--externals` / `--opaque` 计数

| 命令 | 口径 | 现状实测 | 试点后 |
| --- | --- | --- | --- |
| `--externals` | 读 `bootstrap/ct-ast/<leaf>.h` 的声明行（`tools/module_check.py:753-774`；默认目录 `:1769`） | `Arena externals 5 (cap 5) baseline 5` | 仍 5，但 5 个名字全部改名为 `ct_ast_Arena_*`，无 `ct_ast_arena_node`；`ArenaOps_iface`/`ArenaOps_vtbl` 随 trait 删除而消失（这两行本来就被 `header_externals` 的 `(*`/`struct … {` 过滤，不影响 5 这个数）→ 基线行数值不用改，只随 seed 再生变内容 |
| `--opaque` | `leaf_method_count = max(impl_methods, trait_prototypes)`（`module_check.py:700-713`） | `Arena methods 1 (cap 5)` | 工具修复前仍为 1（`IMPL_RE`，`:78`，只匹配 `impl Trait for Type`，固有 `impl Arena {}` 的方法完全不计，是计数盲区）。修复分两步：① 加 `INHERENT_IMPL_RE` 计入固有 `impl Arena {}`；② **删除 `ArenaOps`**（`alloc` 并入 `make_node`）。删除后 Arena 只有 5 个固有 `pub` 方法（`get/make_node/nnode/truncate/node`），trait 原型 0，`--opaque` 读 **5 (cap 5)**（[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md):48,53）。注意：若先删 `ArenaOps` 而工具未修，计数会变成 0（同样不能当证据），因此工具改动随 S3 与删除/新增方法同批落地 |
| `--two-instance` | 夹具文本（`module_check.py:1105-1177`） | `test/ast/two_instance/Arena.ct` 通过 | 继续通过（§4.5） |

**结论（写进方案，避免误当达标证据）**：

1. `--opaque` 的 `Arena methods 1` 是**计数盲区**，不能证明 `Arena::get/make_node/nnode/truncate/node` 没让方法面变宽。
2. 可执行的修复（低风险）：在 `module_check.py` 增加 `INHERENT_IMPL_RE = r"^impl\s+([A-Za-z_]\w*)\s*\{"`，只对 `struct` 非 `pub` 的 leaf 计入固有方法，并给 `--selftest` 补一条固有 impl 的红/绿用例（现有 5b 只覆盖 trait 面，`tools/module_check.py:1429-1449`）。**同时删除 `ArenaOps`**：`alloc` 的逻辑并入 `make_node`，`impl Arena` 内不再有 trait impl；Arena 的方法面就是 5 个固有 `pub` 方法，trait 原型 0，`--opaque` 读 **5 (cap 5)**（[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md):48,53）。已核对：`Symbols.h.ct` 与 `Lexer.h.ct` 当前**没有任何**固有 `impl Type {` 块（全部是 `impl XxxOps for Type`），所以不会把 Symbols 的 10 cap 打爆。
3. 另一条独立的硬门禁建议：断言 `bootstrap/ct-ast/Arena.h` 的声明集合**恰好等于** `{ct_ast_Arena_get, ct_ast_Arena_make_node, ct_ast_Arena_nnode, ct_ast_Arena_truncate, ct_ast_Arena_node}`，且不含 `struct ast_Arena {`、不含 `ct_ast_arena_node`、不含 `ArenaOps_iface` / `ArenaOps_vtbl`。这比 `--opaque` 的方法计数更贴近 D-037 的“tag + pointer API”。

### 3.4 `--lib` / ABI 边界（D-055）

- `--lib` 的公共出口由专用 `.abi.h` + `.abi.c` 生成（[D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md) §D3：每项目至多各一个；ABI pass 扫描 `ABI` 方法，需要在 `.abi.c` 生成 wrapper）。`D-005 / SH-78` 说的是 `.abi.h` 的**导出面**，不是 CT 源码必须写自由函数。
- 因此源码统一 `Type::name` **不受** `--lib` 影响；Arena 是 selfhost 内部单元，不是任何 `--lib` 项目的根单元，`Arena::get` 不进入 `.abi.h`。若未来要把 Arena 暴露给 C，按 D-055 的 `ABI` / `ABI pub` 在 `.abi.c` 生成 wrapper，不靠源码自由函数。
- `arena_node` 改为 `a->node(i)` 与 `--lib` 无关；迁移成本是 4915 处 / 42 单元，机械模式与接收者例外见 §5.2。生成头层面：5 条全是 `ct_ast_Arena_*`，`ArenaOps_iface`/`ArenaOps_vtbl` 随 trait 删除而消失；`--lib` 的 `.abi.h` 仍不含任何 Arena 方法。
- 试点不改变 D-005/SH-78 的契约面；若未来要重新定义 `.abi.h` 的导出规则，那是新的导出面设计，不夹带进本 phase。

---

## 4. Arena 试点

### 4.1 S0 原型（当前编译器，`/tmp`，原始命令与输出）

**构建编译器**（seed 自举，`bootstrap/ct-ast`）：

```console
$ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctseed/ct
$ /tmp/ctseed/ct -v
ct v1.4.0
```

**A. 私有 struct + `pub static`（最接近目标声明）**

```ct
// /tmp/s0static/ast/Arena.type.ct
namespace ast;
struct Arena { int nnode; };
impl Arena {
    pub static Arena *get(void) { ... }
    pub int make_node(int kind, int line) { ... }
}
```

```console
$ cd /tmp/s0static && /tmp/ctseed/ct build --c-boundary=allow -I . main.ct -o prog
./ast/Arena.type.ct:10:1: error: a pub method needs a pub struct in a .h.ct unit
ctc: 1 error(s) generated
rc=1
```

**B. 私有 struct + 非 `pub static`，消费方 `Arena.get()`**

```console
$ /tmp/ctseed/ct build --c-boundary=allow -I . main.ct -o prog
main.ct:5:23: error: static method is private to its unit
ctc: 1 error(s) generated
rc=1
```

**C/D/E. 目标形态与限定点形态**

```console
$ ... main.ct 内容: struct Arena *a = Arena::get();
main.ct:5:33: error: no function of that name in that namespace

$ ... main.ct 内容: struct Arena *a = ast::Arena::get();
main.ct:5:38: error: no function of that name in that namespace

$ ... main.ct 内容: struct Arena *a = ast::Arena.get();
main.ct:5:33: error: no variable of that name in that namespace (qualified type names are not supported;
                  use the bare name or an alias import)
```

**F/G. 实例方法同样被挡**

```console
$ ... 私有 struct + 非 pub 实例方法 make_node，消费方 a->make_node(1,2)
main.ct:6:23: error: method is private to its unit

$ ... 同上但方法写 pub
./ast/Arena.type.ct:10:1: error: a pub method needs a pub struct in a .h.ct unit
```

**H. 换成 `pub struct`（字段不带 `pub`）并不“不透明”**

```console
$ /tmp/ctseed/ct build --c-boundary=allow -I . main.ct -o prog   # 通过，输出 4
$ sed -n '1,40p' .ctbuild/Arena.h
struct ast_Arena;
struct ast_Arena {
    int nnode;
};
struct ast_Arena * ct_ast_Arena_get();
int  ct_ast_Arena_make_node(struct ast_Arena *, int kind, int line);
```

即：`pub struct` 会把字段布局写进公开头，违反“`struct Arena` 保持不导出”。

**I. 对照组：私有 struct + `pub` 自由函数（今天的形态）**

```console
$ cd /tmp/s0clean && /tmp/ctseed/ct build --c-boundary=allow -I . main.ct -o prog && ./prog
0
$ grep -n 'arena_get\|arena_nnode' .ctbuild/main.c
11:    struct ast_Arena * a = ct_ast_arena_get();
12:    printf("%d\n", ct_ast_arena_nnode(a));
```

**J. 对照组：真仓 Arena 单元也能被外部消费方解析**

```console
$ cd /tmp/s0real && CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core \
    /tmp/ctseed/ct build --c-boundary=allow -I /Users/samxx/dsh-ws/ct-lang/selfhost/ct-ast main.ct -o prog
$ ./prog
0
```

**K. 3 段 `::` 对命名空间宿主的现状（证明二义规则必须靠宿主种类）**

```console
$ cd /tmp/s0p25 && /tmp/ctseed/ct build --c-boundary=allow -I . q3colon.ct -o q3colon
   # 源码: probe::Q::g(42);   Q 是 map trait ... for namespace probe
q3colon.ct:5:5: error: arity mismatch: 'g' takes 1 argument(s), 0 given
```

**L. 泛型对照**

```console
$ Vec<int>::from(items, 2)   -> 通过，输出 2
$ Vec<int>.from(items, 2)    -> g.ct:6:21: error: use of an undeclared variable
$ U16String::from_utf8("abc")-> u16.ct:4:39: error: no function of that name in that namespace
$ U16String.from_utf8("abc") -> 通过（今天唯一可用形态）
```

**M. 私有（不透明）struct 的 trait 方法跨单元不可用**

```console
$ ... ast::A 的 trait Ops { int twice(); }，消费方 p->twice()
main.ct:6:21: error: incomplete definition of type 'struct ast_A'
    6 |     printf("%d\n", p->__ast_ops_vptr->twice(p));
1 error generated.
```

trait 方法派发要读 receiver 内部的 `__<trait>_vptr` 字段；不透明 struct 的公开头只有 tag，`cc` 必然失败。因此 Arena 选择“5 个固有 `pub` 方法”而不是 trait 方法，并**删除 `ArenaOps`**；这也让 `--opaque` 的方法面正好 **5 (cap 5)**（固有 5、trait 原型 0）（[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md):48,53）。

### 4.2 S0 结论：三处阻塞与必须的规则放宽

| # | 阻塞 | 位置 | 影响 |
| --- | --- | --- | --- |
| B1 | 私有 struct 不能有 `pub` 方法 | `Parser.h.ct:6463-6468`、`:6687-6692` | `Arena::get`/`make_node`/`nnode`/`truncate`/`node` 在声明处即失败 |
| B2 | 非 `pub` 方法不能跨单元调用 | `Expr.h.ct:2608-2613`（泛型）、`:2747-2752`（非泛型）；判定在 `ExprInstantiate.h.ct:734-738`、`:792-796` | 即使绕过 B1，消费单元也拿不到 |
| B3 | 发射器只为 `pub` struct 发固有方法原型 | `EntryWriter.h.ct:1337-1342`；`DeclWriter.h.ct:438` | 即使 B1/B2 放开，头里没有原型 |

删除 `ArenaOps` 后，Arena 只有 `impl Arena` 一个固有块，不再有 `impl Trait for Arena`；因此 `--opaque` 的 trait 原型为 0，方法面就是 5 个固有 `pub` 方法（§3.3）。

**放宽规则（建议原文）**：

> 在 `.h.ct` 单元里，非 `pub` struct 可以声明 `pub` 方法；实例方法的 receiver 固定是 `struct X *`，静态方法的参数/返回若出现本类型只允许以指针（`struct X *`）形式，不得按值。生成头仍只发 `struct X;` 与指针原型，不发字段布局。调用方按方法节点的 `d == 1` 放行跨单元调用；发射器按“该固有 impl 块至少有一个 `d == 1` 方法”决定是否发布原型，而不是按 struct 是否 `pub`。

这与 D-037 的“不透明 = tag + pointer API”一致，也与今天 `pub struct Arena *arena_get(void)`（`Arena.h.ct:181`）的 C 面完全同构，不新增任何 C 级暴露。代价是改两条 parser 规则 + 一处发射器挑选条件；该**语言规则变更已由所有者 2026-12-09 签收**（D-057；§7-Q1）。

若回退放宽：Arena 试点整体不可落地（5 个方法在声明处即失败），只能保留今天的 `ct_ast_arena_*` 自由函数面，`::` 在 private 类型上的行为无法验证。该回退已被所有者 2026-12-09 否决（Q1 签 (a)）。

### 4.3 推荐的精确声明与 ABI 签名（Option A：5 个方法全部化）

源侧（`selfhost/ct-ast/ast/Arena.type.ct`，仅示意，非本报告修改）：

```ct
namespace ast;

struct Arena {
    struct Node *nodes;
    int  nnode;
    int  nodecap;
};                                          // 不再 `use ArenaOps`

impl Arena {
    pub static Arena *get(void);              // 原 arena_get
    pub int  make_node(int kind, int line);   // 原 arena_alloc；alloc 的逻辑并入此方法体
    pub int  nnode(void);                     // 原 arena_nnode
    pub void truncate(int nnode);             // 原 arena_truncate
    pub struct Node *node(int i);             // 原 arena_node（2026-12-09 改判）
}
```

- **删除 `pub trait ArenaOps`**（原 `Arena.h.ct:160-166`），`impl ArenaOps for Arena` 的 `alloc` 方法体整体搬到 `impl Arena::make_node`（或抽成同一 `impl Arena` 内的私有助手，由 `make_node` 调用）；`arena_alloc(a, kind, line)` 的 2 个调用者（`grammar/ParseSupport.h.ct:1016`、`semantics/TypeCheck.type.ct:82`）改为 `a->make_node(kind, line)`；`Arena.h.ct:286` 的自由包装 `arena_alloc` 删除。
- 结构体声明不再有 `use` 后缀，`struct Arena` 保持非 `pub`；`Arena.h.ct:278` 的 `str_* keep the ArenaOps protocol` 注释同步删除/改写为“free wrappers”。

C 面（生成头正好 5 条，cap 5 不变；**全部是 `ct_ast_Arena_*`，没有 `ct_ast_arena_node`，也没有 `ArenaOps_iface`/`ArenaOps_vtbl`**）：

```c
struct ast_Arena;                                  /* tag，不导出布局 */
struct ast_Arena * ct_ast_Arena_get(void);
int  ct_ast_Arena_make_node(struct ast_Arena *, int kind, int line);
int  ct_ast_Arena_nnode(struct ast_Arena *);
void ct_ast_Arena_truncate(struct ast_Arena *, int nnode);
struct ast_Node * ct_ast_Arena_node(struct ast_Arena *, int i);
```

调用面：

```ct
struct Arena *a = ast::Arena::get();     // 或消费方同 namespace 时 Arena::get()
a->make_node(1, 7);
a->nnode();
a->truncate(0);
a->node(i);                              // 原 ast::arena_node(a, i)
```

为什么本批迁移 `arena_node`：所有者 2026-12-09 改判为“不保留”，要求 5 项一次到位。实测 4915 处 / 42 单元，其中 4910 处是 `(*ast::arena_node(R, I)).field` 的单一形态，可机械替换为 `R->node(I)->field`；其余 5 处也已列出精确改写（§5.2）。**接收者是函数返回/临时量的点为 0**，因此不触发 `E-LOWER-001`（“a method call on a temporary …”，`EmitWriters.h.ct:1819`）。

### 4.4 `--two-instance` 的影响

- 夹具 `test/ast/two_instance/Arena.ct:7-8` 现在断言两次 `arena_get()` 返回**同一指针**（`:10`），即“单例的两个 handle 不别名”这一类。
- 改为 `ast::Arena::get()` 后：
  - `CONSTRUCT_RE`（`module_check.py:1106-1108`）仍匹配 `= ... get(`；
  - 声明正则（`:1170`）仍匹配 `struct Arena *a = ...`；
  - `Two-Instance: Arena` 标记不变。
- 结论：`--two-instance` 无需改判据，只改夹具源码；`--two-instance` 的真构造列表（`REAL_REQUIRED`，`module_check.py:1115-1116`）不含 Arena，不受影响。
- 注意：若试点选择“结构体改名/单例改成多实例”，才会改变该夹具的语义；本方案不改单例语义。

---

## 5. 迁移清单

### 5.1 点形态静态调用（dot → `::`）

实测：**51 个真实调用点，21 个文件**（examples + test）。另有 `selfhost` 7 处、`lib/core` 1 处只是注释/诊断字符串，不是调用点。任务书给的“约 40 处 / 18 文件”偏小，差额主要是 `test/ast/p80_methods/prog.ct` 的 17 行 `U16String.from_utf8`。

**A. 普通类型静态方法（→ `Type::name`）**

| 文件:行 | 现文 |
| --- | --- |
| `test/ast/261_ns_static_method/prog.ct:7` | `Box.make(3)` |
| `test/ast/229_inherent_impl/prog.ct:19` | `Counter.make(5)` |
| `test/modules/p34_inherent/main.ct:10` | `Counter.make(5)` |
| `examples/38_ecosystem_reuse/src/main.ct:25` | `Counter.make(3)` |
| `test/ast/p80_methods/prog.ct:77-91`（15 行）、`:192`、`:196` | `U16String.from_utf8` ×14、`U16String.from_utf16`、`String.from_utf16` |
| `test/ast/p80_methods/neg_u16_write.ct:4` | `U16String.from_utf8` |
| `test/ast/p80_literal/literal.ct:38,41` | `U16String.from_utf8`、`String.from_utf16` |
| `test/ast/p80_retain/retain.ct:146` | `U16String.from_utf8` |
| `test/ast/p106_str_escape/ret_u16str.ct:4,10` | `U16String.from_utf16`、`from_utf8` |
| `examples/72_u16_strings/prog.ct:7,9` | `U16String.from_utf8` |
| `test/ast/errors/ns_static_unknown_type.ct:7` | `NoSuchType.make(1)`（负例，需改成 `NoSuchType::make(1)` 并保持原诊断） |

**B. 命名空间宿主 / 静态 trait（→ `ns::Trait::method`，3 段）**

| 文件:行 | 现文 | 目标 |
| --- | --- | --- |
| `test/modules/p25_static_argtype/ok.ct:7` | `probe::Q.g("x")` | `probe::Q::g("x")` |
| `test/modules/p25_static_argtype/q3.ct:6` | `probe::Q.g(42)` | `probe::Q::g(42)` |
| `test/modules/p25_static_closure/q3.ct:8` | `probe::Q.apply(...)` | `probe::Q::apply(...)` |
| `test/modules/map_unit/main.ct:19` | `libc::Env.get("HOME")` | `libc::Env::get(...)` |
| `test/modules/map_unit_shim/main.ct:11,14,15,16` | `lib::Io.clear/err/next` | `lib::Io::clear/err/next` |
| `test/modules/map_unit_chain/main.ct:7,8` | `lib::Num.parse`、`lib::Text.len` | `lib::Num::parse`、`lib::Text::len` |
| `test/bindings/posix-socket/demo.ct:11,12,15,16` | `posix::Socket.pair/err/send/recv` | `posix::Socket::pair/...` |
| `examples/55_c_boundary_shim/src/main.ct:14,15,16` | `lib::Io.clear/err/next` | `lib::Io::...` |
| `examples/tour/07_map_namespace/static/main.ct:7,8` | `sys::Clock.ticks` | `sys::Clock::ticks` |
| `examples/tour/08_shim/compiled_source/main.ct:7,8` | `tick::Ticker.bump` | `tick::Ticker::bump` |

**C. 不改的点形态**
- `Type::Member` 取值：`test/ast/271/272/273`（§2.4）。
- ADT 构造：`test/ast/30_adt_match.ct:13-27`、`test/ast/304_adt_nested_pattern`、`312/313/314`、`292_adt_pub_xunit` 等（§7-Q2）。
- 实例方法 `v.push(...)` / `a->make_node(...)`：不是静态调用。

**D. 代码里的注释/诊断字符串（必须同步措辞，但不是调用点）**
- `selfhost/ct-ast/grammar/Expr.h.ct:2616,2677,2755,3442,7091,7200,7535`
- `selfhost/ct-ast/grammar/ExprTypes.h.ct:1065`（UTF-16 字面量诊断字符串 `use U16String.from_utf8()`）
- `lib/core/utf16/U16String.h.ct:551`
- `examples/tour/07_map_namespace/static/sys/sys.m.ct:3`、`test/ast/261_ns_static_method/lib/lib.h.ct:4`
- `docs/...` 见 §2.6

**E. 测试/门禁里对旧形态的断言**

| 位置 | 内容 | 动作 |
| --- | --- | --- |
| `selfhost/check-ast.sh:1943` | 调 `test/ast/p80_methods.sh` | 夹具源码改 `::` 即可 |
| `selfhost/check-ast.sh:2553-2574` | `p34_inherent` 的 `ct_Counter_get` 原型/符号断言 | 不涉及 `make` 的 C 名，保持 |
| `selfhost/check-ast.sh:2873-2910`、`:3146-3162` | `p25_static_argtype_q3` / `p25_static_closure_q3` 断言 `ns::Trait.method` | 改为 `ns::Trait::method`，并新增“命名空间宿主”判据 |
| `test/modules/p25_static_argtype/q5.ct:6`、`p25_static_closure/q5.ct:8` | form 5（receiver 显式） | 不改 |
| `test/modules/p25_static_argtype/q4.ct:8` | form 4 `probe::apply` | 不改 |
| `test/modules/ns_qual/src/main.ct:9` | `Point::size(p)` | **不改**（序 1 回归钉） |
| `test/modules/ns_qual_missing/src/main.ct:7` | `Point::nope(p)` | 不改（诊断仍应是 `no function ...`） |
| `test/modules/p20_qual_arity/ok.ct:10, more.ct:11` | `a::ALen::len` | 不改（form 5 回归钉） |

### 5.2 `arena_*` 分布

脚本按调用表达式统计（排除 `Arena.h.ct` 自身的定义），结果：

| 函数 | 调用表达式 | 单元数 |
| --- | --- | --- |
| `arena_get` | 6 | 6 |
| `arena_nnode` | 55 | — |
| `arena_truncate` | 3 | — |
| `arena_alloc` | 2（迁移后 `a->make_node`） | — |
| **非 node 小计** | **66** | **23** |
| `arena_node` | **4915** | **42** |
| 合计 | 4981 | **44**（并集；`main.ct` 与 `semantics/TypeCheck.type.ct` 只出现在非 node 组） |

`arena_node` 的 4915 处分布在 42 个单元，头部集中（其余 30 个单元合计 867 处）：

```
1161  emit/EmitWriters.h.ct
 780  grammar/Expr.h.ct
 424  grammar/Parser.h.ct
 404  tir/TBuilder.type.ct
 325  grammar/Stmt.h.ct
 233  emit/DeclWriter.type.ct
 161  semantics/OwnershipPlanner.type.ct
 143  grammar/StmtMatch.type.ct
 138  emit/EntryWriter.h.ct
 107  semantics/TypeInfer.type.ct
  87  emit/ShellWriter.type.ct
  85  grammar/ExprStaticType.type.ct
```

23 个非 node 单元（每行是 `arena_nnode/arena_get/arena_truncate/arena_alloc` 的次数）：

```
cli/Driver.h.ct                  nnode=1 truncate=1
emit/DeclWriter.type.ct             nnode=2
emit/EmitInvariant.type.ct          nnode=5
emit/EmitWriters.h.ct            nnode=1
emit/EmitterQuery.type.ct           nnode=1
emit/EmitterTry.type.ct             nnode=1
emit/EntryWriter.h.ct            nnode=2
emit/ShellWriter.type.ct            nnode=4
grammar/ExprInstantiate.type.ct     nnode=2
grammar/ExprSubscript.type.ct       nnode=8
grammar/Mem2Writes.type.ct          nnode=6
grammar/ParseSupport.h.ct        alloc=1
grammar/ParseUnit.h.ct           get=1 nnode=3
grammar/Parser.h.ct              nnode=6 truncate=1
grammar/StmtLoop.type.ct            nnode=1
lir/LirExpect.type.ct               get=1 nnode=4
main.ct                          get=1
semantics/BuildChecks.type.ct       truncate=1
semantics/TraitSlot.type.ct         get=2 nnode=4
semantics/TypeCheck.type.ct         alloc=1
semantics/TypeInfer.type.ct         nnode=1
tir/TBuilder.type.ct                get=1 nnode=1
tir/TGraph.h.ct                  nnode=2
```

非 node 66 处的目标写法：`arena_get` → `Arena::get()`（6 处）；`arena_nnode` → `a->nnode()`（55 处）；`arena_truncate` → `a->truncate(n)`（3 处）；`arena_alloc` → `a->make_node(kind, line)`（2 处：`grammar/ParseSupport.h.ct:1016`、`semantics/TypeCheck.type.ct:82`）。

任务书的“23 个单元约 197 处”只吻合非 node 的单元数；按调用表达式实测：非 node 66 处，`arena_node` 4915 处，合计 4981 处 / 44 单元。

**`arena_node` → `a->node(i)` 的可执行迁移模式**（全部 4915 处都是 `ast::arena_node(R, I)` 形态）：

| # | 现形态 | 处数 | 改为 |
| --- | --- | --- | --- |
| P1 | `(*ast::arena_node(R, I)).F` | **4910** | `R->node(I)->F`（例：`(*ast::arena_node(ar, n)).kind` → `ar->node(n)->kind`） |
| P2 | `ast::arena_node(R, I)` 作为值/赋值/实参 | **1**（`ast/NodeRef.type.ct:36`） | `R->node(I)`（`n = r.arena->node(r.index);`） |
| P3 | `&(*ast::arena_node(R, I))` | **4**（`grammar/StmtSwitch.type.ct:125`、`grammar/ExprClosure.type.ct:223/261/285`） | `R->node(I)`（`&*p` 恒等于 `p`） |
| P4 | `ast::arena_node(R, I)->F` | 当前 **0**（保留模式，供 `test/ref1/w2_ast.ct:20-28` 这类夹具使用） | `R->node(I)->F` |

- **优先级**：`a->node(i)->f` 与 `(*a->node(i)).f` 都合法；`->` 比一元 `*` 绑得紧，生成 C 实测为 `ct_ast_Arena_node(a, 0)->kind` 与 `(*ct_ast_Arena_node(a, 1)).kind`，不需要额外括号。
- **语义不变**：`node` 必须保持 `arena_node` 的越界返回 `0`（`Arena.h.ct:265-269`），否则 `NodeRef.h.ct:37` 与 `test/ref1/w2_ast.ct:27-28` 的断言会变。
- **接收者类型**：`R` 必须是 `struct Arena *`，不能是值；写 `struct Arena a; a.node(1)` 不合法，必须 `(&a)->node(1)` 或持有指针。
- **接收者例外清单（实际扫描 selfhost 结果）：0 处。** 18 种接收者全部是标识符或字段链（`self->wire.arena` 561、`self->e->wire.arena` 539、`ar` 479、`ct_host->env.arena` 1151、`h_expr->wire.arena` 665、`h_p`/`h_e`/`e` 的链、`g_pe_arena`、`r.arena` 等）；按形态统计：ident 642 处、field-chain 4273 处、**函数返回/强转/取地址 0 处**。
- **为什么例外清单可能是 0、但仍要写规则**：本语言禁止“方法调用落在临时量上”，诊断 `E-LOWER-001`（`diag/DiagRegistry.type.ct:60`，正文在 `emit/EmitWriters.h.ct:1819`）。实测：`geta()->node(1)` 直接作为 `printf` 实参会报 `a method call on a temporary is only allowed at the start of a statement or of an assignment`；`(*geta()).node(1)` 通过；`r.arena->node(r.index)`（值参数里的指针字段）也通过。若未来用户代码出现 `f(geta()->node(i))`，改写为 `struct Arena *tmp = geta(); f(tmp->node(i));` 或 `f((*geta()).node(i));`。
- 迁移脚本建议：按 P1 正则整体替换 `\(\*ast::arena_node\(([^,]+),\s*([^)]+)\)\)\.` → `$1->node($2)->`，再单独处理 P2/P3/P4；P1 的 `R`/`I` 在本仓不含嵌套逗号或括号，正则可直接落地；替换后必须重新扫描确认 `ast::arena_node` 仅剩 `Arena.h.ct` 的定义（迁移面清零）。

### 5.3 seed / bootstrap / gate 13 / goldens 影响

| 项 | 影响 |
| --- | --- |
| `bootstrap/ct-ast/*.c/.h`（248 个文件） | 5 个函数改名 + 4915 处 `arena_node` 迁移（42 单元）+ 66 处非 node 迁移（23 单元），合计 44 单元 / 4981 处 → 约 44–46 个 `.c` + `Arena.h/.c` 变化；`bootstrap/MANIFEST.sha256` 全量重签 |
| gate 13 `selfhost/check-seed.sh` | 必须两轮字节一致；改名 + 调用点迁移后 seed 需要**三次再生**（S1/S3/S4，见 §6.3） |
| gate 12 `selfhost/check-goldens-ast.sh` | `test/cases/*.ct` 没有点静态调用，goldens 不会因语法变；但若 emitter 对 `N_MCALL aux=11` 的渲染顺序有任何改动（不该有），25 份 golden 会变。试点验收应包含 `goldens 33/33` 逐字节 |
| gate 8 `selfhost/check-ast.sh` | 见 §5.1-E 的断言；另 `:179` 之外还有 `p80_methods.sh` 等 |
| `test/ref1/run.sh:179` | `grep 'pub struct Node \*arena_node'`：Option A 后该行消失，必须改为断言 `impl Arena` 内有 `pub struct Node *node(int i);`，或断言生成头里有 `ct_ast_Arena_node` |
| `test/ref1/run.sh:208-209` | `fn_size.py --prefix lex_,ts_,arena_,noderef_`：改名后方法名不再带 `arena_` 前缀，该检查会**空过**；必须把 5 个方法（`get/make_node/nnode/truncate/node`）纳入检查（或改为按 `impl Arena` 块统计） |
| `test/ref1/w2_ast.ct:10,15,17,18,20-28` | 改用 `ast::Arena::get` / `a->make_node` / `a->truncate` / `a->nnode`；`ast::arena_node(a, n)`（`:20-28`）全部改为 `a->node(n)` |
| `test/ref1/w2_opaque.sh` | 仍要求 `struct ast_Arena;` 且无完整布局 → 试点保持私有 struct 时自然通过；若改成 `pub struct` 则**红** |
| `test/ast/two_instance/Arena.ct:7-8` | 改 `ast::Arena::get()`（§4.4）；该夹具不含 `arena_node` |
| `test/ast/261_ns_static_method` | `prog.ct:7` 改 `Box::make(3)`；`lib/lib.h.ct:4` 注释改 |
| `test/probes/j5_leaf_overhead.sh:80,116` | C 探针直接写 `ct_ast_arena_get()` → 改 `ct_ast_Arena_get()`；`:142-145` 的标签也要改（该探针不使用 `arena_node`） |
| `tools/ref1-externals-baseline.tsv` / C8 / C10 | Arena 行数值仍是 5，但 5 个名字全部变成 `ct_ast_Arena_*`，且无 `ct_ast_arena_node`、无 `ArenaOps_iface`/`ArenaOps_vtbl`；删除 `ArenaOps` 后 `--opaque` 是 **5 (cap 5)**（trait 原型 0）（§3.3） |
| `selfhost/ct-ast/ast/Arena.type.ct` | 删除 `pub trait ArenaOps`（`:160-166`）、`use ArenaOps`（`:179`）、`impl ArenaOps for Arena`（`:233`）、`arena_alloc` 包装（`:286`）；把 `alloc` 方法体搬进 `impl Arena::make_node`；`:278` 的 `ArenaOps` 注释同步改 |
| `arena_alloc` 调用者 | 2 处：`grammar/ParseSupport.h.ct:1016`、`semantics/TypeCheck.type.ct:82` → `a->make_node(kind, line)`；`test/ref1/w2_ast.ct:17-18` 同步 |
| `ArenaOps` / `->alloc(` 残留 | 删除后必须为 0：`grep -rn "ArenaOps" selfhost bootstrap test tools`（仅允许 `docs/**` 历史记录）、`grep -rn -- "->alloc(" selfhost`、`grep -rn "arena_alloc" selfhost test`。已扫描：`test/**`、`selfhost/check-*.sh`、`tools/**` 当前**没有** `ArenaOps` 引用，不存在测试侧额外依赖；`selfhost/ct-ast/ast/module.toml` 的 `types`/`exports` 本来就不含 `ArenaOps`，无需改 |
| `tools/module_check.py` | 需加 `INHERENT_IMPL_RE`（§3.3），否则 `--opaque` 继续空过 |
| `.ctbuild`（工作树） | 不入库；测试运行后重生成 |

### 5.4 文档 / 示例 / 测试需同步的清单

- 文档：§2.6 全部行；外加 `docs/package-guide.md` 的 `--lib` 段（`:334-340`）只需确认 `ABI static` 定义语法不变，无需改 `::`。
- 示例：§5.1 的 5 个 `examples/**` 文件 + `examples/55_c_boundary_shim/README.md:10`。
- 测试：§5.1-E + §5.3 的测试脚本。
- CHANGELOG：新增“破坏性变更：静态方法调用统一为 `::`”小节，逐条列旧→新与迁移命令。

---

## 6. 版本与排期

### 6.1 现行约束（读过的规划）

- `v1.4.0` 已发布（tag 存在；`CHANGELOG.md:8`）。
- `v1.4.1` 明文：**不改语言语法、不改 C ABI**（`docs/planning/v141-json-p4-fixes.md:7`），排期 12-10～12-21；其后 12-22～12-31 是 REF-4 R4-4（`docs/planning/v141-json-p4-fixes.md` §4）。**结论：本次变更不能进 v1.4.1。**
- `docs/planning/v141-post-audit.md:7-8` 明确“只有实际代码缺陷才开 v1.4.2”，语法变更不是 patch。
- 版本规则（`AGENTS.md:136-144`）：MINOR 与 phase 一一对应（`MINOR == n`）；MAJOR 仅用于“对外破坏性变更且已发布”，由**用户裁定**；PATCH 只记 fix。
- 需求池：`docs/planning/requirements-pool.md` 没有“静态调用统一”条目（只有 `:741` 的 `REQ-VARARG-SLICE-1`，且已在 `:749` `rejected`），所以这是**新立项**；不过该条自己的示例一律写 `Comparison<T>::min(...)`（`:746`、`:761`、`:768`），说明语言方向本来就把泛型静态调用写成 `::`，本次是把非泛型对齐过去。
- D-005 分类（`docs/decisions/D-005.md:26` 第 3 条）：要动符号表/代码生成的语言能力即使 issue 早存在也判 **B（新特性）→ 新 phase → 一个 phase 一个 MINOR**，不能按 patch。
- 破坏性 MINOR 有先例：`v1.2.3`（`CHANGELOG.md:413-420`）、`v1.3.0`（`CHANGELOG.md:121-125`，“破坏性 MINOR，不是 patch”）。
- 下一个可用 phase 号：`v1-PH-5`（`docs/phases/` 只有 `v1-PH-0..4`）。
- REF-1 的 Arena 债：`docs/planning/selfhost-refactor-roadmap.md:146`（R6-2d 含 `ArenaOps 8→5`、`--two-instance`）、`:157-164`；D-045 §4 的两类债（`docs/planning/ref2-v134-plan.md:43-45`）。本次试点通过“**删除 `ArenaOps` + 固有方法计数**”把 Arena 的方法面收敛到 **5 (cap 5)**，D-045 的 Arena 方法计数从盲区变成真实门禁（见 §3.3）。
- `docs/planning/selfhost-refactor-roadmap.md:22`（`Lexer/Arena` 不透明）、`:102`（R2-5）提供“私有 struct + 对外 tag”的既定目标，本次放宽与之一致。

### 6.2 建议：新 phase `v1-PH-5`，收口 `v1.5.0`（破坏性 MINOR）

- **不升 MAJOR**：变更只改“静态方法的书写形式 + 部分内部 C 符号名”，有机械迁移路径，且本仓已有两次“破坏性 MINOR”先例；MAJOR 会把 phase 号重置为 `v2-PH-0`，代价与收益不匹配。
- **决定已落库**：[D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md)（2026-12-09）。内容至少包含：
  1. 硬切 `Type.name` → `Type::name`，无兼容期；
  2. 明确“破坏性 MINOR”而非 MAJOR；
  3. Arena 的可见性放宽（§4.2）是否批准；
  4. ADT 构造 `Type.Variant` 不随本批改（§7-Q2）；
  5. **`arena_node` 不保留、改为 `a->node(i)`**（所有者 2026-12-09 改判；取代原“保留自由函数”的建议）；
  6. **删除 `pub trait ArenaOps`**（`alloc` 并入 `make_node`），公开方法面 5 个固有方法，cap 5 不变；生成头不再有 `ArenaOps_iface`/`ArenaOps_vtbl`（所有者 2026-12-09 确认）。
- 若所有者坚持按 `AGENTS.md:138` 的 MAJOR 字面执行，则改为 `v2-PH-0` / `v2.0.0`，并把本文的 phase 切片原样迁移；但需同时接受“MINOR 与 phase 号重新起算”的运营成本。
- 若所有者希望先落语法、Arena 后置：可以同 phase 内拆成两个交付物（语法 + 试点），**不要**拆成两个 phase（MINOR 会连跳，违反 V-1）。

### 6.3 切片顺序（受 self-hosting 约束，必须这样排）

约束：`bootstrap/ct-ast` 是**上一个发布版编译器**（`selfhost/gen-seed.sh:9-16`），它必须能编译 `selfhost/**`；gate 13 要求 seed 两轮字节一致（`selfhost/check-seed.sh:11-27`）。因此不能在旧 seed 还认识点形态时就把源码改成 `::`，也不能在源码迁移前删掉点形态。**每个提交都要保持 gate 绿**，顺序如下：

| 切片 | 内容 | seed 动作 | 验收 |
| --- | --- | --- | --- |
| S0 | 本设计 + D-057（规则、版本、放宽） | 无 | decision 签收；S0 证据（§4.1）入库 |
| S1 | 编译器**新增** `::` 静态调用（form 6 + 3 段宿主 form 3 + 诊断），点形态暂时保留 | 用旧 seed 构建；然后 `CT_BOOTSTRAP_CT=<新编译器> bash selfhost/gen-seed.sh` 再生一次 | 新语法正例/负例红绿；`--externals` 不变；`--opaque` 仍为 1（工具改动留到 S3）；check-all 10 门绿 |
| S2 | 迁移 **examples/test/docs** 到 `::`（§5.1/§5.4） | 无（新 seed 已认识 `::`） | gate 1/8/12/13 绿；`261`、`p25`、`p34`、`72`、`55` 运行输出不变 |
| S3 | 迁移 **selfhost** 到 `::`（Arena 试点：5 个方法 + **4915 处 `arena_node` → `a->node(i)`（42 单元）** + 66 处非 node（23 单元）；**删除 `ArenaOps` + `alloc` 内联到 `make_node`**；同步 tests/probes） | 用 S1 的新 seed 构建新编译器；再 `gen-seed.sh` 再生第二次 | `check-seed.sh` 两轮一致；`bootstrap/Arena.h` 恰好 5 条且全部 `ct_ast_Arena_*`、无 `ct_ast_arena_node`、无 `ArenaOps_iface`/`ArenaOps_vtbl`；`--opaque` Arena 为 **5 (cap 5)**；`ArenaOps`/`->alloc(` 残留 0；`w2_opaque`/`w2_ast`/`two_instance` 绿 |
| S4 | **删除点形态**（`pp_struct_static` 的点分支改为迁移错误；泛型点形态同理） | 用 S3 的 seed（仍认识点）构建 S4 编译器；再再生一次（第三次） | 负例：`Type.name` / `Type<Args>.name` / `ns::Type.name` 全部固定文案；正例：`::` 全绿 |
| S5 | 文档收口 + CHANGELOG + 版本落点 `CTC_VERSION 1.5.0` + 迁移说明 | 随收口提交 | `test/docs/check-docs.py`、`g4-version`、`g8-version` |

> 若把 S1 与 S4 合并成“一次到位”，S1 之后的源码（仍是点形态）无法被新编译器编译，bootstrap 死锁。除非所有者接受在单个不可构建的提交里完成全部迁移——不推荐。

### 6.4 phase/card 二值验收判据草案

| # | 判据 | 命令（在仓库根） | 通过 |
| --- | --- | --- | --- |
| C1 | 非泛型 `Type::name` 同/跨单元可用 | 新增 `test/ast/3xx_static_colon`（`Box::make(3)`、`&ns::Box::make(3)`） | rc=0，stdout = 期望 |
| C2 | 泛型 `Type<Args>::name` 零回归 | `Vec<int>::from(...)` 正例 + `test/ast/192_empty_handles` | rc=0，输出不变 |
| C3 | 限定 `ns::Type::name` 可用 | 新增夹具（`ast::Arena::get` / `app::Point::stat`） | rc=0 |
| C4 | 点形态全部硬错且文案可迁移 | 3 个负例（`Box.make`、`Vec<int>.from`、`ast::Arena.get`） | rc=1；三句固定文案逐字 |
| C5 | `Type::Member` 零回归 | `test/ast/271/272/273` + `p72_qualified.sh` | 全绿 |
| C6 | form 5 / form 4 零回归 | `p20_qual_arity`、`p25_static_argtype`（q4/q5）、`p25_static_closure` | 全绿 |
| C7 | 3 段宿主按宿主种类分流 | `probe::Q::g(42)`（ns_host）编译并落 `ct_probe_g(42)`；`a::ALen::len(s)` 仍是 form 5 | 两条同时绿；`q3` 不再报 arity |
| C8 | Arena 声明与外部面 | `bootstrap/ct-ast/Arena.h` 声明集合 == `{ct_ast_Arena_get, ct_ast_Arena_make_node, ct_ast_Arena_nnode, ct_ast_Arena_truncate, ct_ast_Arena_node}`，且无 `ct_ast_arena_node`、无 `struct ast_Arena {`、无 `ArenaOps_iface` / `ArenaOps_vtbl` | 逐字比对 |
| C9 | Arena 运行语义 | `test/ast/two_instance/Arena.ct`、`test/ref1/w2_ast.ct`（改用 `a->node` / `a->make_node`） | 同一指针；越界返回 0；rc=0 |
| C10 | `--externals` / `--opaque` | `python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols`；`--opaque ...` | `--externals` 5/6/10；`--opaque` 的 Arena 为 **5 (cap 5)**（5 个固有 `pub` 方法、trait 原型 0） |
| C11 | seed 可自举 | `bash selfhost/check-seed.sh` | 两轮字节一致 |
| C12 | 全量回归 | `bash selfhost/check-all.sh` | 10 门 + goldens 33/33 + `--lib` 契约绿 |
| C13 | 迁移面清零 | `grep -rnE '\b[A-Z]\w*\.[a-z_]\w*\s*\(' --include='*.ct' examples test selfhost lib`；`grep -rn 'ast::arena_node' selfhost` | 点形态仅剩注释/诊断字符串；`ast::arena_node` 只剩 `Arena.h.ct` 的定义（**不再给 `arena_node` 豁免**） |

---

## 7. 风险与必须由所有者 / EDITOR 拍板的点

| # | 问题 | 选项 | ARCH 建议 |
| --- | --- | --- | --- |
| Q1 | **私有 struct 的 `pub` 方法**（Arena 试点的前置）——**已签** | (a) 放开为“指针不透明可导出”；(b) 让 Arena 变 `pub struct`（实测会导出完整布局，违反“保持不导出”）；(c) 放弃 Arena 试点 | **(a)，所有者 2026-12-09 确认可见性放宽（D-057）**；规则文本见 §4.2。`ArenaOps` 删除后 Arena 只有 5 个固有 `pub` 方法、无 trait impl，规则只需覆盖固有方法 |
| Q2 | ADT 构造是否也改 `::` | (a) 本批不改；(b) 同步改 | **(a)**：`Type.Variant` 不是静态方法，`ExprAdtCtor.h.ct:68-119` 与 `parse_postfix`（`Expr.h.ct:6819`）自成一条路径；改它会把 `312/313/314/304/30` 等大批夹具拖进来，超出“静态方法”范围 |
| Q3 | 2 段 `Type::name` 与同名自由函数的优先级 | (a) 类型静态方法优先、自由函数兜底；(b) 反序；(c) 报歧义 | **(a)**：保住 `Point::size`（`ns_qual/src/main.ct:9`）又让静态方法可达；spec 需写死“类型方法遮蔽同名命名空间函数，逃生写 `ns::name`” |
| Q4 | 3 段 `ns::Trait::method` 的宿主判定 | (a) 按 `ns_host`/`type_host`；(b) 按实参类型；(c) 禁止 3 段宿主调用 | **(a)**：`MapTable.h.ct:54-56` 已有字段；实测 arity 不能区分（§4.1-K） |
| Q5 | 版本位 | (a) 破坏性 MINOR `v1.5.0`；(b) MAJOR `v2.0.0` | **(a)**，先例 `v1.3.0`；需所有者签 D-057 明确不升 MAJOR |
| Q6 | `arena_node` 是否本批改方法（**所有者 2026-12-09 改判：不保留，转 `a->node(i)`**） | (a) 保留；(b) 一并转成实例方法 | **(b)**，已改判：4915 处 / 42 单元，接收者例外 0 处；5 个方法全部化后生成头 5 条全是 `ct_ast_Arena_*`、无 `ct_ast_arena_node`。原 ARCH 建议 (a) 作废。**所有者 2026-12-09 同时确认删除 `pub trait ArenaOps`**（`alloc` 并入 `make_node`）：删除后 `--opaque` 为 **5 (cap 5)**（固有 5、trait 原型 0） |
| Q7 | 旧 C 符号改名（`ct_ast_arena_*` → `ct_ast_Arena_*`）是否有外部消费者 | (a) 确认无外部消费者，直接改；(b) 保留旧别名为 wrapper | 仓内只有 selfhost 自用；`--lib` 不导出 Arena 方法，`.abi.h` 不受影响；建议 (a)，但需所有者确认没有仓外 C 消费者 |
| Q8 | 新诊断是否需要 `E-*` 码 | (a) 只做固定文案；(b) 注册新码 | 现有 `no function ...` / `qualified type names ...` 都没有码（`DiagRegistry.h.ct` 只登记了 `use of an undeclared variable`），建议先按 (a)，避免为 3 条迁移错误新增码表项 |
| Q9 | 仓外用户项目的迁移工具 | (a) 文档给 sed 配方；(b) 提供 `ct migrate` 子命令 | 建议 (a) 首发；`ct migrate` 若做，另立需求（不要在语法 phase 里夹带） |
| Q10 | 与 REF-4 R4-4 的排期冲突 | (a) v1.4.1 → v1-PH-5 → REF-4；(b) 并行 | 同一批文件（`Expr.h.ct`、`Arena.h.ct`、`EntryWriter.h.ct`），按单写者规则必须串行；建议 (a) |

---

## 附录 A：关键证据索引（file:line）

**解析 / 语义**
- `selfhost/ct-ast/grammar/Expr.h.ct:2673` `pp_struct_static`
- `:2729` 点判定；`:2745` `inst_static_method`；`:2747-2752` 可见性/不存在诊断
- `:2582` `pp_tmpl_static`；`:2594-2596` 泛型强制 `::`
- `:2858-2923` `pp_qual_trait_ns`（form 3，`:2865` 强制 `.`）
- `:2924-2975` `pp_qual_elided`（form 4）
- `:2977-3088` `pp_qual_recv`（form 5）
- `:3090-3153` `pp_qual`；`:3140-3142` qualified type names 诊断
- `:3813` undeclared variable；`diag/DiagRegistry.type.ct:33` E-PARSE-004
- `:7004-7342` `parse_qual_path`；`:7090` `is_call`；`:7095-7122` 点静态 trait；`:7123-7148` 自由函数与类型前缀；`:7149-7196` form 5；`:7197-7249` form 4；`:7248` no function
- `selfhost/ct-ast/grammar/ExprInstantiate.type.ct:744-800` `inst_static_method`；`:802` `static_call_ahead`
- `selfhost/ct-ast/grammar/Parser.h.ct:6446-6468`、`:6687-6692` `pub method needs pub struct`
- `selfhost/ct-ast/program/MapTable.type.ct:54-56` `ns_host` / `is_static` / `type_host`

**发射**
- `selfhost/ct-ast/emit/EntryWriter.h.ct:1320-1347` 固有方法原型挑选；`:1337-1342` 要求 pub struct
- `selfhost/ct-ast/emit/DeclWriter.type.ct:413-439`；`:438` 仅 `d == 1`
- `selfhost/ct-ast/emit/EmitterCore.type.ct:44/66` `ct_` 前缀

**Arena**
- `selfhost/ct-ast/ast/Arena.type.ct:160-188`、`:284-296`
- `selfhost/ct-ast/ast/NodeRef.type.ct:14-38`
- `bootstrap/ct-ast/Arena.h:89,435-439`
- `selfhost/ct-ast/ast/module.toml`
- `selfhost/types.tsv:34`

**工具 / 门禁**
- `tools/module_check.py:78` `IMPL_RE`；`:271-293` `impl_methods`；`:700-713` `leaf_method_count`；`:716-737` `check_opaque`；`:740` caps；`:745-774` `header_externals`；`:1105-1177` `check_two_instance`
- `tools/ref1-externals-baseline.tsv`（Arena 5）
- `test/ref1/run.sh:179,193,208-209`
- `test/ref1/w2_ast.ct:10,15,17,18,20-28`；`test/probes/j5_leaf_overhead.sh:80,116`
- `test/ast/two_instance/Arena.ct:7-10`
- 临时量方法调用：`selfhost/ct-ast/emit/EmitWriters.h.ct:1819`（E-LOWER-001 正文）、`selfhost/ct-ast/diag/DiagRegistry.type.ct:60`（码表）
- `selfhost/check-all.sh:115-122`；`selfhost/check-seed.sh:11-27`；`selfhost/gen-seed.sh:9-16`

**规范 / 决策 / 规划**
- `docs/language-spec.md:2656-2663`、`:3434`、`:3450`、`:3455-3456`、`:2964`、`:3041-3046`
- `docs/language-spec.en.md:3282,3286-3287,4270,4291,4297`
- `lib/core/README.md:90`；`docs/glossary.md:62`
- `docs/proposals/defect-namespaced-static-method.md:157-159`
- `docs/decisions/D-005.md:69`；`D-037.md`；`D-045.md`；`D-055.md:235`；`D-056.md`
- `docs/planning/v141-json-p4-fixes.md:7`；`v141-post-audit.md:7-8`；`ref2-v134-plan.md:43-45`；`selfhost-refactor-roadmap.md:22,102,146,157-164`
- `AGENTS.md:136-144`；`CHANGELOG.md:8,121-125,413-420`
