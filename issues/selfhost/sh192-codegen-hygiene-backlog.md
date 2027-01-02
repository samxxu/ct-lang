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
- **保留标识符（2026-12-28 计量更正）**：卡面旧计 1,834 是 v1.7.11 子串计数（raw 1,860 − 26 词首字面量命中）；当前生成 C 以 `__ct_` 开头的 C 标识符为 **0**（26 个词首命中全在字符串字面量，子串 146）。真正残留是 181 个 `__*_vptr`（7,495 次）与 `__attribute__` 924 等；battle `sh192-reserved-ids` 判 C′、本轮不迁移 `__ct_*`，见下节。
- **非标准 attribute（2026-12-28 计量更正）**：当前 HEAD 生成 C **1,102 行 / 1,129 次 / 62 文件**
  （卡面旧计 824 行是 v1.7.11 口径；旧示例 `main.c:565` 不适用于 HEAD）；发射源 89 次/14 文件、
  `lib/core/Str.shim.h` 43 处、test 437 次/55 文件。原方向「包 `#ifdef __GNUC__` 宏」保留为历史
  建议但本轮未授权；battle `sh192-attributes` 判 B、[D-114](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-114.md)：
  非 GNU 编译器范围外、本轮不宏化，见下节；
- **CT_ROR 宏**：`Pkg.shim.h` `#define CT_ROR(x,n)` 双求值 + `n==0` 时移位 UB
  隐患（卡面旧计 12 个调用点；2026-12-27 DEV 实测 main `718f67ddf` 的
  `PkgStore.type.ct` 实为 10 处，均安全，无活动 bug）；宜改 `static inline` 助手；
- **pass-3 并入三项（2026-12-13，[D-098](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-098.md)）**：
  ①`Parser.c` 6 处未查 `n += snprintf(...)`（:5214-5290，被 7B 词法后缀掩蔽，防御性 P3）；
  ②`Str.shim.h:159` 32 KiB C99 VLA（`-Wvla`/MSVC/小栈目标不兼容，宜 1 KiB 栈 + malloc 回退）；
  ③trimmer 重复发射 `__attribute__((unused)) __attribute__((unused))`（ShellWriter 40+ 函数，
  `AmalgamWriter.h.ct:2470` 前宜查重）。

## 修复方向

- 前置声明按单元引用裁剪，或集中共享 `ct_fwd.h`；
- `__ct_*` → `_ct_`/`ct_int_`；attribute 宏化（待新 accepted D，D-114 未授权）；CT_ROR → inline 函数。

## 验收

- 仓体 / 行数计量下降（前置声明 < 10% 总行数为目标）；
- 非 GNU 严格编译路径可编译：**范围外，需新的 accepted D 另案纳入（D-114）；不得声称已满足**；seed 两轮逐字节；`check-all` 绿。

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
  C 不采；[D-112](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-112.md) 记录。当前基线 `e6be5fb23`：282,019 行 /
  9,555,399 B，其中前置 142,290 行（50.45%）/ 3,543,735 B；目标 < 10% 总行数。
- 本轮只判路线，未改源码；实施 owner=DEV，按 D-64 窗口 01-19～01-23。A 不改 `.abi.h` /
  `ct_runtime.*` / `--emit-c` 产物集/自包含口径；实施回归需覆盖 128/128 `.c`、130/130 `.h`
  自足、seed 两轮、check-all 19 gates、p88/census；若触及上述契约须先另开 accepted D-<n>。
- 证据与预算：[battle/sh192-fwddecl](../../battle/sh192-fwddecl/verdict.md)。
- **GCC CI 修复（2026-12-28）**：`p192_fwddecl.sh` 的自足编译最初用裸 `-std=c99`，Linux glibc 下 `O_NOFOLLOW` 等 POSIX 名被隐藏，GCC CI 报 4 个生成 `.c` 不能单独编译；测试现镜像 `seed-ct.sh` 的 `-D_DEFAULT_SOURCE`。Linux GCC 13 下 128/128 `.c` 与 130/130 `.h` 通过，本机 GCC 16 下 `p192_fwddecl: OK`；提交 `19b657448`。


## 处置记录：前置声明按单元裁剪（2026-12-27，DEV，battle `sh192-fwddecl` 判 A / D-112）

本切片按 D-112 路线 A 实现「按单元引用裁剪生成 C 前置声明」；不改 `.abi.h` /
`ct_runtime.c/.h` / shim / `--emit-c` 产物集与自包含口径，不新增生成头，不新增
类型或 accepted 决策。卡片保持 open（SH-192 其余 hygiene 项不动）。

