# 2026-12-01 安全评审：报告项 → issue 卡索引

| 项 | 值 |
| --- | --- |
| 来源 | [2026-12-01 安全评审报告](2026-12-01-security-review.md)（评审方所有） |
| 裁定依据 | [主张方评估结论](2026-12-01-security-assessment.md) |
| 权威台账 | [issues/README.md](../../issues/README.md) 的 `security/` 段 |
| 卡片目录 | [issues/security/](../../issues/security/) |
| 执行排期 | [2026-12-01 修复排期](2026-12-01-security-remediation-plan.md)（任务卡 `F00`–`F20`） |
| 状态 | 26 张卡全部 `open`；状态以卡片与 `issues/README.md` 为准，本文件只做映射 |

> 本文件不再承载 issue 正文或状态，避免与卡片双写漂移。每张卡的字段、证据、修复建议、验收判据见对应文件。
> 编号 `SEC-01`…`SEC-17` 与报告发现一一对应；`SEC-18`…`SEC-26` 对应报告 §4/§6 的 9 条加固项。
> 早期清单只列 24 行，遗漏了仅在映射中出现过的 SEC-15 / SEC-16；本轮已补齐为 26 张卡，确保每个认可项都有 issue。

## 1. 漏洞与条件项（17）

| 报告项 | Issue | 标题 | 严重度 | 任务卡 | 卡片 |
| --- | --- | --- | --- | --- | --- |
| SEC-01 | SEC-01 | 作用域表 `own_base[256]` 越界写 | High（S1） | F01 | [sec-01-scope-table-oob.md](../../issues/security/sec-01-scope-table-oob.md) |
| SEC-02 | SEC-02 | 包 `cflags/ldflags` 二次注入 | High（S1） | F03 | [sec-02-pkg-flags-injection.md](../../issues/security/sec-02-pkg-flags-injection.md) |
| SEC-03 | SEC-03 | 增量缓存不校验产物 | Medium（S2） | F08 | [sec-03-cache-artifact-trust.md](../../issues/security/sec-03-cache-artifact-trust.md) |
| SEC-04 | SEC-04 | `.ctbuild` 符号链接任意写 | Medium（S2） | F09 | [sec-04-ctbuild-symlink-write.md](../../issues/security/sec-04-ctbuild-symlink-write.md) |
| SEC-05 | SEC-05 | 包 `version` 路径穿越 | High（S1） | F04 | [sec-05-pkg-version-traversal.md](../../issues/security/sec-05-pkg-version-traversal.md) |
| SEC-06 | SEC-06 | 安装链无可信完整性 | High（S1） | F02a/F02b | [sec-06-installer-integrity.md](../../issues/security/sec-06-installer-integrity.md) |
| SEC-07 | SEC-07 | 表达式递归无上限 | Medium（S2） | F10 | [sec-07-parser-recursion-depth.md](../../issues/security/sec-07-parser-recursion-depth.md) |
| SEC-08 | SEC-08 | struct 查找二次复杂度 | Medium（S2） | F11 | [sec-08-struct-lookup-quadratic.md](../../issues/security/sec-08-struct-lookup-quadratic.md) |
| SEC-09 | SEC-09 | 源路径注入生成 C 注释 | Medium（S2） | F05 | [sec-09-emit-banner-injection.md](../../issues/security/sec-09-emit-banner-injection.md) |
| SEC-10 | SEC-10 | 包树符号链接外带文件 | Medium（S2） | F12 | [sec-10-pkg-copy-symlink-exfil.md](../../issues/security/sec-10-pkg-copy-symlink-exfil.md) |
| SEC-11 | SEC-11 | git 参数注入（条件立案） | Medium（S2，条件） | F07 | [sec-11-git-arg-injection.md](../../issues/security/sec-11-git-arg-injection.md) |
| SEC-12 | SEC-12 | 索引不校验 git URL | Medium（S2） | F07 | [sec-12-index-url-validation.md](../../issues/security/sec-12-index-url-validation.md) |
| SEC-13 | SEC-13 | `--emit-c` 未引用路径 | Medium（S2） | F13 | [sec-13-emit-c-quoting.md](../../issues/security/sec-13-emit-c-quoting.md) |
| SEC-14 | SEC-14 | 安装器跟随符号链接 | Medium（S2） | F14 | [sec-14-installer-symlink.md](../../issues/security/sec-14-installer-symlink.md) |
| SEC-15 | SEC-15 | CI 下载无校验和 | Low（S3） | F15 | [sec-15-ci-download-checksum.md](../../issues/security/sec-15-ci-download-checksum.md) |
| SEC-16 | SEC-16 | Release 权限过大 | Low（S3） | F16 | [sec-16-release-permissions.md](../../issues/security/sec-16-release-permissions.md) |
| SEC-17 | SEC-17 | 聚合伪造句柄头 | Medium（S2） | F06 | [sec-17-aggregate-handle-forgery.md](../../issues/security/sec-17-aggregate-handle-forgery.md) |

