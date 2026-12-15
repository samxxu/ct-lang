# SH-154 · `system/popen` 外部命令调用的注入面审计

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / build / pkg |
| 严重度 | P1（安全审计） |
| 状态 | **verified** |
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

## REV 复核（2026-12-16）

独立复现，不采信处置段自述。当前树 `f1158eda7`；审计基线 `b43fe5704` 之后
`selfhost/ct-ast` 无改动（`git diff --stat b43fe5704..HEAD -- selfhost/ct-ast`
为空）。编译器由当前树经种子重建：

```console
$ mkdir -p /tmp/rev154 && TMPDIR=/tmp/rev154 /tmp/ct-seed-s202 build --emit-c \
      -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/rev154        # rc=0
$ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I /tmp/rev154 \
      /tmp/rev154/*.c -o /tmp/rev154-ct                                # rc=0，零告警
```

**枚举**：

```console
$ grep -rn "system(\|popen(" selfhost/ct-ast --include="*.ct"
selfhost/ct-ast/grammar/ParseSupport.h.ct:397: ... `#define RUN system("true")` ...  # 注释，非调用
selfhost/ct-ast/build/Module.h.ct:3620:                    st2 = system(cmd);
selfhost/ct-ast/build/Module.h.ct:3678:                    st3 = system(cmd);
selfhost/ct-ast/build/Module.h.ct:3725:                        st2 = system(qcmd);
selfhost/ct-ast/build/Module.h.ct:3754:                            st2 = system(envcmd);
selfhost/ct-ast/build/Module.h.ct:4661:        r->st = system(r->cmd);
selfhost/ct-ast/pkg/PkgInstall.h.ct:257:                if (system(cmd) != 0) {
selfhost/ct-ast/pkg/PkgGit.h.ct:234:        return system("git --version >/dev/null 2>&1") == 0;
selfhost/ct-ast/pkg/PkgGit.h.ct:310:        if (system("command -v timeout >/dev/null 2>&1") == 0) {
selfhost/ct-ast/pkg/PkgGit.h.ct:353:        return system(full);
```

实际 `system()` 调用 **9** 处（grep 10 行减 1 行注释），`popen(` **0** 处；全树无
`fork/exec*`。报告 §1 的 8 行表实际覆盖 9 处（第 8 行合并
`PkgGit.h.ct:234/310`），但“8 个”是行数不是调用数——**计数应更正为 9**。

**转义/拒绝**：`source/Sh.h.ct:124-158` 的 `TextNs::quote` 单引号包裹，`'` 展开为
`'\''`（4 字符）；`PkgText.h.ct:319` 的 `pkgo_text_quote` 与之同构，`pkgo_sh_quote`
直接委托它。`build/ModuleBoundary.h.ct:139-153` 的 `ct_cmd_flags` 按空白分词后
``strpbrk(tok, ";|&$`<>\\\"'")`` 命中即返回 -2 并打印固定诊断；`cc_compose` 对
`cc/std/incdirs/srcs/shims/out` 逐 token 引用，`br_ar_objects` 也走
`ct_cmd_token`。`pkgo_git_run` 全树 **7** 个调用点：除报告 §2 的 6 个
（`PkgInstall`）外，`PkgGit.h.ct:411-413`（`pkgo_git_pick_tag`）还有一个，同样
`pkgo_sh_quote(c->cache)`——**§2“6 个调用方”不完整，但第 7 个也已引用**。

**负例（实跑）**。路径（报告原命令）：

```console
$ CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core \
      /tmp/rev154-ct build "pwn';touch PWNED2;'/g.ct" -o out
'cc' -std=c99 -I '.ctbuild' ...
PATH_RC=0
PWNED2=ABSENT
```

flag（报告原命令）：

```console
$ CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core \
      /tmp/rev154-ct build greeter.ct --cflags="-O1; touch CF_PWNED" -o g2
ctc: unknown option '--cflags=-O1; touch CF_PWNED'
FLAG_RC=1
CF_PWNED=ABSENT
```

此命令**没有**到达 `ct_cmd_flags`：CLI 只认 `--cflags <s>`（`cli/Driver.h.ct:982`）。
用正确语法重跑：

```console
$ CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core \
      /tmp/rev154-ct build greeter.ct --cflags "-O1; touch CF_PWNED" -o g2
ctc: compiler flags contain a shell metacharacter
FLAG2_RC=2
CF_PWNED=ABSENT
```

另直接探测 `quote`（把恶意路径放进 cc 行）：

```console
$ CT_CORE_DIR=/Users/samxx/dsh-ws/ct-lang/lib/core \
      /tmp/rev154-ct build greeter.ct --outdir "outdir';touch PWNED3;'" -o g3
'cc' -std=c99 -I 'outdir'\'';touch PWNED3;'\''' ...
OUTDIR_RC=0
PWNED3=ABSENT
```

注：原路径负例的恶意目录只出现在输入文件名里，cc 行用的是 `.ctbuild/<base>.c`，
故它本身未直接检验 `quote`；上面的 `--outdir` 负例直接检验了单引号转义。

**判定：`verified`**。安全结论（全部 `system()` 调用均为单引号转义/固定字面量/
元字符拒绝，`popen` 零命中，无 fork/exec）经独立复现成立；三处表述缺口
（8→9、6→7、flag 负例命令无效）不改变无注入结论，已在此登记。本次无源码改动，
`git diff` 仅本复核追加的两份文档。

**未覆盖**：`install.sh` 与 `CT_GIT_TIMEOUT` 沿用报告边界（前者不在本审计范围，
后者逐字符数字校验）；正常构建行为只跑了 `examples/01_greeter`，其余包管理路径
未在本次复核实跑。
