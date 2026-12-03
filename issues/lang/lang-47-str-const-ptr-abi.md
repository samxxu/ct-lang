# LANG-47 · `Str.ptr` 改 `const char *`（CQ-11，ABI/源码契约变更）

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（`Str`/`String`）+ selfhost（emit/ABI 头）+ ct-pkg 产物 |
| 定性 | 类型契约与 ABI 变更；从根上消除 `cast-qual` / `discards-qualifiers` |
| 严重度 | **High（P1：源码兼容与产物重编）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-11；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批，放在 SH-130/131/132 之后） |
| 负责人 | LANG/ARCH（类型契约）；DEV（Str/String/emit）；VERIFY（golden/seed/ABI）；REV（迁移清单） |
| 依据 | `pub struct Str { char *ptr; int len; }`；只读视图却暴露可写 `char *`；语料出现 `cast-qual` 与 `discards-qualifiers` |
| 关联 | [SH-132](../selfhost/sh132-emitter-cleanup.md)（不承接本项）、[SH-130](../selfhost/sh130-single-file-emit-layout.md)、[TEST-30](../testing/test30-codegen-quality-gates.md) |

## 1 变更内容

1. `pub struct Str.ptr` 由 `char *` 改为 `const char *`；`len` 与布局不变（LP64 仍 16 字节）。
2. `String.ptr` 保持 `char *`（所有者需要写入/`free`）；`String` → `Str` 的视图转换显式收窄为 `const char *`。
3. 所有只读 `Str` 参数/返回值在生成 C 中同步为 `const`；C shim/`Str.shim.h` 与公开头同步。
4. 若存在通过 `Str` 写入的路径，必须拆成“只读 `Str`”与“可写所有者/显式可变视图”，不得在 `Str` 内保留可写后门。

## 2 ABI 与兼容性（必须写进发布说明）

- **结构布局**：`sizeof(Str)` 与字段偏移不变；调用约定不变。二进制布局本身不破坏。
- **源码/头文件契约**：函数签名出现 `const char *`，旧头文件编译的 TU 需**全量重编**；跨版本预编译产物**不保证兼容**（不得声称“旧 `.o` 可直接复用”）。
- **生成 C**：`struct Str`、函数原型、`String.as_str()` 等全部变化；`--emit-c` 两种形态与默认 `ct build` 的 golden 全部重过。
- **自举**：`gen-seed.sh` 重建 `bootstrap/ct-ast/*.c`，`check-seed.sh` 两轮字节一致。
- **ct-pkg/dist**：预编译库、dist 产物、包索引中的二进制需重建；旧包在重编前不得声称兼容。

## 3 迁移步骤

1. 改 `lib/core/Str.h.ct` 的 `ptr` 类型；`String.h.ct` 的 `as_str`/视图构造加显式收窄。
2. 审计所有假设 `Str.ptr` 可写的路径：`grep` 赋值、`memcpy`/`memset` 目标、C shim 写参数；逐条分类为“只读”“应走所有者”“需可变视图”。
3. 更新 `Str.shim.h`、C 边界契约与 `guide-for-c-programmers`/`c-shim-contract` 的 const 说明。
4. 重新生成 goldens 与 seed；`--emit-c` 默认多文件与 `=single` 两套都重过。
5. 发布说明标注：**源码级不兼容、需重编；布局未变**。

## 4 验收判据

- 生成 C 中 `struct Str` 的 `ptr` 为 `const char *`；`String.ptr` 仍为 `char *`。
- G1 扩展档 `-Wcast-qual` 与 `-Wdiscarded-qualifiers` 在 15 个语料上均为 **0**。
- `sizeof(struct Str)` 与字段偏移与改动前一致（LP64 16 字节）；有静态断言或等价检查。
- 全部 golden 重生成并经 REV 逐条签收；`check-goldens-ast`/`check-all` 绿。
- `check-seed.sh` 两轮字节一致；sanitizer 套件无新增报错。
- 迁移审计表：每条 `char *` 可写假设都有分类与处置，未分类为 0。
- `--emit-c` 默认多文件（`ct_runtime.c/.h`）与 `=single` 均可独立编译运行。

## 5 风险

- 这是**源码级破坏性变更**：用户代码若通过 `Str` 写字节会编译失败；必须在发布说明与迁移指南中明确。
- 与 SH-131 的 `ct_` 前缀、SH-130 的运行时拆文件同改 ABI 头，需按 `SH-130 → SH-131 → LANG-47` 顺序，避免三套头文件并存。
- 若发现大量写入路径依赖 `Str`，先停下来评估是否引入显式可变视图，不在本卡硬塞。

