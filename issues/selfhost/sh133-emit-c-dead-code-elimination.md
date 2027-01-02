# SH-133 · `--emit-c` 运行时函数级可达性裁剪（未使用方法与 vtable 槽）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（backend/tir、backend/emit、frontend/module） |
| 定性 | 产物质量/体积；不改语言语义与程序可观察行为 |
| 严重度 | **High（P1）** |
| 锚点 | `7cfdb2a3a`（v1.2.6）；本卡 §2 实测 |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批，2026-12-04 追加；不晚于 `1.3.0`） |
| 负责人 | DEV（TGraph/emit）；REV（可达性口径与 golden 签收）；VERIFY（体积/符号证据） |
| 依据 | 3 行 `String` 程序 `--emit-c=single` 产 **636 行**；同程序 `multi` = 用户 28 + `ct_runtime.c` 610 + `ct_runtime.h` 92；`"hello".println()` 仅 20 行。根因是活性只到单元级、发射器整单元输出 |
| 关联 | [SH-134](sh134-core-unit-split.md)、[SH-135](sh135-default-build-dead-code-elimination.md)、[TEST-31](../testing/test31-emit-size-budget.md)、[TEST-32](../testing/test32-lib-contract-full-surface.md)、[REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md)、[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)、[SH-130](sh130-single-file-emit-layout.md)、[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) |

## 1 范围

1. **只裁运行时的函数/方法（内置层）**：`is_builtin_unit` 为真的单元里，从「入口 + 用户单元引用」不可达的自由函数、固有 `impl` 方法与 trait `impl` 方法不进入 `--emit-c` 产物（`multi` 与 `single` 同口径）；vtable 是独立对象，口径见第 4 条。
2. **用户单元完整保留**：`main` 之外的 `pub` 函数、用户 `impl` 方法一律照发，C 宿主仍可直接调用；本卡不裁用户代码。
3. **声明与定义一起裁**：`ct_runtime.h` / single 文件头段只声明实际保留的运行时符号，避免「有声明、无定义」。
4. **vtable 槽裁剪**：`--emit-c` 的 `multi` / `single` 对内置层与用户单元的 vtable 同口径裁剪——无任何接口派发的整表不发射；有派发时只初始化可达槽（C 指定初始化器缺省槽为 `NULL`，调用点必须保证不命中）。`--lib` 的 vtable 整表全量；默认 `ct build` 只裁内置层的表。口径与 [TEST-31](../testing/test31-emit-size-budget.md) §1.5 的用户 trait 夹具及 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) §2.5 规则 1 一致（2026-12-04 REV 复核后由 EDITOR 修订，见 §8.3）。
5. **`--lib` 不裁**：契约面全量为所有已加载单元 + 所有 `pub` + 实例/vtable，本项目不读取 keep-set；由 [TEST-32](../testing/test32-lib-contract-full-surface.md) 守卫。
6. **默认 `ct build` 不在此卡**：自用可执行产物的裁剪见 [SH-135](sh135-default-build-dead-code-elimination.md)；两卡共用同一 keep-set。
7. **普通 `ct build`（不带 `--emit-c`）的每单元 `.c` 本卡不改**，避免与逐字节口径冲突。

## 2 现状实测（2026-12-04，`ct v1.2.6`）

| 输入 | 命令 | 产物 |
| --- | --- | --- |
| `int main(void) { return 0; }` | `ct build --emit-c=single` | 18 行（仍带 `String`/`U16String` 前置声明与 Drop `extern`） |
| `"hello".println();` | `ct build --emit-c=single` | **20 行**（`Str.shim.h` 的 `static inline` 已覆盖） |
| `String msg = "Hello, Ct!"; msg.println(); msg.release();` | `ct build --emit-c=single` | **636 行** |
| 同上 | `ct build --emit-c=multi` | 用户 28 + `ct_runtime.c` 610 + `ct_runtime.h` 92 |
| `"hello".println();` | `ct hello.ct --emit-c=single`（compile 模式） | 910 行（`Str.shim.h` 整段展开 733 行；见 §6 范围外） |

636 行里 `main` 实际只触达 4 个运行时函数：`ct_String_println`、`ct_String_release`、`ct_String_as_str`、`ct_str_view`，其余约 600 行是死的。`String.h.ct` 源文件本身 629 行，`Vec.h.ct` 734 行。

根因（代码锚点）：

