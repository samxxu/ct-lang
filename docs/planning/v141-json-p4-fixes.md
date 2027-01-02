# v1.4.1 · JSON P-4 Ct 侧修复合集

| 项 | 值 |
| --- | --- |
| 版本 | `1.4.1`（PATCH） |
| 状态 | **已排期（2026-12-08 ～ 12-20）** |
| 性质 | 所有权/释放路径修复；不改语言语法、不改 C ABI |
| 来源 | `ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md` · [D-056](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-056.md) |
| 目标 | 让 B（递归 ADT）在 P-4 同一组探针下零泄漏，再允许 JSON parse/emit |
| 非目标 | 不实现 JSON；不改 JSON API；不修 R4/R6 设计项 |

> 前置插队：CORE-STR（`Str` 工厂）2026-12-09；v1.4.1 从 12-10 起。

## 1 范围

| 任务 | Issue | 内容 |
| --- | --- | --- |
| R1 | [SH-143](../../issues/selfhost/sh143-return-local-container-move.md) | `return JArr(v)` 按 D-056 move，不 retain 局部容器 |
| R2 | [SH-144](../../issues/selfhost/sh144-pointer-field-overwrite-release.md) | `*p` / 字段覆写释放旧 owning 值；零值/自赋值安全 |
| R3 | [SH-145](../../issues/selfhost/sh145-use-drop-adt-field-cascade.md) | `use Drop` 宿主的 ADT 字段级联 release |
| R5 | [SH-147](../../issues/selfhost/sh147-str-rvalue-method-receiver.md) | `Str` 返回调用直接 `.to_string()` 的 codegen（独立） |

R4（ADT retain 表面）和 R6（Map 键告警）不阻塞 P-4，留 v1.4.x 设计项。

## 2 顺序与排期

| 日期 | 任务 | 验收 |
| --- | --- | --- |
| 12-10 ～ 12-12 | R1（D-056） | `arr_direct` 0 泄漏；cascade 17/17 |
| 12-13 ～ 12-16 | R2 | `set_pointer` / `set_field` 0 泄漏；整值赋值不回退 |
| 12-17 ～ 12-19 | R3 | `delete t` 0 泄漏；字段形状全绿 |
| 12-20 ～ 12-21 | R5 | 最小 repro 编译通过 |
| 12-22 ～ 12-24 | **JSON 组复跑 P-4** | B 整树 0 泄漏、ASan/UBSan 干净；外部执行 |
| 12-22 ～ 12-23 | **G-22 / SH-149** | `ct get` 真实消费链只读验证；不阻塞 P-4 |
| 12-24 | **SH-146 / SH-148 / G-15** | R4 设计、R6 告警口径、借用契约文档；不写代码 |

> R1 的语义已由 [D-056](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-056.md) 冻结为 **move**，不再讨论 copy。

## 3 闸门

- R1–R3 全绿后，JSON 组用同一组 P-4 探针复跑；
- B 整树零泄漏前，**不进入 JSON parse/emit**；
- 若仍不绿，只修 Ct 缺口，不用 JSON 侧 workaround 冒充通过；
- A（arena）只作为“立即零泄漏交付”的退路，且必须重开 D-007。

## 4 与单写者队列的关系

v1.4.1 优先于 REF-4 R4-4：

```text
12-10 ～ 12-21  v1.4.1（SH-143 → 144 → 145，SH-147 收尾）
12-22 ～ 12-24  JSON P-4 复跑（外部）
12-22 ～ 12-31  REF-4 R4-4（顺延）
```

R4/R6 文档设计可并行，不改源码。

## 5 完成判据

- SH-143/144/145/147 各有红/绿证据；
- P-4 B 整树 `leaks` 为 0，ASan/UBSan 干净；
- `p_lang27_cascade` 17/17；
- `check-all` / seed 两轮 / goldens 绿；
- tag `v1.4.1`，JSON 组确认可进入 parse/emit。

## 6 Ct 侧交付（DEV，2026-12-09）

本工作树按用户指示**不 bump 版本**（`CTC_VERSION` 仍 `1.4.0`）、不打
tag、不 push；下面是 R1/R2/R3/R5 的红/绿与门禁证据。发布动作（版本、
tag、CHANGELOG）留给 REV/REQ。