- **实现**：`selfhost/ct-ast/build/Module.h.ct` 新增 `ModuleBuild` 的
  `br_fwd_trim` / `br_fwd_trim_pair` / `br_fwd_block` / `br_fwd_line`。在 build
  层产品定稿后，对每个用户单元（`.c` + 同名 `.h`；`main.c` 无头时单文件处理）
  取两份文件去掉前置声明块后的最终正文，按整词标识符集合 R 裁剪
  `struct/union X;` 行（X 为发射的 C 名；保留 `union`/`struct` 种类与原有顺序）。
  调用点：默认 build 在用户单元 trim 后、cache key 落盘前（缓存稳定）；
  `--emit-c=multi` 在 `br_amalgam` 的 user/runtime trim 后、user cache 重钉前；
  `--lib` 在编译对象前；single/compile 路径不进入本 pass。
- **边界（LANG-51）**：内置层单元（`Vec`/`String` 等）在所有形态都不裁剪其
  `.c/.h`；它们导出的泛型实例布局依赖**不在该单元最终文本里**的用户元素 tag
  （例：`Vec<Vec<B *> *>` 的 `Vec.h` 需要 `struct lib_B;` 先于实例布局，LANG-51
  钉死），文本规则会误删。`--emit-c=multi` 下这些单元还会合并进
  `ct_runtime.c/.h`，该排除同时保证 runtime 逐字节不变。实现只用已实例化的
  `Vec<int>` 与 `Amal_buf` 做候选/索引，未引入新泛型实例（`Vec<char *>` 会改变
  runtime 内容）。
- **红证**：`baseline: 7d50c57e4`（测试提交 `723b96023`，其父提交即基线；
  ct-ast 由该基线 seed 构建）；命令
  `bash test/ast/p192_fwddecl.sh <baseline-ct-ast>`，rc=1；关键原始输出：
  - `FAIL p192fwd: pre-declarations are 142290 / 282011 lines (50.46%, target < 10%)`
  - `FAIL p192fwd: user units do not keep exactly their pair's referenced pre-declarations`
    （`unreferenced AbiPlan.c: struct Buf; ...`）
  - `FAIL p192fwd: main.c still carries an unreferenced struct NeverUsed;`
  - `FAIL p192fwd: the s.h/s.c pair kept tags its body never references`
  - `p192_fwddecl: FAIL (5 failure(s))`
- **绿证**：fix `d821fea57`；`bash test/ast/p192_fwddecl.sh <new-seed-ct-ast>` rc=0：
  - `pre-declarations are 3965 / 144116 lines (2.75%, target < 10%)`
  - `every user unit keeps exactly the pre-declarations its pair references`
  - `128/128 generated .c files are self-contained`；`130/130 generated .h files compile alone`
  - `ct_runtime.h/c is unchanged`；`the --lib ABI header is unchanged`
  - `a vtable/prototype parameter keeps its tag declaration`；`union pre-declarations keep the union kind`
  - `main.c drops the tag its own pair never references`；`the single-file product keeps its full pre-declaration block`
  - `p192_fwddecl: OK`
- **seed 两段自举**：修复改发射器自身行为；旧 seed 先编出含本修复的编译器，再
  `CT_BOOTSTRAP_CT=<新编译器> bash selfhost/gen-seed.sh` 重签。最终 seed
  `128 .c + 130 .h`，**282,011 → 144,116 行**；前置声明 **142,290 → 3,965 行
  （50.46% → 2.75%）**；`ct_runtime.c/.h` 仍各 558 行。`bootstrap/` 未手改，
  `bootstrap/MANIFEST.sha256` 随重签更新。
- **同步**：`docs/history/p88_metrics.md` 发射 C **199941 → 130930**（基线树
  **49119 → 47736**）；`tools/gates/lang73-census.tsv` 的 `Module.h.ct`
  **4803 → 5135**；`test/modules/p39_lib/baseline.sha`（r8）与
  `test/goldens/ast/sh130/multi/emit.c` 重签；`sh130/single` golden 与
  `test/probes/p85_corpus_sha.tsv` 不变（编译模式/单文件口径未改）。
- **门禁（rebase 到 main `7d50c57e4` 后）**：`bash selfhost/check-seed.sh` rc=0
  （128 .c + 130 .h 两轮逐字节）；完整 `bash selfhost/check-all.sh` rc=0
  （`check-all: OK (19 hard gates green)`）；`tools/check.sh g1` / `g7` / 
  `tools/oo-gates.sh` rc=0；`bash test/ast/p88_metrics.sh` rc=0（9 passed）；
  `bash test/ast/p192_fwddecl.sh` / `p192_ct_ror.sh` / `p192_no_dup_attr.sh` rc=0；
  `bash test/ast/lang51_export_layout.sh` rc=0（49 passed）；
  `bash test/ast/lib_contract.sh` rc=0（27 checks）；
  `bash test/ast/lang53_cache.sh` rc=0（8 checks，单单元缓存仍命中）；
  `bash selfhost/check-goldens-ast.sh` rc=0（33/33 + check-emit-goldens 4/4）；
  p39 r3 / r8 rc=0；`libc_ratchet_check.py` / `charstr_ratchet_check.py` /
  `source_audit_gate.py --ct` rc=0。全树生成 C 的 `cc -std=c99 -fsyntax-only`
  由 `p192_fwddecl` 覆盖（128/128 `.c` + 130/130 `.h`）。
