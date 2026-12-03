# SH-132 · 发射器清理：defer 死代码、重复调用/原型/include、空白与 `const self`

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（backend/emit、backend/mem、frontend/lower） |
| 定性 | 生成 C 的冗余与风格；CQ-4 非 double free |
| 严重度 | **Medium（P2）；P3 项随本卡收口** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-3/4/7/8/9/10/11/12；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批） |
| 负责人 | DEV（emit/lower）；REV（逐样本审计） |
| 依据 | `42_defer` 在 `return` 后重复 flush/close；`53_match_adt` 连写两行 `String_release`；同一原型多次声明；`<stdlib.h>` ×4；`.age = age  ,`；`_self = (struct X *)self` 65 处 |
| 关联 | [SH-130](sh130-single-file-emit-layout.md)、[SH-131](sh131-codegen-portability-symbols.md)、[TEST-30](../testing/test30-codegen-quality-gates.md)、[SH-111](sh111-lowering-invariants.md)、[LANG-47](../lang/lang-47-str-const-ptr-abi.md)（CQ-11 另立，不在本卡） |

## 1 范围

1. **CQ-3**：`return` 之后不再发第二组 defer 清理，消除不可达块。
2. **CQ-4**：显式 `release()` 后抑制同作用域的自动 release 调用；`String.release` 幂等，本项是清理，不是修 double free。
3. **CQ-7/CQ-8**：每 TU 去重原型声明与 `#include`。
4. **CQ-9/CQ-10**：shim 原文的 attribute 空格归一为 `__attribute__((unused))`；聚合初始化统一 `, ` 与 `.f = v`；`$` 标识符按样例清单确认后改 `_`。
5. **CQ-12**：只读 `self` 加 `const`；去掉 `(struct X *)self` 自转换；内部保留名由 `__ct_*` 收敛为单下划线前缀（需与 SH-131 符号清单同批）。
6. P3：最长行、头文件 guard 前缀、恒等宏、冗余前置声明、`String_retain(&(name))` 括号。

> CQ-11（`Str.ptr` 改 `const char *`）是 ABI/源码契约变更，已按所有者拍板另立 [LANG-47](../lang/lang-47-str-const-ptr-abi.md)，**不在本卡**。

## 2 处置

- 按 [TEST-30](../testing/test30-codegen-quality-gates.md) G4 的计数逐项下降；每项单独提交，避免“大扫除”式 diff。
- CQ-3/CQ-4 改动要求先加对拍：同输入运行输出一致，且 `-fsanitize=address` 下无新增报错。
- CQ-11 已另立 [LANG-47](../lang/lang-47-str-const-ptr-abi.md)（同批 v1.2.6，排在本卡之后），本卡不碰 `Str` 结构。

## 3 验收判据

- G4 计数：重复 include 0、重复原型 0、`__ct_sret` 0、列 0 裸块 0、`$` 标识符 0。
- `42_defer` 的 `return` 后无清理块；`53_match_adt` 同一对象 `release` 只出现一次。
- 运行输出与改动前一致；`check-all` 绿。

## 4 风险与依赖

- defer 去重与 SH-111 的清理边不变量同源，改动必须回看该卡的不变量清单。
- 内部保留名收敛与 SH-131 的 `static`/`ct_` 前缀同改 emit，需排在其后或同批。

## 5 处置（DEV，2026-12-03）

`baseline: 04941585`（v1.2.6 工作树，v1.2.5）。每项先红后绿，红证由
`git archive <baseline> | tar -x` 后构建的 ct-ast 复跑，green 用本提交的
ct-ast。逐项提交：

| 项 | 红提交 | 绿提交 | 验收 |
| --- | --- | --- | --- |
| CQ-3 | `c0e33e428` | `28a796926` | 42_defer 的 defer 各跑一次，return 后无清理块 |
| CQ-4 | `b0b7ff3af` | `d56cc3897` | 53_match_adt 的 `body` 只有一次 release |
| CQ-7/8 | `27ced2e96` | `4666aec8c` | 15 语料重复 include 0、重复原型 0 |
| CQ-9/10 | `d2d72ec2e` | `aa746f944` | token 化 attribute 0、双空格 0、`$` 0 |
| CQ-12 | `4c2558aef` | `cc0275615` | `__ct_*` 0、`(struct X *)self` 0 |
| P3 | `2794aa4c2` | `93d56d476` | 恒等宏 0、`_retain(&(...))` 0、最长行 163、guard 全 `CT_` |
| 收口 seam | 见检查输出 | `7a726c207` | break 清理边、AST/LIR 逐字节一致 |
| 派生物 | — | `b4bb8b238` | seed / goldens / baseline / 测试期望 |
| ASan 容量 | `check-sanitizers` | `11e8346b0` | raw 重写缓冲按最坏 4 倍估算 |

> 2026-12-04 收口：上表原引的其它 sha（`c520939b` / `6c35b51f` / … / `98111192`）
> 是合入前 `issue/sh132` 链的提交，tree 与本分支实际提交相同但不是 HEAD 祖先；
> 已按实际链改为上表值（与 [REV 报告](../../docs/reviews/2026-12-04-v126-fix-rev.md)
> §7.1 对同类问题的处置一致）。

新增门禁 `test/ast/sh132_cleanup.sh`（14 条，`check-codegen-quality.sh`
不调用，作为本卡逐项验收脚本）：

```console
$ sh test/ast/sh132_cleanup.sh <ct-ast>
sh132-cleanup: 14 passed, 0 failed
```

### 5.1 证据

- CQ-3：`42_defer` 的 `ct_load` 现在为 `flush` / `close` 各一次且都在
  `return` 前；运行输出与 `prog.expected.out` 逐字节一致。
