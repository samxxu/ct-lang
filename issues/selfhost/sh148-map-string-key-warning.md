---
id: SH-148
title: "Map<String,V>.put(local_string.as_str()) 的借用告警口径（P-4 R6）"
status: verified
area: selfhost
severity: P3
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.x 文档/告警策略；不阻塞 P-4"
---

# SH-148 · R6：Map 局部 String 键告警

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §4.2。

## 现状

`Map<String,V>.put(local_string.as_str(), v)` 报：

```text
warning: storing a non-immortal 'Str' view; the owner must outlive the container
```

rc=0，不阻塞；用 `Str` 参数/切片不告警。

## 需要确认

- Map 键是否深拷贝；若是，告警是否应消除；
- 若不消除，package-guide/JSON API 文档应固定“用 `Str` 参数”的写法；
- 不改变现有借用安全语义。

## 验收

- 文档给出唯一推荐写法；
- 若调整告警，正负例覆盖 owner 生命周期；
- 不降低现有借用逃逸检查。

## 处置（DEV，2026-12-09，文档/告警口径，不改代码）

只读核对结论（`lib/core/String.h.ct:332-405`）：`Map<String,V>.put(Str k)`
**深拷贝键**——每次插入 / 覆盖都新建独立 `ct_str_hdr` 块，逐字节复制
并把旧键释放；条目释放时释放该独立块。因此
`map.put(local_string.as_str(), v)` 不依赖 `local_string` 的寿命，
owner 只需活过这次调用。

当前告警

```text
warning: storing a non-immortal 'Str' view; the owner must outlive the container
```

是 LANG-22 **位置型** lint 的保守结果：它看到 `Str` 视图流入容器存储位置，
无法看到 `Map<String,V>.put` 的 generic 方法体内部会深拷贝。它不是内存
错误，也不该据此改写成 `String` 键（会多一次分配/别名）。

处置：

- **不调整告警**（不降低借用逃逸检查）；
- 文档给出唯一推荐写法：`Map<String,V>` 的键传 `Str`（`.as_str()` /
  切片 / `Str` 形参），owner 活过调用即可；
- [memory-guide](memory-guide.md) §5.3 与
  [package-guide](package-guide.md) §7 已写明该契约与告警口径；
- 若将来要消除告警，只能给 lint 增加 `Map<String,V>.put` 的深拷贝白名单，
  属 v1.4.x 告警策略，按“正负例覆盖 owner 生命周期”另立条目。

验收：文档已固定唯一推荐写法；未改代码、未改测试、未降低检查。

## 处置（2026-12-09，v1.4.1）

- 文档/只读验证已随 v1.4.1 交付：`2cf21afa2`（v1.4.1 后续项文档化）、`cf03cdcad`（guide 文档化）。
- 未改代码；契约/告警口径见 memory-guide / package-guide。
