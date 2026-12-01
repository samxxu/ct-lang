# 生成 C 质量评审 · 主张方评估（2026-12-02）

| 项 | 值 |
| --- | --- |
| 评审报告 | [2026-12-02-generated-c-quality-review.md](2026-12-02-generated-c-quality-review.md)（`a5c249c9`；评审基线 `db7190a0`） |
| 评估方 | 主张方（REQ 视角；只做裁定与排期，不改评审报告） |
| 复现 | macOS + Apple clang；`/tmp/cqual/bin/ct`；`CT_CORE_DIR=lib/core` |
| 结论 | **硬证据项全部认可**；**判断项（1–5 评分、前奏 ≤20%、行宽 ≤0.5%）不直接进硬门禁**；4 道自动门禁中 3 道认可、1 道裁剪 |

> 评审报告把结论分成“硬证据”和“判断项”。本评估同样分开：硬证据按可复现事实裁定；
> 评分与阈值按“是否可稳定判定”裁定，不把观感写成门禁。

---

## 1 复现结果

| 报告项 | 复现命令 / 位置 | 实测 | 判定 |
| --- | --- | --- | --- |
| CQ-1 单文件前奏 | `ct --emit-c examples/01_greeter/greeter.ct` | **1,381 行**，`int main` 在 **1,371**；用户代码约 3% | 认可 |
| CQ-2 sret 裸块 | 同上 | `__ct_sret` **18** 处；`struct String __ct_sretN = r; return ...` | 认可 |
| CQ-3 defer 死代码 | `--emit-c examples/42_defer/defer.ct` | `return` 后又出现 flush/close 两组块，不可达 | 认可 |
| CQ-4 连写 release | `--emit-c examples/53_match_adt/*.ct` | 1354/1355 两行 `String_release(&body);` | **部分认可**：`String.release` 置 `ptr=0`，第二次是 no-op，不是 double free |
| CQ-5 GNU 语句表达式 | `--emit-c examples/46_result_try/*.ct` | `long v = ({ ... });` 1 处 | 认可（`-pedantic-errors` 会失败） |
| CQ-6 全局符号 | 默认 `ct build` + `nm -g --defined-only` | **57 个 `T`** | 认可 |
| CQ-7 原型重复 | `01_greeter.c` | 同一原型多次声明 | 认可 |
| CQ-8 include 重复 | `01_greeter.c` | `<stdlib.h>` ×4、`<string.h>` ×3 | 认可 |
| CQ-9 `$` / attribute 空格 | `01_greeter.c` | `__attribute__ ( ( unused ) )` 45 处；本样例无 `$` 标识符 | **部分认可**（`$` 需逐样本确认） |
| CQ-10 空白 | `01_greeter.c:1364` | `.age = age  ,` | 认可 |
| CQ-11 `cast-qual` | `40_str_ownership`（需 `--c-boundary=allow`） | 本机 `-Wcast-qual` **0 条**，未复现 13 条；但 `Str.ptr` 可写根因成立 | **认可根因（A 已拍板）**：改 `const char *`，另立 LANG-47 |
| CQ-12 `self` / `__ct_*` | `40.c` | `_self = (struct X *)self` **65** 处 | 认可 |
| CQ-13 单文件无 `#line` | `01_greeter.c` | `#line` **0** 处（默认 build 有） | 认可 |
| CQ-15 绝对路径 banner | 本机生成物 | 未出现 `/Users/...` 或 `CT_CORE_DIR` | **部分认可**：确定性门禁值得做，当前未复现 |

## 2 逐条裁定

