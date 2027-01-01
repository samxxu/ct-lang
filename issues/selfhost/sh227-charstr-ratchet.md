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

## 处置（DEV，2026-12-24）

本次落地 **A1（棘轮门禁）+ A4（check.sh 与 CI 口径）+ A5（文档面）**；A2（白名单唯一性）与
A3（各 D 域归零）属迁移终态，由棘轮基线只降不升逐域推进（不宣称完成）。

**门禁（A1/A4）**

- 新脚本 `tools/gates/charstr_ratchet_check.py`：Mode 3——先剥注释/字符串/字符字面量，再数
  `\bchar\s*\*`；扫描 `selfhost/ct-ast/**/*.ct` + `lib/core/**/*.ct`。
- 白名单唯一：`lib/core/CharStr.m.ct`（承载 `map trait CharStr for type char *` 绑定声明；
  报告单列、不计入棘轮）；其余全部入基线。
- 基线 `tools/gates/charstr-ratchet-baseline.tsv`：139 个非白名单单元、char `*`=**6862**；
  加白名单 `lib/core/CharStr.m.ct`（24）共 140 units / 6886（`--write-baseline` 生成）。
  只降不升：任一文件高于 pin、或新单元带 `char *` 即红（拦在 `check()`）；
  `--write-baseline` 沿用 SH-194 语义——拒绝抬高既有 pin 行，允许新单元 onboarding 建行
  （新债仍由 `check()` 拦）；`--selftest` 注入负例（注释/字面量不计数；抬高红；新单元红；
  白名单豁免；写基线拒抬高）。
- 接线：`tools/check.sh charstr-ratchet`（与 `libc-ratchet` 同族，不新增门禁号）；
  `selfhost/check-all.sh` 新增 13h 块（不入 `run_gate` 计数，保持 11）；
  `test/gates/sh227_charstr_ratchet_wiring.sh`（删接线必红）加入 wiring negatives 循环。
- A4：`check.sh` 入口唯一；CI 的 ubuntu-gcc / macos-clang 都跑 `check-all`，口径一致。

**文档（A5）**

- `docs/language-spec.md` §4.78：三类型分工表（SH-225 C7 已落）之后新增
  「`char *` 禁用口径（SH-227，D-66）」段（禁用口径 + 唯一合法落点 + 棘轮）；`docs/language-spec.en.md` 镜像同步。
- `README.md` / `README.en.md`：新增「字符串写法（最佳实践，SH-225 / SH-227）」段——
  三类型分工、`as_`/`to_` 约定、参数位隐式转换、`char *` 禁用与 C 边界直传 `CharStr`。

验证：

```console
$ bash tools/check.sh charstr-ratchet
charstr-ratchet: OK (140 units, Mode 3; char *=6886, whitelist lib/core/CharStr.m.ct=24)
$ bash test/gates/sh227_charstr_ratchet_wiring.sh
sh227_charstr_ratchet_wiring: OK
$ python3 test/docs/check-docs.py
check-docs: OK (...)
```

- 红→绿：`test/gates/sh227_charstr_ratchet_wiring.sh`（baseline `51348c886` 5 failure →
  当前 OK）。
- 未宣称完成：A2（`char *` 拼写仅剩白名单）与 A3（SH-195 各 D 域归零）待迁移把基线收到 0。

**Checker（`checker-sh227`）结论**：A1/A4/A5 **满足**；**A2 不满足**（现状非白名单 122 单元 /
6862 处；A2 的 grep 断言是迁移终态，且当前白名单是整文件 `CharStr.m.ct` 豁免而非仅声明行）；
**A3 无法判定**（SH-195 仍 open，D 域未收口）。因此本卡**保持 open**——本次放行范围仅
A1/A4/A5 门禁与文档交付，A2/A3 由棘轮基线只降不升追踪，待 SH-195 各域收口后由 REV 复核。
（该轮同时已订正：基线计数口径 139/6862/24 vs 140/6886；`--write-baseline` 的 onboarding 语义；
check-all 13f 注释与 banner 文案补 SH-227。）


### 白名单口径同步（LANG-75，2026-12-31）

- 核心字符串映射拆为两条绑定声明（同一白名单单元 `lib/core/CharStr.m.ct`）：
  `map trait CharStr for type const char *`（只读宿主）与
  `map trait MutableCharStr for type char *`（`copy_from` / `move_from` / `fill`，`mut`）。
- `tools/gates/charstr_ratchet_check.py` 白名单注释、基线与 selftest 同步两条声明；
  基线重 pin：140 个非白名单单元、char *=6837（白名单单元 25 处，合计 141 单元 / 6837，
  只降不升校验无抬高）；`tools/check.sh charstr-ratchet` + wiring 负例全绿。

### charstr 棘轮回归收口（SH-227-FIX，2027-01-02）

- **回归红证**（引入者 LANG-76 `ed3a49c58`，基线与现基线相同 53/457）：
  ```console
  $ python3 tools/gates/charstr_ratchet_check.py <ed3a49c58 归档树>
  charstr-ratchet: selfhost/ct-ast/grammar/ExprInstantiate.type.ct: char * 60 > pinned 53 (only-down)
  charstr-ratchet: selfhost/ct-ast/symbols/Symbols.type.ct: char * 460 > pinned 457 (only-down)
  exit=1
  ```
  （原始输出 `.temp/sh227-fix/red.out`）
- **绿证**（HEAD，无源码改动、**不重 pin**）：LANG-79 `67d362467` 的同一文件声明合并已将
  两处计数收回 pin 内：`ExprInstantiate.type.ct` 60→52（≤53）、`Symbols.type.ct` 460→457（=457）。
  基线 `tools/gates/charstr-ratchet-baseline.tsv` 保持不动（`git diff` 为空）。
  ```console
  $ bash tools/check.sh ratchets
  charstr-ratchet: OK (141 units, Mode 3; char *=6833, whitelist lib/core/CharStr.m.ct=25)
  libc-ratchet: OK (132 units, Mode 3; ...)
  d2-tags: OK (B=7 C=11)
  dogfood-adt: OK (...)
  trait-name: OK (...)
  exit=0
  ```
  （原始输出 `.temp/sh227-fix/green-ratchets.out`）
- 说明：`ed3a49c58` 新增的 10 处 `char *` token 中 3 处已随 LANG-79 合并消除，余 7 处仍在
  只降不升基线 pin 内；本任务判据是两文件不越 pin 且不重 pin，已满足，故不引入新类型/新层，
  避免不必要地改变 seed 闭包。种子/编译源码未改，无需重签。
