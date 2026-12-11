# SH-158 · strict C 边界空白/宏/隐式 C 绕过

| 项 | 值 |
| --- | --- |
| 模块 | grammar / C boundary |
| 严重度 | **High** |
| 状态 | **open** |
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
