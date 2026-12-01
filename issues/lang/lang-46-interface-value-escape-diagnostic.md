# LANG-46 · 接口值逃逸无诊断：借用视图存入更长寿命容器后悬垂

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（interface 装箱、借用/寿命诊断） |
| 定性 | **bug（诊断缺口）**：接口值是借用视图，不追踪来源寿命；局部对象存入更长寿命容器时 `ct` rc=0、无诊断，运行期 `stack-use-after-return` |
| 严重度 | **High**（静默 UB；与 SH-75 同类残余，触发面是字段/全局/更早栈帧） |
| 版本 | **v1.2.0**（2026-12-01 归入 v1.2 交付范围） |
| 锚点 | 2026-12-01 主张方裁定：立卡记录判据草案与反例；同日归入 v1.2 并实现 |
| 依据 | [p0-docs-review F1](../../docs/reviews/2026-12-01-p0-docs-review.md#L98-L102)；[patterns.md §1](../../docs/patterns.md#L41-L45)；[SH-75](../selfhost/sh75-local-iface-return-dangling.md)；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md)；本地 ASan 复现（见 §2） |
| 状态 | **verified** |
| 进度 | 已实现（2026-12-01）：语法级逃逸分类 + 稳定诊断 `W-TYPE-003`，探针 `test/ast/lang46_iface_escape.sh` |
| 处置证据 | **verified**（2026-12-01，REV 第二轮；见下方复核段） |
| 负责人 | DEV（执行方） |
| 交付窗口 | **v1.2.0** |
| 规模 | **M**（复用借用/寿命位 + 语法级逃逸分类）；若做跨过程 `out` 摘要则 **L** |
| 关联 | [SH-75](../selfhost/sh75-local-iface-return-dangling.md)（返回局部接口值，已修）；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md)（`Str` 视图逃逸 lint，可复用其借用位）；[LANG-42](lang-42-view-return-release-order.md)、[LANG-44](lang-44-local-container-autodrop.md)（逃逸/清理基础设施）；[test/patterns/observer](../../test/patterns/observer/prog.ct) |

## 1 问题

接口值是**借用视图**：`T x = obj;` 发射 `(void *)&obj`，接口值只保存源对象地址与 vtable，
不拥有 `obj`，也不携带源对象的寿命。当前编译器不追踪“接口值里的地址来自哪个存储期对象”，
因此把自动存储期的局部对象存入寿命更长的容器（结构体字段、全局/静态、更早栈帧里的数组）时，
`ct` 全链路 rc=0，容器里留下悬垂视图；直到运行期 ASan 才暴露。

