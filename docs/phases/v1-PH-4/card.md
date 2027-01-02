---
phase-id: v1-PH-4
version-minor: 4
---

# v1-PH-4 — v1.4.0：trait 成员方法的 C ABI adapter

> **状态：✅ 完成（2026-12-08）；v1.4.0 已发布（tag `v1.4.0` → `222b11ef0`）。**
> **性质**：C ABI 能力扩展；不把 Ct vtable 暴露给 C，不做泛型 C ABI。
> **范围**：只做 [LANG-58](../../../issues/lang/lang-58-trait-c-abi-adapter.md)；不并入其他需求。
> **版本位**：`1.4.0`（`MINOR = 4`）恢复使用；1.4.0 不跳过、不复用为其他特性。
> **Owner**：REQ（口径/验收）· ARCH（S0 契约）· DEV（S2–S4）· VERIFY（C 消费者夹具）· REVIEW（签收）。

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-4`（`MINOR = 4` ↔ `v1.4.0`） |
| 目标 | 让带显式 ABI 标记的 trait/impl 方法生成不透明 C adapter，不暴露 vtable |
| 范围 | S0–S5（§2）；只限 LANG-58 |
| 非目标 | 不把 Ct vtable 作为 C ABI；不做泛型 C ABI；不自动导出全部 trait 方法；不要求包作者手写 adapter 文件 |
| 交付物 | S0 ADR；spec/package-guide；parser/ABI pass；bridge/wrapper；`.abi.h`/`.abi.c`；C 消费者夹具；goldens；`v1.4.0` |
| 任务清单 | §2（S0–S5，开卡冻结） |
| 退出判据 | E4-1…E4-8（§3，开卡冻结） |
| 依赖 | `v1.3.8` 已收口（tag = `ce630326b`）；S2 等 S0 签收；REF-4 与 S2 不同批 |
| 规范版本 | `1.18.0` |

## 1 入口与约束

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 需求 | LANG-58 的 A 方案原则（不透明句柄 + 自由函数） | 已满足 |
| S0 ADR | ABI 标记形式、`pub` 兼容、根/项目模型、生命周期、命名 | **已完成**（[D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md)）；待 REVIEW 签收 |
| 兼容边界 | `1.4.0` 只允许 additive；若 S0 判定必须停用 `pub` 自动导出，则升新 MAJOR，不在本卡 | 冻结；D-055 D2 明确保留 `pub` |
| 代码前置 | `v1.3.8` 收口；S2–S5 窗口 2026-12-11 ～ 12-19 | 已满足（tag `v1.3.8` = `ce630326b`）；S2 仍等 S0 签收 |
| 阻塞 | 无外部包/硬件依赖 | — |

> 源码队列见 [selfhost 单写者队列](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-writer-queue.md)；S0 只读/文档可并行。

## 2 任务

| 任务 | 交付 | 验收 | 状态 |
| --- | --- | --- | --- |
| S0 | ADR：`ABI` 标记形式（上下文标记/属性/清单）、`pub` 兼容、单根/项目模型、构造/销毁/失败、命名与冲突 | ADR 签收；明确 1.4.0 additive；`check-docs` 绿 | 完成（[D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md)；ARCH/EDITOR，待 REVIEW 签收） |
| S1 | spec §4.57 / package-guide：A/B 示例、不可导出类型、迁移边界 | 文档示例可编译；与 ADR 一致 | 完成（spec §4.57.1 + package-guide §5.2；E4-8 运行验收待 S2+） |
| S2 | parser/ABI pass：只识别显式 ABI 方法；定义单元 hidden bridge；生成项目 `.abi.c` | 单实现 C 消费者编译/链接/运行 | 完成（§7 S2；51 项夹具中的 A 组、C 消费者 12） |
| S3 | 多实现 B：opaque dispatch handle；不暴露 vtable | 两个实现经同一入口；C 不依赖具体类型 | 完成（§7 S3；B 组 12/15，`.abi.h` 无 `_vtbl/_iface`） |
| S4 | 测试：单/多实现、static trait、泛型/接口/Box 负例、无 vtable 断言、既有 `--lib` 回归 | 正负例全绿；golden 仅新增 fixture 变化 | 完成（§7 S4；`abi_adapter.sh` 51 项、`lib_contract.sh` 27 项、p39 golden 不变） |
| S5 | 收口：`.abi.h` 顺序/hash、seed、全量门禁、`v1.4.0` | check-all/seed/goldens/pkg 绿；REVIEW 签收 | 完成（§7 S5；seed 两轮、check-all 1860/0、pkg 168、security 10、sanitizer 712） |

> S1 只验收文档形状与 ADR 一致性；`ABI` 目标语法在 S2 落地前不可构建，E4-8 的
> “可从 C 编译运行”由 S4/S5 验收。S2 的开门条件是 **S0 获 REVIEW 签收**（`v1.3.8`
> 已收口，tag = `ce630326b`）；S0 签收前不开 S2，S1 文档也不得改写 S0 契约。
>
> **解冻顺序**：S0→S1→S2→S3→S4→**S5（最后一项，REVIEW 签收）**→`v1.4.2` 收口→`v1-PH-5` 解冻。

## 3 退出判据

| ID | 断言 |
| --- | --- |
| E4-1 | 显式 ABI 方法生成不透明句柄 + C 自由函数；包作者不写 adapter 源文件 |
| E4-2 | 一个项目一个 `.abi.h`/`.abi.c`；头不出现 `_iface`/`_vtbl`/内部 vtable 槽 |
| E4-3 | `pub` 既有导出行为保持；ABI 是附加导出（若 S0 判定必须改变，升 MAJOR） |
| E4-4 | receiver 构造/销毁/空指针/失败语义在文档中明确 |
| E4-5 | 泛型方法、接口值、`Box<T>` 等给稳定诊断，不进入导出面 |
| E4-6 | 多实现可经 B 的单一 dispatch，C 不需要 vtable |
| E4-7 | 既有 `--lib` 导出面不变；golden 只在新增 fixture 变化 |
| E4-8 | spec/package-guide 示例可从 C 编译运行；`v1.4.0` 版本落点/tag 一致 |

## 4 不做什么

- 不把 Ct vtable 直接暴露为 C ABI；
- 不承诺 vtable 槽跨版本稳定；
- 不做泛型 C ABI；
- 不把整个项目拼成一个 C translation unit；
- 不在本卡改现有 `pub` 自动导出（若必须改，另开 MAJOR）；
- 不与 REF-3/REF-4 或 `v1.3.8` 混批。

## 5 开卡记录

- 2026-12-08：所有者决定恢复 phase 4 / `v1.4.0`，接手 LANG-58；
- 此前 `v1-PH-4` 的 vararg 糖已撤销，本卡不复用该特性；
- S0 签收前不写代码。

## 6 S0/S1 交付记录（2026-12-08）

基线 `ce630326b`（`v1.3.8`，tag 指向同一提交）；本节只记录决策/文档/卡，不改源码、
不改 `CTC_VERSION`、不 bump/tag/push。

| 项 | 内容 |
| --- | --- |
| S0 | [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md)：`ABI` 方法标记、`pub` 兼容、单项目 `.abi.h`/`.abi.c`、receiver 生命周期、`<Type>_<method>` 命名、`StepObj` B 分派、hidden bridge、拒绝诊断、`.abi.h` 顺序/hash；D2 明确 `1.4.0` 为 additive |
| S1 | [spec §4.57.1](../../language-spec.md#4571-trait-方法的-c-abi-适配v140) 与 [package-guide §5.2](../../package-guide.md#52-trait-方法的-c-abi-适配v140)：A/B 示例、不可导出类型、迁移边界 |
| 门禁 | `tools/check.sh g1` → `g1: OK (phase IDs all v<M>-PH-<n>, window W2; 78 card(s), 79 ledger row(s))`；`g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)` |
| 门禁 | `tools/check.sh g6` → `g6: OK (422 issues; open=2 verified=401 rejected=15 deferred=1 superseded=3)` |
| 门禁 | `tools/check.sh g4` → `check-docs: OK (6021 relative links in 641 files, 2547 fragment(s) in 1140 Markdown files, ... 126/126 outline entr(ies), ...)`；`design window: ok`；`matrix: OK` |
| 边界 | SH-137、LANG-58 状态未改；未写 parser/ABI pass；S2 未开工；S2 开门条件见 §2 注与 D-055 §8 |

## 7 S2–S5 交付记录（2026-12-08）

> 提交：红 `f01effa8c`（S4 夹具，baseline `678436fc3`）→ 实现 `89b346a0a`（S2/S3）→
> 收口 `576fbe898`（v1.4.0 版本/seed/卡）。
>
> 基线：S2 开工提交 `678436fc3`（S0 REVIEW 签收；`v1.3.8` seed）。
> S2–S4 的红证用该提交的 1.3.8 编译器重跑；绿证用 S5 seed 构建的 1.4.0
> 编译器（`sh selfhost/seed-ct.sh build ./.temp/ct-seed`）。所有临时产物在
> `.temp/`，未入库。

### S2 parser / ABI pass / hidden bridge / `.abi.c`

**交付**：`ABI` 上下文标记（`Parser.h.ct`，`pim_abi_marker_ahead` 只前瞻、
不消费；`ABI f()` 仍是返回类型 `ABI` 的普通方法，`ABI ABI f()` 才是标记）；
`program/AbiPlan.type.ct` 的 ABI 行；`semantics/BuildChecks.type.ct` 的扫描与 D8
拒绝；定义单元的 hidden bridge（`EmitDecl.h.ct`）；项目级
`<root-base>.abi.c`（`EmitHeader.h.ct` + `EmitBoundary` + `Module` 编译/归档）。
`.abi.h` 保持既有排序 + FNV-1a + `ABI_VERSION 1`；无 `ABI` 方法的项目逐字节不变。

**红证**（`baseline: 678436fc3`，1.3.8 编译器）：

```console
$ sh test/ast/abi_adapter.sh ./.temp/ct-138
== A: single implementation ==
FAIL abi-adapter: a: --lib builds
  lib/x.h.ct:13:16: error: unexpected token
