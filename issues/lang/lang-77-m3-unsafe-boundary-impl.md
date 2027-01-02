---
id: LANG-77
title: "M3 显式 `unsafe` 边界实施（LANG-71 设计落地）"
status: open
area: lang
severity: P1
opened: 2026-12-24
confirmed-by: USER（2026-12-24 排期批“其他的是不是可以先安排”）
window: 02-20～03-16
---

# LANG-77 · M3 显式 `unsafe` 边界实施

## 背景

LANG-71 已把 unsafe 边界**设计定稿并 verified**（方案
[docs/design/lang71-unsafe-boundary-plan.md](../docs/design/lang71-unsafe-boundary-plan.md)，
USER 8 项 D1–D8 确认，REV 终审 `0c2efc14d`），但 1.x 尚未实现：目前没有 `unsafe`
关键字，只有 strict C 边界。memory-model-roadmap 的 M3 阶段此前 provisional
05-11～05-29；2026-12-24 USER 批「其他的是不是可以先安排」，P4 链前移，本卡独立承接实施。

## 范围（按 LANG-71 验收口径，LANG-70 D1–D8）

把以下操作收进显式 `unsafe`（调用边界）：

- C/FFI 来源的裸指针解引用（含 `void *`；Ct 自有 `T *` 解引用仍 safe）；
- C 函数调用（shim / `.m.ct` / `extern`）；
- `#ct-raw`；
- 手工内存操作（`malloc`/`free` 等）；
- FFI 回调 context。

## 迁移与兼容

- 1 MINOR warning（strict 模式下已有 C 边界硬错口径不变），下个 MAJOR 硬错；
- `unsafe` 块/函数可搜索/审计（`grep -n unsafe`）；
- 不改 C ABI、不改 `T *` 语义、不要求全量生命周期。

## 窗口

**02-20～03-16**（D-77 顺延，原 D-72 窗 02-17～03-13；原 provisional 05-11～05-29；
依赖 M2 RC 分类已完成；M3 新语法面在 fmt 最终复核锁形之前）。LANG-71 卡面窗口字段同步统一为本窗。

## 验收

- A1：safe 代码调用 shim/`.m.ct`/`extern` C 函数 → 负例硬错（红→绿）
- A2：safe 代码手工 `malloc`/`free`、解引用 `void *` → 负例硬错
- A3：Ct 自有 `T *` 解引用仍 safe（正例不误报）
- A4：`unsafe` 块/函数可 `grep -n unsafe` 审计
- A5：与 `.m.ct`/`.shim` 边界一致；迁移窗负例/正例
- A6：spec / memory-model §8 对齐 + golden + seed 两轮逐字节；E-PARSE-024 等码位按
  LANG-71 非阻断项在开卡时取下一个空闲码

## 关联

[LANG-71](lang-71-unsafe-boundary.md)（设计 verified，本卡实施）·
[LANG-70](lang-70-memory-model-spec.md)（memory-model §8）·
[memory-model-roadmap](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) M3 ·
[LANG-62](lang-62-lifetime-diagnostics.md)（M4，依赖 M3）

## 处置（DEV，2027-01-01）

实施提交：红提交 `c8c936d1e`（`test(lang77): M3 unsafe + Lstmt.size 红`，`baseline: 615ec6736`；旧 seed 下 lang71 `1 passed, 18 failed`、Lstmt=248 B），实现提交 `feat(lang77)`。两块范围均落地：

- **LANG-77 显式 `unsafe` 边界（按 LANG-71 设计）**：
  语法支持上下文关键字 `unsafe { … }` 透明区域（不开作用域，语句并入外层块；空/嵌套合法）
  与函数/固有方法声明位修饰（`pub` 之后、`static`/返回类型之前；trait 方法上明确拒绝）；
  `parse_branch` 对 `if`/`else`/`for`/`while`/`do` 与 `parse_loop` 对 `loop` 的无花括号
  body 报 `E-PARSE-024`（固定消息，不补 `{}`、不改 AutoDrop）。
  严格单元 U1（`.m.ct` 映射调用）/ U2（`unsafe` 函数/静态方法调用）/ U3（`void *` 或整数
  到指针 cast，字面量 `0`/`0L`/`0x0` 除外；`T * → void *` 安全方向不报）；
  `--unsafe-level=warn`（默认）报 `W-LANG-002/003/004`，`--unsafe-level=error` 升
  `E-LANG-002/003/004`；`ct check` 不升级本族（显式例外，exit 0）。
  允许单元（`c-boundary=allow`）按单元级隐式 unsafe 放行；strict 既有硬错
  （`#include`/`extern`/`malloc`/`#ct-raw`）在 unsafe 区域内仍硬错。诊断码注册
  `docs/diagnostics/codes.md` / `.en.md`（74 codes）与 `DiagRegistry` 同步。