[patterns.md §1](../../docs/patterns.md#L41-L45) 已经把“接口值是借用视图”写成显式警告，
并说明 Observer fixture 因为 `Subject`/`Log`/`Adder` 都在 `main` 同一帧所以安全；
但同一形状只要把“注册”移进一个会返回的 helper，就变成反例。文档有警告、编译器无防线，
这是本卡要补的诊断缺口。

与已修项的区别：

- [SH-75](../selfhost/sh75-local-iface-return-dangling.md) 覆盖“返回局部 struct 的接口值”，
  已用装箱/回归修掉；本卡覆盖**存入更长寿命容器**这一残余面。
- [SH-106](../selfhost/sh106-str-view-escape-no-lint.md) 覆盖 `Str` 视图返回局部/owner 的逃逸，
  已有借用位与 lint 基础设施；本卡复用同一思路，不另造平行分析。

## 2 反例与实测（2026-12-01，本地）

以 [test/patterns/observer/prog.ct](../../test/patterns/observer/prog.ct) 为形状，把注册动作移入
`register_one()`，让局部 `Log l` 在函数返回后仍被 `Subject.obs[0]` 引用：

```ct
trait Observer { void update(int v); }
struct Log { int n; } use Observer;
impl Observer for Log { void update(int v) { self->n = self->n + v; } }

struct Subject { Observer obs[4]; int n; };

static void register_one(Subject *s)
{
    Log l;
    l.n = 0;
    s->obs[s->n] = l;      /* 接口值 { &l, vtbl } 存进更长寿的 Subject */
    s->n = s->n + 1;
}

int main(void)
{
    Subject s;
    s.n = 0;
    register_one(&s);      /* l 已随 register_one 返回销毁 */
    s.obs[0].update(5);    /* 悬垂视图 */
    printf("%d\n", s.n);
    return 0;
}
```

`ct compile uar.ct -o uar.c`：**rc=0，零诊断**。生成 C 的关键行：

```c
static void register_one(struct Subject * s) {
    struct Log l = { .__observer_vptr = &Log_Observer_vtable };
    l.n = 0;
    s->obs[s->n] = (struct Observer_iface){ (void *)&l, &Log_Observer_vtable };
    s->n = (s->n + 1);
}
```

用 ASan 复跑：

```console
$ ct compile uar.ct -o uar.c && echo "ct rc=$?"
ct rc=0
$ cc -fsanitize=address -fsanitize-address-use-after-return=always -fno-inline -O0 uar.c -o uar
$ ASAN_OPTIONS=detect_stack_use_after_return=1 ./uar
=================================================================
==...==ERROR: AddressSanitizer: stack-use-after-return on address 0x...
READ of size 4 ...
    #0 ... in Log_Observer_update
    #1 ... in main
Address ... is located in stack of thread T0 at offset 32 in frame
    #0 ... in register_one
  This frame has 1 object(s):
    [32, 48) 'l' (line 36) <== Memory access at offset 32 is inside this variable
SUMMARY: AddressSanitizer: stack-use-after-return ... in Log_Observer_update
```

注意：`-O1` 可能把 `register_one` 内联进 `main`，从而掩盖 UAR；验收必须使用
`-O0 -fno-inline` 或 `-fsanitize-address-use-after-return=always`，否则会得到假阴性。

## 3 判据草案

目标不是禁止“所有接口值”，而是把**可证明的局部逃逸**在编译期拦住；同帧使用与堆/静态源不得误伤。

| # | 判据（草案） | 期望 |
| --- | --- | --- |
| J1 | helper 内 `s->obs[i] = local_obj;`（`s` 是参数/外部指针） | 在赋值点给 `E/W-IFACE-ESCAPE`（暂名，未登记），ASan 不再是唯一防线 |
| J2 | Observer fixture 原形：`Subject`/`Log`/`Adder` 同帧，`s.obs[i] = l;` | **零诊断**，行为不变 |
| J3 | 全局或 `static` 容器接收局部接口值 | 诊断（必然跨帧） |
| J4 | `new Log` 装箱后存入容器 | **零诊断**（堆对象寿命由持有方管理） |
| J5 | `static Log l;` 存入容器 | **零诊断**（静态存储期长于容器） |
| J6 | 通过 `out`/指针参数传给可能保存的未知函数 | 保守警告；可提供显式抑制/`unsafe` 逃生口；跨过程摘要不是 v1 前提 |
| J7 | `return local_obj;` 直接返回接口值 | 保持 SH-75 已修的硬错/装箱行为，不得回归 |
| J8 | 循环内局部对象存入循环外容器（每次迭代重建） | 诊断；按“源存储期 < 目标存储期”判定 |
| J9 | 立即按值传给不保存的调用（`consume(l)`，接口仅本次调用使用） | **零诊断**；需要“不逃逸参数”摘要或保守白名单 |
| J10 | `test/patterns/*`、`test/ast/*`、`examples/*` 语料 | 新诊断零误报；如有误报，先修判据再启用 |

诊断级别草案（可在实现时按误报率调整）：

- **硬错**：J3（全局/静态）、J7（返回局部）——跨帧事实确定，无合法同帧解释。
- **警告**：J1、J6、J8——目标寿命依赖调用方/参数，先 warning，稳定后再评估升 error。
- **不诊断**：J2、J4、J5、J9。

## 4 修复方向（不排期）

1. **语法级逃逸分类（先做）**：在接口赋值/字段写入处判定源表达式是否为自动存储期局部
   的取址，目标是否为字段、全局/静态、外部指针解引用或 `out` 参数；复用
   [SH-106](../selfhost/sh106-str-view-escape-no-lint.md) 已有的 `Var` 借用/寿命位，
   不新造平行分析。
2. **诊断挂点**：`frontend/type/TypeCheck.h.ct` 的接口装箱/赋值路径 + 赋值语句检查；
   诊断需带源码位置、源变量名与“接口值只借用、不拥有”的修复提示。
3. **跨过程（后续，可选）**：对 `out`/指针参数做“是否保存”摘要；不做全量逃逸分析。
4. **不改表示**：不在本卡给接口值加 owner/寿命字段；运行时兜底与表示变更另立卡。
5. **文档**：patterns.md 的警告补上诊断名与“helper 注册”反例；spec 的接口值章节补
   “可存储 / 可传更长寿命位置”的边界条款。

## 5 验收（草案）

- J1/J3/J8 用例触发诊断，且 `ct compile` 在 `-Werror` 下失败；J2/J4/J5/J9 零诊断。
  - 口径说明（2026-12-01）：`ct` CLI 没有 `-Werror` 开关，强制面由 `ct check` 把
    `W-TYPE-003` 升为 error 承担（与 SH-106 的同策略一致）；`ct compile` / `ct build`
    输出 `warning:`，`ct check` 输出 `error:` 并以非零退出。
- J1 在 `-O0 -fno-inline` ASan 下仍复现 UAR（证明是运行期真问题），修复后编译期即可拦截。
- `test/patterns/observer` 行为与输出不变；`check-ast`、`check-docs`、goldens 全绿。
- 新增正/负夹具：至少 1 个 helper 注册反例、1 个同帧正例、1 个堆对象正例、1 个 `static` 正例。
- 若采用 warning：CI 对新增警告清零；若采用 error：迁移说明与逃生口写入 spec。

## 6 处置

- 已实现（2026-12-01）：在赋值语句的接口目标分支做语法级逃逸分类——源为自动存储期局部对象
  （指针/数组/`static`/全局/参数/堆源提前排除），目标为全局/`static` 容器、外部指针/`ref`/`out`
  参数的字段或元素、或比源更外层的块时，发出 `W-TYPE-003`；`ct check` 按既有策略升为 error。
  `ct: allow-escape` 同行标记可显式放行（复用 SH-106 的逃生口）。
- 改动：`frontend/parse/Stmt.h.ct`（赋值挂点）、`frontend/parse/ParseSupport.h.ct`（分类器）、
  `tool/diag/Diag.h.ct`（警告种类 14）、`docs/diagnostics/codes.md`/`.en.md`（码表）、
  `test/ast/lang46_iface_escape.sh` + 夹具、`selfhost/check-ast.sh`（接入）。
- 判据覆盖：J1/J3/J8 触发且 `ct check` 报 error；J2/J5/J9 与 `ct: allow-escape` 零诊断；
  J7 返回局部接口值仍走 SH-75 的既有硬错/装箱，未改动。
- 未覆盖：J6（跨过程“是否保存”摘要）不在 v1 实现，仍可另立卡；J4 的夹具用 `Box<T>` + `new T { … }`
  持有堆 payload（`b.at()` 借出指针），分类器按指针解引用排除，只断言不产生 `W-TYPE-003` 误报。
- 证据：`test/ast/lang46_iface_escape.sh` 15 项全 OK；`check-warnings` 631 ok / 0 failed
  （语料零误报，J10）；`check-semantics` OK；`check-goldens-ast` 25/25；`check-docs` OK；
  `check-seed` 两轮重建字节一致。

## 复核（REV，2026-12-01）：**不签收**

独立复跑基线 `831c784d`，另用 `git archive HEAD` 导出干净树排除并行 SEC-22 脏改动干扰；证据在 `/tmp/rev46*`、断网、未改仓库文件。编译器均为 `sh selfhost/seed-ct.sh build` 自举。

**功能面成立**：

| 判据 | 期望 | 实测 |
| --- | --- | --- |
| J1 helper 存入参数容器 | W-TYPE-003，`ct check` rc≠0 | warn 于赋值点；check rc=1 |
| J3 全局/静态容器 | 同上 | warn；check rc=1 |
| J8 循环局部外出 | 同上 | warn；check rc=1 |
| J2 同帧 | 零诊断 | rc=0，0 条 |
| J5 `static` 源 | 零诊断 | rc=0，0 条 |
| J9 立即消费 | 零诊断 | rc=0，0 条 |
| `ct: allow-escape` | 零诊断 | rc=0，0 条 |
| J7 返回局部接口值 | 不回归 | 仍走 SH-75 装箱，build/run rc=0 |

运行期真实性：用修复前基线（`4f039c39`）编译器对 J1 夹具生成 C，`-O0 -fno-inline -fsanitize=address -fsanitize-address-use-after-return=always` 运行 → `stack-use-after-return`（rc=134），确认修复前为静默 UB。语料零误报：`test/patterns/observer`、`examples/01_greeter` 均 rc=0 / 0 条；`check-warnings` 633 ok / 0 failed。

**阻塞项（J4 判据未被真正覆盖）**：仓库夹具 [safe_new.ct:17](../../test/ast/lang46_iface_escape/safe_new.ct#L17) 在干净 HEAD 上编译失败：

```console
$ /tmp/rev46clean/ct build test/ast/lang46_iface_escape/safe_new.ct
safe_new.ct:17:20: error: cannot infer the type to box [E-PARSE-999]
```

探针 `expect_no_code()`（`test/ast/lang46_iface_escape.sh:73-81`）只 grep 日志里有没有 `[W-TYPE-003]`，**不校验 build rc**，所以该夹具仍被记为 ok（15 ok / 0 fail）。“堆对象正例零误报”这条判据实际空转，§5 要求的“1 个堆对象正例”未有效交付。REV 用可编译形态（`Count *p = box.at(); b.slots[0] = p;`）另行验证确实零诊断，功能本身无问题，但夹具与探针必须修。

**需执行方补完（本轮不签收）**：

1. 把 `safe_new.ct` 改为可编译的堆持有形态（指针直赋或 `Box<T>` 的 `at()` 借出指针），确保 `ct build` rc=0 且无 `W-TYPE-003`。
2. 让 `expect_no_code()` 断言 build rc=0（可复用 `expect_silent` 的 rc 检查），避免“编译失败也算零诊断”的空转。
3. 重跑 `bash test/ast/lang46_iface_escape.sh`，确认 15 项均为真实通过。
4. 顺手在卡内注明：ct CLI 无 `-Werror` 开关，强制面由 `ct check` 升 error 承担（与 SH-106 同策略），使 §5 的“`-Werror` 下失败”口径与实现一致。

**执行方补完（2026-12-01，待 REV 复核）**：

1. `safe_new.ct:17` 由 `s.obs[s.n] = *p;`（按值装箱，`E-PARSE-999: cannot infer the type to box`）
   改为 `s.obs[s.n] = p;`（`Box<T>::at()` 借出的指针直接装入接口值），`ct build` rc=0。
2. `expect_no_code()` 现在先断言 `build_one` 成功再查 `[W-TYPE-003]`，与 `expect_silent` 同形，
   编译失败不再被误记为“零诊断”。
3. `bash test/ast/lang46_iface_escape.sh` 重跑 15/15 通过，J4 为真实编译通过。
4. §5 已注明 `-Werror` 口径由 `ct check` 升 error 承担。

## 复核（REV，2026-12-01 第二轮）：**verified**

复跑基线 `e27c27ab`（补完提交 `ad1cdd7a`），`git archive HEAD` 导出干净树 `/tmp/rev46b`、seed 自举、断网、未改仓库文件。

上一轮四项阻塞逐条复核：

| # | 补完项 | 实测 | 判定 |
| --- | --- | --- | --- |
| 1 | `safe_new.ct` 改指针直赋 | 第 19 行 `s.obs[s.n] = p;`；`ct build` rc=0 | PASS |
| 2 | `expect_no_code()` 断言 build 成功 | 第 64 行先 `if ! build_one` 再查 `[W-TYPE-003]` | PASS |
| 3 | J4 真实编译 + 运行 | build rc=0，无 `[W-TYPE-003]`；ASan（`-fno-inline -O0`）运行 rc=0，无 UAR | PASS |
| 4 | §5 `-Werror` 口径 | 已注明由 `ct check` 升 error 承担（ct CLI 无 `-Werror`） | PASS |

**断言有效性（破坏性验证）**：在 `/tmp` 副本把夹具改回 `*p`（E-PARSE-999），探针输出 `FAIL safe_broken: the safe fixture did not build`——证明 `expect_no_code()` 不再把编译失败当“零诊断”。

回归抽验：J1 `warn_helper` 仍报 `W-TYPE-003` 且 `ct check` rc=1；J2 同帧零诊断；`ct: allow-escape` 零诊断。语料零误报：`test/patterns/observer/prog.ct`、`examples/01_greeter/greeter.ct` 的 `ct check` 均 rc=0 / 零诊断；`check-warnings` 631 ok / 0 failed。

`bash test/ast/lang46_iface_escape.sh <ct>`：**15 ok / 0 failed**（J4 已是真实通过）。本卡签收；残余照卡：J6 跨过程“是否保存”摘要不在 v1 范围。
