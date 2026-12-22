# SH-201 · `Map` 32 位 int 乘法溢出 + `Map::from` realloc 失败静默截断（runtime）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core/Vec.h.ct`（Map 模板）、`lib/core/String.h.ct` |
| 严重度 | **P1**（**发给用户的 runtime**；溢出早于 SH-188 的 Vec::push 16–32 倍） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 d3f587164（红证）、af6acec75（修复 + goldens 重钉）；REV 复核窗签收挂账。
| 窗口 | **01-13～01-16（并入审计快赢包，正式）**（2026-12-16 撞车修正：原 01-22～23 独立小窗取消——修正 LANG-73 迁移旧窗与 1 月已批准窗的双重订占；与 SH-188 同族溢出，硬前置 SH-188 同包先清） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-03（110K 次随机操作 fuzz 无崩溃 + 静态审计；本地抽验属实） |

## 现象

- `Map` 各模板容量计算 `(size_t)(nc * (int)sizeof(ne[0]))` 先做 **32 位有符号乘法**
  再拓宽——`Vec.h.ct:330/373/472/522/577/670` + `String.h.ct:408/479`；
  32 字节 entry（如 `MapEntry<String,String>`）在 **2^26 项即溢出**，无 cap guard；
- `Map::from`（Vec.h.ct:473/671）`realloc` 返回 NULL 时**静默返回截断的部分 map**。

## 修复方向

- 乘法改 `(size_t)nc * sizeof(ne[0])`；倍增前 guard `cap > INT_MAX/2` 与
  `(size_t)nc > SIZE_MAX/sizeof(ne[0])`；
- `Map::from` 失败统一 `m.h == 0`（abort 与否的口径随 M2 [SH-155](sh155-oom-policy.md) 定稿）。

## 验收

- 大容量负例（≈2^26 entry）不触发有符号溢出（UBSan 下 0 UB）；
- `Map::from` 失败路径语义一致化并有夹具；runtime 回归全绿；独立 PATCH。

## 处置（DEV，2026-12-20）

- 修复：`lib/core/Vec.h.ct` 与 `lib/core/String.h.ct` 的全部 Map 增长路径改为 `(size_t)nc * sizeof(entry)`，不再先做 32 位 `nc * (int)sizeof`；并在倍增前加 `cap > 1073741823` 与 `(size_t)nc > (size_t)-1 / sizeof(entry)` guard。`put`/`at` 超限返回 0；`Map::from` 超限沿 SH-155 统一 abort，不静默截断。
- 红证：`test/ast/sh201_map_cap.sh`（`baseline: 9f0972ea0`；修复前窄化乘法与 guard 均缺）。
- 绿灯：结构探针通过；`check-seed` 两轮逐字节；p88 `emitted_after` 193348；更新受影响的 sh130/codegen goldens 与 P85 corpus manifest，并调整 p31 E31-29 的 from abort 计数为 4；`check-all` 16 硬门禁通过。