- 活性图只回答单元级：[TGraph.h.ct](../../selfhost/ct-ast/tir/TGraph.h.ct#L451-L512) 的 `tgraph_builtin_live` 输出每个 layer slot 的 `0/1`；[BuiltinLayer.h.ct](../../selfhost/ct-ast/frontend/module/BuiltinLayer.h.ct#L121-L125) 同样是 slot 级。
- 发射器整单元全量输出：[EmitDecl.h.ct](../../selfhost/ct-ast/emit/EmitDecl.h.ct#L628-L752) 对每个 `impl` 方法无条件打印；私有方法只加 `__attribute__((unused))`（[EmitShell.h.ct](../../selfhost/ct-ast/emit/EmitShell.h.ct#L1276-L1278)），不是不生成。
- vtable 整表生成：[EmitDecl.h.ct](../../selfhost/ct-ast/emit/EmitDecl.h.ct#L774-L798)；无派发时也只是 `static const ... __attribute__((unused))`。
- `single` 是纯文本合并：[RuntimeAmalgam.h.ct](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct#L1-L31)，不做可达性裁剪。
- 已有的单元级裁剪入口：[Module.h.ct](../../selfhost/ct-ast/frontend/module/Module.h.ct)（`setup_builtin_live` + `lmod_plan_set_live`）；本卡在其上增加 decl 粒度。

## 3 处置

### 3.1 图：从「unit → layer」扩到「decl → decl」

`TGraph` 已预留 `GN_DECL` / `TE_DISPATCH` / `approximate` 等 kind（[TGraph.h.ct](../../selfhost/ct-ast/tir/TGraph.h.ct#L44-L62)），但 `tg_scan_node` 目前只连 `unit → layer`（[TGraph.h.ct](../../selfhost/ct-ast/tir/TGraph.h.ct#L325-L370)）。本卡补齐：

- **根**：
  1. `main`；
  2. 所有非内置单元的 decl（用户代码整体保留）；
  3. `*.shim.h` 中出现的 `ct_<Type>_<method>` 名称（当前 `Str.shim.h` 为 0，规则要保留）；
  4. 用户单元 `#ct-raw` / raw 文本里按名字提到的运行时符号；
  5. 现有实例/层配对强制的闭包（`setup_builtin_live` 的规则保持不变）。
- **边**：`TE_CALL`（自由函数/静态方法）、`TE_DISPATCH`（接口调用 → vtable 槽 → impl 方法）、`TE_TYPE_REF`（按值类型要保留其 Drop/retain/生命周期函数）、`TE_INSTANTIATE`。
- **保守规则**：调用目标无法解析为唯一 decl（`approximate`、同名多候选、宏/raw 文本）时，**保留目标单元的全部 decl**；宁可不裁，不得错删。
- 结果是一张「保留的运行时 decl 集合」，作为 `LModulePlan` 的元数据交给发射器；不在发射器里重新扫 AST。

### 3.2 发射器：按保留集合跳过

- 内置层的自由函数、`impl` 方法与 `Drop` 体：不在集合内则不打印定义，也不打印原型。
- 用户单元：行为不变。
- 保留 `ct_str_lit_*` 等静态数据；初始化器引用到的符号自动进根。
- `multi` 与 `single` 共用同一集合；`single` 的运行时折叠段只输出保留项。

### 3.3 vtable

- 内置层类型：该 `(trait, struct)` 无任何 `TE_DISPATCH` → 整表不发射；有派发 → 只为可达槽写指定初始化器，未写槽为 `NULL`。
- 导出/`--lib` 的 vtable 保持整表；不改变 `.abi.h`。
- `Drop` / `Handback` 没有 vtable（特殊通道），按隐式 drop/retain 调用点判断；只要该类型仍按值使用，保守保留。

### 3.4 门禁与红绿

- 先由 [TEST-31](../testing/test31-emit-size-budget.md) 的 `emit_size` 夹具出红（当前 `hello_str` 636 > 150）。
- 实现后转绿；golden 由编译器重生成后人工核对，REV 逐条签收；不手写 `.expected.*`。

## 4 验收判据

| # | 判据 | 命令 / 阈值 |
| --- | --- | --- |
| A1 | `hello_str` 的 `single` ≤ 150 行，运行输出 `Hello, Ct!` | `sh test/ast/emit_size.sh /tmp/sh133`；`single hello_str lines <= 150` 且 `stdout == Hello, Ct!` |
| A2 | `hello_str` 的 `multi`：用户 `.c` ≤ 60 行、`ct_runtime.c` ≤ 150 行 | 同上；`multi user <= 60`、`multi runtime <= 150` |
| A3 | `hello_lit` 的 `single` ≤ 30 行、`multi` 运行时段 ≤ 30 行 | 同上 |
| A4 | 未触达符号的定义数为 0：`ct_String_len`、`ct_String_slice`、`ct_String_copy`、`ct_String_concat`、`ct_Str_byte_index_of`；已触达的 `ct_String_println`、`ct_String_release`、`ct_String_as_str` 存在 | `grep -cE '^(static )?(struct (String|Str)|int|void|char \*) ct_String_(len|slice|copy|concat)\(' <runtime>` = 0；正向符号 `grep -c` > 0 |
| A5 | 无派发的 vtable 不发射；部分派发只初始化可达槽 | `test/ast/emit_size/trait_vtbl.ct`：无派发用例 `grep -c '_vtable = {'` = 0；部分用例只有被调用方法名出现 |
| A6 | 行为不变：同一批夹具裁剪前后 stdout/stderr/退出码一致，ASan/UBSan 0 报告 | `diff <(before) <(after)` 为空；sanitizer 运行无输出 |
| A7 | `--lib` ABI 不变：`nm -g --defined-only` 白名单与 `.abi.h` 不变 | `sh test/ast/sh131_portability.sh` 全绿；`diff` `.abi.h` 为空 |
| A8 | 确定性：同输入两次输出到不同目录，路径归一后逐字节一致 | `cmp` 为空（TEST-30 G3 同规则） |
| A9 | 全量门禁零失败；`--emit-c` golden 更新由 REV 签收；普通 `ct build` 每单元 `.c` 未改 | `bash selfhost/check-all.sh 2>&1 \| tail -3`；`git diff --stat` 只含 emit 路径与 golden |

## 5 风险与依赖

- **错删风险**：函数指针、raw C 文本、shim 间接调用、静态初始化器。处置：§3.1 的根 + `approximate` 保守规则；A6 行为对比。
- **C 宿主直接调用运行时 API**：`--emit-c` 不是稳定 ABI；声明面会随裁剪缩小。需要整面时用 `--lib`。在 CHANGELOG「已知边界」写明。
- **逐字节口径**：本卡明确放弃 `--emit-c` 产物的逐字节不变（这正是目的）；授权见 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)。普通 `ct build` 不改，`--lib` ABI 不改；不把 B-3 的导出布局豁免外溢到运行时/普通代码生成。
- 依赖 [TEST-31](../testing/test31-emit-size-budget.md) 提供预算夹具；没有门禁就不收口。
- 与 [SH-134](sh134-core-unit-split.md) 的顺序：本卡先做；拆分是实测后的条件项。

## 6 范围外

- 不裁用户单元；不做跨 `--lib` 消费方的链接期裁剪。
- 不处理 compile 模式（`ct hello.ct --emit-c=single`）把 `*.shim.h` 整段展开的 910 行问题；该路径另立卡。
- 不改 `ct build` 默认每单元产物、`.abi.h`、诊断码、语言语义与运行时行为。
- 不做 LTO / `-ffunction-sections` 的构建命令改写（用户可自行加；见 REQ 的 P0 缓解）。

## 7 DEV 处置（v1.2.6 代码生成批）

实现位置：`selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct` 的
`ct_amalgam_trim_runtime` / `ct_amalgam_trim_vtables` / `ct_amalgam_trim_single`，
由 `Module::br_amalgam` 在 `--emit-c` 两种形态写完后调用。`--lib`、普通
`ct build`、compile 模式都不走这条路径。

做法（保守的 decl 级名字闭包，作用在发射器已产出的顶层 C 项上）：

- 用户单元不裁函数/方法；只对 `*_vtable` 表做「无引用整表不发、只保留被调用槽」，
  被裁空的用户静态方法加 `__attribute__((unused))` 保持 C 无告警；
- 运行时的声明/定义按名字闭包保留：用户代码、raw/shim 文本、已保留项里的标识符
  都成为根；同名多候选或无法解析时保留（宁多勿少）；
- 类型/前置声明/预处理行一律保留；vtable 的槽以 `->slot(` / `.slot(` 调用点为根；
- `multi` 与 `single` 共用同一名字闭包，`single` 的用户段先做 vtable 裁剪，运行时段
  再按用户段闭包裁剪；
- 空行折叠，输出稳定（同输入两目录逐字节一致）。

机制偏差（须 REV 判定）：本卡 §3.1 要求把可达性放进 `TGraph` 的 decl→decl 图。
本次实现停在「发射产物顶层项」的 decl 粒度闭包，未改 `TGraph.h.ct`；现有 TGraph
只到 unit→layer，且 `LModulePlan` 以符号/节点行承载，未承载 decl 名。若 REV 要求
图必须落在 TGraph，本提交的裁剪器可作为消费端保留，另开重构把 keep-set 移入图。

证据（`baseline: 2826ed3b9`，最终 seed 构建的 ct）：

```console
$ bash selfhost/check-emit-size.sh /tmp/emit-size ./.temp/ct-final
check-emit-size: OK (37 checks)       # exit 0
$ sh test/ast/lib_contract.sh ./.temp/ct-final
lib-contract: OK (27 checks)          # --lib 全量面未变
$ bash selfhost/check-seed.sh
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

`--emit-c` golden 由编译器重生成后人工核对（`test/goldens/ast/sh130/*`：
multi `ct_runtime.c` 555→69 行、`ct_runtime.h` 57→43 行、single 553→98 行），
`test/modules/p39_lib/baseline.sha` 的 3 条 `ct_runtime.h` 哈希随裁剪更新；
`test/ast/sh120_split.sh` 的 U16 路径断言改为只要求 String/U16String/Vec
（Str/U16Str 在该路径上确为死 decl）。

## 8 REV 复核与收口（2026-12-04，DCE 批次）

独立复核报告：[2026-12-04 DCE 批次复核](../../docs/reviews/2026-12-04-dce-batch-rev.md)。
结论：**verified（机制偏差接受）**；A1–A9 全部通过。REV 以冻结 seed 独立复跑：
`check-emit-size: OK (37 checks)`、`lib-contract: OK (27 checks)`、
`sh131-portability: 26 passed, 0 failed`，并用基线 `2826ed3b9` 的 seed 复现红侧
（636 / 610 行、8 + 2 个死符号、无派发 vtable 仍发射）。

### 8.1 机制偏差（REV 接受）

keep-set 落在发射产物的 decl 级名字闭包（`RuntimeAmalgam.h.ct` 的 `tr_trim_core` 等），
未建 §3.1 的 TGraph decl→decl 图、未挂 `LModulePlan`。REV 判为**接受**：D-038 的
不变式是「自用面按入口可达性裁剪、契约面全量」，不是「图必须叫 TGraph」；闭包是
**过近似**（名字出现即保留、类型/前向/预处理恒保留），不会错删；TGraph 重构的收益是
消除下列残余，风险与工作量不在 `v1.2.6` 收口前追加。若将来要求图化，另开重构卡，
不改变本卡验收结论。

### 8.2 已登记边界 U2：声明/定义同裁只对 `ct_runtime.h` 成立

`--emit-c` 的用户段仍固定带 `extern void ct_U16String_Drop_drop(void *self);`
（`hello_str` / `hello_lit`，运行时段均无定义）与
`extern void ct_String_Drop_drop(...)`（`hello_lit` 无定义）；§1.3 的「声明与定义
一起裁」只对 `ct_runtime.h` 成立。该行在基线就存在，**不是本卡引入的回归**；真正的
修法是把 keep-set 移入 `LModulePlan`（§3.1 原机制），建议另立卡，不在本批扩面。
本卡不声称「无声明-无定义」已全量成立，也不把它写成「已修复」。

### 8.3 卡文修订 U3：用户 vtable 按 `--emit-c` 同口径裁剪

原 §1.4「仅对内置层的表生效」与 TEST-31 §1.5 的用户 trait 夹具、D-038 §2.5 规则 1
及实现（`--emit-c` 裁用户表）冲突。按 REV 建议修订 §1.4、不回退实现：`--emit-c`
两种形态都裁用户表；`--lib` 整表全量；默认 `ct build` 只裁内置层。修订后卡文与
[TEST-31](../testing/test31-emit-size-budget.md) / [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 一致。

### 8.4 红证 sha 登记 U4：侧支提交，逐文件相同

本批 issue / 提交引用的部分红证 sha 在侧支（`issue/sh133`、`issue/sh135`、
`issue/reachfix`），不在本树 HEAD 祖先；树干上的实际提交：

| 引用 sha（侧支） | 实际树干提交 |
| --- | --- |
| `2b50418b9`（TEST-31 红） | `93886c7bd` |
| `94a9761b4`（SH-135 红） | `d4401dd4a` |
| `b6254dc1f`（SH-136 红） | `611f39858` |

两侧文件逐字节相同；T-7 的父提交关系在树干上成立（SH-135 / SH-136）。TEST-31 红证
与 SH-133 实现之间隔着 TEST-32 的测试提交，属批次内顺序，不影响产品结论。此处如实
记账，不追改已提交的卡片正文。

### 8.5 结论

`--emit-c` 的 decl 级 DCE 在仓库内落地并复核通过，状态置 **`verified`**；版本仍
`1.2.6`，`1.3.0` 仅处于「仓库内已准备」，**未 bump、未 tag**；发布动作由所有者手工执行。
