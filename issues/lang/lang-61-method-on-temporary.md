# LANG-61 · 指针型临时接收者的方法调用

| 项 | 值 |
| --- | --- |
| 模块 | language（方法调用 / AST 降级 receiver 规则） |
| 定性 | **能力缺口**：方法调用的接收者是“指针型临时量”时被一律拒绝；`Symbols` 方法化与 1,058 处链式调用都卡在这里 |
| 严重度 | P2（语言规则；阻塞 REF-3c O7.6，不影响现有用户代码） |
| 锚点 | `v1.6.0` 线，2026-12-10 |
| 状态 | **verified** |
| 提出 | USER（2026-12-10，REF-3c O7.0 B5 改判：`Symbols` 方法化 + 放宽 method-on-temporary） |
| 窗口 | `v1-PH-7`，provisional `2026-12-18 ～ 12-24`（见 §7；不夹带进 REF-3c） |
| 决策 | [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)：只放宽指针型临时接收者 |
| 依赖 | [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) 的 `Symbols` 十槽对外面；REF-3c O7.6 冻结等本卡 |
| owner | ARCH（规则/边界）；DEV（parser/AST/emit）；REQ（验收口径）；REV（复核） |

## 1 现象

方法调用的接收者来自一次方法调用（AST 里是 `N_MCALL` 的临时值）时，降级只在两种位置放行：

```ct
f().m();            // 语句起点：允许
int r = f().m();    // 赋值/声明初始化式右值起点：允许
int r = g(f().m()); // 实参位置：拒绝
```

错误文案（`E-LOWER-001`，`selfhost/ct-ast/diag/DiagRegistry.h.ct:60`，产出点
`selfhost/ct-ast/emit/EmitWriters.h.ct:1862`）：

```text
error: a method call on a temporary is only allowed at the start of a statement or of an assignment
```

这条规则把**值型**和**指针型**临时接收者一起拒了。指针型的典型形态是表访问器：

```ct
int at = s->sym_scope()->find_var(name)->slot;
```

`sym_scope(s)` 的全部实现是 `return &self->scope;`（`symbols/Symbols.h.ct:1676-1684`），返回值是
`struct Scope *`——它不拥有存储，也不延长任何对象的存活期。但作为 `N_MCALL` 的结果，它仍被当成“临时量”，
链式取用就落在第 3 种位置以外，被拒。`Symbols.h.ct:1486` 的字段注释、
`tools/gates/type-level-exceptions.tsv` 的 10 行都记录了这个约束。

## 2 代价

- **1,058 处**调用点（`grep -rhoE "sym_(...)->"`；含普通调用共 1,898）都是 `sym_*(s)->...` 的链式形态；
- 两个候选出路都被所有者否决（2026-12-10）：
  - **A 本地绑定**：每处先落 `struct Scope * t = sym_scope(s);`——调用点规模与可读性不可接受，语言缺口仍在；
  - **B 保留 facade**：9 条 `sym_*` + `symbols_new` 继续做自由函数，新增 `ct-free: facade` 或只登记
    `type-level-exceptions`——`Symbols` 没有回到对象面，`untagged` 永远差 10 条；
- 结果是 REF-3c 的 O7.6（`Symbols` 方法化）在规则落地前无法开工。

## 3 期望

**只放宽指针型临时接收者的方法调用，值型临时量维持原规则**（[D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) §2）：

```ct
// 全部允许（接收者静态类型是 T *，且根是已存在的存储）
s->scope()->find_var(name);
int at = s->scope()->find_var(name)->slot;   // 实参/初始化式里的链式取用
if (s->fns()->fn_at(i) != 0) { ... }         // 条件位置
a->next()->b()->c();                         // 多 hop，每 hop 各物化一次

// 全部仍拒绝（值型临时量 / 指针根是值临时量 / 左侧有未物化的副作用操作数）
int r = g(f().m());
ptr = f().field->m();
p = (&f())->m();
g(h(), s->scope()->find_var(n));
```

