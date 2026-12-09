# 特性审计规则规格（A2/A3）

| 项 | 值 |
| --- | --- |
| 状态 | 规则规格（2026-12-10），待 DEV 实现 |
| 依赖 | [register](ct-feature-audit-register.md) · [A1 映射](../../test/planning/feature-audit-coverage.tsv) · [自动化方案](source-audit-automation.md) |
| 原则 | 规则读 AST + 类型信息；只审新增/修改；H 硬红，W 警告，R 报告 |
| 夹具命名 | `test/audit/<rule>/<fid>_<name>.ct`；每 H/W 至少 1 正 1 负 |

## 1 H 规则（新代码硬红）

### H1 类型所有权

- 信号：同模块 `foo(struct T *self, ...)` 或 `T *foo_new(...)`；
- 例外：`ffi/entry/callback/abi/generated/test`；
- 复用：`type_level_check`；
- 负例：`test/ast/type_level/...`。

### H2 空壳对象

- 信号：`struct X { int unused; }`，或只有空字段且无方法；
- 例外：真正的 opaque ABI tag（必须有 `--opaque` 证据）；
- 负例：`struct S { int unused; }`。

### H3 可变全局

- 信号：文件作用域非 `const` 全局；`g_*` 前缀优先；
- 例外：generated/ABI/entry，且登记 `(path,name)`；
- 负例：`int g_x;`。

### H4 手动 malloc/free

- 信号：同一函数内 `malloc/calloc/realloc` 与 `free` 指向同一变量；
- 例外：`lib/core` allocator、`.shim.c`、显式 `ct-free: allocator`；
- 负例：`p = malloc(); free(p);` 而 `own` 可用。

### H5 新 goto

- 信号：新代码出现 `goto`（无论是否 cleanup）；
- 例外：状态机/generated；`ct-free: state_machine` 需 reason；
- 负例：`goto fail;`。

### H6 C 边界逃逸

- 信号：strict `.ct`/`.h.ct` 的 `#include`/`#ct-raw`/`extern`/函数式宏；
- 复用 c-boundary，不在 source_audit 重写；
- 负例：`test/ast/p65_raw_extern.sh`。

### H7 `pure`/`factory` 新标签

- 信号：新增 `ct-free: pure|factory`；
- 例外：旧标签 grandfather，不新增；
- 负例：新函数标 `pure`。

## 2 W 规则（警告，作者改或豁免）

### W1 ADT tag + switch/if

- 信号：ADT tag 读取后接 `switch` 或长 if 链；
- 豁免：只有 1–2 个分支、或 C 边界；
- 提示：优先 `match`；
- 负例：`switch (v.tag)`。

### W2 `void*` + 函数指针

- 信号：同一 struct/参数对里 `void *` 与 `fnptr` 共同承载业务分发；
- 豁免：callback/ABI；
- 提示：trait/generic/type class。

### W3 手动错误码

- 信号：函数返回 int 错误码，调用方重复 if/return；
- 豁免：C ABI；
- 提示：`?`/`errdefer`/`Result`。

### W4 `char*` + len

- 信号：参数/字段成对 `char *` + `int/len`；
- 豁免：C 边界；
- 提示：`String`/`Str`。

### W5 手写下标循环

- 信号：`for (i...)` 内访问 Vec/Map/数组；
- 豁免：需要索引或原地修改；
- 提示：`foreach`/`loop`。

### W6 手写判空链

- 信号：连续 `if (p)` 再取 `p->x`；
- 豁免：C 边界；
- 提示：`?.`/`?[`。

## 3 R 报告

按 F-ID 计数：

- trait/impl、`::`、match、own/Drop、defer/errdefer/`?`、generic、typeclass、closure、map/shim、`?.`/`$`/`into`/`loop`/`foreach`、String/Str/Vec/Map/Box。

输出：

```text
fid  feature  count  units
F-15 match    12     5
```

不阻断；phase 收口看趋势和零使用项。

## 4 新增文件的审计

- 新 `.ct`/`.h.ct` 文件：必须至少命中一个 `H` 规则或显式 `ct-audit: new-unit` 理由；
- 新 behavior type：必须有方法；
- 新 unit 无类型/无方法：review 重点。

## 5 验收

- 每条 H/W 有正例/负例；
- `source_audit.py --selftest` 全绿；
- `source_audit.py --diff <base>` 只审新增行；
- 旧 baseline 不红；
- R 报告含全部 F-ID。

## 6 不做什么

- 不自动判断“架构好不好”；
- 不要求每个文件用 match/closure；
- 不把 ABI/callback/ffi 误报；
- 不用正则替代 AST。
