---
id: SH-137
title: "OO 单元化：空壳对象、自由函数宿主与过宽 trait 仍未对象化"
status: open
window: "REF-3 维护窗口 1.3.7（不 bump、不 tag）；O0 可随时开工（ARCH 设计/基线，不改代码）；O0 签字后才开 O1"
area: selfhost
severity: P2
opened: 2026-12-07
confirmed-by: REVIEW-oo-unit-2026-12-07
---

# SH-137 · OO 单元化（REF-3）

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
- **报告计数已过期**：当前 `>1000` 32 个、`>2000` 16 个（报告 31/15）；`g_plan` 在 `lir/LModule.h.ct`，不在 `EmitShell`。实施前须重扫。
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