- CQ-4：`53_match_adt` 的 `ct_String_release(&body);` 只出现一次；运行
  输出 `hi` 不变。`String.release` 幂等，本项仍是清理不是 double free。
- CQ-7/8：编译模式按 TU 保序去重 `#include`；生命周期原型先由
  STRPROTO 登记，实例元素前向声明与 inherent 方法原型不重复。
- CQ-9/10：`__attribute__((unused))` / `aligned(32)` 归一；聚合初始化
  `.f = v`、`, `；AST 与 LIR 两路都按 trim 区间输出。
- CQ-12：生成内部名统一 `_ct_*`，`struct X *_self = self;`，无自转换。
  `__ct_` 仍只作为源语言保留前缀出现在诊断文本（诊断未改）。
- P3：`header_guard` 加 `CT_`；删除 `ct_str_append_lit`；`retain` 取
  `&place`；ADT 断言 typedef 折行，最长行 295 → 163。
- ASan：42_defer / 53_match_adt 用 `-fsanitize=address,undefined` 构建
  运行，无报错、无新增 leak（`detect_leaks=0`，保持既有口径）。全量
  `check-sanitizers.sh` 发现 `lw_rewrite_raw` / `lw_rewrite_struct_init`
  的缓冲估算偏小（170/171/175/176 四个夹具），已按最坏情况放大容量，
  复跑 709 checks 无 sanitizer 报告。
- 语义/ABI：15 语料 `-std=c11` 编译 0 warning；`--ir=on/off` 逐字节
  一致；`nm` 全局 `T` 仍为 main + `ct_*`。

### 5.2 门禁（本卡最终状态）

| 门禁 | 结果 |
| --- | --- |
| `check-all.sh` 9 道硬门禁 | 见收口报告 |
| `check-ast.sh` | 1834 passed, 0 failed, 6 skipped |
| `check-warnings.sh` | 710 ok, 0 failed |
| `check-semantics.sh` | 24 assertions OK |
| `check-goldens-ast.sh` | 25/25 + emit 4/4 |
| `check-codegen-quality.sh`（hard） | OK（G1-T1 0、G1-T2 ≤ baseline、G2 56、G3、G4、SH-131 19/19） |
| `check-seed.sh` | OK（两轮 fixpoint + hand-edit 负例） |
| `check-sanitizers.sh` | OK（709 checks，no sanitizer report） |
| `tools/check.sh g0/g1/g4/g6/g8/g9` | 全绿 |
| 版本 | 仍 `1.2.5`（本卡只清理生成物，不 bump） |

### 5.3 未做与边界

- **CQ-12 的 `const self` 未落地**：只读接收者需要跨 vtable/ABI 的只读
  分析，给 `_self` 加 `const` 会让现存 `retain/release/len` 调用丢限定
  符（`-Wdiscarded-qualifiers`）。本卡交付去自转换与 `_ct_*` 收敛；`const
  self` 是否另立卡由 REQ 定。
- `lib/core` 源级 `__ct_elem_*` / `__ct_Box_*` 标记暂保留（冻结 seed 的
  自举兼容层），它们不出现在生成 C；生成物侧的 `__ct_*` 为 0。
- 未改 `Str` 结构 / CQ-11（LANG-47 另卡），未改诊断文本与 ABI。


## 6 REV 复核与收口（2026-12-04）

| 项 | 值 |
| --- | --- |
| 状态 | **verified** |
| 复核证据 | [2026-12-04-v126-fix-rev.md](../../docs/reviews/2026-12-04-v126-fix-rev.md) §5 的全量门禁（`check-all: OK (9 hard gates green)`、`check-ast 1835 passed`、`check-warnings 710 ok`、`check-seed` 两轮、`check-sanitizers: OK (709 checks)`、`check-codegen-quality: OK`）在本卡改动落地后的树上全绿；REV 报告未单列本卡逐项复核。 |
| 本卡脚本 | `test/ast/sh132_cleanup.sh` 不在 `check-all` / `check-codegen-quality` 的调用链内，由 EDITOR 在收口树（seed 编译的 1.2.6 ct-ast）独立复跑：`sh132-cleanup: 14 passed, 0 failed`（原始输出见本节末）。这是收口复跑，不冒充独立 REV 逐项复核。 |
| 交付版本 | `v1.2.6`（`CTC_VERSION` 1.2.6） |
| **`const self` 边界（必须保留）** | CQ-12 的只读 `self` 加 `const` **未落地**：跨 vtable/ABI 的只读分析未做，强加会让现存 `retain`/`release`/`len` 调用丢限定符（`-Wdiscarded-qualifiers`）。本卡交付的是去 `(struct X *)self` 自转换与内部名收敛 `_ct_*`；`const self` 是否另立卡由 REQ 定，**不得声称 CQ-12 全部完成**。 |
| 其它边界 | CQ-4 是“显式 release 后抑制自动 release”的清理，不是修 double free（`String.release` 幂等）；`lib/core` 源级 `__ct_elem_*` / `__ct_Box_*` 标记仍保留（冻结 seed 自举兼容层，不出现在生成 C）；容量表未动态化。 |
| 容量边界 | 直接成环分析仍只覆盖 256 行 / 每 struct 64 条出边，超出由 W-MEM-007 报告“未分析”；`lw_rewrite_raw` / `lw_rewrite_struct_init` 缓冲按最坏前缀（4 倍）保守放大，不是动态容量。 |

```console
$ sh test/ast/sh132_cleanup.sh .temp/v126/ct-final
sh132-cleanup: 14 passed, 0 failed
```
