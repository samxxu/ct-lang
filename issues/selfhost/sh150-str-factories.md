---
id: SH-150
title: "core Str 工厂：from_char_str / from_bytes / CharStr.to_str"
status: open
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
