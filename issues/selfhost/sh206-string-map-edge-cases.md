# SH-206 · `String` / `Map<String,V>` 边界缺陷（live 计数不对称 / 空指针键 / needle 守卫缺失）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core/String.h.ct` |
| 严重度 | P2（runtime 边界缺陷） |
| 状态 | open |
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-10（lib/core 静态审计） |

## 现象

1. `Map<String,V>::at`（String.h.ct:493）拷贝 `k.ptr[j]` 未查 `k.ptr != 0`
   （对照 :470 查找循环有检查）；
2. `Map<String,V>` 直接分配/释放 `ct_str_hdr` 绕过 `ct_str_live_add`
   （:487/541/567/598）——键被提取并 `String::release()` 后 `ct_str_live_count()` 可能下溢；
3. `String::byte_index_of_from`（:631-642）缺 `needle.len < 0` 与
   `needle.ptr == NULL` 守卫（对照 `Str.shim.h:191-193` 有）。

## 修复方向

- `at` 加 `k.len > 0 && k.ptr == 0` 守卫；live 计数对称 `+1/-1`；补 needle 守卫。

## 验收

- 负例：空键提取 → release → `ct_str_live_count()` 不下溢；
- runtime 回归全绿；独立 PATCH。
