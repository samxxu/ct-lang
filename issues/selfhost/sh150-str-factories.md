---
id: SH-150
title: "core Str 工厂：from_char_str / from_bytes / CharStr.to_str"
status: verified
area: selfhost
severity: P2
opened: 2026-12-09
confirmed-by: STD-0021-2026-12-08
window: "CORE-STR 2026-12-09（插队，先于 v1.4.1）"
---

# SH-150 · core `Str` 工厂与 `ct_str_view` 收口

## 来源

`std/issues/0021-str-from-cstr-factory.md`；用户 2026-12-09 命名/边界修正。

## 范围

在 `lib/core/Str.h.ct` / `lib/core/CharStr.m.ct` 提供：

```ct
Str.from_char_str(const char *p)       // NUL 结尾；NULL -> 空视图
Str.from_bytes(const char *p, int len) // 显式长度；可含内嵌 \0
char_str.to_str()                      // 等价于 Str.from_char_str(char_str)
```

- `from_char_str` 只借用，不复制；
- `from_bytes` 只借用，不复制；`len < 0` 拒绝/归一为空；
- `NULL` 返回 `{ptr=0,len=0}`，不崩溃；
- 生命周期：返回的 `Str` 不得越过源 `char *`；需要持有请 `.to_string()`。

## `ct_str_view` 处理

- 从消费端文档/示例/公开用法中撤下；
- 内部实现可保留为 private/internal helper，供 `from_char_str` / `from_bytes` 调用；
- 若调用面可安全内收，再删除；不在本卡为“全删”做大规模重写；
- 验收：core 的公开示例/文档不再要求消费方写 `ct_str_view(p, len)`。

## 验收

- `"hello".to_str().len() == 5`；
- `Str.from_char_str("hello").len() == 5`；
- `Str.from_char_str(0).len() == 0`；
- `Str.from_bytes("a\0b", 3).len() == 3`；
- `char_str.to_str()` 与 `from_char_str` 等价；
- 借用逃逸负例；
- Linux/GCC + macOS/clang 各一次。

## 不在本卡

- 不把 `Str` 改成 owning；
- 不复制数据；
- 不改 `String`/`CharStr` 既有语义；
- 不处理 STD 包版本。

## 红证（DEV，test 提交，先于实现）

`baseline: 7393010c4`（v1.4.0；本 test 提交是实现提交的父提交）。

```console
$ sh selfhost/seed-ct.sh build /tmp/core-str/ct-ast
$ TMPDIR=/tmp/core-str bash test/ast/core_str_factories.sh /tmp/core-str/ct-ast
== A/B: factories and normalisation ==
FAIL core-str: char-str build: .../char-str/prog.ct:3:39: error: 'Str' has no static method 'from_char_str'
FAIL core-str: null-empty build: .../null-empty/prog.ct:3:33: error: 'Str' has no static method 'from_char_str'
FAIL core-str: bytes-nul build: .../bytes-nul/prog.ct:3:38: error: 'Str' has no static method 'from_bytes'
...
FAIL core-str: borrow-mutate build: .../borrow-mutate/prog.ct:4:1: error: no method 'to_str' for type 'char *'
...
FAIL core-str: asan-escape emit: .../asan-escape/prog.ct:4:34: error: 'Str' has no static method 'from_char_str'

core-str: FAIL (3 passed, 13 failed, 0 skipped)
$ echo exit=$?
exit=1
```

三条先绿的断言是 SH-106 既有的逃逸 lint 守卫（工厂落地前就应成立），不是本卡的交付；
其余 13 条在 `7393010c4` 全红：三个入口不存在，且 `char *` 没有 `to_str`。

## 处置（DEV，CORE-STR；主张 fixed，状态待 REV）

### 交付

| 项 | 落点 |
| --- | --- |
| 工厂 | `lib/core/Str.h.ct`：`pub static Str from_char_str(const char *)`、`pub static Str from_bytes(const char *, int)` |
| `char *` 入口 | `lib/core/CharStr.m.ct`：`Str to_str()` 映射到同一 `ct_Str_from_char_str` |
| 归一 | NULL（以及 `from_bytes` 的 `len < 0`）→ `{ptr=0,len=0}`；`from_bytes` 保留内嵌 `\0` |
| 生命周期 | 工厂注释、spec §4.70、guide、c-shim-contract、`lib/core/README.md` 均写明：只借用、不复制、不得越过源，需要持有时 `.to_string()` |
| `ct_str_view` | 从 spec / guide / c-shim-contract / `lib/core/README.md` / examples 撤下；仍是 core 内部构造基座，调用点未扩大 |