...
FAIL abi-adapter: neg iface: trait value
  lib/x.h.ct:24:32: error: unknown type name 'ABI'
abi-adapter: FAIL (1 passed, 15 failed)
```

**绿证**：

```console
$ sh test/ast/abi_adapter.sh ./.temp/ct-seed
ok   a: C consumer runs (12)
...
abi-adapter: OK (51 checks)
$ sh test/ast/lib_contract.sh ./.temp/ct-seed
lib-contract: OK (27 checks)
$ diff -u test/modules/p39_lib/lib.expected.abi.h .../lib.abi.h   # 无输出
```

**C 证据**：A 夹具 `.abi.h` 只有 `struct Counter;` 与
`ct_Counter_new/free/step` 原型；`nm -g` 的归档面里有 wrapper 与 hidden
bridge（`ct_abi_bridge_Counter_Step_step`），但 `.abi.h` 不含 bridge 名；
消费者 `cc -Wall -Wextra` 链接 `libx.a` 后运行输出 `12`。

### S3 多实现 B：不透明 tag dispatch

**交付**：`EmitHeader.h.ct` 的 `abi_build_groups`（≥2 个参与 impl；
方法交集；签名一致才进入交集；按 C 名排序）；`.abi.h` 只前置声明
`struct ct_<Trait>Obj;`；`.abi.c` 内定义 `{ int tag; void *self; }`，
工厂只分配 wrapper，`free(0)` no-op；dispatch 调 A wrapper，不生成/不读
vtable。

**绿证**：

```console
$ sh test/ast/abi_adapter.sh ./.temp/ct-seed
ok   b: struct ct_StepObj; declared
ok   b: ct_StepObj layout is private to .abi.c
ok   b: .abi.c has no vtable
ok   b: C consumer runs (12 15)
```

**C 证据**：B 消费者只包含 `x.abi.h`，不依赖 `Counter`/`Other` 的布局；
`ct_StepObj_step(a,5)` 得 12、`ct_StepObj_step(b,5)` 得 15；`grep -E
'_vtbl|_iface|__vptr' x.abi.h` 零命中。

### S4 测试与既有面回归

**交付**：`test/ast/abi_adapter/` 五个夹具（a/b/only/pub/xunit）及
`test/ast/abi_adapter.sh`（A、B、ABI-pub 复用、跨单元 bridge、C
消费者编译/链接/运行、10 条 D8 负例、无产物断言）；`check-ast.sh` 已接入。
既有 `--lib` 契约（TEST-32）与 `p39` `.abi.h` golden 逐字节不变。

**绿证**：

```console
$ sh test/ast/abi_adapter.sh ./.temp/ct-seed
abi-adapter: OK (51 checks)
$ sh test/ast/lib_contract.sh ./.temp/ct-seed
lib-contract: OK (27 checks)
$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh ./.temp/ct-seed
check-goldens-ast: 33/33
```

**负例**（同一脚本）：`trait value`、`Box<T>`、`by-value struct`、
`std type`、`own`、`variadic method`、`generic impl`、ADT receiver、
`Drop` 标记、`duplicate 'ABI'`；每条都断言退出非零且未写
`.abi.h`/`.abi.c`/`.a`。

### S5 收口

- `.abi.h`：全导出符号（pub 自由函数 ∪ A wrapper ∪ B 工厂/方法/free）按
  C 名 `strcmp` 升序；FNV-1a 对既有导出沿用 1.3.8 的「去 `ct_` 前缀名字」
  口径，故无 ABI 项目 hash 不变；`ABI_VERSION` 保持 1；header 无
  `_vtbl/_iface/__vptr`。
- 版本：`CTC_VERSION` 1.4.0、README/README.en/docs README/AGENTS/install.sh/
  dist 文档同步；`CHANGELOG.md` 新增 v1.4.0；本卡与 roadmap 更新；tag 不自动打
  （按用户要求）。
- seed：`bootstrap/ct-ast` 从 1.4.0 编译器重生成；`check-seed` 两轮逐字节。
- 门禁原始输出：

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| G0/G1/G2/G4/G6/G8/G9 | `bash tools/check.sh gN` | 全 `OK`（g1 12 张 active card；g4 `v1.4.0`、6021 links；g6 422 issues；g8 PN-2） |
| check-all | `bash selfhost/check-all.sh` | `check-all: OK (10 hard gates green)` |
| check-ast | `bash selfhost/check-ast.sh` | `1860 passed, 0 failed, 7 skipped`（最终轮） |
| warnings | `bash selfhost/check-warnings.sh` | `748 ok, 0 failed` |
| goldens | `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh ./.temp/ct-final` | `33/33`；`check-emit-goldens: 4/4` |
| pkg | `bash test/pkg/run.sh` | `168 passed, 0 failed` |
| security | `bash test/security/run.sh` | `10 PASS, 0 EXPECTED-FAIL` |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `712 checks, no sanitizer report` |
| codegen | `bash selfhost/check-codegen-quality.sh ./.temp/ct-final` | `OK (15 corpus)`；portability 42/42 |
| emit size | `bash selfhost/check-emit-size.sh ./.temp/ct-final` | `OK (37 checks)` |
| dogfood | `python3 tools/dogfood_metrics.py --check` | `OK (16 domains)` |
| seed | `bash selfhost/check-seed.sh` | 两轮逐字节，`123 .c + 125 .h` |
| ABI 夹具 | `bash test/ast/abi_adapter.sh ./.temp/ct-final` | `OK (51 checks)` |
| lib 契约 | `bash test/ast/lib_contract.sh ./.temp/ct-final` | `OK (27 checks)` |

> 干净归档复核：`git archive 576fbe898 | tar -x -C /tmp/v140-clean` 后从
> `bootstrap/ct-ast` 构建，`abi_adapter.sh` 51 项、`lib_contract.sh` 27 项、
> `check-goldens-ast.sh` 33/33 全绿。
>
> `check-ast` 的最终轮在 `/tmp` 临时目录下运行：`CT_HARNESS_TEMP_ALLOW=1`
> 的临时夹具分支要求路径不在仓库内（`.temp/` 会被判为仓库内），
> 与 CI 的默认 `/tmp` 行为一致。