| ID | 裁定 | 理由 | 处置 |
| --- | --- | --- | --- |
| CQ-1 | **认可（P1）** | 单文件模式用户代码被 1,350 行运行时埋到 99% 处，可复现 | [SH-130](../../issues/selfhost/sh130-single-file-emit-layout.md)；v1.2.13 |
| CQ-2 | **认可（P2，非 P1）** | 脚手架泄漏属实，但生成 C 可编译、语义正确；是观感/维护性问题 | [SH-131](../../issues/selfhost/sh131-codegen-portability-symbols.md) |
| CQ-3 | **认可（P2，非 P1）** | 不可达代码属实；无行为影响，属死代码与体积问题 | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) |
| CQ-4 | **部分认可（P2）** | 连写两行属实；`release()` 幂等（`ptr=0` 后直接返回），**不是 double free** | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md)，按“重复调用抑制”清理 |
| CQ-5 | **认可（P1）** | GNU 语句表达式破坏 `-pedantic` 可移植性，属硬缺陷 | [SH-131](../../issues/selfhost/sh131-codegen-portability-symbols.md) |
| CQ-6 | **认可（P1）** | 57 个全局 `T` 会污染宿主命名空间、妨碍同链；`-Wmissing-prototypes` 抓不到 | [SH-131](../../issues/selfhost/sh131-codegen-portability-symbols.md) |
| CQ-7 | 认可（P3） | 重复原型属实，无行为影响 | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) |
| CQ-8 | 认可（P3） | include 重复属实 | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) |
| CQ-9 | 部分认可（P2/P3） | attribute 空格属实；`$` 本样例未复现，需按样例清单确认 | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) 审计项 |
| CQ-10 | 认可（P3） | 空白不统一属实 | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) |
| CQ-11 | **认可（A 已拍板，P1）** | 本机未复现 13 条，但 `Str.ptr` 可写是根因；所有者选 A 从根上消除 | [LANG-47](../../issues/lang/lang-47-str-const-ptr-abi.md)；**v1.2.16 独立窗口**，不并入 SH-132 |
| CQ-12 | 认可（P2/P3） | 只读 `self` 未加 `const`、自转换属实 | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) |
| CQ-13 | **认可（P2）** | 单文件 `#line` 为 0，回溯能力丢失 | [SH-130](../../issues/selfhost/sh130-single-file-emit-layout.md) |
| CQ-14 | **认可（A 已拍板，文档项）** | 四套策略是各 API 既有契约，不是发射器 bug；所有者决定维持现状，只补文档 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) §1.5；guide §7.2 已写四类策略与 C 阅读顺序 |
| CQ-15 | **认可（A 已拍板，P2）** | 本机未复现绝对路径；所有者定“同机硬门禁、跨机记录不阻断” | [SH-130](../../issues/selfhost/sh130-single-file-emit-layout.md) + [TEST-30](../../issues/testing/test30-codegen-quality-gates.md) G3 |

## 3 门禁裁定

| 门禁 | 裁定 | 说明 |
| --- | --- | --- |
| G1 警告清零 | **认可（A 已拍板）** | T1 `-Wall -Wextra -Wpedantic` 硬清零；T2 扩展集（含 c11 下 20 条）建 baseline 跑 ratchet，只降不升；基线字段与失败判据见 [TEST-30](../../issues/testing/test30-codegen-quality-gates.md) §1.3–§1.4 |
| G2 符号可见性 | **认可，硬门禁** | `nm -g --defined-only` 仅 `main`（库产物仅 `pub`）；当前 57 → 先 baseline 再 ratchet |
| G3 确定性 | **认可（A 已拍板）** | 同机两次 `--emit-c` 到不同目录、路径归一后 `cmp` 硬门禁；跨机只在发布时抽一台记录，不阻断；规则见 [TEST-30](../../issues/testing/test30-codegen-quality-gates.md) §1.4 |
| G4 结构 lint | **裁剪后认可** | 接受：重复 include/原型、`__ct_sret`/`__ct_ret`、列 0 裸块、`$` 标识符计数；**不接受**“前奏 ≤20%”“行宽 >120 列 ≤0.5%”作为硬阈值（见 §4） |
| clang-format 固定点 | **不认可（暂缓）** | 仓库无 `.clang-format`，现状 15/15 漂移；先定生成物格式规则，不能拿未定稿规则当门禁 |
| 可读性 1–5 评分 | **不认可作为门禁** | 主观评分、无盲读实验；保留“季度 3 样例人工抽样”作为观察项 |

