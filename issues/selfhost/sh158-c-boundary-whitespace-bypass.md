# SH-158 · strict C 边界空白/宏/隐式 C 绕过

| 项 | 值 |
| --- | --- |
| 模块 | grammar / C boundary |
| 严重度 | **High** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-2 |

## 现象

strict `.ct` 中：

```ct
# include <stdlib.h>
# define EVIL_ADD(a,b) ((a)+(b))
# define RAW_ASM __asm__ volatile("" ::: "memory")
int abs(int x);
int main(void) { system("true"); return 0; }
```

- `#` 后加空格绕过 `tok_prefix("#include")` / `#define`；
- object-like `#define` 可注入 `extern`/`__asm__`；
- 裸 C 原型/隐式 `system()` 通过 `ct build`/`ct check`。

## 修复

- 预处理指令先剥 `#` 与水平空白/注释；
- strict `.ct` 用 allow-list，不用 block-list；
- 禁止 object-like 宏体注入；
- 诊断未声明函数调用；
- 与 `.m.ct` 的 prologue 规则统一。

## 验收

- `# include`、`# define F(x)`、`# define X extern`、`# define X __asm__` 负例全红；
- 裸原型/`system()` 负例红；
- 合法 `.m.ct` 正例不误伤；
- 不改变允许边界的正常程序。

## 补充（2026-12-11）

- `__attribute__((constructor))` 可在默认 strict 下注入 pre-main 代码；
- bare C 原型/未声明 libc 调用（`system`）可通过；
- 与 SH-164 的 `#line` 注入分开修。

## 处置（DEV，2026-12-11）

`fixed` 主张；状态字段按 5.4 留给 REV。

- 红证：`80c06cc75`（父 `e0739297c`），`TMPDIR=/tmp/ct-sh158-tmp bash test/security/run.sh`
  输出 `EXPECTED-FAIL SEC-20 (strict '# include' was accepted)`，
  `12 PASS, 1 EXPECTED-FAIL`，exit 1。
- 实现：`339a95d0c`。预处理行先剥 `#`、水平空白与注释；strict `.ct` /
  `.h.ct` 用 allow-list（本单元 shim include + 常量对象式宏）；对象式宏体
  按常量表达式 token allow-list 拒绝 `extern` / `__asm__` /
  `__attribute__` / 声明词与 `;{}[]#\`；strict 单元末尾诊断未声明调用与
  无定义的非 static/pub/extern 原型；`.m.ct` prologue 共用同一读取器。
- 绿证（实现提交工作树）：
  - `bash test/security/run.sh` → `PASS SEC-20`，`13 PASS, 0 EXPECTED-FAIL`，OK
  - `bash selfhost/check-ast.sh` → `1889 passed, 0 failed, 7 skipped`
  - `bash selfhost/check-seed.sh` → 两轮逐字节、`OK`
  - `bash selfhost/check-goldens-ast.sh <ct>` → 33/33；`p88metrics` 9/9
  - `CT_C_BOUNDARY=allow bash selfhost/check-all.sh` → `OK (10 hard gates green)`
- 版本：`CTC_VERSION 1.7.7`、CHANGELOG v1.7.7、seed 重钉。
- 负例：`# include`、`# define F(x)`、`# define X extern`、
  `# define X __asm__`、`# define X __attribute__((constructor))`、
  `int abs(int);`、`system("true")`、`# pragma once` 全部 rc=1；
  合法常量宏、Ct 前向声明、own shim、规范化 `.m.ct` prologue 保持 rc=0。
