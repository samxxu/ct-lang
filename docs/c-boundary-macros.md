# Ct 的 C 边界宏使用

> 中文 · 面向 shim 作者 / 包作者
>
> 权威关系：C 边界是否允许宏，以 [language-spec §4.66](language-spec.md#466-c-边界c-boundary-与-shimphase-65仅-ct-ast)
> 为准；shim 作者义务见 [C Shim 契约](c-shim-contract.md)。本文只说明“宏放哪里、怎么写、为什么”。

## 1. 总则

Ct 没有预处理器：`#include` 只按整行透传，宏由后续 C 编译器展开。  
因此 **宏属于 C 边界，不属于 Ct 语言**。

| 位置 | 宏允许性 | 用途 |
| --- | --- | --- |
| `<base>.shim.h` | 对象宏、函数式宏、feature-test 宏 | 给 shim 实现和消费者提供 C 声明 |
| `<base>.shim.c` | 任意 C 宏 | shim 内部实现 |
| `<base>.m.ct` 的 prologue | `#include`、对象式 `#define` | 映射 recipe 需要的 C 头/常量 |
| `<base>.m.ct` 的 recipe | **不允许函数式宏** | recipe 只做一次调用 |
| `<base>.ct` / `<base>.h.ct` | 不写 `#define` | strict 边界只允许本单元 shim 的 `#include` |
| 普通 `.ct` | 不写宏；全大写标识符按宏透传 | 只读常量，不是稳定契约 |

## 2. 对象宏、函数式宏、feature-test 宏

### 对象宏

```c
/* csv/csv.shim.h */
#ifndef CSV_SHIM_H
#define CSV_SHIM_H

#define CSV_MAX_FIELDS 64

#endif
```

- 放在 `.shim.h`，或 `.m.ct` prologue；
- Ct 侧若直接写 `CSV_MAX_FIELDS`，只是按“全大写像宏”透传，**不是稳定 API**；
- 需要稳定入口时，在 shim 里提供函数：

```c
int csv_max_fields(void) { return CSV_MAX_FIELDS; }
```

### 函数式宏

```c
/* proc/proc.shim.h */
#ifndef PROC_SHIM_H
#define PROC_SHIM_H

#include <sys/wait.h>
int proc_wifexited(int status);

#endif
```

```c
/* proc/proc.shim.c */
#include "proc.shim.h"

int proc_wifexited(int status)
{
    return WIFEXITED(status);
}
```

- 函数式宏只放在 `.shim.h` / `.shim.c`；
- `.m.ct` recipe 不能直接 `-> WIFEXITED(status)`，因为 recipe 只做一次调用，宏可能多次求值/多语句；
- 包一层函数，参数只求值一次。

### feature-test 宏

```c
#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include <sys/select.h>
```

- 必须放在**任何系统头之前**；
- 放在 `.shim.h` 顶部，或 `.shim.c` 顶部；
- `.m.ct` prologue 的 `#define` 在 shim 头之后展开，**不能**用它在 shim 头之前设置 feature-test；
- 更好的做法是构建参数统一设置，避免每个 shim 重复。

## 3. 为什么不在 Ct 源码 / map recipe 直接用宏

### Ct 源码

- strict `.ct` / `.h.ct` 不允许 `#define`、`#include`、`extern`、`#ct-raw`；
- 全大写宏名只是解析器启发式，不能保证它是宏还是变量；
- 宏展开发生在 C 编译器，Ct 的类型检查看不到。

### map recipe

recipe 是**单次调用**：

```ct
map trait CharStr for type char * {
    len(s) -> ct_str_len(s);
}
```

它只能表达“把参数替换进一个 callee”，不能表达：

- 宏展开成多条语句；
- 宏对参数多次求值；
- 宏需要临时变量；
- 宏有 `do { ... } while (0)` 形状。

所以函数式宏一律包成 shim 函数；`.m.ct` 里写函数式 `#define` 直接硬错。

## 4. shim 宏的卫生

| 风险 | 规则 |
| --- | --- |
| 宏泄漏到消费者 | shim 头会被 include 进消费者 `.c`；内部宏用 `CT_<DOMAIN>_` 或 `<DOMAIN>_` 前缀 |
| 头文件重复包含 | 必须有 include guard（`<BASE>_SHIM_H`） |
| 参数重复求值 | 函数式宏包进 shim 函数；参数先落局部变量 |
| 与系统宏冲突 | 不重定义 `FD_*`、`WIF*`、`MIN`/`MAX` 等通用名；只做只读包装 |
| 内部 helper 泄漏 | 在 shim 头末尾 `#undef` 内部 helper；不要 `#undef` 系统/feature-test 宏 |
| 符号前缀 | 导出函数用 `<domain>_<verb>`；不得占用 `ct_*`、`_ct_*`、`core_*`、`std_*`、`String_*`、`Str_*`、`Vec_*`、`Map_*`、`*_iface`、`*_vtbl` |
| 跨平台 | feature-test 宏按目标平台条件写；不要把 Linux 的 `_DEFAULT_SOURCE` 带到 macOS |

## 5. 两个最小示例

### 常量宏

```c
/* csv/csv.shim.h */
#ifndef CSV_SHIM_H
#define CSV_SHIM_H
#define CSV_MAX_FIELDS 64
int csv_max_fields(void);
#endif
```

```c
/* csv/csv.shim.c */
#include "csv.shim.h"
int csv_max_fields(void) { return CSV_MAX_FIELDS; }
```

Ct 侧调用 `csv_max_fields()`，不直接依赖 `CSV_MAX_FIELDS`。

### 函数式宏：`FD_SET`

```c
/* posix/select.shim.h */
#ifndef SELECT_SHIM_H
#define SELECT_SHIM_H
#include <sys/select.h>
int select_add(int fd, fd_set *set);
int select_has(int fd, fd_set *set);
#endif
```

```c
/* posix/select.shim.c */
#include "select.shim.h"
int select_add(int fd, fd_set *set) { FD_SET(fd, set); return 0; }
int select_has(int fd, fd_set *set) { return FD_ISSET(fd, set) != 0; }
```

`FD_SET` / `FD_ISSET` 在 shim 内展开；Ct 侧只看到普通函数。

## 6. shim 函数是唯一稳定契约面吗

**建议是。**

- Ct 侧只依赖 `.shim.h` 里的函数声明与 opaque 类型；
- 宏、常量、内部 helper 都是 shim 实现细节；
- 若常量必须给 Ct 侧使用，导出 `ct_*_limit()`/`domain_*_limit()` 函数，或 `pub type` 别名；
- 全大写宏直传只作为临时逃生舱，不写进公共 API 文档；
- shim 函数变化按 C Shim 契约的 ABI 版本规则处理，不把宏值当 ABI。

一句话：

> **宏可以在 shim 里用，但 Ct 侧只认 shim 函数；函数式宏一律包函数，feature-test 宏放在所有系统头之前。**