## 6 DEV 处置（进行中）

### 6.1 红证（实现前）

```
baseline: a319f6dc8b166e671f209c0f398a69c7907b5ed6
命令: TMPDIR=$PWD/.temp/tmp sh test/ast/lang47_str_const.sh .temp/bin/ct
退出码: 1（测试脚本内部 4 个失败）
```

```console
FAIL struct Str.ptr is not const char *: struct Str {
    char * ptr;
    int len;
};
ok   struct String.ptr stays char * (owner)
FAIL ct_str_view prototype is not const: struct Str ct_str_view(char *, int);
FAIL a Str literal still carries the writable (char *) cast
FAIL generated C warns under -Wcast-qual/-Wwrite-strings: .../str_lit.c:1296:43: warning: cast from 'const char *' to 'char *' drops const qualifier [-Wcast-qual]
     struct Str a = ((struct Str){ (char *)"hello", (int)(sizeof("hello") - 1) });
ok   layout is still 16 bytes (sizeof(Str)=16, sizeof(String)=16)
```

`struct String.ptr` 与 16 字节布局在基线上已正确，红的是 `Str.ptr` 的可写类型、
`ct_str_view` 的形参、字面量的 `(char *)` 写后门，以及由此产生的 `cast-qual`。

### 6.2 `Str.ptr` 可写假设审计

审计命令（实现后同一份结果）：

```console
$ grep -rn 'ptr\s*=' lib/core selfhost --include=*.ct --include=*.h
$ grep -rn 'memcpy\|memmove\|memset' lib/core/Str.shim.h
```

分类：**A** = 只读借用；**O** = 所有者（`String`/容器键，保持 `char *`）；
**W** = 显式可变视图/输出（不是 `Str`，签名写 `char *dst`/`char *out` + 长度）；
**R** = 语言层拒绝。`Str` 的写点只剩 `ct_str_view` 构造时的一次赋值，且形参是
`const char *`，构造后没有任何可写别名。

| # | 位置 | 形式 | 分类 | 处置 |
| --- | --- | --- | --- | --- |
| 1 | `lib/core/Str.h.ct:29` | `pub struct Str` 数据字段 | A | 声明改为 `const char *ptr`；布局 16 字节不变 |
| 2 | `lib/core/Str.h.ct:92-96` | `ct_str_view` 内 `v.ptr = p` | A | 形参改 `const char *`；唯一的构造期赋值，视图本身只读 |
| 3 | `lib/core/Str.h.ct` `impl Str` 全部方法 | `self->ptr[i]` 读 | A | 无写；`cstr()` 读源、写独立 malloc 输出 |
| 4 | `lib/core/Str.h.ct:134` | `Str.cstr()` 的 malloc 副本 | A / O | 源只读；输出是独立 `char *`，不写 `Str` |
| 5 | `lib/core/String.h.ct:50,73-80,243-305` | `String.ptr` 的 malloc/写/free/refcount | O | 保持 `char *`（所有者要写和 free） |
| 6 | `lib/core/String.h.ct:141-150,607` | `as_str` / `get` / `byte_slice` → `ct_str_view(self->ptr,...)` | O→A | 显式收窄到 `const char *`，不产生回写路径 |
| 7 | `lib/core/String.h.ct:362-364,401-403,472-474` | `Map<String,V>` key 的分配与写入 | O | key 是 owning `String`，保持 `char *`；`Map<Str,V>` 存储位置本就拒绝 |
| 8 | `lib/core/Str.shim.h` 全部 str 源参数 | `const char *s/needle/a/b` | A | 已是 `const`；只读 |
| 9 | `lib/core/Str.shim.h:391-409` | `ct_str_copy_from` / `move_from` / `fill` 的 `char *dst` | W | 显式可变输出参数，不是 `Str`；注释写明写入字节数 |
| 10 | `lib/core/Str.shim.h:659-681` | `ct_str_append*` 的 `void *dst` + `struct ct_str_append_view { char *ptr; }` | O | 镜像的是 owning `String`（realloc/写 payload），不是 `Str` |
| 11 | `lib/core/CharStr.m.ct` 的 `copy_from` / `move_from` / `fill` | 宿主 `char *` 映射 | W | C `char *` 宿主显式写；不是 `Str` |
| 12 | `lib/core/utf16/U16String.h.ct:193` | `to_utf8` 的 `ct_str_view(out.ptr,...)` | O→A | 所有者 `String out` 收窄；LANG-47 不改 UTF-16 类型 |
| 13 | `selfhost/ct-ast/backend/emit/EmitExpr.h.ct` / `backend/lir/Lower.h.ct` | 生成 C 的 `((struct Str){ (char *)"...", ... })` | A | 删除 `(char *)` cast：字面量直接绑定 `const char *`，同时消除 `cast-qual` |
| 14 | `frontend/parse/Stmt.h.ct` / `Expr.h.ct` | 用户 `.ptr` 读写 | R | 层外读写均硬错；`.data` 只允许下标且静态类型已是 `const char *` |
| 15 | `examples/21_generic_bound/generic_bound.ct` | `Word.s` 是只读借用 C 字符串 | A（非 Str） | 由 `char *` 改 `const char *`；语义不变，消除 3 条 `discards-qualifiers` |
| 16 | `test/ast/p80_layout/uaf.ct` / `trace.ct` | `own Str *p` 的结构体释放 | O | `own` 释放的是结构体本身，不通过 `Str.ptr` 写字节 |

