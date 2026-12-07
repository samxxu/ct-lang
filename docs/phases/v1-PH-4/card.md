---
phase-id: v1-PH-4
version-minor: 4
---

# v1-PH-4 — 已撤销（原：静态方法调用点的 slice 变参糖）

> **状态：revoked（2026-12-07 所有者取消）。** 不实现 `min(a,b,c) → T[]` 调用点糖，不发布 `v1.4.0`。
> **原因**：多参数糖的实现/语义成本高于收益；`min` 只保留两个参数，数组操作显式传入 `T[]`。
> **替代**：
> - `Comparison<T>::min(T a, T b)`；
> - `Comparison<T>::min_all(T[] all)` 或调用方显式循环；
> - 不实现 `T ...` typed pack，也不复用 C `...`。
> **版本**：`1.4.0` 不发布、暂不占用；未来若有新 feature，重新开卡并按编号规则裁定，不复用本卡。
> **历史**：本卡原“生成 C 清理批”已于 2026-12-04 并入 `v1-PH-3` 第二阶段（v1.3.1）；后短暂开卡为 vararg 糖，2026-12-07 取消。

## 0 卡片字段（撤销记录）

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-4`（revoked；不再施工） |
| 原目标 | `Comparison<int>::min(a,b,c)` → 同类型栈数组后调用 `T[]` 方法 |
| 现状 | **不实现**；`REQ-VARARG-SLICE-1` 已 `rejected` |
| 版本 | `v1.4.0` 不发布、暂不占用 |
| 代码 | 未开工；无实现提交 |
| 回退 | 无需回退；仅取消计划 |

## 1 保留的 API 口径

```ct
impl<T> Comparison<T> {
    static T min(T a, T b);
    static T min_all(T[] all);
}
```

- `min` 只接受两个参数；
- 数组走 `min_all(T[] all)`，由调用方显式构造数组/slice；
- 不提供 `min(a,b,c)` 语法糖；
- 不提供 `T ...` 或 C `...`。

## 2 不做什么

- 不做调用点数组构造；
- 不做 typed pack；
- 不改 C ABI/诊断/用户语法；
- 不创建 `v1.4.0` tag/release。

## 3 收尾

- 需求池：`REQ-VARARG-SLICE-1` → `rejected`；
- phase 账本：`v1-PH-4` → `revoked`；
- roadmap：本行改为“已撤销”；
- 不再阻塞 `v1.3.6` / `v1.3.7`。
