---
id: SH-137
title: "OO 单元化：空壳对象、自由函数宿主与过宽 trait 仍未对象化"
status: verified
window: "REF-3 O0：O0-a/O0-b 已交（2026-12-08）；O0-c 待签；未签不开 O1（不 bump、不 tag、不改代码）"
area: selfhost
severity: P2
opened: 2026-12-07
confirmed-by: REVIEW-oo-unit-2026-12-07
---

# SH-137 · OO 单元化（REF-3）

> **2026-12-09 校准**：本条的 `verified` 只代表 REF-3 的 unit 级验收，不代表类型级 OO 完成。类型级仍有 22 个行为类型/406 个同模块自由实例/14 个全局工厂；后续为 [SH-152](sh152-type-level-oo-gate.md) / [REF-3b](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md)。

## 来源

[OO 单元拆分评审 2026-12-07](../../docs/reviews/2026-12-07-oo-unit-decomposition-review.md)。
**性质：结构重构，不是新语言特性；不占 phase、不 bump 版本。**

## 认可并落库

1. **核心判断成立**：文件级变小 ≠ OO 单元化；空壳 `int unused` + 自由函数 + 外部宿主指针，只是“文件 + 命名空间”。
2. **对象判据 1–6** 接受：主对象、状态/不变量、行为在对象上、显式协作者、窄接口、文件边界服从对象边界。
3. **空壳对象、自由函数宿主、过宽 trait、全局状态、import cycle、只用行数判拆分**这些结构债成立。
4. **低风险样板顺序**作为候选：`PkgInstall` → `RuntimeAmalgam` → `EmitEntry`/`EmitDecl`/`EmitShell` → `TBuilder`；`Expr`/`Parser`/`Stmt`/`EmitWriters` 后置。
5. **验收原则 1–8** 接受：禁止无理由空壳；核心行为不得以 `foo(struct Host *self, ...)` 承载；无 `g_plan`；无环；函数体硬上限 ≤300、软目标 ≤200；行数只作告警。

## 不认可/待确认

- **不冻结报告 §4.1–§4.7 的具体对象清单**（`ExprParser`/`StmtParser`/`WriterContext` 等只是方向，需逐样例 ARCH 设计后再开工）。
- **不冻结 §5 的 1–10 顺序**；只接受“先低风险样板、后高耦合核心”的方向。
- **不接受“所有拆分都只是文件级”这一绝对化表述**：`Symbols`/`TBuilder`/`Parser` 已有真实对象/状态，问题是对象化程度和单元拥挤，不是完全没有。
- **报告计数已过期（2026-12-08 更正）**：2026-12-07 的 `>1000` 32 / `>2000` 16 已被 O0-a 重扫取代为 **31 / 15**；`g_plan` 同时在 `lir/LModule.h.ct:352`（`static` 定义）与 `emit/EmitShell.h.ct:117`（`pub` 声明），不只在一处。实施以 [O0-a 审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) 为准。
- **不把具体目标对象设计当成已批准**；先做 `PkgInstall` 或 `RuntimeAmalgam` 一个样板，评审通过后再复制模式。

## 验收

- 每个样板：对象拥有状态/不变量，核心行为在 `impl` 上；自由函数只做薄适配；
- 无新增 `pub struct X { int unused; }`，除非有 `no-state` 理由；
- 无新增 `g_*` 全局；无新增 import cycle；
- 函数体：硬上限 300、软目标 200；行数只告警；
- 生成 C 行为不变；`check-all`/seed/goldens 绿；每片独立回滚。

## 范围

P2；REF-3 维护工作流，不占 phase、不 bump。Owner：ARCH（对象边界）、DEV（实现）、REV（复核）。

## 600 行 trait 阈值（所有者 2026-12-07）

**单文件 trait / impl 超过 600 行，视为颗粒度不足的强信号，必须做对象边界复核。**

- 这不是“按 600 行硬切”：仍然按状态、不变量、协作者和接口边界拆；
- 纯数据表、生成代码、极薄适配可以例外，但必须在 issue/设计中写明 `no-split` 理由；
- 复核结论只有三种：
  1. 拆成多个对象/上下文；
  2. 保留单文件但拆成多个窄 trait；
  3. 明确登记为“纯函数/纯表”的合理例外；