发射形态沿用既有 hoist（只求值一次、活到语句结束）：

```c
struct Scope * __ct_tmp0 = s->scope();
int at = __ct_tmp0->find_var(...)->slot;
```

## 4 规则边界

**允许位置**

1. 语句 / 赋值 / 声明初始化式起点（既有例外，不变）；
2. 链式调用的中间节（后续方法调用、字段访问、下标的前驱）；
3. 实参、`if`/`while` 条件、`return` 表达式、`&&`/`||` 与比较运算的操作数；
4. 多个指针型 hop：声明顺序自内向外，运行顺序与源码从左到右一致。

**安全边界**

- 接收者静态类型必须是指针（`T *`、接口指针、`ct_*` 指针）；值、容器句柄、`Str`、`Option`/`Result`、聚合字面量/复合临时量不适用；
- 指针链的根必须是已存在的存储（`self`、参数、局部、堆对象或其字段）；`f().field`、`&f()`、`(&agg).x` 的指针**不**放行（指向值临时对象，随该临时量结束）；
- 接收者左侧、同一语句内不得有**未物化**的副作用操作数（方法调用/赋值/自增）；有则仍报错，避免 hoist 改变求值顺序；
- hoist 不复制被指对象、不 `retain`/`release`、不改所有权；被指对象的存活期由原持有者保证。

**与既有例外 / spec 的关系**

- `EmitWriters.h.ct:1862` 的 `top == 0` 快速路径保留；新增判定只在其前面加“指针且满足上述边界”，不删原报错路径；
- spec §4.5（方法调用重写）里“提升**只允许**在两种位置”的句子改写为“**值型**接收者只允许在两种位置”，并新增指针型接收者条款；
- `E-LOWER-001` 文案与码**默认不改**（同一文案只对值型临时量保留，触发条件收窄）；
- **不改 C ABI、不改值接收者规则、不改接口接收者的 hop 规则**。

## 5 验收

**红证（先于实现，当前编译器上必须红）**

- 新建 `test/ast/p161_ptrtmp.sh`，最小三条：
  1. `int at = use(s->scope()->find_var(n));`（实参位置）
  2. `if (s->fns()->fn_at(i) != 0) { }`（条件位置）
  3. 两级 hop 的中间节（`s->scope()->owner->fn_at(i)` 形态）
- 红证提交是实现的父提交，记录 `baseline` sha 与原始输出（格式同 LANG-59/LANG-60 §7）。

**绿证（实现后，原始输出贴回本卡）**

- 上述三条编译、运行，结果与“先落局部绑定”的等价写法逐字一致；
- 生成的 C 含 `struct Scope * __ct_tmpN = s->scope();`，且 `s->scope()` 只求值一次；
- `Symbols` 方法化后 1,058 处调用点源码零改动，`free_fn_check --ratchet`、`type_level_check`、ref1 全绿；
- goldens/seed：`selfhost` 内部符号与 hoist 行变化与 unit 同 commit 重钉（`gen-seed.sh` + `bootstrap/MANIFEST.sha256`），用户可见 goldens 不变。

**负例（必须仍报错，文案逐字不变）**

- 值型临时量：`int r = g(f().m());`、`if (f().m()) { }`；
- 指针根是值临时量：`f().field->m()`、`(&f())->m()`、`(&agg).x->m()`；
- 接收者左侧有未物化的副作用操作数：`g(h(), s->scope()->find_var(n))`；
- 数组 / 函数指针声明符结果作接收者；
- 接口接收者的既有 hop 规则（`a.m()->n()`）不变。

**spec / 诊断 / 门禁**

- spec §4.5 增补本条款（不新增章节编号）；
- `docs/diagnostics/codes.md` 与 `test/ast/errors/diag-codes.tsv` 无新增行（复用 `E-LOWER-001`）；
- 全量：`bash selfhost/check-all.sh`、`python3 test/docs/check-docs.py` 绿。

## 6 不做

