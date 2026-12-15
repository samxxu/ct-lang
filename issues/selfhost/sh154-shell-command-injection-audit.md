# SH-154 · `system/popen` 外部命令调用的注入面审计

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / build / pkg |
| 严重度 | P1（安全审计） |
| 状态 | **open** |
| 窗口 | **F4：12-15～12-17 审计** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-4 |

## 现象

构建/包管理器通过 shell 字符串调用 `cc`、`git` 等外部工具，使用 `system/popen`。
`CcCommand` 对 flags 做了分词/元字符拒绝，但其他调用点未逐一证明。

## 目标

- 枚举所有 `system/popen` 调用；
- 判断路径/参数是否可被用户输入影响；
- 证明 `cc`/`git` 调用不具备命令注入；
- 必要时改为 `fork/execvp` 或严格转义。

## 验收

- 调用点清单：位置、输入来源、是否 shell；
- 恶意路径/参数负例；
- 不可注入的证据或修复；
- 不改变正常构建/包行为。

## 处置（DEV，2026-12-16）—— 审计完成，注入面已封闭

报告：[2026-12-16-sh154-shell-injection-audit.md](../../docs/reviews/2026-12-16-sh154-shell-injection-audit.md)

**调用点**：8 个 `system(...)`，`popen(` 零命中。全部经转义或拒绝：
- `build/Module.h.ct` 的 4 处经 `ModuleBoundaryNs::ct_cmd_token` →
  `TextNs::quote`（POSIX 单引号，内部 `'` 展开为 `'\''`）；
- `build/Module.h.ct:4661` 经 `CcCommand::cc_compose`，`--cflags`/`--ldflags`
  走 `ModuleBoundaryNs::ct_cmd_flags`——分词后**拒绝**含元字符的 token；
- `pkg/PkgInstall.h.ct:257` 的 `rm -rf` 经 `pkgo_sh_quote`；
- `pkg/PkgGit.h.ct:353` 的 `git` 行，6 个调用方的插值（`c->cache` / `tag` /
  URL）逐一核对，全部 `pkgo_sh_quote`；`git clone` 另带 `--` 分隔符；
- `pkg/PkgGit.h.ct:234/310` 是无插值的字面量。

**负例（实跑，v1.7.18 编译器）**：

```console
$ ct build "pwn';touch PWNED2;'/g.ct" -o ".../g"; echo rc=$?
rc=0
$ test -f PWNED2 || echo "no injection"
no injection

$ ct build greeter.ct --cflags="-O1; touch CF_PWNED" -o g2; echo rc=$?
rc=1
$ test -f CF_PWNED || echo "no injection"
no injection
```

**结论**：无需改为 `fork/execvp`——单引号转义 + 元字符拒绝已充分，改 `execvp`
会显著扩大改动面而收益为零。本次纯审计，无代码改动（`check-ast` 不变）。

**未覆盖**：`install.sh` 自身的引用处理不在本审计范围（由 CI-23 的 manifest
校验覆盖）；`CT_GIT_TIMEOUT` 只接受数字（`PkgGit.h.ct:296-305` 逐字符校验），
不构成注入面。
