# SH-223 · S1b `features`（F-ID 计数）的归属与注入点未定

| 项 | 值 |
| --- | --- |
| 模块 | audit / selfhost |
| 定性 | 设计分歧（D-070 §5 与 S1b 字段清单冲突） |
| 严重度 | P2 |
| 状态 | open |
| 锚点 | `3392693a6`，2026-12-18 |
| 来源 | S1b 交付 `nodes` 后的最后一项 |

## 现状

`ct-audit/v1` draft 的 `coverage.missing` 现只剩 `["features"]`。D-070 §2 要求：

```json
"features": { "F-15": {"count": 12, "units": 5} }
```

但 F-ID 与源码之间**没有注解机制**：

- F-ID 只在 `docs/planning/capability-fid-map.tsv`（capability→F-ID）与
  `test/planning/feature-audit-coverage.tsv`（F-ID→夹具）这类**外部表**里；
- 源码里没有 `ct-feature: F-15` 之类的标记可供编译器计数；
- D-070 §5 又明确写「**不把 `ct-free` 判断写进编译器**」，即注解解释权在
  编译器之外。

## 冲突

两种实现路线互斥：

| 路线 | 做法 | 与 D-070 的关系 |
| --- | --- | --- |
| A. 编译器内建 | Ct 源码加 `#[fid("F-15")]` 之类注解，编译器计数 | 与 §5"判断不进编译器"张力；且要动语言语法 |
| B. 编译器只看注解文本 | 编译器把注解**原样**导出（`annotations[]`），计数由外部工具做 | 与 §5 一致；但 JSON 里就没有 `features` 计数，需改 S1 验收口径 |
| C. 外部规则匹配 | 用已交付的 `nodes[]` + 类型/调用事实，在 `tools/` 里按规则推断 F-ID | 不动编译器；推断准确率需要证据 |

## 待裁定

1. S1 的 `features` 字段是否必须由**编译器**产出，还是允许由审计包装器
   （`tools/ct_audit_all.py`）在编译器输出之上补齐？
2. 若选 B/C，D-070 §2 的 `features` 形如 `{"F-15":{"count":12}}` 的语义
   需要重述（谁计数、口径是什么）。
3. 源码是否需要引入 F-ID 注解语法；如需，归哪个 phase。

## 建议

倾向 **C**：`nodes` 已经交付，外部按规则匹配不需要动编译器，也不违反 §5；
若准确率不足再回退 B（引入纯数据注解、编译器原样导出）。

按 AGENTS 5.4，状态词由 REV/REQ 定；本卡提交 battle 待裁。
