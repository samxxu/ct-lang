# SEC-27 · 全项目评审：安全残余 8 项的收口与排期

| 项 | 值 |
| --- | --- |
| 模块 | security（残余风险跟踪；不重复已修项） |
| 定性 | 已接受残余 / 加固缺口 |
| 严重度 | Medium（P2；单项按原卡定级） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-11；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.1**（安装器 TOCTOU / `$top`）；**v1.3**（其余残余） |
| 负责人 | SEC（残余复核）；DEV（TOCTOU/`$top`）；REV（风险签收） |
| 依据 | 8 项残余分散在 SEC-14/22/24 等卡：安装器 TOCTOU、`$top` 链接、跨进程同名 common symbol、`PATH` 继承、post-link 注入、`build.sh` 回退、`ld -r` 前缀、root 安装写穿 |
| 关联 | [SEC-14](sec-14-installer-symlink.md)、[SEC-22](sec-22-codegen-robustness.md)、[SEC-24](sec-24-install-ci-hardening.md) |

## 1 范围

1. **安装器 TOCTOU / `$top` 链接（v1.2.1）**：检查到 `rm` 之间的窗口、`$top` symlink 豁免；按用户拍板作为 bug 修复进 `v1.2.1`，不推到 v1.3。
2. **跨进程同名 common symbol**：SEC-22 已限同一次 `ct build`；跨进程不保证，记录为已知边界。
3. **环境与链接残余**：`PATH` 继承、post-link 注入、`build.sh` 回退、`ld -r` 前缀、root 安装写穿；逐项给出“修/接受/关闭”结论。
4. 不重复已 `verified` 的 SEC-01…26 修复；只跟踪残余。

## 2 处置

- 先做残余清单表：项、原卡、当前缓解、残余、建议（修/接受/关闭）、决策人。
- 安装器 TOCTOU / `$top` 已拍板为修复，随 `v1.2.1` 补丁提交；其余残余仍按“继续投入/书面接受”逐项拍板，未拍板项不得标 verified。
- 若某项被新修复覆盖，在原 SEC 卡追加回归证据，不在本卡重复实现。

## 3 验收

- 8 项每项都有明确状态（fixed/accepted/closed）与证据链接。
- 接受项写入威胁模型/安装器文档；修复项有 PoC 与回归测试。
- `check-all.sh` 安全硬门禁（TEST-28）通过。

## 4 依赖与风险

- 依赖 TEST-28 的安全硬门禁；否则残余项无法被持续验证。
- TOCTOU 在 POSIX shell 内无法完全消除，需明确“接受”而非假装修复。

## 5 实施（v1.2.1 热修，2026-12-02）

### 5.1 `$top` 链接判定（不误杀合法前缀）

`$top = dirname(prefix)` 是用户指定 prefix 的父目录。**不能简单加 `test -L "$top"`**：macOS 的 `/tmp` 本身就是指向 `/private/tmp` 的符号链接，用户也可能有意把 `--prefix` 指到符号链接目录下；直接拒绝会把这两类合法前缀误杀。

采用的判定：**解析一次、按物理路径写入，而不是拒绝链接**。

- `top_phys=$(cd -P "$top" && pwd -P)`：`$top` 是链接时得到其真实目录并继续；`$top` 是文件、悬空链接或不可进入时 `cd` 失败，安装器在破坏性步骤前退出。
- 之后所有派生路径（`share`、`payload`）与写入都基于 `top_phys`；链接在解析之后被替换也不会再把写入重定向到别处。
- 回归：`selfhost/check-install.sh` G10 造一个 `$top` 为链接的前缀，断言安装 `rc=0` 且 `ct` 落在链接的真实目录。G7（prefix 目录为链接）与 G8（`/tmp` 前缀）继续保留。

### 5.2 检查到 `rm` 的 TOCTOU

POSIX shell 没有 `O_NOFOLLOW`，路径检查无法与后续写入做成原子操作。本次把窗口压到最小并明确剩余部分：

- 每个中间分量在 `cd` 前重新 `test -L`，随后 `cd` 进入该目录；`cd` 后进程持有目录本身，攻击者在上层路径换上链接不能再把相对的 `rm`/`mkdir`/`cp` 重定向。
- `share/ct/lib/core` 的 `core` 是叶子：`rm -rf core` 删除链接本身而不跟随；`payload/ct` 与 `prefix/ct` 继续用同目录临时名 + `mv -f` 原子替换。
- **仍接受**：`cd` 之前 `test -L` 到 `cd` 之间、以及目录刷新在 POSIX 下无法原子完成；这两段属已记录残余，不声称消除。

### 5.3 验收

`bash selfhost/check-install.sh` 全绿（含 G1–G10）：8 类预置链接均 `rc≠0` 且 victim 不变；正常安装、`core` 叶子链接替换、symlink prefix、symlink `$top`、`/tmp` 前缀均 `rc=0`；单引号 prefix 在任何 `rm -rf` 前失败。