- 行数只作触发条件，不作为完成判据；拆分后仍要满足对象判据 1–6。

> `min(a,b,c) → T[]` 的调用点糖已单独立 [REQ-VARARG-SLICE-1](../../docs/planning/requirements-pool.md#req-vararg-slice-1--静态方法调用点的-slice-变参糖)；本条只记录当前 `T[]`/固定 arity/静态方法口径，不把 `T...` 当现状。

## 自由函数允许表（2026-12-07 修订）

**默认禁止自由函数。** 只有以下位置可以保留：

| 类别 | 允许 | 约束 |
| --- | --- | --- |
| C ABI / `main` | 是 | 薄壳：参数转换 + 一次对象调用；标 `ffi`/`entry` |
| C 回调 / 生成 dispatch | 是 | 只做分发，不承载业务 |
| 测试入口 / 生成代码 | 是 | 不计入生产对象统计 |
| 纯函数、工厂、算子 | **否** | 改为 `impl` 方法、`map trait` 或静态方法 |

> 2026-12-08 O0-b 提议把 `pure`/`factory` 纳入受控例外（`ct-free` 标签 + 人检）；待 O0-c 签，未签前仍按本表。见 [设计](../../docs/planning/ref3-o0-b-pkginstall-design.md) §6。

### `min` / `max` 的形式

不要：

```ct
min(a, b);
```

要：

```ct
pub struct Comparison<T> {}   /* static-only 命名空间，不实例化 */

impl<T> Comparison<T> {
    static T min(T a, T b);
    static T max(T a, T b);
}
```

调用：

```ct
Comparison<int>::min(a, b);
Comparison<int>::max(a, b);
```

- 泛型静态方法：`Type<Args>::name(args)`；
- 非泛型静态方法：`Type.name(args)`，不是 `Type::name(args)`；
- `static` 只能进固有 `impl`，不能进 trait/带 `use` 的 impl；
- **`static T min(T ...)` 不可行/不建议**：CT 的 `...` 是 C 变参，不是 typed pack；静态方法必须在 `...` 前有具名参数（`static T min(T first, ...)` 才过语法），尾段的类型与个数都不检查；
- 固定 2 个用 `min(T a, T b)`，3 个用 `min3(T a, T b, T c)`，更多用 `min_all(Vec<T>)`；不要用 `T ...` 伪装类型安全；
- `Comparison<T> {}` 是**无状态静态命名空间**，不是 `int unused` 假对象；不得借它绕过 OO 对象判据。

### 纯函数/工厂的处理

- `clamp` → `map trait IntOps for type int` 的实例方法，或 `Comparison<T>` 静态方法；
- `str_compare` → `Str.compare` 方法；
- `hash_bytes` → `Bytes` / `Str` 的 `hash()` 方法；
- `vec_new` → `Vec<T>::new()` 静态方法；
- 不允许再以“纯函数”为理由保留自由函数。

## O0-a 重扫证据（2026-12-08）

基线 `29419e5c0`（v1.3.7 `baa17657c` + O0 排期提交）。完整命令、`file:line` 与逐项清单见 [ref3-o0-audit.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md)；`g_*` 全表见 [ref3-o0-audit-globals.tsv](../../docs/planning/ref3-o0-audit-globals.tsv)。

| 项 | 计数 | 关键位置 / 命令 |
| --- | ---: | --- |
| 单元 / 总行数 | 125 / 107,630 | `find` + `wc -l` |
| 文件 `>1000` / `>2000` | 31 / 15 | `wc -l` + `awk`；最大 `emit/EmitWriters.h.ct` 7,682 |
| 单块 `trait`/`impl` `>600` | 8 | 最大 `impl ParseOps for Parser` 2,285（`grammar/Parser.h.ct:3679-5963`）；全部在 `grammar` |
| 自由函数 / 方法 | 2,530 / 365 | `python3 tools/p85_inventory.py --root . doc` |
| 文件级 `g_*` | 112 处（109 名） | 72 单例、17 标志、9 句柄、14 常量表 |
| import cycle / 边 | 0 / 981 | 同工具；入度最高 `symbols/Symbols.h.ct` 60 |
| 空壳 `int unused` | 75 | 含 `pkg/PkgInstall.h.ct:29` |
| 函数体 `>300` / `>200` | 2 / 28 | 最大 `pkgo_fetch_git` 396（`pkg/PkgInstall.h.ct:47`） |

结论：文件级计数与 2026-12-07 评审持平；结构债主体是自由函数（87.4%）、`g_*` 与空壳，600 行规则覆盖不到。

## O0-b 设计提交（未签）

`PkgInstall` 的对象边界设计已提交：[ref3-o0-b-pkginstall-design.md](../../docs/planning/ref3-o0-b-pkginstall-design.md)。

- 三个对象：`Installer`（`struct PkgInstall`）、`ct_GitFetcher`、`ct_InstallPlanner`；全部留在 `PkgInstall.h.ct` 一个单元（发射器不允许一个类型的 `impl` 跨单元）；
- 每个对象的状态、不变量（I1–I7 / G1–G9 / P1–P7）、协作者与接口已列；
- 迁移 M0–M5，每步一个提交、可单独回滚；O1 的 C ABI 薄壳与逐字节判据不变；
- `free_fn_check` 规格：`ct-free: pure/factory/ffi/entry/test` 五类例外表、机检/人检分工、计数棘轮与 5 条负例；
- **O0-c 未签，O1 未开**；本设计不冻结 600 行例外表（Q1–Q5 见设计 §7）。

## 处置（DEV，2026-12-09）

**主张已修复**；状态字段不由 DEV 改，等 REV 复核。基线 `9c2ac94ae`，分支
`issue/ref3fin`（不 push、不 bump、不 tag）。收口报告：
[ref3-o5b-o6s3-report.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5b-o6s3-report.md)。

| 项 | 结果 |
| --- | --- |
| 空壳 | 15 个 `{ int unused; }` 占位删除，由 companion `ct_<Unit>` 锚定；`unit-name-lint` 增 companion 规则 + selftest 正例 |
| 600 行 trait | 全树 **0** 个 >600 块（4 facade + 7 宽 impl 拆成 37 个窄 trait）；表见 [ref3-sh137-600-table.tsv](../../docs/planning/ref3-sh137-600-table.tsv) |
| 自由函数门槛 | `tools/gates/free_fn_check.py` 落库、挂 `tools/check.sh g1`（`g1-free`）；基线 104 单元 / 1,818 未标；5 条负例 `--selftest` |
| cycle | 135 单元 / 962 边 / **0 环** |
| 对象判据 | 17 个新窄 trait + `LModulePlanOps` 均按 1–6 落在对象上；无新增单元/`g_*`/import 环 |
| 逐字节 | 12 产物 sha256、诊断 transcript、S4 运行输出与基线一致 |

命令与原始输出：

```console
$ python3 test/ref3/check_600_lines.py
check_600_lines: OK (every trait/impl block <= 600 lines)
$ python3 test/ref3/check_satellites.py
check_satellites: OK (63 checks)
$ python3 test/ref3/check_types_inventory.py
check_types_inventory: OK (379 row(s))
$ python3 test/ref3/check_grammar_objects.py
check_grammar_objects: OK (95 checks)
$ python3 test/ref3/check_emitwriters_objects.py --stage 3
check_emitwriters_objects: OK (101 checks)
$ python3 tools/gates/free_fn_check.py --selftest
free_fn_check selftest: ok (5 negative(s) red, 1 positive green)
$ bash tools/check.sh g1
free_fn_check: OK (105 unit(s), 1818 legacy free function(s), 67 tagged exception(s))
```

剩余（不阻塞本条 fixed 主张）：10 个同类 `{ int unused; }` 锚保留（角色 trait
由别的对象实现，需先给 lint 加“纯函数单元”例外）；`EmitterCore` 14 主类型与
`AbiPlan` 双类型是既有 unit-name 债，已 pin；REF-1 `sh94_slice_audit.py` 表在
O5/O6 之后过期（非门禁），登记给 REF-1。