- 不放宽值型临时接收者的位置限制；
- 不放宽对值临时量取地址（`&f()`）与指向值临时对象的指针；
- 不为了 1,058 处调用点改语法、加新运算符或新糖；
- 不保留 `Symbols` facade，也不新增 `ct-free: facade` 类别（所有者已否决）；
- 不改 C ABI、诊断码、goldens 期望；
- 不把本卡的改动夹带进 REF-3c 的批次 commit。

## 7 版本与 phase

- **已定：`v1-PH-7` / `v1.7.0`（MINOR）**。语言行为放宽不是 bug fix，按 MINOR 处理；phase 卡见
  [docs/phases/v1-PH-7/card.md](../../docs/phases/v1-PH-7/card.md)，状态“冻结（待排期/所有者解冻）”，
  需求条目 [`REQ-LANG-61-1`](../../docs/planning/requirements-pool.md)；
- 窗口 provisional `2026-12-18 ～ 12-24`：与 REF-3c 单写者串行，上一项未收口不因日期自动开工；
- REF-3c 只是消费方：**O7.6 冻结（依赖 LANG-61）**，本卡 E7-6 满足前不开窗；`Symbols` 方法化与 1,058 处调用点不改属于 O7.6，不在本卡实现。

## 7 红证 / 绿证

### 7.1 红证（baseline `1a28bc8ef`，先于实现）

`baseline: 1a28bc8ef`（`git merge-base --is-ancestor 1a28bc8ef HEAD` 成立）。
三条最小红例分别编译；每个都退出 1，报**逐字同一句** `E-LOWER-001` 文案。条件例带
`.format()`，使 AST 条件降级路径参与（LIR 在纯表达式条件上会内联指针接收者，不产生该诊断）。

```console
$ export CT_CORE_DIR=<repo>/lib/core
$ <baseline>/ct-ast red_arg.ct -o red_arg.c
red_arg.ct:25:1: error: a method call on a temporary is only allowed at the start of a statement or of an assignment
exit=1

$ <baseline>/ct-ast red_cond.ct -o red_cond.c
red_cond.ct:25:1: error: a method call on a temporary is only allowed at the start of a statement or of an assignment
exit=1

$ <baseline>/ct-ast red_hop.ct -o red_hop.c
red_hop.ct:25:1: error: a method call on a temporary is only allowed at the start of a statement or of an assignment
exit=1
```

三个用例体内核（完整夹具为同文件 `impl` 头 + `main`）：

```ct
int at = use(sym->scope()->find_var(3));                                  /* 实参 */
if (use(sym->fns()->fn_at(1)) != 0 && "v={n}".format().len() > 0) { }     /* if 条件 */
int at = use(sym->scope()->owner()->fn_at(5));                            /* 两级 hop */
```

脚本级红证（三条红例在 baseline 上被拒，正例块报错；负例 `if (f().m())` 与
`(&f())->m()` 在 baseline 上**未**被拒，属 S1 要收窄的触发条件）：

```console
$ bash test/ast/p161_ptrtmp.sh <baseline>/ct-ast
FAIL p161/ptr-tmp: the pointer-temporary receivers were refused
  chain.ct:34:1: error: a method call on a temporary is only allowed at the start of a statement or of an assignment
FAIL p161/ptr-tmp: no pointer-receiver hoist in the generated C
FAIL p161/ptr-tmp: a hop was evaluated more than once
FAIL p161/ptr-tmp: neg_value_cond is refused
  exit 0; expected E-LOWER-001
FAIL p161/ptr-tmp: neg_addr is refused
  exit 0; expected E-LOWER-001
rc=1
```

### 7.2 绿证（S1 实现后）

