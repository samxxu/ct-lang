# Ct ↔ JSON 缺口登记评估（2026-12-08）

| 项 | 值 |
| --- | --- |
| 对象 | `ct-json/docs/review/2026-12-08-ct-json-gap-register.md`；P-4 报告已另行评估 |
| 基线 | `ct v1.4.0` |
| 结论 | **P0 三项成立；P1 需按“Ct 编译器 / std 包 / JSON 侧”拆开，不能整表进 v1.4.1** |

> **2026-12-08 更正**：`String` / `CharStr` / `Map` 位于 `lib/core`，不是 STD 包；原 `std-gap-handoff` 已撤回。

## 1 P0

| gap | 处置 | 对应 |
| --- | --- | --- |
| G-01 返回局部容器漏 release | **接受，已立 issue** | SH-143 |
| G-02 指针/字段覆写漏旧值 release | **接受，已立 issue** | SH-144 |
| G-03 `use Drop` 直接 ADT 字段不级联 | **接受，已立 issue** | SH-145 |

这三项是当前 P-4 判据 2 的阻断项，必须先在 v1.4.1 修完。

## 2 P1 分类

| gap | 归属 | 处置 |
| --- | --- | --- |
| G-10 ADT 无公开 `.retain()`/`.release()` | Ct 语言/契约 | 已有 SH-146；P2 设计项，不阻塞 P-4 |
| G-11 `Str` 返回调用 `.to_string()` 非法 C | Ct codegen | 已有 SH-147；v1.4.1 修 |
| G-12 `CharStr`/UTF-8 只接受 NUL 结尾 `char *` | **Ct core（`lib/core`）** | 归 core API，不是 STD 包 |
| G-13 无 growable `String` builder | **Ct core（`lib/core/String.h.ct`）** | 归 core String API，不是 STD 包 |
| G-14 `Map<String,V>` 局部键误报告警 | Ct 告警 | 已有 SH-148；P3，不阻塞 P-4 |
| G-15 `Vec.get`/`Map.get`/`entry` 借用契约 | 文档/包契约 | 补 package-guide 正负例，不改编译器 |
| G-20 `Map` O(K²) | **Ct core（`lib/core/Vec.h.ct`）** | 归 core Map 性能，不是 STD 包 |
| G-21 `parse_real` 非 JSON 文法 | **JSON 侧** | JSON 侧 token 化/有限值校验 |
| G-22 `ct get` 真实消费链未复测 | Ct 验证 | 另立 P2 验证项；不阻塞 v1.4.1 |

## 3 已修项

F-01…F-06（JSON-20/21/22、B1、Map.entry、Option/Vec 级联）接受为 **FIXED**；
不在 Ct 侧重新开卡，若旧台账仍挂着则改为“已修，待包侧复跑”。

## 4 排期建议

- **v1.4.1**：只做 SH-143/144/145/147；G-14 可顺带，但不阻塞；
- **P-4 复跑**：v1.4.1 后由 JSON 组执行；
- **G-12/G-13/G-20**：归 Ct core backlog，不转 STD；
- **G-15**：包文档/契约，补正负例；
- **G-22**：v1.4.1 后做一次真实 `ct get` 验证，失败再立 Ct issue。

## 5 不做什么

- 不把 core String/CharStr/Map 缺口误归 STD；
- 不把 JSON 文法校验塞进 Ct；
- 不为 G-10 直接加 `.retain()` 表面方法；
- 不把 G-12/G-13/G-20 列为 v1.4.1 阻塞。
