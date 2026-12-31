---
id: LANG-75-2
title: "CharStr 剩余物化位：返回值位 + Vec<CharStr> 元素位（参数位归 SH-225 C7）"
status: open
area: lang
severity: P3
opened: 2026-12-31
confirmed-by: USER（2026-12-31 按推荐裁定立卡不排窗）
parent: [LANG-75](lang-75-charstr-mutable-split.md)
---

# LANG-75-2 · CharStr 剩余物化位：返回值位 + `Vec<CharStr>` 元素位

## 背景

[LANG-75](lang-75-charstr-mutable-split.md) 首版边界明确：只开字段位（已于
2026-12-31 随主体 `0461d8e01` 提前落地），参数位 / 返回值位 / `Vec<CharStr>`
物化"另定"。本卡承接其中两处；**参数位不在本卡**——与
[SH-225](../selfhost/sh225-string-conversion-symmetry.md) C7 锚点合并交付
（`as_`/`to_` 约定 + 参数位隐式转换，SH-227 ratchet 已预留"迁移无外部依赖"记录）。

## 范围

1. **返回值位**：函数返回 `CharStr` 物化（参照字段位降层路径，发射 `const char *`）；
2. **`Vec<CharStr>` 元素位**：容器元素物化（依赖 owning 聚合容器元素口径，关联
   [LANG-36](lang-36-owning-aggregate-container-elements.md)）。

## 排期

**不占窗、不排期**（USER 裁定）：字段位刚落地，先让语料跑一段时间看真实需求
强度，再决定排窗；需求信号 = 迁移面出现返回值位 / 容器位 CharStr 用点且被当前
固定诊断拦截的实际案例。

## 验收（排窗时细化）

- [ ] 返回值位物化 + 夹具（合法/非法各一）；
- [ ] `Vec<CharStr>` 元素位物化 + 夹具；
- [ ] SH-227 ratchet 白名单口径同步（随实施）；
- [ ] 语料回归全绿。
