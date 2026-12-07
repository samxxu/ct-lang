---
id: PKG-28
title: "ct get 对合法 c-boundary 键报 unknown key warning"
status: verified
window: 1.3.6（2026-12-07 排期；与 LANG-55/56/57 同批，独立可 revert）
owner: DEV（known-key 修复 + selftest）；VERIFY（正负例）
area: packages
severity: P2
opened: 2026-12-07
confirmed-by: USER-2026-12-07
---

# PKG-28 · `c-boundary` 被 PkgMeta 当成未知键

## 复现

```console
$ ct get https://github.com/ct-pkg/concurrency
ctc: warning: '/Users/samxx/.cache/ct-pkg/concurrency/ct.pkg' has unknown key 'c-boundary'
requested  https://github.com/ct-pkg/concurrency
...
1 package(s): 1 installed, 0 reused
```

包安装成功，只是 warning。

## 根因

- `docs/package-guide.md` §2 把 `c-boundary` 列为**合法的可选键**（`strict` / `allow`）；
- `build/ModuleBoundary.h.ct` 的 `c_manifest_boundary()` 会读取 `c-boundary`；
- `pkg/PkgMeta.h.ct` 的 `pkgo_read_manifest()` 有一张“已知键”白名单，包含 `leaks`、`ns-root` 等，但**没有 `c-boundary`**；
- 因此 `ct get` 的包元数据解析阶段把它当未知键，打印 warning，然后继续安装。

## 期望

- `c-boundary` 不再触发 warning；
- 真正未知的键仍 warning；
- `ct get` 的安装结果、锁、store 不变。

## 修法

1. 在 `PkgMeta.h.ct` 的 known-key 判断里加：

```ct
|| (kl == 10 && strncmp(ls, "c-boundary", 10) == 0)
```

2. 补一个包级 selftest：
   - `ct.pkg` 带 `c-boundary = allow` → 无 warning；
   - `ct.pkg` 带 `c-boundary = strict` → 无 warning；
   - 带 `c-boundry` / 其他未知键 → 仍 warning。
3. 不改 `c_manifest_boundary` 的语义，不改包格式。

## 验收

- 复现命令不再出现 `has unknown key 'c-boundary'`；
- 非法键仍 warning；
- `test/pkg` 与 `check-ast` 相关包夹具绿；
- 本卡不自带 bump/tag；随 `1.3.6` patch 发布。

## 范围

P2；纯解析器白名单修复，不涉及包语义。

## 处置

- 2026-12-07：DEV 修复；红/绿证据见下。

### DEV 处置（2026-12-07）

主张已修复：包清单的 `c-boundary = strict|allow` 不再报
`has unknown key 'c-boundary'`；非法值改报固定诊断
`has invalid value '<v>' for key 'c-boundary'`；真正的未知键仍走 PKG-3 的
unknown-key 告警。

- 红：`aa0f9f3c3`（`test(pkg): PKG-28 红`），baseline `5dbef08ca`。
  在 baseline 归档上构建 ct-ast 后复跑：
  - `CT_AST=<baseline-ct-ast> bash test/pkg/pkg28_cboundary.sh` 退出码 1，
    4/12 项失败（allow / strict 报 `unknown key 'c-boundary'`；bogus 缺
    invalid-value 诊断，也被报成 unknown key）；
  - `bash test/pkg/run.sh` 退出码 1，167 passed, 1 failed。
- 绿：`9e705e6b5`（`fix(pkg): PKG-28 把 c-boundary 纳入已知清单键`）。
  - `bash test/pkg/run.sh`：168 passed, 0 failed；
  - `CT_AST=<head> bash test/pkg/pkg28_cboundary.sh`：12/12，0 failed
    （allow / strict 静默；bogus 固定诊断；`c-boundry` 仍 unknown key；
    `ct verify` 复读 store 与 lock；`ct install` 仍打印 build 命令）；
  - `bash test/ast/p88_metrics.sh <head>`：9 passed, 0 failed；
  - `bash selfhost/check-seed.sh`：OK（两轮自举逐字节 + hand-edit 负例）；
  - `bash selfhost/check-all.sh`：OK（10 hard gates green）——
    `test/run.sh` 4/0；`test/pkg/run.sh` 168/0；`check-ast.sh` 1854/0
    （7 skip）；`check-warnings.sh` 746/0；`check-semantics.sh`
    24 assertions；`check-docs.py` OK（v1.3.5，10 hard gates）；goldens
    33/33；seed OK；security 10 PASS / 0 EXPECTED-FAIL；lib-contract 27；
  - `bash selfhost/check-sanitizers.sh`：OK（711 checks，无 sanitizer report）。
- 回归 PKG-3 / PKG-7 / PKG-26（均在上述 `test/pkg/run.sh` 内）：
  `unknown keys produce a warning`、`build rejects a v1 lock ...`、
  `PKG-26 C standard detection (A1/A2/A6)` 全绿；PKG-28 探针内也重钉
  `has unknown key 'c-boundry'`。
- 实现：`pkgo_read_manifest` 新增 `c-boundary` 已知键分支；值只接受
  `strict` / `allow`（值两侧空白被剥除），其他值给固定诊断；`bootstrap/`
  由 `selfhost/gen-seed.sh` 重生成（不手改），p88 pin 151970 -> 151977。
- 版本：仍为 1.3.5（按本轮指示不改版本 / 不打 tag / 不 push）；该 fix
  计入 `v1.3.6`。
- 边界：不改 `c_manifest_boundary` 的语义、不改包格式；非法值只告警不
  阻断（与 unknown key 同档，build 侧对未知值仍按缺键即 strict 处理）；
  `ct pkg check` 仍只查 PK-1/2/5/8，不新增值校验。
- `status` 保持 `open`，等待 REV 复核。
