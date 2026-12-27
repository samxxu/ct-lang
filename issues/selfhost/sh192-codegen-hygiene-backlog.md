# SH-192 · 生成 C hygiene backlog（前置声明膨胀 / `__ct_*` 保留标识符 / 非 GNU attribute / CT_ROR 宏）

| 项 | 值 |
| --- | --- |
| 模块 | emit / DeclWriter / ShellWriter / shim |
| 严重度 | P3（不急；随 [SH-189](sh189-c99-conformance-emit.md) 或 S7 后清账） |
| 状态 | **open** |
| 触发 | backlog：SH-189 实施时顺手项优先；未消化部分入 S7 后队列 |
| 窗口 | **01-19～01-23**（D-64 2026-12-22 USER 提前；[master-schedule](../../docs/planning/master-schedule.md) 当前排期；卡面旧「04-27～05-08」已被 D-64 覆盖；与 [SH-209](sh209-arch-hygiene-backlog.md) 同窗随批清） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-11（外部报告 P3-1/P3-2/P3-3） |

## 现象

- **前置声明膨胀**：248 文件中 3.40 MB（38.1%）/ 133,770 行（50.0%）为重复
  `struct Foo;` 前置声明（每单元 ~550 行重复）；拖慢 install 构建、撑大仓体；
- **保留标识符**：1,834 处 `__ct_*`（ISO C99 §7.1.3 双下划线保留给实现）；
  本地实测 1,834（报告基线 1,860）；
- **非标准 attribute**：824 行 `__attribute__((unused))`（例 `main.c:565`）；
  非 GNU 编译器不识别，宜包 `#ifdef __GNUC__` 宏；
- **CT_ROR 宏**：`Pkg.shim.h` `#define CT_ROR(x,n)` 双求值 + `n==0` 时移位 UB
  隐患（卡面旧计 12 个调用点；2026-12-27 DEV 实测 main `718f67ddf` 的
  `PkgStore.type.ct` 实为 10 处，均安全，无活动 bug）；宜改 `static inline` 助手；
- **pass-3 并入三项（2026-12-13，[D-098](../../docs/decisions/D-098.md)）**：
  ①`Parser.c` 6 处未查 `n += snprintf(...)`（:5214-5290，被 7B 词法后缀掩蔽，防御性 P3）；
  ②`Str.shim.h:159` 32 KiB C99 VLA（`-Wvla`/MSVC/小栈目标不兼容，宜 1 KiB 栈 + malloc 回退）；
  ③trimmer 重复发射 `__attribute__((unused)) __attribute__((unused))`（ShellWriter 40+ 函数，
  `AmalgamWriter.h.ct:2470` 前宜查重）。

## 修复方向

- 前置声明按单元引用裁剪，或集中共享 `ct_fwd.h`；
- `__ct_*` → `_ct_`/`ct_int_`；attribute 宏化；CT_ROR → inline 函数。

## 验收

- 仓体 / 行数计量下降（前置声明 < 10% 总行数为目标）；
- 非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿。

## 处置记录：CT_ROR 宏切片（2026-12-27，DEV）

本切片只处理 CT_ROR 宏；其余 hygiene 项（前置声明 / `__ct_*` / attribute /
Parser snprintf / VLA / 重复 attribute）不动，卡片保持 open。

- **事实修正**：卡面“12 个调用点”是旧计；main `718f67ddf` 的
  `selfhost/ct-ast/pkg/PkgStore.type.ct` 实际为 **10 处** `CT_ROR(`（106/107
  各 2，119/121 各 3），seed 同 10。本切片按 10 处同步，并保留此差异说明。
- **设计窄化（lead 2026-12-27 裁定）**：helper 不放 `Pkg.shim.h`，而放
  `PkgStore.type.ct` 内为私有 `static inline` 方法 `PkgShaNsRec::ror32`
  （`n &= 31`，`n == 0` 直接返回 x）。原因：`free_fn_check` 经
  `shim_function_defs` 对 `.shim.h/.shim.c` 中任何函数定义一律判 red；
  `PkgShaNs` 又已在 12 方法上限（`type_cap_report`）。因此复用 REF-3c O7.9
  已有的 0-field SHA companion `PkgShaNsRec`（与递归体同一对象）。本切片
  不改任何门禁、不新增类型；`Pkg.shim.h` 移除宏后只剩边界说明，文件名保留
  是因为 `test/ast/p65_regression.sh` 仍要求 selfhost 恰有 Module /
  ModuleBoundary / Pkg 三个 shim。