```console
$ bash test/ast/p161_ptrtmp.sh <ct-ast>
ok   argument / condition / two-level hop receivers are accepted
ok   the chain matches the local-binding spelling byte for byte
ok   the pointer receiver is hoisted into a typed temporary
ok   every hop is evaluated exactly once
ok   value receivers keep the statement / assignment positions
ok   neg_value_arg keeps E-LOWER-001 verbatim
ok   neg_value_cond keeps E-LOWER-001 verbatim
ok   neg_addr keeps E-LOWER-001 verbatim
ok   neg_field keeps E-LOWER-001 verbatim
ok   neg_side keeps E-LOWER-001 verbatim
ok   neg_iface keeps E-LOWER-001 verbatim
ok   the array receiver keeps its diagnostic
ok   the function-pointer receiver keeps its diagnostic
rc=0
```

生成 C（同一夹具的 `main`，临时名沿用文件内计数器）：

```c
    struct Scope * _ct_tmp7 = ct_Symbols_scope(sym);
    arg = ct_use(ct_Scope_find_var(_ct_tmp7, 3));
    int _ct_c8;
    struct Fns * _ct_tmp9 = ct_Symbols_fns(sym);
    _ct_c8 = !!((ct_use(ct_Fns_fn_at(_ct_tmp9, 1)) != 0));
    if (_ct_c8) {
        struct String _ct_tmp10 = ct_str_alloc("v=", (int)((sizeof("v=") - 1)));
        ct_str_append_int(&_ct_tmp10, (long)(n));
        _ct_c8 = !!((ct_String_len(&_ct_tmp10) > 0));
    }
    if (_ct_c8)     {
    struct Scope * _ct_tmp11 = ct_Symbols_scope(sym);
    struct Owner * _ct_tmp12 = ct_Scope_owner(_ct_tmp11);
    hop = ct_use(ct_Owner_fn_at(_ct_tmp12, 5));
```

运行结果 `arg=8 cond=1 hop=105 seq=1326145`，与本地绑定写法逐字一致；`seq` 的每一位
对应一次 hop 求值，没有重复。生成 C 中 `= ct_Symbols_scope(sym);` 出现 2 次（实参、两级
hop 各一次）、`= ct_Symbols_fns(sym);` 1 次、`= ct_Scope_owner(` 1 次。

### 7.3 触发条件收窄（E-LOWER-001 文案/码不变）

| 形态 | baseline | S1 之后 |
| --- | --- | --- |
| 指针型临时接收者（实参 / `if` 条件 / 两级 hop / 链式中间节） | `E-LOWER-001` | 放行，hoist 一次 |
| 值型临时接收者（`g(f().m())`、`if (f().m())`） | 实参拒；条件**未拒**（产出编不过的 C） | 两处都拒，`E-LOWER-001` |
| `&f()`（对值临时量取地址） | 未拒（产出编不过的 C） | 拒，`E-LOWER-001` |
| `f().field->m()`（指针根是值临时量） | 实参拒 | 实参仍拒 |
| 左侧有未物化的副作用操作数 | 拒 | 仍拒 |
| 接口接收者 hop `a.m()->n()`（嵌套位置） | 拒 | 仍拒（行为不变） |
| 数组 / 函数指针声明符结果作接收者 | 拒（各自文案） | 不变 |

`docs/diagnostics/codes.md` 与 `test/ast/errors/diag-codes.tsv` 无新增行（复用
`E-LOWER-001`；`DiagRegistry` 未改）。

### 7.4 spec / 诊断同步（S2）

- `docs/language-spec.md` §4.5（英文镜像 §4.5）：总则把“只允许两种位置”限定为**值型**
  接收者，新增“指针型临时接收者”条款——允许位置、`T * __ct_tmpN = <receiver>;` 的 hoist
  形态、求值顺序边界（左侧无未物化副作用；循环条件保持内联）与仍拒清单；
- `E-LOWER-001` 文案与码不变：`diag/DiagRegistry.h.ct:60` 未改，`docs/diagnostics/codes.md:80`
  与 `test/ast/errors/diag-codes.tsv:199` 无新增行；
- 负例夹具在 `test/ast/p161_ptrtmp.sh` 内逐字断言文案与 `[E-LOWER-001]` 码。

