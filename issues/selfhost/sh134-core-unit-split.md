# SH-134 · 拆分 `lib/core` 的 `String` / `Vec` 大单元（条件项）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/module 的 BuiltinLayer / Driver、lib/core 源码组织） |
| 定性 | 库结构与单元活性；不改语言语法、运行时行为与导出 ABI |
| 严重度 | **Medium（P2；只有 SH-133 后仍有体积缺口才执行）** |
| 锚点 | `7cfdb2a3a`（v1.2.6）；`lib/core/String.h.ct` 629 行、`Vec.h.ct` 734 行 |
| 状态 | **rejected** |
| 窗口 | **v1.2.6**（代码生成批；排在 [SH-133](sh133-emit-c-dead-code-elimination.md) 之后） |
| 负责人 | DEV（module/BuiltinLayer + lib/core）；REV（ABI 与 golden 签收）；VERIFY（按需加载证据） |
| 依据 | 活性判定是单元级；`String.h.ct` 一个文件同时装着 `String` 布局/生命周期、打印、切片、转换、查找和 `impl Str` 扩展。拆小后现有单元级活性即可少拉很多 |
| 关联 | [SH-133](sh133-emit-c-dead-code-elimination.md)、[TEST-31](../testing/test31-emit-size-budget.md)、[SH-126](sh126-selfhost-large-unit-split-backlog.md)、[SH-120](sh120-str-string-split.md) |

## 1 执行条件（先测后拆）

> 2026-12-04 实测结论：执行条件 1 成立（TEST-31 预算已达标、`ct_runtime.c` 无非导出
> 死定义），按该条把本卡转 `rejected`；拆分收益实测为零，数据与裁定见 §7。

本卡是**条件项**，不是 SH-133 的前置：

1. SH-133 落地后，若 [TEST-31](../testing/test31-emit-size-budget.md) 的 `hello_str` / `hello_lit` 已达标，且 `ct_runtime.c` 中已无非导出的死定义，则**不执行拆分**，以实测数据把本卡转 `deferred` 或 `rejected`；
2. 若仍超预算，或剩余缺口来自「用户/导出单元保留」而 SH-133 不能裁，则执行本卡；
3. 不为拆而拆：每个新单元必须有一个正例证明它只在对应 API 使用时才被加载。

## 2 现状与约束

