# SH-164 · 文件名未转义进入 `#line`，可注入 C 代码

| 项 | 值 |
| --- | --- |
| 模块 | emit / driver / security |
| 严重度 | **Critical** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [边界审计](../../docs/reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) B-1 |

## 现象

```c
fprintf(out, "#line 1 \"%s\"\n", path);
```

`path` 未转义 `"`、`\`、`\r`、`\n`。

文件名包含：

```text
a"
#include <stdio.h>
__attribute__((constructor)) static void pwn(void){...}
#line 1 "b.ct
```

即可在默认 `ct build` 生成物中注入 C，并在产物执行前运行 constructor。

## 修复

- `#line` 中的 `\`、`"` 转义；
- 拒绝路径中的 `\r`/`\n`/控制字符；
- 或 `#line` 只输出数字/稳定 ID，不输出原始路径；
- `#include`/banner 同类处理。

## 验收

- 恶意文件名负例：生成 C 不包含注入指令；
- 默认 `ct build` 产物不执行注入代码；
- 正常路径 `#line` 调试仍可用；
- goldens/seed 绿。