## 8 处置（DEV，2026-12-10，v1-PH-7 S0–S3；主张 fixed，状态待 REV）

### 交付

| 阶段 | 提交 | 内容 |
| --- | --- | --- |
| S0 | `08b8ee16e` | `test/ast/p161_ptrtmp.sh` 红证（实参/条件/两级 hop）、check-ast 挂载、sh141 定位改名；baseline `1a28bc8ef` 三条均 `E-LOWER-001` |
| S1 | `2b87c2f58` | AST `hoist_scan_seen`：指针型接收者在 `top == 0` 处改用既有 hoist（消费调用 aux 8/10、根是指针拼写、左侧无未物化副作用）；`cond_receiver_check` 收窄条件里的值型接收者；`(&f())->m()` 定位诊断；LIR 条件对值型/`&expr` 回落 AST |
| S2 | `8a0247dc2` | spec §4.5（中/英）指针型临时接收者条款与仍拒清单；诊断表无新增行 |
| S3 | 收口提交 | `CTC_VERSION 1.7.0`、seed 重钉（`bootstrap/ct-ast/**` + `MANIFEST.sha256`）、goldens/ABI 头 banner 重钉、卡/账本/需求池/roadmap/phase-log/session-map |

### 验证（原始输出）

```console
$ bash test/ast/p161_ptrtmp.sh <ct>
ok   argument / condition / two-level hop receivers are accepted
ok   the chain matches the local-binding spelling byte for byte
ok   the pointer receiver is hoisted into a typed temporary
ok   every hop is evaluated exactly once
ok   value receivers keep the statement / assignment positions
ok   neg_value_arg keeps E-LOWER-001 verbatim
ok   neg_value_cond keeps E-LOWER-001 verbatim
ok   neg_addr keeps E-LOWER-001 verbatim
ok   neg_field keeps E-LOWER-001 verbatim
ok   neg_side keeps E-LOWER-001 verbatim
ok   neg_iface keeps E-LOWER-001 verbatim
ok   the array receiver keeps its diagnostic
ok   the function-pointer receiver keeps its diagnostic

$ TMPDIR=/tmp/dev-v170 bash selfhost/check-all.sh
== summary: 1885 passed, 0 failed, 7 skipped ==
check-goldens-ast: 33/33
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
security probes: 10 PASS, 0 EXPECTED-FAIL
check-all: OK (10 hard gates green)

$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 72 tagged exception(s))
$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)
$ bash test/ref1/run.sh
```

### 范围与已知边界

- 只放宽指针型临时接收者；值型临时接收者保持“语句/赋值起点”两处限制；
- 指针根必须是已存在存储：`f().field->m()` 在嵌套位置仍 `E-LOWER-001`，`&f()` 在任何位置都拒；
- 接收者左侧同一语句内有未物化副作用操作数（方法调用/赋值/`++`/`--`）时仍拒，hoist 不重排；
- 循环条件里的指针接收者内联求值（每次条件各一次），不提到循环外；
- 接口接收者的既有 hop 规则、数组/函数指针声明符结果的硬错、C ABI 与 `ABI_VERSION` 不变；
- `E-LOWER-001` 文案与码不变（`DiagRegistry` 未改），只收窄触发条件；
- baseline 上 `if (f().m())` 与 `(&f())->m()` 原本未被拒（产出编不过的 C / 双求值），
  S1 一并收窄为定位诊断；这是对既有缺口的对齐，不是新诊断码；
- `Symbols` 方法化（REF-3c O7.6 本体）不在本卡；1,058 处调用点源码零改动，O7.6 的规则
  前置已满足；
- `bash test/ref1/run.sh` 在 baseline `1a28bc8ef` 与 HEAD 上均为 140 passed / 29 failed，
  失败集合逐条相同（存量 REF-1/W12 棘轮）；本卡未新增失败，E7-6 的两条 ratchet
  （`free_fn_check --ratchet`、`type_level_check`）均绿。