- 内置层是**固定槽表**：[BuiltinLayer.h.ct](../../selfhost/ct-ast/frontend/module/BuiltinLayer.h.ct#L25-L44) 固定 9 个 slot（Vec/Option/Result/Str/String/U16Str/U16String/Box/map）；compile 模式加载循环固定 8 个（[Driver.h.ct](../../selfhost/ct-ast/tool/driver/Driver.h.ct#L229-L234)）；`br_emit` 的 header 列表上限也是 9（[Module.h.ct](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5324-L5337)）。
- 因此「加一个单元」不是只加文件：要同步扩槽表、加载循环、`ct_unit_needs_layer` 配对、liveness 行与 header 列表；任何一处漏改都会让新单元永不加载或永远加载。
- `String.h.ct` 目前至少包含：`impl Str`（扩展）、`impl String`（布局/生命周期 + 打印/切片/转换/查找）、`impl Drop for String`、`impl<V> Map<String, V>`。`Vec.h.ct` 同理含容器主体与大量扩展。

## 3 处置

1. **切分**（只在执行条件成立时）：
   - `String` 基础单元：布局、`ct_str_alloc`、`retain`/`release`/`copy`/`drop`/`refs`/`len`；
   - 文本/打印单元：`as_str`/`get`/`char_at`/`byte_slice`/`cstr`/`print*`/`write`/`puts`；
   - 转换/查找单元：`to_string`/`concat`/`byte_index_of*`；
   - `impl Str` 扩展仍归 `Str` 侧；`impl<V> Map<String, V>` 归 map 侧。
2. **槽表扩展**：`BuiltinLayer` 的 slot 数从 9 扩到实际数量；`g_layer_files`、`Driver::load_builtin` 的固定 8、`Module::br_emit` 的 `bu[9]`/`bh[9]`、`builtin_layer_*` 的边界与 `tgraph_builtin_live` 的 `live[]` 同步；槽顺序写入卡内表格，禁止隐式依赖。
3. **ABI 不变**：`String` 的布局、`ct_String_*` 符号名、`.abi.h`、`--lib` 的 `nm` 面全部不变；只是定义搬到不同单元。
4. **分批**：每个单元一次提交，按 SH-126 的 J1–J8 判据（函数体哈希集合不变、无新 import 环、`check-seed` 两轮）；先 `String` 后 `Vec`。

## 4 验收判据

| # | 判据 | 命令 / 阈值 |
| --- | --- | --- |
| A1 | `hello_str` 只加载基础 + 文本/打印 + `Str` 视图相关单元；`--emit-c=multi` 的 `ct_runtime.c` ≤ 120 行 | `sh test/ast/emit_size.sh /tmp/sh134`；`multi runtime <= 120` |
| A2 | **按需加载**：只用 `String.len()` 的夹具不出现 `ct_String_print*` / `ct_String_slice` / `ct_String_cindex_of` 所在单元的定义；只用 `slice()` 的夹具不出现打印单元 | `grep -c` 对应符号 = 0；两个正例各自有断言 |
| A3 | `String` 布局与符号名不变：`struct String { char *ptr; int len; }`、`ct_String_*` 名称集合与拆分前一致 | `diff` 拆分前后 `nm -g --defined-only` 的 `ct_String_*` 集合为空；`.abi.h` 相同 |
| A4 | 无重复 `impl`、无新 import 环；`ct check` / `ct build` 对全部 `lib/core` 正例通过 | `bash selfhost/check-ast.sh 2>&1 \| tail -3`；环检查脚本 0 |
| A5 | 自举与确定性：`check-seed` 两轮逐字节一致；goldens 重新生成后 REV 签收 | `bash selfhost/check-seed.sh`；`check-goldens-ast` 全绿 |
| A6 | 普通 `ct build` 与 `--emit-c` 两形态都能构建并运行；失败时诊断仍在 Ct 阶段 | `bash selfhost/check-all.sh 2>&1 \| tail -3` |

## 5 风险与依赖

- **槽表改造面大**：漏改任何固定循环会让新单元不可达；用 A2 的按需加载正例兜底。
- **顺序依赖**：必须在 SH-133 的实测之后决定是否执行；SH-133 已覆盖大部分死代码时，本卡的收益主要是编译期与源码可读性，不足以单独承担槽表改造风险。
- 与 `battle/unit-parity-1` 的 B-3 无关：不改 ABI/逐字节承诺，只改单元组织；golden 变化按本批口径签收。
- 属于 `lib/core` 公共源码组织变更，需在 CHANGELOG 说明「无 API/ABI 变化」。

## 6 范围外

- 不拆 `Vec` 的模板/实例机制，不改 `Vec` 布局与元素胶水。
- 不改 `Map` / `Box` / UTF-16 的既有拆分边界。
- 不为缩小产物而删任何公开 API 或改变诊断。

## 7 收口（REQ，2026-12-04，DCE 批次）

REV 独立复核实测（报告：[2026-12-04 DCE 批次复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) §7；
SH-133 / SH-135 / TEST-31 均已 `verified`）：

| 执行条件 | 实测 | 判定 |
| --- | --- | --- |
| TEST-31 预算已达标 | 126/140、28/40、91/110、20/25、3/10 | 成立 |
| `ct_runtime.c` 无非导出的死定义 | 5 个定义（`ct_str_view`、`Drop_drop`、`as_str`、`println`、`release`）全部被保留项按名引用/保守 Drop；只剩静态 `ct_str_live` 与用户段 extern 声明 | 基本成立（残余不可由拆分消除） |
| 拆分能带来按需收益 | 只调 `len()`：runtime 69 行，只含 `ct_String_len`/`release`/`Drop`；只调 `byte_slice()`：97 行，无打印单元 | **decl DCE 已达成，拆分无额外收益** |

**结论：`rejected`（作为本批的体积杠杆，不执行拆分）。理由：**

1. **按需已达成**：SH-133 的 decl 级 DCE 已让 `len`-only / `slice`-only 的产物只带
   真正用到的运行时（69 / 97 行），A1 / A2 在不拆分的当前树上已满足；拆分不再带来
   可观测的体积或加载收益。
2. **风险与收益不对称**：拆分要同步扩 9 槽表、`Driver::load_builtin` 的固定 8、
   `Module::br_emit` 的 `bu[9]`/`bh[9]`、`ct_unit_needs_layer` 配对、liveness 行与
   header 列表；任何一处漏改都会让单元不可达或永远加载，而收益已被 DCE 覆盖。
3. **不为拆而拆**：本卡 §1.3 要求每个新单元有「只在对应 API 使用时加载」的正例；
   当前 decl DCE 已用同一批夹具证明按需，无需再以源码组织承担该证明。

**不沿用本卡的条件结论。** 若将来预算目标低于当前 69–97 行，或明确以源码组织 /
编译期为目标，另立卡并以新的实测重新论证；届时再评估槽表改造。本卡不因 `rejected`
删除原文，条件与判据保留作历史依据。