- **D-104 M3 `Lstmt.body` 旗舰收缩**：`LModuleTypes.type.ct` 新增 `LStmtBody` 载荷 ADT
  （`Unused0()` + 30 变体，顺序对应历史 `LS_*`；大变体用命名 struct，Decl 的 5 个布尔标志
  压为 `flags` 位域）；`Lstmt` 公共头 `id/kids/nkids/kcap/cleanups/ncleanups/ccap/span`
  + `LStmtBody body`；`lmod_new_stmt` 清零 body 并写 tag；`LowerStmt`/`CleanupPlanner`/
  `LirExpect`/`Lower.h` 生产侧改为构造各 payload；`LirPrint` 去掉 12 处
  `(LStmtKind){ .tag = ... }` 合成 cast，改用 `match (&s->body)` 载荷模式。
  实测 `sizeof(struct lir_Lstmt)` = **136 B**（248→136，LDeclData=72 B），
  `payload_adt_enums=1`、`payload_match_arms=46`，`synthetic_match_cast` 63→51、
  `wildcard_kind` 50→38。
- **夹具 / 文档 / 门禁**：新增 `test/ast/lang71_unsafe.sh`（19 例，含 U1–U3 正负例、
  N4b 0/0L/0x0、allow 单元、strict hard error、上下文关键字、透明/空/嵌套区域、
  6 种 braceless 负例、`ct check` 不升级；已接入 `selfhost/check-ast.sh`）与
  `test/ast/lang77_m3_lstmt_size.sh`（测冻结 seed 的 Lstmt ≤136 B）；`docs/language-spec.md`
  §4.85（+ en 镜像 §4.85）、`docs/memory-model.md` §8.3/§10/§12 更新为已实现；
  `docs/planning/spec-feature-map.tsv` / `ct-feature-audit-register.md` /
  `feature-audit-coverage.tsv` 补 F-58；`docs/history/p88_metrics.md` `emitted_after`
  重签 136440→137003；`tools/gates/dogfood-adt-baseline.json` 重签为当前值。
- **证据**：`bash test/ast/lang71_unsafe.sh <ct-ast>` → `OK lang71/unsafe (19 passed)`；
  `bash test/ast/lang77_m3_lstmt_size.sh` → `OK lang77/lstmt-size (Lstmt=136 <= 136, LDeclData=72)`；
  `bash test/ast/lang79_wave0.sh` → 13/0、`p84_match` 13/0、`p84_layout` 26/0、
  `lang75_charstr` 11/0、`lang76_generic_type_application` 6/0、`p77_lang7_static_type` OK、
  `lang74_methods` 13/0；`tools/check.sh ratchets` 绿；
  `tools/check.sh g0/g1/g2/g4/g5/g6/g7/g8/g9` 绿；`python3 tools/gates/source_audit_gate.py --ct
  <seed-built ct-ast>` rc=0（H 0 over baseline）；`bash selfhost/check-seed.sh` → `check-seed: OK
  (129 .c + 131 .h, two rebuild rounds byte-identical, hand-edit negative red)`；
  `bash selfhost/gen-seed.sh` → 129 .c + 131 .h，150649 行；seed 重签与 `check-seed` 证据随收口推送。
  随批同步两处既有 pin 漂移以保 check-ast 绿：`test/probes/p85_corpus_sha.tsv`（LANG-79 E2
  发射变更后的 6 条语料 sha）与 `docs/design/p86_metrics.md` 的 `Lexer.type.ct` 639 行。
