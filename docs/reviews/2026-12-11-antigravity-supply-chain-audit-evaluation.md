# Antigravity 供应链审计评估（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity Prompt 4：ABI、包管理、release、seed |
| 结论 | 无争议项立案；ABI 部分合并；ABI-01 按契约只做硬化 |
| 性质 | 只读评估；不改代码、不 bump |

## 1 立案

| ID | 发现 | 级别 | Issue |
| --- | --- | --- | --- |
| P-1 | `sha256_file` 无长度/分隔，拆分文件可保持树摘要 | **P0** | [SH-175](../../issues/selfhost/sh175-tree-digest-framing.md) |
| P-2 | 默认 `ct build` 不校验摘要；`--locked` 的 `dir` 行绕过；`ct verify` 校验错目录 | **P1** | [SH-176](../../issues/selfhost/sh176-pkg-build-verify.md) |
| P-3 | `sha_collect` 跳过 `vendor`/`.ctcache`，用 `stat` 跟随 symlink | **P2** | [SH-177](../../issues/selfhost/sh177-sha-collect-exclusions.md) |
| P-4 | `release.yml` 绕过 `make-dist`/`check-dist`/`check-seed`，缺 LICENSE/lib/core，不可复现 | **P1** | [CI-22](../../issues/ci/ci-22-release-pipeline.md) |
| P-5 | `install.sh`/`seed-ct.sh` 不校验 `MANIFEST.sha256`；curl main | **P1** | [CI-23](../../issues/ci/ci-23-installer-seed-manifest.md) |

## 2 合并到已有 issue

| 本报告 | 合并到 |
| --- | --- |
| ABI-02 `.abi.h` 不自包含（uint32_t/size_t/const struct/enum） | [SH-161](../../issues/selfhost/sh161-lib-abi-surface-leak.md) |
| ABI-03 `ABI_HASH` 只哈希名字 | [SH-167](../../issues/selfhost/sh167-mct-macro-abi-hash.md) |
| ABI-04 archive 暴露内部/vtable/bridge 符号，多 archive 冲突 | [SH-161](../../issues/selfhost/sh161-lib-abi-surface-leak.md) |

## 3 不立案

| 项 | 原因 |
| --- | --- |
| ABI-01 `ct_StepObj(NULL)`/`from(NULL)` | D-055：`from_*` 只借用、调用方保证存活；NULL 是违约/UB；只做 hardening |
| 未签名索引/可变 git URL | 真实风险，但需产品策略（签名/固定 tag）；先登记不立案 |
| `ct install` 打印未过滤 cflags | 用户辅助注入，P2；需 allowlist 设计 |
| git hooks/symlinks 未禁用 | 未 PoC，P2 |
| Trusting Trust | 理论/架构；不立现行 bug |
| SHA-256 “被攻破” | 实际是记录框架歧义，不是哈希碰撞 |

## 4 负结果

- 无自动执行 package `postinstall`；
- `pkg_url_validate` 阻止 `http://`/`git://`/`ext::`/option-shaped URL；
- `pkgo_copy_tree` 用 `lstat` 拒绝 symlink；
- `AR`/`CC` shell 元字符有防护；
- 两轮同源 `ar rcsD` 产物字节一致。

## 5 结论

> PKG-01 是 P0 供应链问题；PKG-02/REL-01/REL-02 是 P1。
> ABI 多数是 SH-161/167 的扩展；ABI-01 不重复立案。
