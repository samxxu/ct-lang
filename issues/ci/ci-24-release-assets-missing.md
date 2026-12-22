# CI-24 · v1.7.17/18 Release 资产缺失（PUBLISH_TAGS 未跟上 + 手工空壳补建堵死流水线）

| 项 | 值 |
| --- | --- |
| 模块 | release.yml / GitHub Variables / 发布流程 |
| 严重度 | **P1**（install.sh 全路径 404，对外安装不可用） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 76917676a（处置留痕）、76f9fe4fd（回填：重建 run 双绿 + 五资产齐 + notes/Latest 恢复 + 端到端实测）、258b9c18d（红噪红证）、3bf5982f3（红噪修复）、3d989d008；REV 复核窗签收挂账。
| 窗口 | **12-16 当日处置**（planning 线代执行资产恢复 + REV/CI 复核；与 REV 12-18～24 窗 CI-22/23 复核项合并） |
| 锚点 | run `49737255349`（v1.7.18 重建）、run `49737335453`（v1.7.17 重建），2026-12-16 |
| 来源 | USER 实测 `curl -fsSL .../v1.7.18/install.sh | sh` → `ct-src-v1.7.18.tar.gz` 404（2026-12-16） |

## 现象

`install.sh`（tag v1.7.18）下载 `releases/download/v1.7.18/ct-src-v1.7.18.tar.gz` 与
`SHA256SUMS` 均 404。Release 对象存在（2026-12-15 23:49 手工补建，Latest），但
`gh release view --json assets` = `[]`。

## 根因（两层叠加）

1. **`PUBLISH_TAGS` 变量未跟上新 tag**：变量值止于 `v1.7.16`（2026-12-15 06:27 更新）。
   release.yml 对不在列表内的 tag 只做 tag-only 检查、**静默跳过 publish**——run 显示
   success（`49676910048` v1.7.18、`49528087722` v1.7.17），无任何告警。
2. **手工空壳补建堵死原生路径**：事后手工 `gh release create` 补建了无资产对象；
   release.yml:216 `if gh release view "$TAG"` 的「existing release is refused」护栏
   会拒绝再次发布——即使后来把 tag 补进 PUBLISH_TAGS，流水线也无法上传资产。
   install.sh F02b 强制 SHA256SUMS Ed25519 验签（签名私钥在 CI secret
   `CT_RELEASE_SIGNING_KEY`），本地无法伪造，空壳对象无法用资产外挂修复。
3. v1.7.14 同病但异根：tag 早于 CI-22 修复（旧流水线无 SHA256SUMS/sig 逻辑），
   且其源码快照不可自举（`released-tag-source-unbootstrappable` deviation）——
   **不补建**，避免给出一个必败安装；事实已在 deviation 与 CHANGELOG v1.7.17
   「已知问题」段记录。

## 处置（2026-12-16，planning 线代执行，留痕）

1. **已修变量**：`PUBLISH_TAGS` 追加 `v1.7.17,v1.7.18`（`gh variable set`）。
2. **删除手工空壳对象**：v1.7.18 / v1.7.17 的 Release 已删（notes 存档
   `/private/tmp/rel-v1718-notes.md`、`/private/tmp/rel-v1717-notes.md`，重建后回填）。
   这是对「published exactly once」护栏语义的修正性恢复：被删的是无资产的手工空壳，
   恢复的是流水线唯一原生发布路径，不构成同一 tag 双发布。
3. **workflow_dispatch 原生重跑**：run `49737255349`（v1.7.18）、`49737335453`（v1.7.17）。
4. **收口判据升级**：AGENTS.md §8.3 收口三件套③发布级改为资产级五件 +
   禁手工先行建对象 + 新 tag 必须同步追加 PUBLISH_TAGS（2026-12-16 资产级修正）。

## 验收

- `gh release view v1.7.18 --json assets` 五件齐：`ct-linux-x64.tar.gz`、
  `ct-linux-x64.tar.gz.sha256`、`ct-src-v1.7.18.tar.gz`、`SHA256SUMS`、`SHA256SUMS.sig`；
  v1.7.17 同。
- 实测：`curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/v1.7.18/install.sh | sh`
  全路径走通（下载 → 验签 → 构建 → 安装）。
- Release notes 恢复为 CHANGELOG 对应节节选（存档回填），Latest 指向 v1.7.18。
- release.yml 对「publish 被跳过」的静默行为给出红噪：tag-only 路径在 run summary
  打 `publish: skipped (tag not in PUBLISH_TAGS)` 一行（防再犯，归 DEV，随批清）。

## 处置结果（planning 线复核，2026-12-16）

- ✅ 两个重建 run 全绿：`49737255349`（v1.7.18，6m19s）、`49737335453`（v1.7.17，6m22s）。
- ✅ 五资产齐（v1.7.18 / v1.7.17 均含 `SHA256SUMS.sig` 有效签名）。
- ✅ notes 回填 CHANGELOG 节选；`gh release list` Latest = v1.7.18。
- ✅ **端到端实测通过**：`curl -fsSL .../v1.7.18/install.sh | CT_PREFIX=/tmp sh`
  下载 → SHA256SUMS 验签（Ed25519）→ 源码构建 → 安装成功，
  `ct --version` = `ct v1.7.18`（exit 0）。
- ✅ 防再犯红噪（验收第 4 条）已交付（DEV，2026-12-22）：`.github/workflows/release.yml` 的 `build` job 新增
  `Announce a skipped publish` 步骤——tag 不在 `PUBLISH_TAGS` 时在 `$GITHUB_STEP_SUMMARY` 打
  `publish: skipped (tag not in PUBLISH_TAGS): <tag>`，不再留下无资产的绿灯 run。
  红证 `test/gates/ci24_publish_skip_notice.sh`（`baseline: e5f356c2d`，3 项全红）→ 转绿 3/3；提交 `3bf5982f3`。