- **分支/提交**：`.temp/wt-sh192-fwddecl` / `issue/sh192-fwddecl`；父提交
  `7d50c57e4`，测试 `723b96023`，实现 `d821fea57`；未 push / merge。
- **残余风险**：裁剪规则是「pair 最终文本整词引用」，不保证覆盖只由宏展开/
  生成名产生却不在最终文本出现的用户单元 tag（D-112 verdict §5 重开条件 3）；
  当前 seed/全树编译与测试绿；若出现此类编译失败，应按该条件重开评估，不得
  静默扩范围。内置层单元不裁剪是 LANG-51 契约所需的窄排除，也是
  `--emit-c=multi` runtime 不变的前提；若后续要求 `ct build --lib` 的内置层
  头也裁剪，需先解决导出泛型实例的 tag 可见性，不能直接套文本规则。
## 保留标识符处置（2026-12-28，battle `sh192-reserved-ids` C′）

- battle 判 **C（最小修订）**：不迁移 `__ct_*` 命名族，A（全量 → `ct_int_*`）被拒、B 不采；记录
  [D-113](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-113.md)。
- 计量更正：当前生成 C 中词首 `__ct_` 标识符为 **0**（26 个词首命中全在字符串字面量；子串 146）；
  卡面 1,834 是 v1.7.11 子串计数 1,860 减去 26 个词首命中，不是 HEAD 标识符数。
- 真正残留：181 个 `__*_vptr` 成员名（7,495 次）、`__attribute__` 924 等，以及文件作用域
  `_ct_init`/`_ct_cl_*`；本轮如实登记、未消除，不能宣称保留标识符合规完成。
- spec/D-064 中 `__ct_tmpN` 与实现 `_ct_tmp`/`_ct_init`/`_ct_i`/`_ct_cl_*` 的漂移是发射名契约问题，
  需 REQ 起草新的 accepted D（EDITOR+USER 签收，D-064 追加 `superseded-by`）；不得直接改 accepted 决策/spec。
- 本轮零代码、零 seed、不占 01-19～01-23 窗口；owner=SH-192 owner(DEV) 登记；重开条件见 D-113/battle。
- 证据与判决：[battle/sh192-reserved-ids](../../battle/sh192-reserved-ids/verdict.md)。
## attribute 切片处置（2026-12-28，battle `sh192-attributes` 判 B）

- battle 判 **B**：生成 C 的 `__attribute__((unused))` 本轮保持原样，不实施 `CT_UNUSED` 宏化；
  非 GNU 编译器支持按 [requirements-pool](../../docs/planning/requirements-pool.md) 登记为
  out-of-scope/P3；A/A′ 不采，C 不采。记录 [D-114](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-114.md)。
- 计量：当前 HEAD 生成 C 1,102 行/1,129 次/62 文件；发射源 89 次/14 文件；`Str.shim.h` 43 处；
  卡面 824 为 v1.7.11 旧口径。生成 C 仍含 constructor/visibility/`__atomic_*`/GNU 语句表达式/VLA，
  仅宏化 `unused` 不能达成“非 GNU 严格编译路径”。
- 验收口径：`非 GNU 严格编译路径可编译` 改为“范围外、需新的 accepted D 另案纳入”；本窗口零代码，
  不占 01-19～01-23；owner=SH-192 owner(DEV) 登记，EDITOR/REQ 复核；SH-192 保持 open。
- README/README.en 已按 D-114 收窄为 GCC/Clang 兼容 `cc` 并注明 GNU 扩展；SH-189 的 MSVC 措辞
  同步为范围外（不改 verified）；`test/ast/sh131_portability.sh` 的过宽注释留给后续 test owner
  （不改门禁行为）。
- 证据与判决：[battle/sh192-attributes](../../battle/sh192-attributes/verdict.md)。
## vptr 保留标识符处置（2026-12-28，battle `sh192-vptr-reserved` 判 A 路线）

- battle 判 **A（有条件/路线）**：181 个 `__<low>_vptr` 成员名（7,495 次/96 seed 文件，`.abi.h`
  0 命中）拟改为 `ct_<low>_vptr`；B 不采为最终处置、C 不采。记录
  [D-115](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-115.md)；**本轮零实施**，D 待 REQ/EDITOR 签收、USER 联签与另锚窗口。
- 硬前置：USER 联签 + 另窗（不得占 01-19～01-23）；实施须同批更新 spec/测试/goldens/p39 r8/
  seed 两段自举/p88/census/`abi_adapter`，并包含 `ct_<low>_vptr` 与用户字段同名撞车检查与负例。
- 不夹带 D-111 VLA、D-114 attribute/非 GNU、D-113 `__ct_*`、D-112 前置声明；SH-192 仍 open，
  A 不宣称 C99/非 GNU 合规；owner=DEV（实现）+REQ（D/spec）+test owner。
- 证据与判决：[battle/sh192-vptr-reserved](../../battle/sh192-vptr-reserved/verdict.md)。

