---
id: SH-148
title: "Map<String,V>.put(local_string.as_str()) 的借用告警口径（P-4 R6）"
status: open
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
