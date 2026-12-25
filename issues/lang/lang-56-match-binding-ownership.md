# LANG-56 · `match` 绑定所有权不一致（String retain，Vec/Map 裸别名）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost emitter / `match` payload binding lowering |
| 定性 | 实现与 [LANG-29](lang-29-adt-match-complete.md) B3 语义不一致；不是新语言特性 |
| 严重度 | **P1**：绑定逃逸或手动 release 会悬空/释放树自身容器 |
| 锚点 | `ct v1.3.5`；外部报告 2026-12-07；**2026-12-07 本机生成物核对**（String retain / Vec 裸别名） |
| 状态 | **verified** |
| 窗口 | **1.3.6（patch，已排期，2026-12-07）**：按 B3 统一 retain；若 owner 改借用语义，另开 ADR 并顺延 |
| 负责人 | DEV（lowering）；VERIFY（ASan 正负例）；REV（规范与 goldens） |
| 依据 | [LANG-29](lang-29-adt-match-complete.md) §B3、§R29-2；生成 C 对 String/Vec 的不对称处理 |

> **2026-12-25 D-78 归并**：外部 ADT/match proposal 的 **E5a 借用绑定**（`T.Variant(ref x)`
> 零 retain/release 只读绑定）与 **E5b 严格 C99 表达式 match**（去 GNU `({ ... })`）
> 归入本卡后续范围统一设计（`ref x` vs `&x` 命名在本卡裁定），不另立卡；
> 触发时机随 [LANG-79](lang-79-adt-match-ergonomics-wave0.md) Wave 0 落地后评估。
| 关联 | [LANG-29](lang-29-adt-match-complete.md)、[LANG-36](lang-36-owning-aggregate-container-elements.md)、[LANG-55](lang-55-exported-adt-glue-linkage.md) |

## 1 现象

同一次 v1.3.5 生成物：

```c
/* String 载荷 */
struct String s = ct_String_retain(&_ct_match22.u.JStr.s);
...
ct_String_release(&s);

/* Vec 载荷 */
struct Vec_JsonNode a = _ct_match23.u.JArr.items;   /* 没有 retain */
...
/* 没有 release */
```

LANG-29 B3 写的是“`match` 绑定给 retain 副本；浅共享”。现在 String 是 retain 副本，Vec/Map 是裸别名，语义不一致。

后果：

- 绑定逃逸到 arm 外，subject 释放后是悬空句柄；
- 对 Vec 绑定调 release，会释放树自己的容器；
- 用户无法从语言表面判断哪些绑定需要/可以 release。

## 2 语义选择

按 LANG-29 B3 既定语义，**选 1**：

1. **所有 owning payload 绑定统一 retain，arm/块退出统一 release**；绑定是可逃逸的拥有副本，用户不要手动 release。
2. 所有绑定统一声明为借用视图，明确生命周期，并在逃逸使用时给诊断。

不建议在 1.3.x patch 内把 B3 改成借用视图；那需要 ADR、逃逸分析和新的诊断，属于 MINOR/语言面变更。若 owner 要选 2，另开卡并顺延 LANG-56，不阻塞 LANG-55。

## 3 修复要求

1. String / Vec / Map 等 owning payload 的绑定统一走 retain 副本，arm 退出统一 release。
2. `Map` 与 `Vec` 的 helper 命名、drop 顺序与泛型实例保持一致；不引入第二套实现。
3. 文档/规范补一句：`match` 绑定是拥有副本，禁止手动 release；要借用请用显式视图或后续 ADR。
4. 诊断：对“绑定逃逸后 subject 已释放”不强行做逃逸分析，但要在 ASan 负例里锁定行为；若后续选借用语义，再加编译期诊断。

## 4 验收

| # | 判据 |
| --- | --- |
| A1 | 生成物中 String/Vec/Map 绑定均为 retain 副本，arm 退出均有对应 release |
| A2 | 绑定逃逸到 arm 外仍可用（ASan 正例），不出现 UAF |
| A3 | 临时 subject、绑定在 arm 内释放、手动 release 的负例行为明确且不误释放树容器 |
| A4 | 递归 JsonNode（`Vec<JsonNode>` / `Map<String,JsonNode>`）match 后 ASan/UBSan 绿 |
| A5 | 回归 LANG-29 l29b1/b2/b3/b5、LANG-36 JSON tree、goldens 全绿 |
| A6 | 规范文字与实现一致；交付 commit、版本与验证输出 |

## 5 排期与边界

- **版本**：`1.3.6` patch；与 LANG-55 同批，但不互相阻塞。
- **不做**：不引入借用视图/逃逸分析；不改 `match` 语法；不要求消费方手动管理绑定。
- **若 owner 选借用语义**：LANG-56 转设计卡，LANG-55 仍按 1.3.6 先发。

## 6 DEV 处置（分支 `issue/l56`；未 push / 未改版本 / 未打 tag）

### 6.1 红证（baseline `5dbef08ca`）

实现前 HEAD 即 `5dbef08ca`（父提交）。用 `bootstrap/ct-ast` 构建的基线编译器跑新夹具：

