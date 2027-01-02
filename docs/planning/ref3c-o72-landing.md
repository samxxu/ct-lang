# REF-3c O7.2 落地记录：OwnershipPlanner 104、TypeInfer 33、1,247 → 1,110

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O72-LANDING-1`（O7.2 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-10）**：两个 unit 的 137 条未标自由函数 → 0；`free_fn_check` 1,247 → **1,110** |
| 基线 | `7b251b2f7`（O7.2 开工前 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 落地记录](ref3c-o70-landing.md) · [O7.1 落地记录](ref3c-o71-landing.md) · [开工前阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §6 |

> 本文件回答 O7.2 的四项交付：①`OwnershipPlanner` 的决策函数归 `ct_OwnPlanner`
> 宿主对象（持 `ct_OwnHost *` 与行表、上一条决策），`ct_OwnHost` 的 14 个函数
> 指针仍只作 `callback`；②`TypeInfer` 的新 `ct_TypeInfer` 子对象持 `TypeCheck *`，
> 不把 33 个方法硬塞进 `row` `TypeCheck`；③104 + 33 归零、1,247 → 1,110、tagged
> `pure` 不增加；④每个 unit 先红后绿、独立提交，fixture 与 seed 同 commit。

## 1. 结论总表

| 项 | 结论 |
| --- | --- |
| `semantics/TypeInfer.type.ct` | 33 → 0；`ct_TypeInfer`（1 字段 `struct TypeCheck *ty` + `of()` + 8 条递归 trait 方法）、`ct_TypeInferQuery` 8 条转发器、`ct_TypeInferIface` 6、`ct_TypeInferBox` 3、`ct_TypeInferNode` 12、`ct_TypeInferNodeExtra` 4 |
| `semantics/OwnershipPlanner.type.ct` | 104 → 0；`ct_OwnPlanner`（4 字段 + `get()` + `own_decide` / `own_move_index` + 7 条递归 trait 方法）、`ct_OwnRec` 7 条转发器、`ct_OwnRows` 12、`ct_OwnRowsPush` 11、`ct_OwnSession` 12、`ct_OwnBlock` 10、`ct_OwnText` 12、`ct_OwnType` 10、`ct_OwnDecl` 12、`ct_OwnRet` 10、`ct_OwnFind` 3、`ct_OwnClass` 2 |
| 递归（B8 / R3） | Ct 固有方法没有方法前向声明：`tc_expr_type ⇄ addr/ctype/deref/index/member_or_arrow/type_text`（含单向 helper `ctype_member`）与 `sb_expr_is_zero` / `sb_expr_type_text` / `sb_ret_place_unsafe` / `sb_rhs_fresh` / `sb_rhs_place` / `adt_owns ⇄ adt_own_kind` 各进一个 `trait` + `impl Trait for <host>` 块；不新增显式栈，DFS 顺序与输出逐字不变 |
| 账目 | `free_fn_check`: `94 unit(s), 1110 legacy free function(s), 120 tagged exception(s)`；减少 137 = 104 + 33 |
| tagged `pure` | 51 → 51（不增加）；`factory` 1 → 1；`ffi` 13 / `entry` 24 / `callback` 62 不变 |
| 类型级 | `type_level_check`: `113 behaviour type(s), 0 pinned, 0 new free instance/factory`（95 → 101 → 113） |
| 类型上限 | `type_cap_report: OK (66 pinned, 31 over-cap, 35 row-with-methods, 0 removed)`；新增 18 个类型（2 个宿主对象 + 16 个 0 字段 companion），全部 ≤12 方法 |
| 版本 | 1.7.0 未变；无 tag、无 push |

## 2. `TypeInfer`：33 条 → `ct_TypeInfer` 子对象

`TypeCheck` 是 `row`（D-067 B3），不把 33 个方法堆上去。落地形态：

- `pub struct ct_TypeInfer { struct TypeCheck *ty; } use TypeInferRec;` —— 子对象
  持 session；`of(struct TypeCheck *tc)` 绑定单例并返回它，`ty` 是方法体里的
  session 读（`self->ty->arena`，原 `self->arena`）。
- `pub trait TypeInferRec` 8 条原型（`tc_expr_type`、`tc_expr_ctype`、
  `tc_expr_type_text`、`tc_expr_index`、`tc_expr_addr`、`tc_expr_deref`、
  `tc_expr_member_or_arrow`、`ctype_member`），一个
  `impl TypeInferRec for ct_TypeInfer` 块容下互递归；单块内互调
  `self->tc_expr_*(...)`，顺序无关（实测见 §5）。
- `ct_TypeInferQuery` 保留显式 session 拼写：8 条 `pub static` 转发器把
  `tc_expr_*(tc, ...)` 转成 `of(tc)->tc_expr_*(...)`，所以 21 处跨单元调用点
  只改前缀，不重写调用形状。
- 其余 26 条按职责进 4 个 companion（Iface 6 / Box 3 / Node 12 / NodeExtra 4）。
- `pub struct TypeInfer { int unused; }` 保留为 unit 锚（`row`，不对象化）。

## 3. `OwnershipPlanner`：104 条 → `ct_OwnPlanner` 宿主对象

- 原 `OwnershipPlanner` 行（`void *rows` / `struct ct_OwnHost *host` /
  `decision` / `ret_move`）改名为 `ct_OwnPlanner` 并升 `host`：
  `get()` 是全局单例入口（原 `own_planner()`），`own_decide` /
  `own_move_index` 是它的实例方法。
- `OwnRec` trait 收 7 条递归决策（显式 `struct ct_OwnHost *h` 参数保留原拼写），
  `ct_OwnRec` 7 条 `pub static` 转发器保持 `sb_*(own_host(), ...)` 调用面。
- 其余 97 条按状态/文本/声明/返回/字段/查询拆分到 10 个 companion，全部
  ≤12 方法；纯分类器（`base_type_text`、`sb_container_view`、`sb_path_is`、
  `sb_snap_find`、`own_ret_place_decide`）进 `ct_OwnText` / `ct_OwnClass`
  静态 namespace，不新增文件级 `g_*`。
- `ct_OwnHost` 的 14 个函数指针字段与 14 个 `callback` 适配器不动：它们是
  C 函数指针表，Ct 没有方法值形态。
- 跨单元 177 处调用点改为 `semantics::<Owner>::name(...)`；`own_decide` /
  `own_move_index` 的 1 处消费点（`EmitWriters`）取
  `ct_OwnPlanner::get()` 后经实例调用。

## 4. 同 commit 的 fixture 与工具更新（B7）

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_o72_typeinfer.py` / `check_o72_owner.py` | 新增：0 未标、方法归属、12 方法上限的 unit 形状断言；红提交先于实现 |
| `test/ref1/run.sh` | REF-3C 段注册两个形状 fixture |
| `test/ast/p87_checker.sh` | 读 `impl TypeInferRec for ct_TypeInfer` 里的 `tc_expr_type`；切片清单仍 17、kinds 仍 22，变异负例仍红 |
| `test/ast/p88_helpers.sh` | 接受 `pub static` / trait 方法拼写；三处 NodeKind 穷举 match 仍各 1 |
| `test/ast/test25_unit_typecheck.c` | 白盒 C harness 改调 `ct_semantics_ct_TypeInferNode_tc_expr_{num,fnum}` |
| `test/ref4/s2_probe.sh` | V3 改判 O7.2 的 facade 落点（TypeCheck.h 不再发布推断 facade；TypeInfer.h 发布 companion 方法；TBuilder 同时 import TypeCheck/TypeInfer） |
| `tools/b2_layout_check.py` | 允许同名 forwarder，判据仍是“owner unit 定义”；trait 原型也算 `pub` 面 |
| `tools/b4_layout_check.py` / `tools/lower_layout_check.py` | unit 形状接受 `ct_OwnPlanner` 宿主与 `pub static`/trait 方法拼写（selftest 的旧形状 fixture 仍绿） |
| `test/ref1/check_semantics_slice.py` | `OwnershipPlanner` 形状断言改为 `ct_OwnPlanner`；`semantics::sb_*` 计数接受 `ct_Own*::` 前缀 |
| `test/ref1/check_r6_4a.py` | 决策表导出面由 `own_ret_place_decide` 改为 `ct_OwnClass`（方法随类型导出） |
| `selfhost/types.tsv` | +18 类型（TypeInfer 6、Ownership 12）、`OwnershipPlanner` row 行改为 `ct_OwnPlanner` host |
| `selfhost/ct-ast/semantics/module.toml` | `types` 登记 18 个新类型；`exports` 去掉 `own_ret_place_decide`，加 `ct_OwnClass` |
| `tools/gates/ct-free-baseline.tsv` | 删两行；头 `# baseline: 1d4229786` |
| `docs/history/p88_metrics.md` | live pin `emitted_after` 169011 → 169858 → 171415 |