**SEC-11 条件**：F07 owner 在合并前提交 `test/security/sec11-real-git.sh`（真实 git + 受控 ssh 远端）；证明执行升 S2 并关闭，最迟本迭代终点未证则降 S3 按加固关闭；修复不等待 PoC。

## 2. 加固项（9）

| 报告项 | Issue | 标题 | 严重度 | 任务卡 | 卡片 |
| --- | --- | --- | --- | --- | --- |
| SEC-S1 | SEC-18 | 种子 `Vec.c` 容量溢出 | Low（S3，疑似） | F17 | [sec-18-vec-capacity-overflow.md](../../issues/security/sec-18-vec-capacity-overflow.md) |
| SEC-S3 | SEC-19 | `lib/core` Vec 尺寸溢出 | Low（S3，疑似） | F17 | [sec-19-vec-size-mul-overflow.md](../../issues/security/sec-19-vec-size-mul-overflow.md) |
| SEC-S5 | SEC-20 | UAR 语料级未插桩 | Low（S3） | F18 | [sec-20-uar-instrumentation.md](../../issues/security/sec-20-uar-instrumentation.md) |
| §6.1 | SEC-21 | 词法/字面量 fail-open | Low（S3） | F19a | [sec-21-lexer-fail-open.md](../../issues/security/sec-21-lexer-fail-open.md) |
| §6.2 | SEC-22 | 生成 C 转义/mangle/保留名 | Low（S3） | F19a | [sec-22-codegen-robustness.md](../../issues/security/sec-22-codegen-robustness.md) |
| §6.3 | SEC-23 | store digest 与权限 | Low（S3） | F19b | [sec-23-store-digest-permissions.md](../../issues/security/sec-23-store-digest-permissions.md) |
| §6.4 | SEC-24 | 安装器顺序与 CI 钉 SHA | Low（S3） | F19b | [sec-24-install-ci-hardening.md](../../issues/security/sec-24-install-ci-hardening.md) |
| §6.5 | SEC-25 | 安全门禁覆盖窄 | Low（S3） | F18 | [sec-25-gate-coverage.md](../../issues/security/sec-25-gate-coverage.md) |
| §4 | SEC-26 | `print` 格式串与 API 契约 | Low（S3，设计风险） | F20 | [sec-26-print-format-surface.md](../../issues/security/sec-26-print-format-surface.md) |

## 3. 状态流转

```text
open ──DEV 修复（只在「处置」段记录，不改状态）──► REV 复核通过 ──► verified
  │
  ├── 证伪/不修 ──► rejected / wontfix
  ├── 延后 ──► deferred
  └── 被新条目取代 ──► superseded
```

- 状态闭集由 `tools/gates/issue_ledger.py`（G6）校验；禁止把 `fixed` 写进状态字段。
- `open` 条目必须有现象/证据/文件定位；`verified` 必须有提交 sha、原始输出或门禁测试引用。
- 本批 26 张卡合并后 `python3 tools/gates/issue_ledger.py .` 输出：
  `g6: OK (381 issues; open=27 verified=334 rejected=13 deferred=4 superseded=3)`。

## 4. 与报告修订的关系

对报告定级/标签的不认可项（U1–U8）及处置见[评估结论 §4](2026-12-01-security-assessment.md)。REV 正式修订版已采纳这些调整；本文件不重复记录。
