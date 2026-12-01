# SEC-24 · 安装器顺序/glob/超时与 CI 钉 SHA

| 项 | 值 |
| --- | --- |
| 模块 | security / install + CI |
| 定性 | 加固：校验顺序与工具默认值 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [install.sh:143](../../install.sh#L143)、[.github/workflows/](../../.github/workflows) |
| 任务卡 | [F19b](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F19b） |
| 报告项 | [§6.4](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`install.sh` 的输入校验发生在破坏性操作之后；glob 任取；wget 无超时；tar 无 `--no-same-owner`；workflow `uses` 未钉 SHA。

## 证据

单引号校验在 `rm -rf` 与写 payload 之后（143 vs 152）；`ls -d ... | head -1`；wget 无 timeout；tar 无 `--no-same-owner`；`uses: @v4`。

## 根因

脚本顺序与工具默认值；workflow 未钉 commit。

## 修复建议

破坏性操作前完成全部校验；要求唯一顶层目录；wget 加超时；`tar --no-same-owner`；actions 钉 SHA；所有 workflow 最小 `permissions`。

## 验收判据

非法输入在删除前失败；多顶层目录拒绝；超时生效；CI 权限审计通过。

## 处置

- 已实现（2026-12-01）：prefix 单引号校验前移到任何 `rm -rf` 之前；归档必须恰好一个顶层目录；`wget -T 300`；`tar --no-same-owner`；workflow `uses` 钉 commit SHA 并声明最小 `permissions`。
- 残余：归档内 `..`/绝对路径依赖 tar 自身的拒绝，未另写解包器。
- 提交 `48a5a2f7`（workflow）+ `b21695e9`（installer）；`check-install.sh` 绿。

## 关联

- 任务卡 F19b（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.4（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## Battle 结论（2026-12-01，待 editor 签收）

**与 SEC-14 同一根因、同一补丁收口。** reviewer 的 `$top/share` 复现同时命中本卡“非法输入须在任何删除前失败”的验收缺口。

**采用**：在 `install.sh` 的破坏性步骤之前，把目标树的中间分量全部校验完：
1. prefix 单引号（已有，保持在最前）；
2. 归档恰好一个顶层目录（已有）；
3. `$top/share`、`$top/share/ct`、`$top/share/ct/lib`、`$top/libexec`、`$payload`、`$payload/ct`、`$prefix/ct`、`$prefix/ctc` 的符号链接检查；
4. 之后才 `rm -rf` / `cp` / 写启动器。

其余已核对项不重复改：`wget -T 300`、`tar --no-same-owner`、workflow `uses` 钉 SHA、最小 `permissions`。

**验收**：
- reviewer 复现 rc≠0 且 victim 不变；
- 单引号 prefix 在 `rm -rf` 前失败；
- 多顶层目录拒绝；
- 正常安装（`CT_SOURCE_DIR` 与归档）rc=0；
- `selfhost/check-install.sh` 绿，并新增上述符号链接用例。

**关闭条件**：与 SEC-14 同一提交合并；SEC-14 未过，本卡不得单独签收。残余同 SEC-14（中间目录 TOCTOU、`$top` 链接）；另记 `wget -T 300` 只是单次读超时，慢速滴流仍可挂住，本卡不加总时长上限。



**Editor 签收**：ACCEPT（2026-12-01，独立 subagent）。执行约束：与 SEC-14 同一提交；SEC-14 未过不得单独签收。

## 复核（REV，2026-12-01）：**不签收**

独立复核基线 `5009c593` + 工作区修复树。与 SEC-14 同一复现：

```console
$ ln -s /tmp/revsign/victim /tmp/revsign/p/share
$ CT_SOURCE_DIR=$PWD sh install.sh --prefix /tmp/revsign/p/bin
# rc=0，victim/ct/lib/core 被创建
```

单引号 prefix 前置校验、归档单顶层目录、`wget -T 300`、`tar --no-same-owner`、workflow 权限项均已核对存在；但既有链接未被识别，破坏性步骤仍可穿过链接。验收“非法输入在删除前失败”未满足，维持 `open`；修复与 SEC-14 合并处理。

## Battle 定稿（2026-12-01，主张方）

**裁定：与 SEC-14 同一根因、同一补丁收口。** `$top/share` 复现同时命中本卡的“任何删除前失败”验收；其余加固项已核对存在，不再重复改。

### 可执行步骤

1. 校验顺序固定为：`prefix` 单引号（`install.sh:221-223`）→ 归档单顶层目录（`install.sh:173-175`）→ 全量链接检查（`install.sh:241-247`）→ 第一个 `rm -rf`（`install.sh:250`）。任何校验失败都必须在 `250` 之前退出。
2. 链接检查清单与 SEC-14 完全一致；不要只查叶子 `$payload/ct`，必须覆盖 `$top/share`、`$top/share/ct`、`$top/share/ct/lib`、`$top/libexec`、`$payload`。
3. 保留已完成项：`wget -T 300`、`tar --no-same-owner`、workflow `uses` 钉 commit SHA、最小 `permissions`、归档恰好一个顶层目录。
4. 在 `selfhost/check-install.sh` 增加 `$top/share` 链接与“单引号 prefix 在删除前失败”的断言；现有脚本已覆盖正常安装、core 叶子、symlink prefix、`/tmp` 前缀。
5. 与 SEC-14 同一提交；SEC-14 未过，本卡不得单独签收。

### 验收

- reviewer 复现 rc≠0，victim 不变；
- 单引号 prefix rc≠0，且失败发生在 `rm -rf` 之前；
- 多顶层目录归档 rc≠0；
- 正常 `CT_SOURCE_DIR` / 归档安装 rc=0；
- `bash selfhost/check-install.sh` 绿，并包含新增链接用例；
- workflow 权限与 SHA 钉扎审计通过。

### 残余

- 中间目录检查到 `rm` 之间仍有 TOCTOU；`$top` 链接豁免，理由同 SEC-14。
- `wget -T 300` 是单次读超时，慢速滴流仍可长时间占用；本卡不加总时长上限，另记加固。
- 归档内 `..`/绝对路径仍依赖 tar 自身拒绝，未另写解包器。

## 处置（执行方，2026-12-01）

- 与 SEC-14 同一修复提交 `b97e5117`：链接校验顺序固定为 单引号 prefix → 归档顶层目录 → 全量中间分量 `test -L` → 第一个 `rm -rf`；`$top/share` 复现改为在删除前失败。
- 既有加固项复核仍在：`wget -T 300`、`tar --no-same-owner`、workflow `uses` 钉 SHA、最小 `permissions`、归档单顶层目录。
- 验证：`bash selfhost/check-install.sh` 绿，包含 `$top/share` 链接与单引号 prefix 删除前失败断言。
- 状态保持 `open`，等待 REV 复核。

## 复核（REV，2026-12-01）：**verified**

与 SEC-14 同一基线 `831c784d`（修复 `b97e5117`）独立复跑，证据在 `/tmp`、断网、未改仓库文件。

- `$top/share` → victim 复现：rc=1，victim 仅 `marker/`，破坏性步骤前失败；
- 单引号 prefix：rc=1，sentinel 存活（失败发生在首个 `rm -rf` 之前）；
- 双顶层目录归档（本地 `file://` + SHA256）：rc=1，未建 prefix；
- 正常 `CT_SOURCE_DIR` 与归档安装：rc=0，`bin/ct -v` 输出 v1.2.0；
- `bash selfhost/check-install.sh`：**26 ok / 0 fail**。

加固项按源码核对（行号）：

| 项 | 证据 |
| --- | --- |
| `wget` 超时 | `install.sh:109` `wget -q -T 300` |
| `tar --no-same-owner` | `install.sh:172` |
| 归档恰好一个顶层目录 | `install.sh:173-175` |
| 校验顺序：单引号 → 链接检查 → 首个 `rm -rf` | `install.sh:221-223` → `241-247` → `250` |
| workflow `uses` 钉 40 位 SHA | `ci.yml:26/123/158`、`nightly.yml:24/35/48/75/80/94/107`、`packages.yml:59/101`、`release.yml:41/110/143`，无 `@vN` |
| 最小 `permissions` | `ci.yml:11`、`nightly.yml:9`、`packages.yml:36`、`release.yml:25`（`contents: read`；发布 job `contents: write` 在 `release.yml:124`） |

验收判据全部满足；残余照卡（中间目录检查到 `rm` 的 TOCTOU、`$top` 链接豁免、`wget -T 300` 仅为单次读超时、归档内 `..`/绝对路径依赖 tar）。
