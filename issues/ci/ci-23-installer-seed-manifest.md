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
