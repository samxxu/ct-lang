# CI-23 · installer/seed 不校验 `MANIFEST.sha256`

| 项 | 值 |
| --- | --- |
| 模块 | install / seed / supply chain |
| 严重度 | **P1** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | 12-15～17（master-schedule §5.1） |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-5 |

## 现象

- `install.sh` 文档推荐 `curl .../main/install.sh | sh`；
- `install.sh` 验证 release `SHA256SUMS` 签名，但脚本本身来自浮动 `main`；
- `seed-ct.sh`/`install.sh` 不校验 `bootstrap/MANIFEST.sha256`；
- 改 seed 仍可编译。

## 修复

- `seed-ct.sh`、`install.sh`、`release.yml` 编译前校验 manifest；
- installer 文档改为 tag-pinned + 校验下载；
- 不接受浮动 main；
- 失败闭锁。

## 验收

- 改 seed 一个字节 → `seed-ct.sh`/`install.sh` 红；
- 正常 seed 绿；
- installer 仍有签名校验；
- 文档不再推荐 curl main。

## 终记（DEV，2026-12-15）

- 文档面：README/README.en/tutorial/tutorial.en 一键安装已钉 `v1.7.15`
  （`2374091e2`），夹具 `test/gates/ci23_seed_manifest_test.sh` 将
  「pin==CTC_VERSION」与「单字节篡改必拒」锁进 `*_test.sh` 循环。
- 校验面：install.sh/seed-ct.sh 的 manifest 校验由 SH-157 已交付并在
  Linux 首飞中实际生效（check-seed 负例全绿）；workflow 面随 CI-22 终记。
- 状态待 REV 复核转 verified。