**结论**：`Str` 内可写后门为 **0**。唯一的 `Str` 写点是构造函数的 `v.ptr = p`，
入参已经是 `const char *`；所有写字节路径都显式走 `String` 所有者、`cstr()` 独立副本，
或 shim 的 `char *dst`/`char *out` + 容量参数（W 类）。`Str.ptr` 在 Ct 层外仍是硬错
（#14），因此不存在“先取 `.ptr` 再写”的语法级后门。

### 6.3 实现与绿证

实现提交：本提交（`issue/lang47`，父提交为 6.1 红证提交；baseline
`a319f6dc8b166e671f209c0f398a69c7907b5ed6`）。改动面：

- `lib/core/Str.h.ct`：`Str.ptr` → `const char *`；`ct_str_view(const char *, int)`；
  唯一写点仍只在视图构造期。
- `lib/core/String.h.ct`：`String.ptr` 保持 `char *`；`as_str()` / `get()` /
  `byte_slice()` 经 `ct_str_view` 显式收窄（只加注释，无行为变化）。
- `lib/core/Str.shim.h`：写明 const 契约；写入口仍是显式 `char *dst` / `char *out`，
  append 家族镜像的是 owning `String`，不是 `Str`。
- `selfhost/ct-ast/backend/emit/EmitExpr.h.ct` 与 `backend/lir/Lower.h.ct`：`Str`
  字面量删除 `(char *)` cast（两条发射路径同步）。
- `examples/21_generic_bound/generic_bound.ct`：只读借用 C 字符串 `Word.s` 改
  `const char *`（消除 3 条 `discards-qualifiers`；不是 `Str` 写后门）。
- 文档：`docs/guide-for-c-programmers.md` §3、`docs/c-shim-contract.md` §1、
  `docs/language-spec.md` §4.70、`docs/tutorial.md`、`docs/glossary.md`、
  `docs/std-catalog.md`、`lib/core/README.md`、`CHANGELOG.md`（v1.2.6 记录
  源码级不兼容、需重编、布局不变；本卡随 `v1.2.6` 交付，条目已从 v1.2.5 段移入）。
- 生成物：`bootstrap/ct-ast`（脚本重建，非手改）、`bootstrap/MANIFEST.sha256`、
  `test/goldens/ast/sh130/{multi,single}`、`test/goldens/codegen/`、
  `test/probes/p85_corpus_sha.tsv`、`test/codegen-baseline.tsv`（删除已归零的
  4 条 G1-T2 cast-qual/discards 行）。
- 测试期望：`test/ast/lang40_strview.sh`、`test/ast/lang32_r2.sh` 的生成 C 断言
  跟随新拼写（无 `(char *)`）。

绿证（全部在本工作树、`CC=clang`、`TMPDIR=/tmp/lang47-tmp`、版本仍 `v1.2.5`）：