```console
$ bash test/ast/l56_match_ownership.sh /tmp/l56-dev/ct-ast; echo rc=$?
FAIL l56: Vec_JsonNode binding is not a retained copy
FAIL l56: Map_String_JsonNode binding is not a retained copy
FAIL l56: Box_String binding is not a retained copy
FAIL l56: the arm tail is missing 'if (bound.h != 0) (void)ct_Vec_JsonNode_release(&bound);'
FAIL l56: the arm tail is missing 'if (bound.h != 0) (void)ct_Map_String_JsonNode_release(&bound);'
FAIL l56: the arm tail is missing 'ct_Box_String_release(&bound);'
FAIL l56: the ownership trace differs:
FAIL l56: the sanitized fixture exited 134
    ==ERROR: AddressSanitizer: heap-use-after-free ... in ct_Vec_JsonNode_len
    freed by thread T0 here: ... in ct_Vec_JsonNode_release
FAIL l56: a manual release of a binding aborted or freed the subject tree
    ==ERROR: AddressSanitizer: heap-use-after-free ... in ct_Vec_JsonNode_release
FAIL l56: the temporary-subject fixture did not build or is not a retained copy
l56: 8 passed, 10 failed
rc=1
```

红提交 `test(lang): LANG-56 红`（父 `5dbef08ca`）：只加 `test/ast/l56_match_payload/`、`test/ast/l56_match_ownership.sh`、`check-ast` 接线与本段证据，不含实现。

### 6.2 实现（绿）

- 红提交 `98952531e`（父 `5dbef08ca`）；实现提交 `fix(lang): LANG-56 统一 match 绑定 retain`（本提交）。
- `selfhost/ct-ast/semantics/OwnershipPlanner.h.ct` `sb_decl`：arm 绑定（`aux == 3`）不再落入
  `pay` / `cont` 的保守分支；`wrap = bind || …`，绑定无条件走该类型已有的 `<Inst>_retain`，
  并登记进既有 adrop 账本，arm / 块尾统一 `<Inst>_release`。String / Vec / Map / Box /
  Option/Result / 嵌套 ADT 同一实现，没有第二套 helper，也没有借用视图或 `match` 语法改动。
- `bootstrap/` 由 `bash selfhost/gen-seed.sh` 重生成（`bootstrap/ct-ast/OwnershipPlanner.c`、
  `bootstrap/MANIFEST.sha256`；未手改）；`check-seed` 两轮逐字节。
- 文档：`docs/language-spec.md` §4.73「绑定语义」补一句——绑定是拥有副本，禁止手动
  `release()`/`drop()`；要借用请用显式视图或后续 ADR。
- 夹具：`test/ast/l56_match_payload/`（递归 JsonNode / Map / String / 嵌套 ADT / Box /
  逃逸）与 `test/ast/l56_match_ownership.sh`（形状 + ASan/UBSan + `leaks` + 手动 release
  与临时 subject 负例），接入 `selfhost/check-ast.sh`。

### 6.3 绿证（同一工作树；未 push / 未改版本 / 未打 tag）

```console
$ bash test/ast/l56_match_ownership.sh <seed-ct-ast>
l56: 18 passed, 0 failed
OK l56

$ bash selfhost/check-ast.sh
== summary: 1856 passed, 0 failed, 7 skipped ==
  ok    l29b1/adt-recursive
  ok    l29b2/adt-methods
  ok    l29b3/adt-payload-glue
  ok    l29b4/map-binding
  ok    l29b5/match-expression
  ok    lang36/s1 owning aggregate container elements
  ok    lang36/s2 declaration-initialiser guard
  ok    lang51/export-layout (lang51: 49 passed, 0 failure(s))
  ok    l56/match-payload-ownership

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)

$ bash selfhost/check-seed.sh
check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (712 checks, no sanitizer report)
```

其余门禁：`check-warnings: 747 ok, 0 failed`；`check-semantics: OK (24 assertions)`；
`check-docs: OK (…, v1.3.5, 10 hard gates, …)`；goldens `33/33`；security `10 PASS,
0 EXPECTED-FAIL`；pkg gate 7 OK。治理门禁 `g0` / `g6` / `g8` OK；`g1` 仍报
`docs/planning/phase-id-ledger.md` 的 `v1-PH-4` 缺 `migrated` 行（既有台账问题，本分支
未触碰该文件，非 LANG-56 引入）。

### 6.4 边界

- 临时 subject：绑定副本本身已 retain/release，不 UAF、不误释放；subject 临时量
  （`_ct_matchN`）仍按既有行为不释放，因此该形态在 `leaks` 下会显示 subject 自身的
  泄漏。这是本卡之前就存在的 subject 生命周期缺口（baseline 同样未释放），不在
  LANG-56 的绑定契约内；夹具只锁定“不误释放 / 不 UAF”，未把该泄漏写成期望。
- 未做：借用视图 / 逃逸分析 / 编译期诊断（issue §5 明确不做）；不改 `match` 语法；
  不改版本号、不 push、不打 tag。
