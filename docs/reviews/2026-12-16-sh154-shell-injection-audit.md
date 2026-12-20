# SH-154 · `system/popen` 外部命令注入面审计（2026-12-16）

> 中文 · 窗口 F4（12-15～12-17）。审计对象：`selfhost/ct-ast` 里所有通过
> shell 字符串调用外部工具的调用点。结论：**8 个调用点，均可证明不可注入**，
> 两条实际恶意输入负例未产生注入。

## 1 调用点枚举

`grep -rn "system(\|popen(" selfhost/ct-ast --include="*.ct"`：

| # | 位置 | 命令 | 用户输入进入方式 | 转义/拒绝 |
| --- | --- | --- | --- | --- |
| 1 | `build/Module.h.ct:3620` | `cc -c <src> -o <obj>` | `src`/`obj` 经 `ModuleBoundaryNs::ct_cmd_token` | `TextNs::quote` 单引号 |
| 2 | `build/Module.h.ct:3678` | 同上（第二分支） | 同上 | 同上 |
| 3 | `build/Module.h.ct:3725` | `ar rcsD <archive>` | `archive` 经 `ct_cmd_token` | 同上 |
| 4 | `build/Module.h.ct:3754` | 同上 + `2>/dev/null` | 同上（只在已转义的整行后追加**固定**后缀） | 同上 |
| 5 | `build/Module.h.ct:4661` | `CcCommand::cc_compose` 组装的完整 cc 行 | `--cflags`/`--ldflags` 等 | `ModuleBoundaryNs::ct_cmd_flags`：按空白分词、逐 token 单引号；**含元字符的 token 直接拒绝（-2）** |
| 6 | `pkg/PkgInstall.type.ct:257` | `rm -rf <cache>` | 包缓存目录路径 | `PkgGitNs::pkgo_sh_quote` |
| 7 | `pkg/PkgGit.type.ct:353` | `git ... <rest>` | `rest` 来自各调用方已转义的 `git ...` 行 | 调用方逐一核对（见 §2） |
| 8 | `pkg/PkgGit.type.ct:234/310` | `git --version`、`command -v timeout` | **无插值**（字面量） | n/a |

`popen(` **零命中**。

## 2 `pkgo_git_run` 的 6 个调用方逐条核对

| 行 | 命令 | 插值来源 | 是否转义 |
| --- | --- | --- | --- |
| `PkgInstall.h.ct:265` | `git -C %s config --get remote.origin.url` | `q2` ← `pkgo_sh_quote(c->cache)` | ✔ |
| `:305` | `git clone --quiet -- %s %s` | `q1`(url)、`q2`(cache) 均 quoted | ✔ |
| `:315` | `git -C %s fetch ...` | `q2` quoted | ✔ |
| `:353` | `git -C %s checkout --detach %s` | `q2`、`q1`(tag) 均 quoted | ✔ |
| `:363` | `git -C %s reset --hard ...` | `q2` quoted | ✔ |
| `:386` | `git -C %s rev-parse --verify HEAD` | `q2` quoted | ✔ |

`git clone` 还带了 `--` 分隔符，进一步排除「以 `-` 开头的 URL 被当作选项」。

## 3 转义实现

`source/Sh.h.ct:124 TextNs::quote`：标准 POSIX 单引号包裹，内部 `'` 展开为
`'\''`（4 字符）。这是 shell 注入的标准封堵形式——单引号内一切元字符失活。

`ModuleBoundaryNs::ct_cmd_flags` 在分词后**额外**拒绝含元字符的 token，给出
固定诊断而不是把 `-O1; touch /tmp/x` 当合法 flag 传下去（`ModuleBoundary.h.ct:139-153`）。

## 4 恶意输入负例（实跑）

编译器：由 `b43fe5704`（v1.7.18）源码经种子重建，`cc -Wall -Wextra` 零告警。

```console
$ mkdir "pwn';touch PWNED2;'" && cp greeter.ct "pwn';touch PWNED2;'/g.ct"
$ ct build "pwn';touch PWNED2;'/g.ct" -o "/tmp/sec154/pwn';touch PWNED2;'/g"; echo rc=$?
rc=0
$ test -f PWNED2 && echo INJECTED || echo "no injection"
no injection
```

```console
$ ct build greeter.ct --cflags="-O1; touch CF_PWNED" -o /tmp/sec154/g2; echo rc=$?
rc=1
$ test -f CF_PWNED && echo INJECTED || echo "no injection"
no injection
```

路径负例：构建**成功**（rc=0）且未产生 `PWNED2`——元字符被当作文件名的一部分，
说明 `quote` 生效。flag 负例：被 `ct_cmd_flags` 拒绝（rc=1），未产生 `CF_PWNED`。

## 5 判定

| 验收项 | 结果 |
| --- | --- |
| 调用点清单（位置/输入来源/是否 shell） | §1 八条 + `popen` 零命中 |
| 恶意路径/参数负例 | §4 两条实跑，均未注入 |
| 不可注入的证据 | `TextNs::quote` 逐字符分析 + 6 个 git 调用方逐条核对 |
| 不改变正常构建/包行为 | `check-ast` 未变（本次纯审计，无代码改动） |

**结论**：`system/popen` 注入面**已封闭**。无需改为 `fork/execvp`——现有
单引号转义 + 元字符拒绝已构成充分防护，改成 `execvp` 会显著扩大改动面而收益
为零。

**未覆盖**：`install.sh`（shell 脚本）本身的引用处理不在本审计范围；它由
CI-23 的 manifest 校验覆盖。`CT_GIT_TIMEOUT` 只取数字（`PkgGit.h.ct:296-305`
逐字符校验），不构成注入面。

## REV 复核（2026-12-16）

独立重跑当前树 `f1158eda7`（`b43fe5704..HEAD` 对 `selfhost/ct-ast` 无改动）：
当前树经 `/tmp/ct-seed-s202` 重建 `/tmp/rev154-ct`（`cc -Wall -Wextra` 零告警）。

- 枚举：`grep` 10 行 = 1 行注释（`grammar/ParseSupport.h.ct:397`）+ **9 处**
  实际 `system()`；`popen(` 零命中，无 `fork/exec*`。§1 的 8 行表覆盖全部 9 处
  （`PkgGit.h.ct:234/310` 同行），但**总数应写 9 而非 8**。
- `pkgo_git_run` 全树 **7** 个调用点：§2 的 6 个之外另有
  `PkgGit.h.ct:413`（`pkgo_git_pick_tag`），也经 `pkgo_sh_quote`；§2“6 个”
  不完整。
- 已核对 `TextNs::quote` / `pkgo_text_quote` 的 `'\''` 展开、`ct_cmd_flags` 的
  元字符拒绝、`br_ar_objects` 与 `cc_compose` 的逐 token 引用。
- 负例：路径负例 rc=0、`PWNED2` 未出现；flag 原命令 `--cflags="..."` 被当作
  **unknown option**（rc=1），未到达 `ct_cmd_flags`；正确语法
  `--cflags "..."` 得 rc=2 + `compiler flags contain a shell metacharacter`，
  `CF_PWNED` 未出现。另以 `--outdir "outdir';touch PWNED3;'"` 直接验证 cc 行
  转义：rc=0，`PWNED3` 未出现。

判定：**verified**（安全结论成立；上述三处表述缺口已在 issue 的 REV 段登记）。
未覆盖：同 §5 边界（`install.sh`、`CT_GIT_TIMEOUT`）；正常构建仅实跑 greeter，
其余包管理路径未实跑。
