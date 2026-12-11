# SH-176 · 默认 `ct build` 不校验摘要 / `dir` 行绕过 `--locked`

| 项 | 值 |
| --- | --- |
| 模块 | pkg / build / lock |
| 严重度 | **P1** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-2 |

## 现象

- 默认 `ct build` 不校验 store 摘要；
- `--locked` 只校验 `git` 行；
- `dir` 行直接使用本地目录，不校验；
- `ct verify` 校验 store 副本，不是实际 `-I` 目录。

结果：篡改 store/`dir` 包可静默编译。

## 修复

- 默认 build 校验 `ct.lock` 摘要；
- `--locked` 拒绝 `dir` 行，或校验实际目录；
- `ct verify` 与实际 build 使用同一路径；
- 负例：篡改 store/dir。

## 验收

- 篡改 store → 默认 build 红；
- 篡改 dir → `--locked` 红；
- 正常本地 dev override 仍可用（显式 opt-in）；
- 不改变合法构建。

## 处置（DEV，2026-12-12）

`fixed` 主张；状态字段按 5.4 留给 REV。

- 红证：测试提交 `a3bed61c4`（baseline `45c5167da`，ct-ast 由冻结 seed
  构建）。`test/pkg/sh176_lock_verify.sh` 9 红：篡改 store 的默认 build 仍
  绿；篡改 `dir` 的 `--locked` 仍绿；无 opt-in 的 `dir` 行仍绿（且
  `--allow-dev-override` 未实现）；`--locked --allow-dev-override` 无冲突
  诊断；`ct install` 提示不带 opt-in；`ct verify` 对篡改/缺失本地 `dir`
  仍绿。`sh176: 7 passed, 9 failed`，exit 1。
- 实现：`402c91ce8`。
  - `pkg/Driver`：`ct build` 默认校验 `ct.lock`——`git` 行无条件比对 store
    树摘要与第 7 字段，legacy `sha256:` 拒绝并指向 `ct migrate`。
  - `pkg/Pkg`：`dir` 行默认拒绝，`--allow-dev-override` 显式 opt-in（打原有
    dev-override note）；`--locked` 按实际本地树重算 `sha256v2:` 摘要，缺
    摘要或不符即红；`--locked` 与 `--allow-dev-override` 互斥。
  - `pkg/PkgLock`：`pkg_verify_lock` 增加 `actual` 模式；`ct verify` 跟随
    build 的 `-I` 路径（`dir` 行哈希本地树与 `ns-root` 目录，`git` 行仍查
    store），`ct install` / `ct update` 保持 store-backed 契约。
  - `pkg/PkgInstall`：锁含 `dir` 行时，打印的 build 提示带
    `--allow-dev-override`。
  - 负例与夹具：`test/pkg/sh176_lock_verify.sh`（挂 `test/pkg/run.sh`）；
    `p71_pkgstrict.sh` 改用 `ct get` 生成真实 `dir` 行；pkg27/pkg28/pkg33 的
    本地 `dir` 构建显式 opt-in；run.sh 的 store 校验夹具转成 `git` 行。
  - `docs/package-guide.md` / `.en.md` §7.3/§7.5；`docs/history/p88_metrics.md`
    live pin（发射 C 190050）。
- 绿证（实现提交工作树）：
  - `CT_AST=<ct-ast> sh test/pkg/sh176_lock_verify.sh` →
    `sh176: 16 passed, 0 failed`
  - `bash test/pkg/run.sh` → `== summary: 170 passed, 0 failed ==`
  - `bash selfhost/check-all.sh` → `check-all: OK (10 hard gates green)`
    （`check-ast` 1890 passed / 0 failed / 7 skipped；`check-warnings` 758/0；
    `check-docs` OK；security 13 PASS / 0 EXPECTED-FAIL）
  - `bash selfhost/check-seed.sh` → `check-seed: OK`（两轮逐字节）
  - `bash test/ast/p88_metrics.sh <ct-ast>` → `p88metrics: 9 passed, 0 failed`
  - `bash tools/check.sh g0 / g1 / g2 / g4 / g5 / g6 / g7 / g9` → 全 OK
  - `G7_SANITIZERS=1 bash tools/check.sh g7` → sanitizer 全绿
- 版本：`CTC_VERSION 1.7.10`；seed 与 55 个 expected banner 重钉。
