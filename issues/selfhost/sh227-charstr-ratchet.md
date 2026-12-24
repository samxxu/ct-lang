---
id: SH-227
title: "char * 棘轮门禁：Ct 源码面归零，CharStr/Str/String 唯一拼写"
status: open
area: selfhost
severity: P2
opened: 2026-12-22
confirmed-by: USER（2026-12-22 指令"按你的意见落库"）
---

# SH-227 · `char *` 棘轮门禁（狗粮化配套）

## 目标（USER 2026-12-22 裁定）

**Ct 源码面 `char *` 归零**：全库（selfhost + lib/core 的 `.ct` 面）签名、字段、
局部变量一律 **`Str` 优先 → `CharStr` → `String`**。指针概念与观感从 Ct 语言层消除，
只存在于生成 C 与 map trait 内部 shim 中。

## 关键裁定：C 边界出口也写 CharStr

`CharStr` 与 `char *` 同一表示（map trait 视角）。libc/C API 调用点（`fopen`/`printf`…）
在 Ct 源码里**直接传 CharStr**——降层等价、零成本，C ABI 义务只落在生成 C 侧。
「C 边界保留 char*」指的是**生成物**，不是 Ct 源码拼写。

## 棘轮口径

- **白名单（全库唯一）**：`map CharStr for char *` 绑定声明——`char *` 拼写的唯一合法落点
- **基线**：census 实测 pin（selfhost `char *` ≈ 5,700 处、lib/core `.ct` 面 201 处；
  sh/gate 先红后绿：注入负例红、基线全绿）
- **只降不升**：任何新增 `char *` 拼写即红；白名单外归零路径逐域蚕食（随 SH-195 D 域）
- 棘轮实现挂 `tools/check.sh` g 门禁族 + CI（与 g1 census 同构）

## 技术就绪

SH-225（`v1.9.0` 已发版）转换成员全通：`CharStr::as_str` / `to_string` /
参数位隐式转换——迁移无外部依赖。

## 迁移策略

- **拼写层先行**：`char *` → `CharStr` 机械改名（语义不变，观感归零）随批清
- **语义层跟进**：`CharStr` → `Str` 优先（需补 len 来源，逐域做，SH-195 D 域验收挂钩）
  ——这才是一等公民原则的实质落实
- 量级：selfhost `char *` ≈ 5,700 处，多批次；不设死线，棘轮保证单调

## 验收

- A1：棘轮门禁上线——基线 pin + 注入负例红 + 全量绿
- A2：白名单唯一性——`char *` 拼写仅存于 `map CharStr for char *` 声明（grep 断言）
- A3：SH-195 各 D 域收口时域内 `char *` 归零（随批核对）
- A4：`check.sh` 与 CI 的 g 门禁口径一致（g1 census 教训，D-63）
- **A5（USER 2026-12-22 补充）：文档面——字符串应对指南**。language-spec（字符串章节）
  与 README 各落一节**最佳实践**，内容：①三类型分工表（`Str` 一等公民/接口传递、
  `String` 拥有存储、`CharStr` C 互操作出口）；②**`char *` 禁用口径**——Ct 源码面
  不出现指针拼写，C 边界出口直接传 `CharStr`（含示例）；③转换通道用法
  （`as_`/`to_` 约定 + 参数位隐式转换）；④与 SH-225 C7 锚点合并交付（一处章节
  服务两卡，不重复落文档）

## 关联

[SH-195](sh195-dogfooding-d2d3d4-remainder.md)（D 域推进主体）·
[SH-225](sh225-string-conversion-symmetry.md)（转换通道，已发版）·
[SH-194](sh194-libc-ratchet-gate.md)（棘轮体系先例）· [LANG-74](../lang/lang-74-methods-impl-split.md)
（`methods` 分层——CharStr 成员归宿配套）

## 红证（DEV，2026-12-24）

门禁未落地时新增接线负例 `test/gates/sh227_charstr_ratchet_wiring.sh`（与 SH-194 同形：
check.sh 入口存在、check-all 有 13h 编号 banner、不 `|| true`、run_gate 保持 11、删掉接线
后的副本必须判红、脚本自测通过）。

`baseline: 51348c886`：

```console
$ bash test/gates/sh227_charstr_ratchet_wiring.sh
FAIL sh227w: check-all.sh does not invoke 'tools/check.sh charstr-ratchet' (the gate runs nowhere)
FAIL sh227w: the ratchet has no numbered 13h banner in check-all.sh
FAIL sh227w: tools/check.sh has no charstr_ratchet function
FAIL sh227w: tools/gates/charstr_ratchet_check.py is missing or its self-test fails
sh227_charstr_ratchet_wiring: 5 failure(s)
exit=1
```
