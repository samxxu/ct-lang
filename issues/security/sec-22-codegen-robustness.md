# SEC-22 · 生成 C 的转义/mangle/保留名缺口

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（codegen） |
| 定性 | 产物健壮性：非法 C/碰撞/透传 |
| 严重度 | **Low（S3）** |
| 优先级 | **P2（v1.2 本迭代；2026-12-01 改判）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [EmitShell.h.ct](../../selfhost/ct-ast/backend/emit/EmitShell.h.ct)、[ParseSupport.h.ct](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct)、[Symbols.h.ct](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct) |
| 任务卡 | [F19a](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F19a；2026-12-01 改判 v1.2 本迭代） |
| 报告项 | [§6.2](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

trigraph/裸换行生成非法 C；mangle 碰撞；C 关键字/宏名/保留前缀/attribute 透传无诊断。

## 证据

`??/` 吞闭引号；裸换行 cc 报 `missing terminating "`；`a::b::c` 与根 `a_b_c` 都生成 `a_b_c`；`inline`/`NULL`/`__attribute__((constructor))` 原样发出。

## 根因

emit 层未转义/未消歧；mangle 只做分隔符替换；无保留名诊断。

## 修复建议

转义或拒绝 trigraph/裸换行；mangle 加长度或哈希；关键字/宏/保留前缀诊断或改写；attribute 至少诊断。

## 验收判据

`b1_tri`/`b1_nl` 安全生成或拒绝；`b2_ns`/`b2_root` 不再碰撞；`b2_id_inline` 有诊断；`check-warnings` 绿。

## 处置

- 已实现（2026-12-01）：字面量中的裸换行与连续 `??` 被拒（`E-PARSE-017/018`）；声明名为 C 关键字/标准宏（`inline`、`NULL`、`errno` 等）被拒（`E-PARSE-021`）；`test/ast/p_sec19a.sh` 覆盖。
- 残余（未完成，保持 S3）：命名空间 `a_b_` 与根 `a_b_c` 的 mangle 碰撞未改命名（生成 C 命名契约冻结），也未对 `__attribute__` 透传加诊断。2026-12-01 改判：**不再推迟到下一迭代，v1.2 本迭代按 Battle 复审的方案 B 实现**；提交 `6fb84aa6` 只覆盖字面量/关键字。

## 关联

- 任务卡 F19a（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.2（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：v1.2 本迭代（B3++，P2；2026-12-01 改判）


## Battle 结论（2026-12-01，待 editor 签收）

**先纠正两处事实（editor 复核）**：
- `b2_id_inline` 是 `int inline = 1;`，当前 HEAD 已报 `E-PARSE-021`，不是残余。
- `b2_both.ct` 不是同 C 名碰撞：`namespace a::b;` 之后的根声明 `a_b_c` 也被加前缀，实际发射 `a_b_a_b_c`，与 `a_b_c` 不同。真正的碰撞是**跨单元**：`b2_ns.ct`（`a::b` 的 `c` → `a_b_c`）与 `b2_root.ct`（根 `a_b_c`）分别编译后，链接期 duplicate symbol；同单元的真碰撞夹具应把根声明放在 `namespace` 之前。
- 真实残余 2：`int __attribute__ = 1;` 仍 rc=0 并原样发出；属性语法（`54_attribute`）必须继续可用。

**采用方案 B：保留现有 C 名，增加“C 名 → 源限定名”登记与冲突诊断。**
- 不改 mangle。理由：长度前缀/下划线转义/`__ct_ns_` 都会改所有命名空间符号，违反“生成 C 命名契约冻结”，goldens/ABI 全变，需 ADR；S3 不值得。
- 在 `Symbols.h.ct` 增加 `CNameRow{ cname, src, file, line, linkage }` + 开放寻址索引（仿 `tindex`，避免二次方）；`ns_src` 保存 `a::b` 形式。
- **作用域（editor 修正）**：外部/pub 名进程序级表，`ct build` 起始 reset；`static`/单元内名进单元级表，随单元 reset。这样两个单元各自的 `static helper` 不会误撞。
- 登记点：`add_func`、`declare_global`/`declare_const`、struct/union/enum tag、typedef、trait。
- 同单元同 C 名但源名不同 → `E-PARSE-022`；跨单元仅双方外部链接时报；同源重复声明/re-export 放行。
- **主张方裁定（battle）**：原验收“`b2_ns`/`b2_root` 不再碰撞”限定为**同一次 `ct build` 调用**，由程序级表在调 `cc` 前拦住；两者分别独立编译再链接仍由 `cc` 报 duplicate symbol，作为残余（不改 ABI 就无法消除）。该裁定由主张方在 2026-12-01 的 battle 中做出，不是用户裁决；执行方不得再自行降级。
- `__attribute__` 作为声明标识符：把 `__attribute__`、`__asm__`、`__typeof__`、`__inline__`、`__restrict`、`__volatile__` 加入现有 `E-PARSE-021` 关键字/宏拒绝表；**不**在本卡扩大到所有 `__*`（保留名清单封闭，需 ADR）。属性语法不动，`54_attribute` 必须继续绿。

**验收**：
- 同单元夹具：根 `int a_b_c()` 写在 `namespace a::b;` **之前**，用 `ct check`（不走 build 的 ns-root 校验）→ `E-PARSE-022`。
- 跨单元：按仓库 ns-root 布局把 `b2_ns.ct` 放到 `a/b/`，`b2_root.ct` 带 `main`，用 `--ns-root` 指向该根构建 → 调 `cc` 前报 `E-PARSE-022`；分别独立编译再链接 → ld duplicate symbol（文档写明残余）。
- 回归不得误报：`namespace a::b;` 在前、根 `a_b_c` 在后的现有写法（实发 `a_b_c` + `a_b_a_b_c`）；两个单元各含 `static helper`。
- `b2_id_inline` 保持 `E-PARSE-021`；`int __attribute__ = 1;` 报 `E-PARSE-021`；`test/ast/54_attribute` 绿。
- 正常命名产物逐字节不变；`check-ast`、`check-warnings`、`test/ast` 全绿；`docs/diagnostics/codes*.md` 同步。

**残余**：跨进程/分别编译的同名碰撞仍依赖链接器；程序级表只覆盖同一次 `ct build`；attribute 警告不做，只做声明名拒绝。



**Editor 签收**：ACCEPT（2026-12-01，独立 subagent）。执行约束：按 owner 改判（同一次 `ct build`）执行，不得再降级；不得改 mangle/ABI。

## 复核（REV，2026-12-01）：**不签收**

独立复核基线 `5009c593` + 工作区修复树。`p_sec19a.sh` 8/0 覆盖了字面量/关键字部分，但本卡「处置」自述仍保留两项未完成：

- 命名空间 `a_b_` 与根 `a_b_c` 的 mangle 碰撞未改命名；
- `__attribute__` 透传未加诊断。

而验收判据明确要求 `b2_ns`/`b2_root` 不再碰撞、`b2_id_inline` 有诊断。故本轮不签收，维持 `open`（S3 残余）；其余项已由 `p_sec19a` 覆盖。

## Battle 复审定稿（2026-12-01 v2，主张方；v1.2 本迭代）

**复审裁定：维持方案 B，v1.2 本迭代实现。** 本轮重新对比了两条替代路线，均否决：

- **方案 D（emit/build 期 C 名审计）**：顶层 C 名分散在 `EmitExpr`/`EmitHeader`/`EmitDecl`/`EmitShell` 多处，没有统一入口；增量构建会跳过缓存单元；`ct check` 根本不跑 emit，覆盖不了验收。不可行。
- **改 mangle/加别名**：`stable-subset` 32/39/93 冻结自 v1.0 的生成 C 名；长度前缀、下划线转义、`__ct_ns_` 都会改命名空间符号 ABI，别名也无法让两个源名同时保留旧名。只能走 ADR+MAJOR，不在 v1.2 范围。
- **新证据**：跨进程同名不一定由 ld 报错；Apple clang 下未初始化全局可能作为 common symbol **静默合并**。因此不能把链接器当兜底，必须在本 build 内登记报错。

### 事实核对（2026-12-01，当前 seed 实测）

- `b2_id_inline` 是 `int inline = 1;`，当前 seed 已报 `E-PARSE-021`（rc=1）；此项不是残余。
- `b2_both.ct` 先 `namespace a::b` 再根 `a_b_c` 时，根声明也被加前缀，实际发射 `a_b_a_b_c`，不冲突。真同单元碰撞要把根 `a_b_c` 写在 `namespace` **之前**；当前 `ct check` 放行，`ct build` 到 cc 才报 redefinition。
- 跨单元 `b2_ns.ct` + `b2_root.ct` 一起 `ct build` 时，ld 报 `duplicate symbol '_a_b_c'`；分别独立编译再链接不保证报错（见上）。
- `int __attribute__ = 1;` 仍 rc=0 并原样发出；这是真实残余 2。

### 可执行步骤

1. **保留名硬错（6 个 GNU 拼写）**：在 `[ParseSupport.h.ct:277-280](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct#L277-L280)` 的 `bad[]` 加入 `__attribute__`、`__asm__`、`__typeof__`、`__inline__`、`__restrict`、`__volatile__`；在**所有声明名引入点**调用 `name_c_reserved`：函数名、全局/局部变量、参数名、struct 字段名、tag、typedef、trait。现有 `Parser.h.ct:2294`、`Parser.h.ct:2396`、`Stmt.h.ct:2741` 只是下限。**不改属性语法**，`test/ast/54_attribute` 与 `#ct-raw` 必须继续绿。
2. **保留族 warning**：新增 `W-NAME-002`，对 `__*` / `_[A-Z]*` 但不在 6 个硬错表中的声明名给 warning；`__ct_` 仍为硬错。全族硬错需要 ADR 扩封闭清单，本迭代不升。
3. **登记结构**：在 build 级上下文（`Driver`/`Module`，不能只放 per-unit `SymbolTable`）增加 `CNameRow { const char *cname; const char *src; const char *file; int line; int space; int linkage; int unit; }` 与开放寻址索引，仿 `tindex` 增长；`ct build`/`ct check` 起始 reset。`space` 区分 tag 与 ordinary；`linkage` 区分 `static` 与外部；`unit` 记录来源单元。**增量构建**命中缓存时，必须从缓存元数据恢复全部 unit 的声明清单，或在 emit 前对全部 unit 做一次审计；只登记本次解析的 unit 会漏掉“新 unit + 缓存 unit”的碰撞。
4. **源名**：Parser 目前只有 `ns`（`a_b_`）；增加 `ns_src`（`a::b`）并在进入/退出 namespace 时同步，登记时把 `ns_src + name` 作为 `src`，不要从 `cname` 反解。
5. **登记点**：在算出 qname 后、写入符号表前调用 `cname_claim()`：`[ParseSupport.h.ct:821 add_func](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct#L821)`、`[Symbols.h.ct:1615 declare_global](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L1615)`、`[Symbols.h.ct:1680 declare_const](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L1680)`，以及 `Parser.h.ct:3477/3736/4158/4213` 的 struct/union/enum tag、typedef、trait 分支。必须在 `add_func` 按 C 名合并行之前登记，否则同单元碰撞会被符号表吞掉。
6. **冲突策略**：同单元同 `cname` 但 `src` 不同 → `E-PARSE-022`；跨单元双方外部链接 → `E-PARSE-022`；同源重复声明/re-export 放行；跨单元至少一方 `static` 放行；tag 与 ordinary 不同 space 放行。错误消息同时给出两个源名、共同 C 名与首处位置，例如：`'a::b::c' and 'a_b_c' both generate the C name 'a_b_c' (first at b2_root.ct:1); rename one`。
7. **码表**：`[Diag.h.ct:58](../../selfhost/ct-ast/tool/diag/Diag.h.ct#L58)` 增加 `E-PARSE-022` 与 `W-NAME-002` 的固定短语映射；同步 `docs/diagnostics/codes.md`、`codes.en.md`。
8. **实现顺序**：第 1 步（6 个硬错）可独立先行；第 2 步 warning 与 3–7 的登记分开测试。每步都必须 `gen-seed.sh` 重生并过 `check-seed.sh`。

### 验收

- 同单元：根 `int a_b_c()` 写在 `namespace a::b` **之前**，`ct check` 或 `ct build` 报 `E-PARSE-022`，且在调用 `cc` 之前退出。
- 跨单元：`b2_ns.ct` 放到 `a/b/`，`b2_root.ct` 在根，`ct build a/b/b2_ns.ct b2_root.ct --ns-root .` 在 `cc` 之前报 `E-PARSE-022`；分别独立编译再链接**不保证**由 ld 报错，记为残余，不得声称编译期覆盖。
- `b2_id_inline` 保持 `E-PARSE-021`；`int __attribute__ = 1;`、参数/字段/tag/typedef 中的 `__attribute__` 均报 `E-PARSE-021`；`int __foo` / `int _Bar` 报 `W-NAME-002`；`test/ast/54_attribute` 与 `#ct-raw` 绿。
- 回归不得误报：`namespace a::b` 在前、根 `a_b_c` 在后的现有写法（实发 `a_b_c` + `a_b_a_b_c`）；两个单元各含 `static helper`；`struct T` 与函数 `T` 不互撞。
- 正常命名产物逐字节不变；`check-ast`、`check-warnings`、`test/ast` 全绿；`docs/diagnostics/codes*.md` 同步。

### 残余

- 跨进程/预编译库的同名碰撞不可见；未初始化全局可能作为 common symbol 静默合并，**不能依赖链接器兜底**。程序级表只覆盖同一次 `ct build`，这是不改 ABI 下的硬边界。
- 增量构建若从缓存恢复 unit 却未恢复声明清单，仍可能漏报；实现必须覆盖缓存路径（见步骤 3），并在测试中至少包含“缓存 unit + 新 unit”用例。
- `extern` 名字指向外部 C 符号，当前沿用既有规则不纳入 `name_c_reserved`；`extern int __attribute__` 这类写法若出现，另记处理。
- 全 C 保留族 `__*`/`_[A-Z]*` 本迭代只 warning，不升硬错；升硬错需 ADR 扩封闭清单。
- 本卡不改变 `__attribute__` / `#ct-raw` 的合法属性语法；`constructor`/`section` 等属性本身的运行时风险另记。
- 当前未实现，状态保持 `open`；v1.2 本迭代 B3++ 交付，不进入下一迭代。

## 实施（执行方，2026-12-01，待 REV 复核）

按 Battle 复审定稿 v2 实现，方案 B，不改 mangle/ABI：

1. **保留名硬错**：`ParseSupport.h.ct` 的 `bad[]` 六个 GNU 拼写；新增
   `decl_name_check()` 在所有声明名引入点调用：函数名、全局/局部变量、参数、
   struct/union 字段、tag、typedef、trait、enum 常量（`Parser.h.ct`、`Stmt.h.ct`）。
2. **`W-NAME-002`**：`Diag.h.ct` kind 15 + `ct_name_warn()`；`__*` / `_[A-Z]*`
   但不在硬错表内的声明名发 warning；`__ct_` 仍硬错。
3. **登记结构**：`Symbols.h.ct` 新增 `pub struct CNameRow` 与 `Symbols.cnames` /
   `ncname` / `cnamecap` / `cindex` / `cindexcap`（开放寻址 multimap，仿 `tindex`），
   以及 `cname_claim()` / `cname_reset()` / `cname_src()`；`space` 分 tag/ordinary，
   `linkage` 分 static/外部，`unit` 记来源单元。`cname_reset()` 在 `ct build` /
   `ct check` / 单文件编译起点调用一次，单位重置不清理（跨单元可见）。
4. **`ns_src`**：`Symbols.ns_src` 与 `ns` 在 `parse_namespace` 同步（`a::b` 形式），
   `src = ns_src + "::" + name`，不从 cname 反解。
5. **登记点**：`add_func`（按 C 名合并行之前）、全局变量、`add_type` 的 tag /
   typedef / trait 调用点之前；enum 常量单独登记。`extern` 全局与函数不登记
   （外来 C 符号，沿用卡内残余口径）。
6. **冲突策略**：同单元同 cname 不同 src、或跨单元双方外部链接 → `E-PARSE-022`
   （`Diag.h.ct` 固定短语映射 + `docs/diagnostics/codes*.md`）；同源重复 /
   re-export 放行；跨单元至少一方 static 放行；tag 与 ordinary 不同 space 放行。
7. **增量构建**：核对 `Module.h.ct` 的 `load_unit`，缓存只跳过 emit，**每个 unit
   仍会解析**，因此程序级表天然覆盖“缓存 unit + 新 unit”，无需额外元数据恢复；
   已在代码注释与本节记录该结论。
8. **测试**：新增 `test/ast/p_sec22.sh`（13 项）并接入 `check-ast.sh`：同单元
   E-PARSE-022、namespace 在前的回归、跨单元 `--ns-root` 在 cc 前报错、两单元
   `static helper` 可构建、六个 GNU 拼写全引入点、`__foo`/`_Bar` 的 W-NAME-002。

9. **基线更新**：字段名现在在声明点就报 `__ct_`（此前只在字段使用时触发），
   `test/probes/p86_error_diags.tsv` 中 `reserved_field_name.ct` 的 stderr sha
   重基线为 `58dcbc1a…`（exit 仍为 1，文案不变，位置更早）。
   编译器源码增长使 `docs/history/p88_metrics.md` 的 emitted_after 由 104924
   重基线为 105345（p88_metrics 9/9）。

门禁：`gen-seed.sh` + `check-seed.sh` 两轮字节一致；`check-warnings` 633 项；
`p_sec22` 13/0；`lang46_iface_escape` 15/15；`perf-sec08` 50k 中位 0.215s
（≤5s，t50/t25 = 2.00x）；`check-goldens-ast` 仅 5 项既有 `#include` 边界环境红
（安装版 `ct` 同样红，与本卡无关）。状态保持 `open`，等 REV 复核。

## 复核（REV，2026-12-01）：**verified**

独立复跑基线 `e27c27ab`（实现 `69f0e787`）。`git archive HEAD` 导出干净树到 `/tmp/rev22clean`、`seed-ct.sh build` 自举、断网、未改仓库文件。

| 用例 | 期望 | 实测 | 判定 |
| --- | --- | --- | --- |
| 同单元：根 `a_b_c` 在 `namespace a::b` 前 | `E-PARSE-022`，且调 `cc` 前退出 | `ct check`/`ct build` rc=1，stderr 无 cc/ld 标记 | PASS |
| 跨单元：`a/b/x.ct` + `y.ct --ns-root .` | cc 前 `E-PARSE-022` | rc=1，报文含两个源名与共同 C 名 | PASS |
| 六个 GNU 拼写 × 6 个引入点 | 均 `E-PARSE-021` | 6/6 rc=1 | PASS |
| `inline` / `__foo` / `_Bar` | `E-PARSE-021` / `W-NAME-002`(rc0) | 符合 | PASS |
| 回归：`namespace` 在前 | 发射 `a_b_c` + `a_b_a_b_c` | 一致 | PASS |
| 两单元各含 `static helper` | 构建并运行 | rc=0 | PASS |
| tag 与 ordinary 分 `space` | 不互报碰撞 | 同 C 名放行；两 tag 同 C 名报 022 | PASS |
| `test/ast/54_attribute` / `#ct-raw` | 绿 | `54_attribute` 绿；goldens(allow) 25/25 | PASS |

- `bash test/ast/p_sec22.sh <ct>`：**13 ok / 0 failed**。
- 码表：`docs/diagnostics/codes.md`、`codes.en.md` 均含 `E-PARSE-021`/`E-PARSE-022`/`W-NAME-002`；`Diag.h.ct` 有固定短语。
- seed：`check-seed.sh` 两轮字节一致；`bootstrap` 的 `Diag.c`/`Symbols.c`/`ParseSupport.c` 确实含新串（不是只改 `selfhost`）。
- 门禁：`check-warnings` 631 ok / 0 failed；`CT_C_BOUNDARY=allow check-goldens-ast` 25/25（不加 allow 的 5 项 `#include` 边界红为既有环境问题，与本卡无关）。

**备注（卡内措辞，不影响签收）**：验收第 5 条“`struct T` 与函数 `T` 不互撞”字面不可表达——`add_type` 早于本卡（blame 2026-10-20）就把 tag 注入类型命名空间，`int T(void)` 报既有 `E-PARSE-999 expected a name`，不是 `CNameRow` 产生的误报。本卡真正要守的“不误报”已由 `space` 分域验证；建议后续把该条改写为“tag 与 ordinary 同 C 名不报 `E-PARSE-022`”。

残余照卡：跨进程/预编译库同名碰撞不可见；程序级表只覆盖同一次 `ct build`；`__*`/`_[A-Z]*` 只 warning；不改 mangle/ABI。
