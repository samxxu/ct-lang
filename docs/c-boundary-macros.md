# Ct 的 C 边界宏使用（推荐实践）

> 中文 · 面向 shim 作者 / 包作者
>
> **状态：推荐实践，非强制规范。** 本文不新增门禁、不改 Ct 语言、不要求统一宏风格。
> 编译器对 `.ct` / `.h.ct` / `.m.ct` 的硬规则以
> [language-spec §4.66](language-spec.md#466-c-边界c-boundary-与-shimphase-65仅-ct-ast) 为准；
> shim 作者义务见 [C Shim 契约](c-shim-contract.md)。

## 1 推荐分层

| 层 | 推荐做法 | 说明 |
| --- | --- | --- |
| `<base>.shim.h` | 对象宏、函数式宏、feature-test 宏 | 宏在这里由 C 编译器消费 |
| `<base>.shim.c` | 任意 C 宏、内部 helper | 不进入 Ct 源码 |
| Ct 源码 / `.m.ct` recipe | **只调用函数**，不直接依赖宏 | recipe 是单次调用；直接写宏会报 `a map recipe must be a single call` |
| 公共 shim 头 | 内部宏不暴露 | 只放 Ct 侧需要的函数/opaque 类型 |
| 普通 `.ct` / `.h.ct` | 遵循 strict 边界 | 不写 `#define`、`#include` 只允许本单元 shim |

STD 已复现：map recipe 直接引用裸宏会报 `a map recipe must be a single call`。
因此推荐把“Ct 侧依赖”收敛到 **shim 函数 + opaque 类型**；宏作为 shim 实现细节。
这不是强制 ABI，只是最容易维护的分层。

## 2 使用建议

### 2.1 常量宏 → getter

```c
/* mmap/prot.shim.h */
#ifndef PROT_SHIM_H
#define PROT_SHIM_H
int prot_read(void);
int prot_write(void);
#endif
```

```c
/* mmap/prot.shim.c */
#include "prot.shim.h"
#include <sys/mman.h>
int prot_read(void)  { return PROT_READ; }
int prot_write(void) { return PROT_WRITE; }
```

- 低频常量：单独 getter 即可；
- 不要把 `PROT_READ` 直接写进 Ct 源码或 recipe；
- getter 的返回类型要固定宽度（`int`/`uint32_t`），不要依赖平台 `long`。

### 2.2 成组常量 → 小 struct（可选）

如果一组常量总是一起传递，可考虑小 struct：

```c
typedef struct prot_flags {
    int read;
    int write;
} prot_flags;

prot_flags prot_default(void);
```

这是推荐选项，不是强制；单个常量用 getter 更简单。

### 2.3 宏卫生

| 风险 | 建议 |
| --- | --- |
| 宏泄漏到消费者 | 公共头只放必要宏；内部宏用 `CT_<DOMAIN>_` / `<DOMAIN>_` 前缀 |
| 重复包含 | include guard |
| 参数重复求值 | 函数式宏包成函数，参数先落局部变量 |
| 与系统宏冲突 | 不重定义 `FD_*`、`WIF*`、`MIN`/`MAX` 等通用名 |
| 内部 helper 泄漏 | shim 头末尾 `#undef` 内部 helper；不要 `#undef` 系统/feature-test 宏 |
| 符号冲突 | 导出函数用 `<domain>_<verb>`，不占用 `ct_*`、`core_*`、`std_*`、`String_*`、`Str_*`、`Vec_*`、`Map_*` |
| 可移植性 | feature-test 宏按平台条件设置，不把 Linux 的 `_DEFAULT_SOURCE` 带到 macOS |

### 2.4 feature-test 宏顺序

```c
#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include <sys/select.h>
```

- 必须在**任何系统头之前**；
- 放在 `.shim.h` 顶部，或 `.shim.c` 顶部；
- `.m.ct` prologue 的 `#define` 在 shim 头之后展开，不能用来给 shim 设置 feature-test；
- 更稳的做法是构建参数统一设置。

## 3 最小示例

### 3.1 对象宏：`PROT_READ`

```c
/* mmap/prot.shim.h */
#ifndef PROT_SHIM_H
#define PROT_SHIM_H
int prot_read(void);
#endif
```

```c
/* mmap/prot.shim.c */
#include "prot.shim.h"
#include <sys/mman.h>
int prot_read(void) { return PROT_READ; }
```

Ct 侧：

```ct
int flags = prot_read();
```

不推荐：

```ct
int flags = PROT_READ;   /* 依赖全大写宏透传，不是稳定接口 */
```

### 3.2 函数式宏：`WIFEXITED`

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
int proc_wifexited(int status) { return WIFEXITED(status); }
```

### 3.3 函数式宏：`FD_SET`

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

`FD_SET` / `FD_ISSET` 只出现在 shim；Ct 侧调用函数。

### 3.4 不推荐：map recipe 直接引用宏

```ct
map trait Mmap for type char * {
    flags(s) -> PROT_READ;
}
```

这不满足 recipe 的“单次调用”形状；应改成：

```ct
map trait Mmap for type char * {
    flags(s) -> prot_read();
}
```

## 4 边界

- **不设宏风格门禁**：本文不要求 getter、struct 或宏前缀的固定组合；
- **消费端自行决定**：单个 getter、成组 struct、内部宏都可以；
- **只对正确性、ABI、可移植性提要求**：
  - 跨边界整数用固定宽度；
  - shim 头可被 C99 单独包含；
  - 不占用 Ct 保留符号；
  - 宏不是 ABI；建议 Ct 侧只依赖 shim 函数/opaque 类型。
- **不新增宏直连能力**：纯常量仍通过 shim getter/struct；不为宏改语言。

一句话：

> **宏在 shim 里自由用；Ct 侧只调用函数；宏的风格不设门禁，只有正确性/ABI/可移植性要求。**
