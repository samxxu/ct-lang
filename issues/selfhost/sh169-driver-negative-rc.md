# SH-169 · `Driver::run` 漏判 `compile_unit` 的 `-1`

| 项 | 值 |
| --- | --- |
| 模块 | cli / driver |
| 严重度 | **P1** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-2 |

## 现象

```c
rc = self->compile_unit(&cmd);
if (rc == 1) return 1;
if (rc == 2) return 0;
return self->emit(&cmd);
```

`compile_unit` 失败返回 `-1` 时仍进入 `emit`：

- `prog=-1` → `arena->node(-1)`；
- `out=NULL` → `fopen(NULL)` / `fprintf("%s", NULL)`；
- `-o` 文件先被截断。

## 验收

- 所有 `rc < 0` 都直接失败，不进入 emit；
- 错误信息非空；
- 不截断已有输出；
- OOM/too many warnings/超长路径负例；
- 正常路径不变。