- **红证**：`baseline: e814a6b24`（测试提交 `e91ac3608`；ct-ast 由基线 seed
  构建）；命令 `bash test/ast/p192_ct_ror.sh <baseline-ct-ast>`，rc=1；
  关键原始输出：
  - `FAIL p192: CT_ROR is still a macro; double-evaluation probe exit 2`
    → `FAIL p192: CT_ROR evaluated its argument 2 times`
  - `FAIL p192: CT_ROR(x, 0) is still undefined behaviour; probe exit 134`
    → `SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior test/ast/p192_ct_ror_probe.c:29:26`
  - `FAIL p192: the generated C still mentions CT_ROR`（`PkgStore.c:839`）
  - `FAIL p192: PkgStore.c has no emitted static inline rotate helper`
- **绿证**：`c4d4c4a63`；`bash test/ast/p192_ct_ror.sh <new-seed-ct-ast>`
  rc=0（emitted helper `ct_pkg_PkgShaNsRec_ror32`；0..31 全部计数、n == 0、
  副作用参数只求值一次）。
- **rebase 与 p88 同步**：分支已 rebase 到 main `e814a6b24`（DG-10 /
  LowerConfig 修复）；rebase 后重签 seed 与提交内容一致。`p88_metrics` 文档
  由 199949 更新为实际发射 C 行数 **199955**（+6：rotate helper 的发射行），
  与 `bootstrap/` 同一修复提交。
- **门禁（rebase 后）**：`bash tools/check.sh g1` rc=0（free_fn_check:
  25 unit(s), 0 legacy free function(s), 135 tagged exception(s)）；`bash
  tools/check.sh g7` rc=0（seed lock matches; check-warnings green）；
  `bash selfhost/check-seed.sh` rc=0（128 .c + 130 .h，两轮逐字节）；
  `bash tools/oo-gates.sh` rc=0（type_cap_report 84 pinned / 0 removed）；
  `bash test/ast/p88_metrics.sh` rc=0（9 passed）；`bash
  test/ast/p192_ct_ror.sh` rc=0。完整 `check-all` 未在 rebase 后重跑；
  rebase 前唯一 SH-192 相关失败即 p88（已同步），lead 的 source-audit H3
  由修后 main 处理。
- **seed**：由 `bash selfhost/gen-seed.sh` 重新生成；仅
  `bootstrap/ct-ast/Pkg.shim.h`、`PkgStore.c` 与 `MANIFEST` 变化，未手改 seed。
- **残余风险**：Pkg.shim.h 目前无 C 声明但被 p65 固定清单保留；若后续删除
  需同步 p65/D-032 清单，另开切片。helper 位于 Ct unit、发射为 `static
  inline`，不新增导出 ABI；发射器仍给该 helper 加 `__attribute__((unused))`，
  attribute 卫生项仍由本卡的其余 backlog 承担。未 push / merge。

## 处置记录：重复 attribute 切片（2026-12-27，DEV）

本切片只处理 vt-only trim 重复前插 `__attribute__((unused))`；其余 hygiene 项
（前置声明 / `__ct_*` / attribute 宏化 / Parser snprintf / VLA）不动，卡片保持 open。

- **修复**：`selfhost/ct-ast/build/AmalgamWriter.h.ct` 的 vt-only trim 分支在
  前插前查 `static __attribute__((unused)) ` 前缀（连同 item 长度检查）；已有
  前缀时原样输出，缺失时才前插，其他形态不变。源码 3054 -> 3065（+11 行）。
- **红证**：`baseline: 41f8b0ec1`（测试提交 `970367436`，其父提交即基线；
  ct-ast 由基线 seed 构建）；命令
  `bash test/ast/p192_no_dup_attr.sh <baseline-ct-ast>`，rc=1；关键原始输出：
  - `FAIL p192dupattr: the emitted C still has 255 doubled __attribute__((unused)) definitions`
  - `ExprTypes.c:1681:static __attribute__((unused)) __attribute__((unused)) int ct_chk_h_type(void * ctx, int n, char * out, int cap, int * is_zero) {`
- **绿证**：fix `4e8361f12`；`bash test/ast/p192_no_dup_attr.sh
  <new-seed-ct-ast>`，rc=0：
  - `ok   no doubled __attribute__((unused)) in the emitted C`
  - `ok   the trim still gives 890 static definitions the attribute`
  - `p192_no_dup_attr: OK`
- **seed 两段自举**：修复改的是发射器自身的 trim 行为，用旧 seed 作 emitter
  的第一段 seed 仍带旧 trimmer 的 255 处重复；先用第一段 seed 编出含本修复的
  编译器，再 `CT_BOOTSTRAP_CT=<新编译器> bash selfhost/gen-seed.sh` 重签为最终
  seed。最终 seed 仅去掉 255 处重复并让 `AmalgamWriter.c` 携带修复代码，未手改
  `bootstrap/`；`bootstrap/MANIFEST.sha256` 随本次重签更新。
- **同步**：`docs/history/p88_metrics.md` 发射 C **199955 -> 199964**（+9），
  并新增 live 校准记录；`tools/gates/lang73-census.tsv` 的
  `AmalgamWriter.h.ct` 行数 **3054 -> 3065**。