### 6.1 提交与红/绿

| 任务 | Issue | 红提交（baseline） | 实现提交 | 关键证据 |
| --- | --- | --- | --- | --- |
| R1 | SH-143 | `dd1568c93`（`7393010c4`） | `1ba688cc6` | `arr_direct` 0 leaks / 0 live；`arr_staged` 0；LANG-27 cascade 17/17 |
| R2 | SH-144 | `e55c2e652`（`1ba688cc6`） | `e337b9253` | `set_pointer` / `set_field` 0 leaks；零值/自赋值安全；整值 rebind 不回退 |
| R3 | SH-145 | `de423e2f0`（`55fa860a2`） | `cba76f368`（+ `a56aa7de7` 补 Result 覆盖） | `delete t` 0 leaks；ADT / Option / Result / Vec 形状；显式 impl 与无 `use Drop` 负例 |
| R5 | SH-147 | `18bd23019`（`e337b9253`） | `55fa860a2` | `Str`/`String`/`U16Str`/`U16String` 四种返回编译；生成 C 无 `&<call>`；0 leaks |

红证原始输出在各 Issue 的「红证」段；实现提交信息里也贴了绿证命令与
结果。R1 的规范补记（`2e40341b5`）是纯文档提交，落在 R2 的 test 与
impl 之间（R2 的 red 基线仍是 `1ba688cc6`，未变）。

### 6.2 P-4（本仓能做的部分）

- 用外部 P-4 的同一组 Ct 原语自建探针并全部通过：
  `arr_direct` / `arr_staged` 0 泄漏、`set_pointer` / `set_field` 0 泄漏、
  `delete tree` 0 泄漏、`val_of().to_string()` 编译且 0 泄漏、
  `p_lang27_cascade` 17/17。
- **B 整树 0 泄漏**仍需 JSON 包在 `ct-json` 仓复跑：Ct 仓不实现 JSON、
  不读取别的仓（DB-1/DB-3），本交付只保证 Ct 侧原语与释放路径。
- ASan/UBSan：`check-sanitizers.sh` 716 checks 通过；各探针自带
  leaks(1) / LeakSanitizer 分支。

### 6.3 门禁（最终树）

```text
check-all: OK (10 hard gates green)
  gate 1  L0 suite            168 passed, 0 failed
  gate 7  package manager     pkg17/18/25/26/28/29/30/31/32/33 OK
  gate 8  AST compiler        1868 passed, 0 failed, 7 skipped（含 test/ir 17 checks）
  gate 9  generated C         752 ok, 0 failed
  gate 10 semantic entry      OK (24 assertions)
  gate 11 docs                OK
  gate 12 goldens             33/33 + emit 4/4 + archive OK
  gate 13 frozen seed         OK（两轮 byte-identical）
  gate 14 security            10 PASS, 0 EXPECTED-FAIL
  gate 15 --lib contract      OK（summary 20 pass, 0 regression）
check-sanitizers: OK (716 checks, no sanitizer report)
治理：g0 / g1 / g4 / g6 / g8 OK；版本 1.4.0 未变。
```

### 6.4 未做 / 外部

- JSON 组的 P-4 B 整树复跑、`ct get <json-pkg>` 真实 JSON 消费链：
  本仓只能验证同形状的本地第三方包链（`pkg17` 的 `ct get --index`
  → `ct build` rc=0、输出 `hello 42`，见 SH-149 处置）。
- R4（SH-146）、R6（SH-148）、G-15：按本轮要求只做文档/只读验证，
  结论落在各 Issue 处置段与 `memory-guide` / `package-guide` /
  `idioms`，未改代码。
- 发现的既有缺口（不在 v1.4.1 范围，待 REQ 决定是否立案）：
  `Result<T,E>::ok/err` 的 generic by-value 形参缺入口 retain / 出口
  release，`Result<J,J>::ok(...)` 在基线 `7393010c4` 与当前树都各漏
  一份引用（`test/ast/328` 因此用直接字段构造覆盖字段级联）。
