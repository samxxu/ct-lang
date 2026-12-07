# v1.3.6 发布检查表（2026-12-07）

| 项 | 值 |
| --- | --- |
| 版本 | `1.3.6`（PATCH） |
| 当前基线 | `1.3.5`；tag `v1.3.5` |
| 范围 | LANG-55 P0 + PKG-28 |
| 状态 | **待 DEV 归属确认 → REV 复核 → seed/门禁/tag** |
| 不包含 | LANG-56/57、PKG-27（v1.3.7）；REF-3；T22-H；v1.4.0（已撤销） |

## 1 范围冻结

| 项 | 证据 |
| --- | --- |
| LANG-55 P0 | [issue](../../issues/lang/lang-55-exported-adt-glue-linkage.md) A1–A8 |
| PKG-28 | [issue](../../issues/packages/pkg-28-c-boundary-unknown-key-warning.md) 正负例 |
| 不混入 | 同一提交不夹带 LANG-56/57、PKG-27、重构 |

## 2 角色与顺序

```text
DEV 归属确认
   ↓
REV 独立复核（不得由实现者自签）
   ↓
DEV 重建 seed（bootstrap/ct-ast）
   ↓
全量门禁
   ↓
版本落点 1.3.6 + CHANGELOG + tag v1.3.6
```

| 步骤 | 负责 | 产物 | 通过判据 |
| --- | --- | --- | --- |
| D1 DEV 归属 | DEV | 认领或重做 LANG-55/PKG-28 | 提交归属明确；不把 lead 的代改当正式 DEV |
| D2 REV | REV | 复核记录 | LANG-55 A1–A8；PKG-28 正负例；不只看代码 diff |
| D3 seed | DEV/发布 | `bootstrap/ct-ast` + manifest | 两轮 `gen-seed` 字节一致；seed 包含两个 fix |
| D4 门禁 | DEV/VERIFY | 原始输出 | `check-all` 10 门、seed 两轮、goldens、pkg、sanitizer 全绿 |
| D5 发布 | 发布负责人 | tag `v1.3.6` | 版本落点一致；tag 指向收口提交；release 资产齐全 |

## 3 当前阻塞

| # | 阻塞 | 性质 | 解除条件 |
| --- | --- | --- | --- |
| B1 | REV 未指派 | 流程 | 指定独立 REV |
| B2 | DEV 未正式认领两个修复 | 归属 | DEV 确认采纳或重做 |
| B3 | seed 未重建 | 发布前置 | D1/D2 通过后执行 |
| B4 | 全量门禁未跑 | 发布前置 | D3 后执行 |

> B1/B2 是当前唯一需要人裁定的；B3/B4 是顺序工作，不是设计阻塞。

## 4 已存在但不作为正式完成

LANG-55 / PKG-28 的候选提交已在本地：

- `a6030ead4` LANG-55
- `b88c06f67` PKG-28

它们只能作为 DEV 复核/采纳的输入，不能在 REV 前写成 `verified`，也不能据此 tag。

## 5 退出判据

- v1.3.6 范围只有 LANG-55 + PKG-28；
- REV 独立复核通过；
- seed 两轮字节一致且包含修复；
- 全量门禁绿；
- tag `v1.3.6` 与版本落点一致；
- LANG-56/57、PKG-27 仍留 v1.3.7。