- **门禁**：`bash test/ast/p192_no_dup_attr.sh` rc=0；`bash test/ast/p88_metrics.sh`
  rc=0（9 passed）；`bash tools/check.sh g1` rc=0；`bash tools/check.sh g7`
  rc=0；`bash selfhost/check-seed.sh` rc=0（128 .c + 130 .h，两轮逐字节）；
  `bash test/ast/p192_ct_ror.sh` rc=0；完整 `bash selfhost/check-all.sh` rc=0
  （`check-all: OK (19 hard gates green)`，gate 8 含新增
  `SH-192: p192_no_dup_attr: OK`）。未 push / merge。
- **残余风险**：只修 vt-only trim 的重复 attribute；其余 SH-192 卫生项仍由本卡
  承担。分支改到 seed 与 p88/census 基线，若 main 上其他改 seed 的切片先合并，
  需 rebase 后重新两段自举与重 pin；测试自身要求可从 seed 构建 ct-ast。
## VLA 切片处置（2026-12-27，battle `sh192-vla-policy` 判 B）

- **不实施 heap fallback**：battle `sh192-vla-policy`（EDITOR，2026-12-27）判 **B**；
  `lib/core/Str.shim.h:159` 的 C99 VLA、`CT_STR_EMIT_STACK_CAP=32768`、`n >= cap`
  raw `fwrite`、数据通道零分配与内核签名均保持不变。VLA 条目处置为 **「需新决策（新 ADR）」**，
  不是「已完成」，也不是永久不实施；不得从卡面删除。卡片保持 open。
- **契约依据**：D-030/D-036/D-039 均 accepted 且仍规定零堆/栈 VLA；SH-192 原「宜 1 KiB 栈 +
  malloc 回退」是 backlog 建议，不是修改 accepted 契约的授权。将来改 heap fallback 必须先有
  新的 accepted D-<n>，并为失败面、夹具、golden、回退列清交付；不得以本卡或 battle 判决直接改运行时。
- **残余风险（登记，不称关闭）**：生成 C 中使用 `print` 的单元仍带 `char view[n + 1]` VLA 构造；
  当前生成路径经 `ct_str_emit_raw` 的 `n` 恒为 4（大 VLA 不可达），但 `-Wvla -Werror`、
  `__STDC_NO_VLA__`、MSVC/小栈 hosted 直调目标仍可能拒绝或承压；无 `-Wvla`/MSVC 门禁。
  cap + raw 回退是现缓解；重开条件见 battle `verdict.md` §6（新 accepted 决策、平台/门禁变化、
  生成路径出现 n≥1024、窗口/范围变化或用户明确指令）。
- 证据与完整交付清单：[`battle/sh192-vla-policy/verdict.md`](../../battle/sh192-vla-policy/verdict.md)。
## pass-3 三项当前状态（2026-12-27 复核）

- ① `Parser.c` 6 处未查 `n += snprintf(...)`：**已由 SH-195 D3 消除**（`d88a7c500`，余下追加式格式化 snprintf 归零）；当前 `Parser.h.ct`/`Parser.c` 已无该形态，不再列为未完成项。
- ② VLA：battle `sh192-vla-policy` 判 B，**需新 ADR**，见上；不实施。
- ③ trimmer 重复 `__attribute__((unused))`：**已修**（`4e8361f12`，255 处消除，`p192_no_dup_attr` 接入 gate 8）。
## CI 收口记录（2026-12-27）

- 代码 HEAD `81844e138`（重复 attribute 修复 + CT_ROR 切片 + SH-209 DG-10/DG-11）的 CI
  **`52092129616`**（HEAD `90cbb7f13` 含 D-111/卡面文档）三平台 success：`ubuntu-gcc`、
  `ubuntu-clang-smoke`、`macos-clang`；check-all 19 hard gates。p88 `199964`，census 已同步。
## 前置声明切片处置（2026-12-27，battle `sh192-fwddecl` 判 A）

- 路线 **A**（按单元引用裁剪、保持生成单元自足）获 EDITOR 判决；B（集中 `ct_fwd.h`）不采，
  C 不采；[D-112](../../docs/decisions/D-112.md) 记录。当前基线 `e6be5fb23`：282,019 行 /
  9,555,399 B，其中前置 142,290 行（50.45%）/ 3,543,735 B；目标 < 10% 总行数。
- 本轮只判路线，未改源码；实施 owner=DEV，按 D-64 窗口 01-19～01-23。A 不改 `.abi.h` /
  `ct_runtime.*` / `--emit-c` 产物集/自包含口径；实施回归需覆盖 128/128 `.c`、130/130 `.h`
  自足、seed 两轮、check-all 19 gates、p88/census；若触及上述契约须先另开 accepted D-<n>。
- 证据与预算：[battle/sh192-fwddecl](../../battle/sh192-fwddecl/verdict.md)。