```console
$ sh test/ast/lang47_str_const.sh .temp/bin/ct-seednew
ok   struct Str.ptr is const char *
ok   struct String.ptr stays char * (owner)
ok   ct_str_view takes const char *
ok   Str literals carry no (char *) cast
ok   generated C is clean under -Wcast-qual/-Wwrite-strings
ok   layout is still 16 bytes (sizeof(Str)=16, sizeof(String)=16)
lang47_str_const: OK

$ bash test/ast/p80_layout.sh .temp/bin/ct-seednew
ok   abi (layout + refcount trace)
...
p80_layout: OK

$ # 15 个 TEST-30 语料，T2 扩展档
$ ... | grep -cE 'cast-qual|discards-qualifiers'
greeter=0 market=0 receivers=0 generic_min=0 generic_bound=0
generic_stack=0 wordcount=0 generic_trait=0 defer=0 atomic=0
error_return=0 slice=0 match_adt=0 functor=0 trait_default=0
TOTAL=0

$ bash selfhost/check-codegen-quality.sh .temp/bin/ct-seednew
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 56 <= baseline 56
PASS G3 (two directories, byte-identical after path normalisation)
PASS golden greeter / match_adt / functor
check-codegen-quality: OK (15 corpus, clang 21.0.0)

$ bash selfhost/check-goldens-ast.sh .temp/bin/ct-seednew
check-emit-goldens: 4/4
check-goldens-ast: 25/25

$ bash selfhost/check-seed.sh
ok   manifest: 95 .c + 97 .h, every digest matches
ok   round 1: the seed rebuilds ct-ast byte-identically
ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash selfhost/check-warnings.sh
check-warnings: 710 ok, 0 failed

$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (709 checks, no sanitizer report)

$ bash selfhost/check-all.sh
  ok    LANG-47 Str.ptr const ABI (String.ptr mutable, 16-byte layout)
  ...
check-all: OK (9 hard gates green)

$ bash tools/check.sh g1 / g6 / g8
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))
g6: OK (400 issues; open=13 verified=368 rejected=13 deferred=3 superseded=3)
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

两套 `--emit-c` 独立编译运行（`examples/01_greeter`，`-Wcast-qual
-Wwrite-strings`）：

```console
multi : Hello, I'm Tom, age 36 / Hello Jerry, I'm Tom   (rc=0, 0 warnings)
single: Hello, I'm Tom, age 36 / Hello Jerry, I'm Tom   (rc=0, 0 warnings)
```

**发布说明**：`CHANGELOG.md` v1.2.6 已记录——布局/调用约定不变，函数原型带
`const`，属源码/头文件级不兼容；旧 TU、预编译库、dist 产物必须重编，旧 `.o`
不得直接复用。


## 7 REV 复核与收口（2026-12-04）

| 项 | 值 |
| --- | --- |
| 状态 | **verified** |
| 复核证据 | [2026-12-04-v126-fix-rev.md](../../docs/reviews/2026-12-04-v126-fix-rev.md) §5 的全量门禁在包含本卡的树上全绿（`check-ast 1835 passed` 含 `lang47_str_const: OK`；`check-codegen-quality: OK` 含 15 语料 T2 的 `cast-qual` / `discards-qualifiers` 为 0；`check-seed` 两轮；`check-all: OK (9 hard gates green)`）。**没有独立的 LANG-47 REV 逐条复核报告**；本卡由 REV 门禁 + 本收口节的复跑证据支撑，不冒充逐条签收。 |
| 交付版本 | `v1.2.6`（`CTC_VERSION` 1.2.6） |
| **源码级不兼容（必须写进发布说明）** | `struct Str` 的 `ptr` 变为 `const char *`；`sizeof(Str)` / 字段偏移 / 调用约定不变（LP64 16 字节），但函数原型带 `const`，**旧头文件编译的 TU 必须全量重编**。旧 `.o`、预编译库、`dist/` 产物与包索引中的二进制在重编前**不得声称兼容**；没有保留可写后门。 |
| 审计结论 | 表 §6.2 的 16 行分类（A 只读 / O 所有者 / W 显式可变输出 / R 语言层拒绝）逐行有处置，`Str` 内可写后门为 0；唯一写点是视图构造期 `v.ptr = p`，入参已是 `const char *`。 |
| 未覆盖 | 审计只覆盖 `lib/core`、`selfhost`、`examples` 与 `test` 的仓内 grep 面；未扫描仓外使用者代码；未验证 dist 产物（`make-dist` / `install.sh` 跨 OS），需发布时重出。 |

```console
$ sh test/ast/lang47_str_const.sh .temp/v126/ct-final
ok   struct Str.ptr is const char *
ok   struct String.ptr stays char * (owner)
ok   ct_str_view takes const char *
ok   Str literals carry no (char *) cast
ok   generated C is clean under -Wcast-qual/-Wwrite-strings
ok   layout is still 16 bytes (sizeof(Str)=16, sizeof(String)=16)
lang47_str_const: OK
```

