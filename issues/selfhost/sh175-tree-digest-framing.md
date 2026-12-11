# SH-175 · 树摘要无框架导致拆分文件绕过

| 项 | 值 |
| --- | --- |
| 模块 | pkg / store / lock |
| 严重度 | **P0** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-1 |

## 现象

`sha256_file` 流式输入：

```text
<rel>\n<mode>f<raw bytes>
```

无长度、无结束分隔。  
把相邻文件拆分/合并可保持同一 SHA-256：

- 原文件 `a.txt` 内含 `b.h.ct` 的文本；
- 拆分后 `a.txt` + 新 `b.h.ct`；
- `ct verify`/`ct get --index`/`ct build --locked` 均可通过。

## 修复

- 每条记录加长度前缀或 NUL 分隔；
- 版本化 `sha256v2:`；
- 更新 lock/index/store 迁移；
- 重复路径/空路径/超大记录负例。

## 验收

- 拆分/合并文件 → 摘要不同；
- 正常包摘要稳定；
- 旧 `sha256:` 迁移策略明确；
- `ct verify`/`--locked` 负例红。
