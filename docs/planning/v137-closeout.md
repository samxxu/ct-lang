# v1.3.7 收口与阻塞清单（2026-12-07）

> `v1.4.0` 的 vararg 糖已取消（`v1-PH-4` revoked）。DEV 路径改为
> **v1.3.6 P0 → v1.3.7 后置 fix**，不再有 v1.4.0 空转。

## 1 真正阻塞

| # | 阻塞 | 处理 |
| --- | --- | --- |
| B1 | LANG-55 P0：导出 ADT 胶水链接性 | v1.3.6 修复并 tag |
| B2 | v1.3.6 发布 | P0 + PKG-28 绿后 tag |
| B3 | LANG-56 P1 / LANG-57 P2 / PKG-27 | v1.3.7 修，不阻塞 v1.3.6 |

## 2 不阻塞

- PKG-28：随 v1.3.6；
- REF-3 O0：并行；O1 在 v1.3.7 后；
- T22-H：HW-1 外部硬件；
- REQ-VARARG-SLICE-1：rejected，不再排期。

## 3 路线

```text
现在：LANG-55 P0 + PKG-28
        ↓
v1.3.6 tag
        ↓
v1.3.7：LANG-56 + LANG-57 + PKG-27
        ↓
REF-3 O1+
```