行为验收（bound 形式；`"hello".to_str().len()` 见「已知边界」）：
`Str s = "hello".to_str(); s.len() == 5`；`Str.from_char_str("hello").len() == 5`；
`Str.from_char_str(0).len() == 0`；`Str.from_bytes("a\0b", 3).len() == 3` 且字节为 `a`/`\0`/`b`；
`from_char_str` 与 `to_str()` 等长等字节；改源字节后视图可见（借用而非复制）。

### 提交（baseline `7393010c4`）

| sha | 提交 |
| --- | --- |
| `2efd728ff` | `test(core): SH-150 红 — Str 工厂与 CharStr.to_str 缺失`（feat 的父提交，只含夹具与红证） |
| `254264465` | `feat(core): SH-150 Str.from_char_str / from_bytes / CharStr.to_str` |
| `26439a6ed` | `test(ast): SH-150 接入工厂夹具并刷新 G6 契约面计数` |
| `9fae81564` | `docs(core): SH-150 工厂入规范/指南，ct_str_view 退出公开面` |
| `c15ff789f` | `test(goldens): SH-150 重生成内建层快照与 --lib 内部符号表` |
| `ea9c0aefd` | `test(core): SH-150 更新 CharStr 绑定计数与语料 pin` |

### 验证（原始输出摘要）

```console
$ TMPDIR=/tmp/core-str bash test/ast/core_str_factories.sh <ct-ast>
core-str: OK (20 checks, 0 skipped)          # macOS 15 / Apple clang 21.0.0

$ CC=gcc bash test/ast/core_str_factories.sh <ct-ast>   # Ubuntu 24.04 / GCC 13.3
core-str: OK (19 checks, 1 skipped)          # GCC 无 stack-use-after-return 检测，显式 skip

$ bash selfhost/check-all.sh 2>&1 | tail -1
check-all: OK (10 hard gates green)

$ bash selfhost/check-goldens-ast.sh <ct-ast> | tail -1
check-goldens-ast: 33/33
$ bash selfhost/check-codegen-quality.sh <ct-ast> | tail -1
check-codegen-quality: OK (15 corpus, clang 21.0.0)
$ sh test/ast/lib_contract.sh <ct-ast> | tail -1
lib-contract: OK (27 checks)
$ bash test/modules/p39_lib/r5_probe.sh <ct-ast> | tail -1
p39_r5: OK
$ bash selfhost/check-emit-size.sh <ct-ast> | tail -1
check-emit-size: OK (37 checks)
$ bash selfhost/check-sanitizers.sh; echo exit=$?
exit=0
```

治理门禁：`tools/check.sh g0 g1 g2 g4 g5 g6 g7 g8 g9` 全绿（项目无 `g3` 子命令，构建/单测由
`check-all` gate 1/8 覆盖）；`python3 test/docs/check-docs.py` OK；版本仍为 **1.4.0**，
未改 `bootstrap/**`、未改版本号、未 push、未打 tag、未触碰 STD 包。

### 已知边界

- **单表达式链不成立**：`"hello".to_str().len()` 在本语言面内不可写——方法调用在临时量上只允许
  语句/赋值起点，且对工厂结果再取方法会 emit `&rvalue` 非法 C（既有 rvalue-receiver 限制，
  与本卡无关）。等价 bound 形式 `Str s = "hello".to_str(); s.len()` 已验证为 5；`from_char_str`
  同样先绑定再取长度。若 REQ 要求链式写法，应另立语言层条目，不在 CORE-STR 内改发射器。
- `from_bytes` 信任调用方给出的 `len`（借用视图契约）；长度越界是调用方责任。
- 从 owning `String` 取借用视图仍只能走 `.as_str()`（受 SH-106 逃逸 lint）或 `.cstr()`（独立副本）；
  工厂不接受 `String`，C 侧会以 `incompatible pointer` 拒绝，工厂不能静默持有未跟踪的 owner。
- 本卡在 Linux/GCC 上单独跑 core 夹具（19+1 skip）、goldens 33/33、lib_contract、lang33、
  p39 r5 全绿；Linux 容器全量 `check-all` 未作为本卡判据：GCC 13 在既有 flexible-array 夹具上红，
  且 self-host 编译被容器 OOM kill，与本卡改动无关。
