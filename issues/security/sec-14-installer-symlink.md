# SEC-14 · 安装器跟随预置符号链接覆盖文件

| 项 | 值 |
| --- | --- |
| 模块 | security / install |
| 定性 | 本地写入面：符号链接跟随 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [install.sh:143](../../install.sh#L143) |
| 任务卡 | [F14](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F14） |
| 报告项 | [SEC-14](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`install.sh` 用 `cat > "$prefix/ct"` 跟随预置符号链接，覆盖任意文件。

## 证据

`prefix/ct -> victim`；安装后 victim 被启动器内容覆盖，installer `exit=0`。

## 根因

`install.sh:143-169` 直接重定向写。

## 修复建议

写前 `test ! -L`；写临时文件后 `mv -f` 原子替换；所有 prefix 写入统一 helper。本卡后置于 F02a（同一 `install.sh`），复用其安全写 helper（O9）。

## 验收判据

预置链接时安装报错且 victim 不变；正常安装成功；`check-install` 绿。

## 处置

- 已实现（2026-12-01）：安装器在写入 prefix / payload 前 `test -L` 拒绝符号链接，链接存在即报错，victim 不被改写。
- 提交 `81c88b5b`；`bash selfhost/check-install.sh` 绿（正常安装路径成功）。

## 关联

- 任务卡 F14（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-14（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）


## Battle 结论（2026-12-01，待 editor 签收）

**复现确认**：`p/share -> victim` 后 `--prefix p/bin` 安装 rc=0，victim 下被创建 `ct/lib/core`。根因不是叶子文件，而是**中间路径分量**：`share="$top/share/ct/lib/core"` 的 `$top/share`、`share/ct`、`share/ct/lib` 都会被 `rm -rf` / `cp -R` 跟随；现有 `test -L` 只覆盖 `$prefix/ct`、`$prefix/ctc`、`$payload/ct`。

**采用方案 A：逐中间分量 `test -L` 拒绝 + 叶子 temp/mv。**
- 在 `install.sh:239-241` 之后、`rm -rf` 之前，从 `$top` 依次检查 `share`、`share/ct`、`share/ct/lib`，任一为符号链接即 `die`；再检查 `$top/libexec`、`$payload`（editor 补充：`libexec/ct` 目录本身也可能是链接）；保留 `$payload/ct`、`$prefix/ct`、`$prefix/ctc` 检查。
- `rm -rf "$share"` 的粒度保持到 `core`，不扩大到 `$top/share`（避免删除用户 share 下无关文件）。
- `payload/ct` 改为同目录临时名 + `mv -f`；`prefix/ct` 同样 temp+mv，`rename` 替换链接本身而不跟随，消除叶子 TOCTOU。
- 不检查 `$top` 及更上级：`/tmp` 本身是链接，`$prefix` 允许是用户目录链接；`$top` 为链接的残余写入卡内。

**放弃**：
- B（staging+rename）：POSIX rename 不能替换非空目录，替换 `share/ct` 仍要 `rm -rf`，绕不开中间分量检查；`renameat2` 不可移植。
- C（realpath 包含性）：macOS 无 `realpath -m`，未建路径需手写规范化，成本高且仍是 TOCTOU；对“链接目标在 `$top` 内”无额外收益。

**验收**（补丁已在 /tmp 跑过）：
| 用例 | 期望 |
| --- | --- |
| reviewer 复现：`p/share -> victim` | rc≠0，victim 不变 |
| 正常 `CT_SOURCE_DIR` / 归档安装 | rc=0，安装成功 |
| `prefix/ct`、`share`、`share/ct`、`libexec`、`payload` 预置链接 | rc≠0，victim 不变 |
| `$share/.../core` 叶子链接 | rc=0，仅替换该链接，victim 不变 |
| `prefix` 目录本身是链接 | rc=0，真实目录内生成 `ct` |
| `/tmp` 绝对 prefix、单引号 prefix | 分别 rc=0 / rc≠0 且失败发生在任何 `rm -rf` 前 |

**残余**：检查到 `rm` 之间仍有中间目录 TOCTOU（shell 无 `O_NOFOLLOW`）；合法的 `~/.local/share` 级链接会被拒绝（安全换兼容）；目录刷新仍非原子（POSIX 限制）；`$top` 自身为链接时仍会写穿（不查 `$top` 是为了不误杀 `/tmp` 前缀）。



**Editor 签收**：ACCEPT（2026-12-01，独立 subagent）。执行约束：与 SEC-24 同一提交；先补 `$payload` 检查再实现 temp+mv。

## 复核（REV，2026-12-01）：**不签收**

独立复核基线 `5009c593` + 工作区修复树。复现：

```console
$ mkdir -p /tmp/revsign/victim/marker /tmp/revsign/p
$ ln -s /tmp/revsign/victim /tmp/revsign/p/share
$ CT_SOURCE_DIR=$PWD sh install.sh --prefix /tmp/revsign/p/bin
# rc=0，victim/ct/lib/core 被创建，share 仍为符号链接
```

`install.sh` 只检查 `$prefix/ct`、`$prefix/ctc`、`$payload/ct`；`share="$top/share/ct/lib/core"` 的父目录 `$top/share` 未做 `-L` 检查，`rm -rf "$share"` 与 `cp` 会穿过该链接。验收“预置链接时安装报错且 victim 不变”未满足。维持 `open`；需在 `rm -rf`/`cp` 前对 `$top`、`$top/share` 及所有既有父组件做链接检查（或拒绝非空 prefix）。

## Battle 定稿（2026-12-01，主张方）

**裁定：方案 A 成立。** 此前“已实现/Editor ACCEPT”只覆盖叶子检查，按 REV 复核作废；工作区已按 A 重做（未提交），REV 的复现已转红。

### 与 REV 的分歧

- REV 要求连 `$top` 一起检查。本卡只检查 `$top` **之下、写入路径实际经过**的分量：`$top` 是用户 `--prefix` 的父目录（macOS 的 `/tmp` 本身就是链接），检查它会把 `/tmp`、以及用户有意指向的 symlink prefix 一并拒掉，且对“共享 prefix 内预置链接”没有额外防护。因此 `$top` 豁免并记为残余；`$top/share`、`$top/share/ct`、`$top/share/ct/lib`、`$top/libexec`、`$payload`、`$payload/ct` 全部检查。
- 不采用“拒绝非空 prefix”：会破坏正常升级/重装；A 的最小检查已覆盖复现，兼容性代价最低。

### 可执行步骤（工作区已实现，按行核对）

1. `install.sh:230-232` 计算 `top/share/payload` 后，`241-247` 的链接检查必须位于 `mkdir`/`rm -rf` 之前；清单固定为：
   `$prefix/ct`、`$prefix/ctc`、`$top/share`、`$top/share/ct`、`$top/share/ct/lib`、`$top/libexec`、`$payload`、`$payload/ct`。
2. `install.sh:250` 的 `rm -rf "$share"` 保持到 `core` 的粒度，不扩大到 `$top/share`；父分量已被上一步校验，不能顺手删用户 `share` 下的无关文件。
3. `install.sh:257-262` 的 payload 写入改为同目录 `mktemp` + `chmod` + `mv -f`；`install.sh:264` 起的启动器同样 temp+mv；`rm -f "$payload/ctc"` 后再 `ln -sf`。`rename` 替换链接本身，不跟随叶子。
4. 在 `selfhost/check-install.sh` 增加三个用例：`$top/share`、`$top/share/ct`、`$top/libexec` 预置链接。现有用例已覆盖 `$prefix/ctc`、正常安装、core 叶子链接、symlink prefix、`/tmp` 绝对 prefix、单引号 prefix。
5. 与 SEC-24 同一提交；提交后跑 `bash selfhost/check-install.sh`，并请 REV 用原复现复跑。

### 验收

| 用例 | 期望 |
| --- | --- |
| reviewer 复现：`p/share -> victim` | rc≠0，victim 只有原 marker，无 `ct/lib/core` |
| 正常 `CT_SOURCE_DIR` 安装 | rc=0，`bin/ct -v` 正常 |
| `$top/share`、`$top/share/ct`、`$top/libexec`、`$payload`、`$prefix/ct`、`$prefix/ctc` 预置链接 | rc≠0，victim 不变 |
| `$share/.../core` 叶子链接 | rc=0，仅替换该链接，victim 不变 |
| `prefix` 目录本身是链接、`/tmp` 前缀 | rc=0，写入真实目录 |
| 单引号 prefix | rc≠0，且在任何 `rm -rf` 之前失败 |

2026-12-01 本地实测：reviewer 复现 rc=1、victim 未被写入；`check-install.sh` 通过（seed 构建的 `ct`，版本 1.2.0）。

### 残余

- 检查到 `rm` 之间仍有中间目录 TOCTOU（POSIX shell 无 `O_NOFOLLOW`）；叶子已由 rename 化解。
- `$top` 自身是链接时仍会写到其目标；按“用户显式 prefix 的父目录”接受。
- 合法的 `~/.local/share` 级链接会被拒绝，属安全换兼容。
- 目录刷新仍非原子（`rm` → `mkdir` → `cp` 窗口）；POSIX rename 不能替换非空目录，B 方案无法真正消除。

## 处置（执行方，2026-12-01）

- 修复提交 `b97e5117`（与 SEC-24 同一提交）：`install.sh` 在第一个 `rm -rf` 之前逐分量 `test -L`，覆盖 `$top/share`、`share/ct`、`share/ct/lib`、`$top/libexec`、`$payload`，并保留 `$payload/ct`、`$prefix/ct`、`$prefix/ctc` 的既有检查。
- `selfhost/check-install.sh` 新增 G1–G4：上述预置链接均 rc≠0 且 victim 不变；正常 `CT_SOURCE_DIR` 安装、`core` 叶子链接替换、symlink prefix、`/tmp` 绝对 prefix 均 rc=0；单引号 prefix rc≠0 且失败发生在删除前。
- 验证：`bash selfhost/check-install.sh` 绿（含全部新增用例）。
- 状态保持 `open`，等待 REV 复核，不自行翻 `verified`。

## 复核（REV，2026-12-01）：**verified**

独立复跑基线 `831c784d`（修复 `b97e5117`），证据目录 `/tmp`、断网、未改仓库文件。

```console
$ mkdir -p /tmp/rev14/victim/marker /tmp/rev14/p
$ ln -s /tmp/rev14/victim /tmp/rev14/p/share
$ CT_SOURCE_DIR=$PWD sh install.sh --prefix /tmp/rev14/p/bin
# rc=1（安装器在首个 rm -rf 前拒绝符号链接）
$ find /tmp/rev14/victim
# 仅 marker/，无 ct/lib/core；p/share 仍为符号链接
```

| 用例 | 期望 | 实测 | 判定 |
| --- | --- | --- | --- |
| reviewer 复现 `$top/share` → victim | rc≠0，victim 不变 | rc=1，victim 仅 `marker/` | PASS |
| `share/ct`、`share/ct/lib`、`libexec`、`libexec/ct`、`payload/ct`、`prefix/ct`、`prefix/ctc` 各 1 例 | 均 rc≠0，victim 不变 | 均 rc=1，marker 内容未改 | PASS |
| 正常 `CT_SOURCE_DIR` 安装 | rc=0，`ct -v` 可运行 | rc=0，`ct v1.2.0` | PASS |
| `share/ct/lib/core` 叶子链接 | rc=0，仅替换叶子 | rc=0，victim 不变 | PASS |
| 单引号 prefix | rc≠0 且在 `rm -rf` 前失败 | rc=1，sentinel 存活 | PASS |

`bash selfhost/check-install.sh` → OK，**26 ok / 0 fail**（含 G1–G9）。验收判据全部满足；残余照卡（检查到 `rm` 的 TOCTOU、`$top` 链接豁免、目录刷新非原子）。