## 4 判断项（不直接落门禁）

1. **可读性 1–5 分**：报告自述“评审员观感，非用户实验”。只作为整改优先级参考，不写进 CI。
2. **前奏占比 ≤20%**：单文件模式把运行时并入同一 `.c` 时，20% 在结构上不可达；应改为可判定的目标——
   用户代码出现在前 100 行内，或运行时后置/`--emit-c=user-only` 后再定量。
3. **行宽 >120 列 ≤0.5%**：本机 `01_greeter` 最长 139 列、报告称全网 0.37%，阈值当前已“绿”，
   不能提供回归信号；保留软统计，不计失败。
4. **`clang-format --dry-run`**：无规则文件，暂缓；规则定稿后再进 G4。

## 5 已拍板与待对口径

1. **CQ-1（已拍板，2026-12-02）**：**两步并存**——默认 `--emit-c` 走 C 方案，产出用户代码 + 独立 `ct_runtime.c/.h`；`--emit-c=single` 走 A 方案，单文件且运行时段后置。验收见 [SH-130](../../issues/selfhost/sh130-single-file-emit-layout.md) §3–§4。
2. **CQ-6（已拍板，2026-12-02）**：选 C——非 `pub` 一律 `static`，`pub` 与运行时导出统一 `ct_` 前缀；跨 TU 只经 `pub`/`ct_runtime.h`，内部符号本地化，`-g` 调试符号保留。验收见 [SH-131](../../issues/selfhost/sh131-codegen-portability-symbols.md) §3。
3. **CQ-14（已拍板 A，2026-12-02）**：维持各 API 既有错误策略，不统一 `Result`；文档已补四类策略与 C 读者阅读顺序（guide §7.2）。
4. **G1 首期（已拍板 A，2026-12-02）**：`-Wall -Wextra -Wpedantic` 硬性清零；扩展集建 baseline 跑 ratchet，只许降不许升。
5. **CQ-11（已拍板 A，2026-12-02）**：`Str.ptr` 改 `const char *`；`String.ptr` 保持 `char *`。这是源码级不兼容变更（布局不变、需全量重编），迁移与验收见 [LANG-47](../../issues/lang/lang-47-str-const-ptr-abi.md)。
6. **CQ-15（已拍板 A，2026-12-02）**：门禁只卡同机确定性；跨机在发布时抽一台不同系统做记录性比对，不阻断。

## 6 排期

| 版本 | 内容 | 卡片 |
| --- | --- | --- |
| `v1.2.12` | 生成 C 质量门禁 G1–G4 + baseline + 3 个 golden 快照（G1-T1 硬、G3 同机硬；跨机记录不阻断） | [TEST-30](../../issues/testing/test30-codegen-quality-gates.md) |
| `v1.2.13` | `--emit-c` 两形态：默认多文件（用户 `.c` + `ct_runtime.c/.h`）、`=single` 单文件（运行时段后置）；`#line`、确定性路径 | [SH-130](../../issues/selfhost/sh130-single-file-emit-layout.md) |
| `v1.2.14` | 可移植性与符号卫生：sret 脚手架、GNU 语句表达式；非 `pub` static + `pub`/运行时 `ct_` 前缀 | [SH-131](../../issues/selfhost/sh131-codegen-portability-symbols.md) |
| `v1.2.15` | 发射器清理：defer 死代码、重复 release/原型/include、空白/`$`/`const self` | [SH-132](../../issues/selfhost/sh132-emitter-cleanup.md) |
| `v1.2.16` | `Str.ptr` 改 `const char *`（ABI/源码契约变更，golden/seed 全过） | [LANG-47](../../issues/lang/lang-47-str-const-ptr-abi.md) |

> 架构列车 `v1.2.7–v1.2.11` 全部要求生成 C 逐字节不变，因此 codegen baseline 不会因这些重构漂移；
> v1.2.12 的门禁可以先建 baseline，再让 v1.2.13–v1.2.15 逐项下降。
