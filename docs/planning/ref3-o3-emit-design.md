# REF-3 O3 · 发射器 writer 对象化设计（`WriterContext` / 子 writer）

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3` O3（不占 phase、不 bump、不打 tag） |
| 基线 | `c0c968b14`（v1.4.0，O2 收口） |
| 分支 | `issue/ref3o3` |
| 性质 | selfhost 结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 依据 | [OO 单元评审 §4.4](../reviews/2026-12-07-oo-unit-decomposition-review.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) · [O0-a 审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) |
| 目标 | `EmitEntry`/`EmitDecl`/`EmitShell` 的空壳与“往宿主 `Emitter` 上写”的对象化；清 `g_plan` |
| 状态 | **M0–M4 已交付（2026-12-09）**：[执行报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o3-report.md) |

## 1 问题

O0-a 记录的三处结构债在本片叠在一起：

1. `emit/EmitShell.h.ct:110`、`emit/EmitDecl.h.ct:106`、`emit/EmitEntry.h.ct:136`
   都是 `pub struct X { int unused; }`：文件是命名空间，行为是
   `foo(struct Emitter *self, ...)` 自由函数；
2. writer 的产品状态写在宿主 `Emitter` 上（`env.out`、`env.path`、
   `view.cur_unit`、`gen.gprefix`），三个 writer 没有自己的状态；
3. `g_plan` 双位置：`lir/LModule.type.ct` 的 `static struct LModulePlan g_plan`
   与 `emit/EmitShell.h.ct` 的 `pub struct LModulePlan *g_plan`
   （发射侧只有一次赋值，没有读者）。

文件切分不能解决这些：把函数搬到另一个文件，状态仍属于 `Emitter`，接口
仍是 `Emitter *`（评审 OO-1/OO-3）。

## 2 对象边界

| 对象 | 拥有的状态 | 不变量 | 协作者 | 主要接口 |
| --- | --- | --- | --- | --- |
| `WriterContext` | `host`、`plan`、`out`、`path`、`unit`、`header` | `out` 只在一次产品写入期间有效；`plan` 由构造方注入、writer 不改写；`host` 是只读回指 | `Emitter`、`LModulePlan` | 纯数据记录，无方法 |
| `ShellWriter` | `ctx`（产品身份与 sink 视图） | 一次 `write_unit_header` 只打开一个文件；`.c` 的打开/关闭仍归 `Emitter` facade，shell 只渲染；`header` 与产品类别一致；`ctx.out` 与 `host->env.out` 在同一产品内一致 | `WriterContext`、`EmitDecl`（自由函数）、`EmitWriters`（自由函数）、`Emitter` 宿主状态 | `init`、`write_unit_header`、`emit_unit_body`、header / instance / Box / ADT 子 writer 方法 |
| `DeclWriter` | 声明 writer 的进程内复用状态：`life_proto` 去重表、ADT/实例 layout 状态 | 同一 `retain`/`release` 原型每产品只写一次；layout 状态按索引增长、不截断 | `WriterContext`、`ShellWriter` | `emit_type_decl`、`emit_impls`、`em_decl_*`、layout 方法 |
| `EntryWriter` | 规划上下文（program/sym/arena/layer/ABI） | 绑定一次；plan 行由入口写、writer 只读 | `WriterContext`、`LModulePlan` | `bind`、`plan_program`、`plan_map`、`plan_model`、谓词 |

实现约束（Ct 语言层）：

- **不引入新 import 环**：`WriterContext` 放 `emit/EmitterCore.type.ct`（它只
  新增 `lir::LModuleTypes` 依赖，后者不 import emit）；
  `ShellWriter`/`DeclWriter`/`EntryWriter` 各自留在本单元，import 方向保持
  `Emitter -> {Shell, Decl, Entry}`、`Shell -> {Decl, Writers}`。
- **trait 方法而非自由函数**：Ct 的 inherent 方法不能前向声明，互递归的
  writer helper 必须用 trait 的方法表；每个 writer 用一个窄 trait（或几个
  窄 trait）声明全部方法，`impl` 块按职责拆分，单块 ≤600 行（SH-137 规则）。
- **对象用值持有、协作者用指针**：writer 对象只含指针/标量，不含嵌套的
  带 vptr 值字段；这是 O2 M2b 的 LIR seam 约束。
- **`g_plan` 清除**：plan 成为 `LModule` 对象的字段（`g_lir.plan`），
  `lmod_reset` 保存/恢复它；`lmod_plan_get()` 仍返回该字段的地址，供
  `WriterContext` 注入。发射侧不再有 plan 全局句柄，也不再需要
  `ct_emit_bind_plan` 管道。

## 3 分片（每片独立提交、独立回滚）

| 片 | 交付 | 验收 | 回退边界 |
| --- | --- | --- | --- |
| M0 | `test/ref3/check_emit_objects.py` + 基线红证 | 结构断言红、12 个产物哈希与基线一致 | 只删夹具 |
| M1 | plan 归 `LModule` 字段；删发射侧 `g_plan` 与 `*_bind_plan` 管道 | stage 1 绿；`g_plan` 源码 0 命中 | 恢复 `g_plan` 双位置 |
| M2 | `WriterContext` + `ShellWriter`（`EmitShell` 更名/空壳清除；`g_slice_used` 移交 facade 注入） | stage 2 绿；空壳 0；自由函数 0；5 个窄 trait impl 各 ≤600 行 | 恢复 `EmitShell.h.ct` |
| M3 | `DeclWriter`（`EmitDecl` 空壳清除、状态归对象） | stage 3 绿 | 恢复 `EmitDecl` 自由函数 |
| M4 | `EntryWriter`（`EmitEntry` 空壳清除、`ct_EmitCtx` 归对象） | stage 4 绿 | 恢复入口上下文 |

每片都要重跑：生成 C 逐字节（12 产物 sha256）、`check-ast`、seed 两轮、
goldens、`check-seed`、pkg、security、sanitizer。M2 起还要重生成
`bootstrap/ct-ast`（seed 是源码的定点）。

## 4 非目标

- `EmitWriters`（7,661 行递归簇）：O6，不在本片；`ShellWriter` 只调用它。
- 264 处 `lmod_plan_*` getter 的逐点换参：O3 只做 plan 的**所有权与注入**，
  getter 仍是 `LModule` 上的对象访问器；逐点改成
  `plan->row_count()` 属 O6 的 plan 对象化。
- 新增语言特性、改诊断文本、改用户可见 C ABI。

## 5 验收命令

```console
python3 test/ref3/check_emit_objects.py            # 结构 + 12 产物哈希
python3 test/ref3/check_emit_objects.py --stage 1  # M1 后
bash selfhost/check-goldens-ast.sh <ct-ast>        # 33 goldens
bash selfhost/check-seed.sh                        # seed 两轮
bash selfhost/check-all.sh                         # 10 道硬门禁
bash selfhost/check-sanitizers.sh
```

红证格式按 AGENTS 6.6 T-7：`baseline: <sha>` + 命令 + 原始输出 + 退出码；
`test(...) 红` 提交必须是实现提交的父提交。
