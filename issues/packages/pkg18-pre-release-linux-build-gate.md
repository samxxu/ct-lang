# PKG-18 · 发布前 Linux 静态构建门禁

| 项 | 值 |
| --- | --- |
| 模块 | packages / 发布工程（release workflow、tag 流程） |
| 定性 | 发布流程门禁；不改变包格式与语言行为 |
| 严重度 | High（P1：v1.2.0 tag 已推但 release 构建失败） |
| 锚点 | `b80e966b`（v1.2.1 重打点） |
| 状态 | **verified** |
| 窗口 | **v1.2.1+（立即生效）** |
| 负责人 | DEV（workflow / 构建）；REQ（发布决策）；REV（发布链复核） |
| 依据 | v1.2.0 release run `46737934080` 构建失败；v1.2.1 release run `46750460107` 构建成功、publish 卡签名 |
| 关联 | [PKG-17](pkg17-full-review-release-chain.md)、[release-signing](../../docs/release-signing.md)、[release-plan](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) |

> 首次 dry-run `46751232471` 绿（2026-12-02），状态置 `verified`。

## 1 规则

打任何 release tag **之前**，必须先在 Linux 环境跑通与 `release.yml` 完全相同的静态构建与冒烟；
preflight 未绿不得 `git tag`，失败即修，不得用 skip、`|| true` 或放宽断言绕过。

```
gh workflow run release-preflight.yml --ref main
```

该 workflow 只做：静态构建 `ct-linux-x64` → 校验 `ct -v` 与 `CTC_VERSION` 一致 → 两个样例冒烟。
它不签名、不创建 release、不写仓库内容。

## 2 机制

- `.github/workflows/release-preflight.yml`：`workflow_dispatch`，`ref` 默认 `main`，只读权限。
- 与 `release.yml` 的 build job 使用同一组命令与 `-D_DEFAULT_SOURCE`（POSIX `lstat`）。
- 发布流程文档：[v1-release-plan §3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v1-release-plan.md) 的「发布前门禁」段。

## 3 验收

- preflight 在 `ubuntu-latest` 绿之后才允许 `git tag`，tag 指向的提交与 preflight 的 `ref` 一致。
- 故意去掉 `-D_DEFAULT_SOURCE`（或改坏 seed）时 preflight 必须失败，证明门禁有牙齿。
- 文档、workflow 与本卡三处可追溯。

## 4 外部依赖与阻塞（如实记录）

- `CT_RELEASE_SIGNING_KEY` **未配置**：仓库 secrets `total_count = 0`；`release` environment 由
  本次 publish 自动创建，无 secret、无保护规则。`v1.2.1` playbook 的 build job 成功，但
  publish 在 `Sign SHA256SUMS` 失败，**因此没有 GitHub Release，不得记为“已发布”**。
- `keys/release.pub` 当前是 **`ct-release TEST KEY - DO NOT SHIP`**；生产者需替换为生产公钥，
  并按 [release-signing](../../docs/release-signing.md) 设置环境 secret 与 required reviewers。
- 上述是 owner/凭据侧阻塞，不属于本仓可用代码绕过；门禁与卡只保证“构建侧”不再带病打 tag。

## 5 执行记录

- **2026-12-02 事故**：`v1.2.0` tag（`18a5e3cb`）已推，但 release build 在 `-std=c99` 下因 glibc
  隐藏 `lstat` 声明失败，publish 未运行，无 release。
- **2026-12-02 修复**：seed 及所有编译 emitted C 的入口补 `-D_DEFAULT_SOURCE`；`v1.2.1` 在
  `b80e966b` 重打，build job 全绿，publish 仅卡签名（见 §4）。
- **2026-12-02 门禁落地**：新增 `release-preflight.yml` 与发布流程段落；本卡跟踪首次 dry-run。
- **2026-12-02 首跑**：`gh workflow run release-preflight.yml --ref main` = run `46751232471`，
  build / 版本一致 / 冒烟全部绿；门禁可用，本卡置 `verified`。