## 5. 递归可行性实测（B8）

落地前用 seed 编译器做了最小实验（`/tmp` 内，不入库）：

- 固有 `impl T { pub static int a(...) }` 前向引用/自递归：`error: no function of
  that name in that namespace`；`pub static` 有 C 原型也不改变 Ct 侧解析。
- `trait` + 单个 `impl Tr for T` 块内的互递归（`self->b(...)` / `self->a(...)`）：
  编译、构建、运行通过；把两条 `impl Tr for T` 拆成两块会报
  `duplicate impl of trait` 且先出现的方法看不到后出现的方法。
- `T::get()->trait_method(...)` 连式接收者被拒（`method receiver must be a
  variable, an element, a call or a field chain`）；转发器内先落局部变量
  （`struct T *pl = T::get(); pl->method(...)`）即通过。
- `pub static` 方法的接收者名不能叫 `self`（发射器把 `self` 当接收者并改名），
  因此静态方法一律把 session 参数命名为 `h`。

结论：两处递归簇各用一个 trait impl 块，转发器保留旧拼写；不引入显式栈。

## 6. 验证记录

### 6.1 TypeInfer（feat `70206134b`）

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (95 unit(s), 1214 legacy free function(s), 120 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (101 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (66 pinned type(s), 31 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 401 row(s), all declared, no empty shell

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

### 6.2 OwnershipPlanner（feat `424dc405b`）

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (94 unit(s), 1110 legacy free function(s), 120 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (113 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (66 pinned type(s), 31 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 412 row(s), all declared, no empty shell

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

### 6.3 seed / goldens / ref1 / 治理门禁

```console
$ bash selfhost/gen-seed.sh
==> seed: 123 .c + 125 .h, 232751 lines, 9944 KB
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash selfhost/check-goldens-ast.sh <ct-ast>        # check-all gate 12
check-goldens-ast: 33/33

$ sh test/ref1/run.sh REF-3C
test/ref1: 4 passed, 0 failed

$ bash tools/check.sh g1 / g6 / g8
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor) / g6: OK (436 issues; verified=416 rejected=15 deferred=2 superseded=3) / g8: OK (PN-2 version coherence; 9 legacy offsets)

$ python3 test/docs/check-docs.py
check-docs: OK
```

全量 `test/ref1/run.sh` 与基线 `7b251b2f7` 的失败集合逐条对照见 §7。

## 7. 未完成 / 仍然红

1. **O7.3–O7.11 未开工**：1,110 条仍在 baseline；本批只做 O7.2 的 137 条。
2. **ref1 全量既有红**：与基线 `7b251b2f7` 对照，失败集合逐条相同（见下）；
   本批不靠改断言凑绿。
3. **`pure` 仍 51 条**（不增不减）：按计划由 O7.3 / O7.5 / O7.11 收口。
4. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 只随 unit
   commit 重钉。

```console
$ sh test/ref1/run.sh                      # HEAD（含 O7.2）
test/ref1: 146 passed, 27 failed
$ git archive 7b251b2f7 | tar -x -C /tmp/ref3c2-base && cd /tmp/ref3c2-base && sh test/ref1/run.sh
test/ref1: 144 passed, 27 failed
$ diff <base FAIL 列表> <HEAD FAIL 列表>
（27 条失败标签逐条相同；仅 “95/113 behaviour rows”、“2465/2483 functions” 三处计数文本随本批变化）
```

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `7b251b2f7` | 基线 | O7.2 开工前 HEAD |
| `6a9b6320a` | `test` 红 | TypeInfer companion 形状 |
| `70206134b` | `feat` 绿 | TypeInfer 33 → 0 + fixture + seed + pin |
| `1d4229786` | `test` 红 | OwnershipPlanner companion 形状 |
| `424dc405b` | `feat` 绿 | OwnershipPlanner 104 → 0 + fixture + seed + pin |
| `（doc 提交）` | `docs` | 本落地记录 |
