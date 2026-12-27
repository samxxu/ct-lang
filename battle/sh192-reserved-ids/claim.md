# battle/sh192-reserved-ids 主张书（DEV，方案 A）

- 席位：主张（DEV）｜反对：REV｜裁判：EDITOR
- HEAD：`bdf4a8db0`（`git log --oneline -3` 见 E1.1）
- 范围：只写本文件；未改源码、卡、主规范、seed、测试或任何其它文件。
- 结论：**主张 A —— 对生成 C 的 `__ct_*` 命名族做全量迁移，目标拼写选 `ct_int_*`，不做 ABI 例外。** 但必须先承认并量化本案的真实规模：卡面 1,834 是**子串计数**，不是保留标识符计数；当前生成 C 里**以 `__ct_` 开头的 C 标识符为 0**（E1.1/E1.5）。A 因此不是"C99 违规修复"，而是**命名族收敛**（Ct 侧 builtin、发射器旧别名、保留前缀、诊断/测试/决策引用），其收益与成本见 §4/§6，反对方案 B/C 的 steelman 回应见 §5。

## 1. E1 可复现命令与原始输出

### E1.1 当前 HEAD 的 `__ct_` 真实分布（bootstrap = 生成 C 的 seed）

```console
$ cd /Users/samxx/dsh-ws/ct-lang && git log --oneline -3
bdf4a8db0 docs(schedule): 记录 SH-192 前置声明 A 结果与当前 CI
e322a97b5 docs(sh192): 记录前置声明按单元裁剪 A 实现与红绿/门禁
1f1796f4c fix(sh192): SH-192 生成 C 前置声明按单元引用裁剪

$ grep -rhoE '\b__ct_[A-Za-z0-9_]*' bootstrap/ | sort | uniq -c | sort -rn
     20 __ct_
      1 __ct_elem_retain
      1 __ct_elem_release
      1 __ct_elem2_retain
      1 __ct_elem2_release
      1 __ct_Box_payload_release
      1 __ct_Box_copy

$ grep -rho '__ct_' bootstrap/ | wc -l
     146

$ grep -rnE '\b__ct_[A-Za-z0-9_]*' bootstrap/
bootstrap/ct-ast/EmitterCore.c:61:    if ((((!strncmp(name, "ct_", 3)) || (!strncmp(name, "_ct_", 4))) || (!strncmp(name, "__ct_", 5))))     {
bootstrap/ct-ast/BuildChecks.c:547:    if ((((strncmp(s, "ct_", 3) == 0) || (strncmp(s, "_ct_", 4) == 0)) || (strncmp(s, "__ct_", 5) == 0)))     {
...（全部 26 个 token 都在 C 字符串字面量内；其余行见 E1.6）
bootstrap/ct-ast/Symbols.c:488:        return _self->owner->cnames.__symbols_cnameops_vptr->fail(&_self->owner->cnames, "identifier '__ct_' is reserved for the compiler");
```

即：`bootstrap/` 中所有以 `__ct_` 开头的 token 均为**字符串字面量**（诊断文案或旧别名比较），**不是 C 标识符**；生成 C 中不存在 `__ct_*` 形式的函数/变量/类型声明。

### E1.2 子串 1,834 的来源：v1.7.11 同一命令对照

```console
$ git grep -o '__ct_' v1.7.11 -- bootstrap | wc -l
1860

$ git grep -h '__ct_' v1.7.11 -- bootstrap | grep -oE '\b__ct_[A-Za-z0-9_]*' | sort | uniq -c | sort -rn
     20 __ct_
      1 __ct_elem_retain
      1 __ct_elem_release
      1 __ct_elem2_retain
      1 __ct_elem2_release
      1 __ct_Box_payload_release
      1 __ct_Box_copy

$ git grep -h '__ct_' v1.7.11 -- bootstrap | grep -oE '\b__ct_[A-Za-z0-9_]*' | wc -l
      26
```

对照结论（J-1）：

- 卡面「本地实测 1,834（报告基线 1,860）」与 v1.7.11 的**子串**计数 1,860 精确对上；而**标识符起始**计数在 v1.7.11 与当前 HEAD 都是 26，且这 26 个全在字符串字面量中。
- 1860→146 的大幅下降与 SH-192 前置声明切片（`1f1796f4c`）对得上：被删的 142,290 行重复前置声明里大量是 `struct Vec_...__ct__...;` 这类**内部子串**（`__ct_` 是类型参数 mangle 的中间标记，如 `Vec_grammar__ct__mem2__arg`），它们从来不是 C99 保留标识符（标识符以 `Vec_` 开头）。
- 因此 1,834 混入了：(a) 前置声明重复；(b) mangle 内部标记。**J-1 的可复现计量应以「标识符起始」为准。**

### E1.3 Ct 侧 builtin 与 seed 的分布（A 的真实工作面）

```console
$ grep -rhoE '\b__ct_[A-Za-z0-9_]*' lib/ | sort | uniq -c | sort -rn
     24 __ct_elem_release
     17 __ct_elem_retain
      4 __ct_elem2_release
      3 __ct_Box_payload_release
      2 __ct_elem2_retain
      1 __ct_Box_copy

$ git grep -c '__ct_elem' v1.7.11 -- bootstrap lib
v1.7.11:bootstrap/ct-ast/EmitWriters.c:4
v1.7.11:lib/core/Option.h.ct:5
v1.7.11:lib/core/Result.h.ct:11
v1.7.11:lib/core/String.h.ct:6
v1.7.11:lib/core/Vec.h.ct:24
```

5 个库文件 51 个 token 是 Ct 源码里的**发射器内建名**（`__ct_elem_retain` 等），发射时被改写为按实例的 `static` helper（如 `Vec_grammar__ct__mem2__arg__elem_retain`），**不会**以 `__ct_*` 标识符出现在 C 里。

### E1.4 ABI / 导出面无 `__ct_`

```console
$ grep -rln "__ct_" $(find test docs selfhost -name '*.nm' -o -name '*.abi.h' -o -name 'expected.nm' 2>/dev/null) 2>/dev/null
（无输出，exit 1）
```

`.abi.h`、`expected.nm`、p39 夹具中均无 `__ct_*`；SH-131 之后生成的函数/方法/数据符号已是 `ct_*` + `static`（内部）/导出面，`__ct_*` 不是 ABI。

### E1.5 剩余 C99 保留标识符（全量清点，J-2 事实）

```console
$ grep -rhoE '\b__[A-Za-z0-9_]+' bootstrap/ | grep '_vptr$' | wc -l
    7495

$ grep -rhoE '\b__[A-Za-z0-9_]+' bootstrap/ | grep '_vptr$' | sort -u | wc -l
     181

$ grep -rhoE '\b__arg[0-9]+' bootstrap/ | wc -l
       0

$ grep -rhoE '\b__[A-Za-z0-9_]+' bootstrap/ | sort -u | grep -vE '_vptr$|^__arg[0-9]+$|^__(attribute__|asm|asm__|atomic|atomic_[a-z_]+|VA_ARGS__|func__|LINE__|FILE__|SIZE_TYPE__|STDC_[A-Z_]+|GNUC__|extension__|inline__|restrict__|typeof__|builtin_[a-z_]+)$'
__ATOMIC_SEQ_CST
__arg
__attribute
__ct
__ct_
__ct_Box_copy
__ct_Box_payload_release
__ct_elem2_release
__ct_elem2_retain
__ct_elem_release
__ct_elem_retain
__declspec
__elem
__elem2
__restrict
__volatile__
```

关键事实：**真正以 `__` 开头的生成 C 标识符是 trait vtable 的 `__<unit>_<trait>ops_vptr` 族（181 个不同名、7,495 次出现）**，外加编译器内建/`__attribute__` 等。`__ct_*` 族里没有生成标识符。**A 迁移 `__ct_*` 不会消除这 181 个保留标识符**，J-2 必须据此如实回答（见 §4 风险、§5 C 的 steelman）。

### E1.6 26 个字符串字面量上下文（对己方不利的证据）

```console
$ grep -n "__ct_" bootstrap/ct-ast/EmitWriters.c
4839:            if (((strcmp((*ct_ast_Arena_node(ct_host->env.arena, n)).text2, "_ct_elem_retain") == 0) || ((strcmp((*ct_ast_Arena_node(ct_host->env.arena, n)).text2, "__ct_elem_retain") == 0) && ct_host->gen.ginst[0])))             {
4843: ... "_ct_elem_release" ... "__ct_elem_release" ...
4847: ... "_ct_elem2_retain" ... "__ct_elem2_retain" ...
4851: ... "_ct_elem2_release" ... "__ct_elem2_release" ...
4855: ... "_ct_Box_payload_release" ... "__ct_Box_payload_release" ...
4859: ... "_ct_Box_copy" ... "__ct_Box_copy" ...
```

即当前 seed 里的 `__ct_*` 只剩 20 处诊断文案 + 6 处 legacy 别名比较；其中 legacy 比较已同时接受 `_ct_*`（单下划线）分支，且受 `ct_host->gen.ginst[0]` 门控。

## 2. E2 file:line 锚点

### 支持 A 的锚点

- `issues/selfhost/sh132-emitter-cleanup.md:21`：CQ-12 明确要求「内部保留名由 `__ct_*` 收敛为单下划线前缀（需与 SH-131 符号清单同批）」；此卡与 SH-131 的"同批"备注说明收敛尚未完成。
- `selfhost/ct-ast/emit/EmitWriters.h.ct:4974-4998`：6 个 `__ct_elem_*` / `__ct_Box_*` 旧别名的识别字符串仍在发射器里。
- `selfhost/ct-ast/grammar/ParseSupport.h.ct:1014-1015`：`"identifier '__ct_' is reserved for the compiler"`，同一规则在 `:1401`、`:1590`、`:1606` 以及 `Parser.h.ct:4234`、`Symbols.type.ct:1779/1841/2040` 重复 4+1+3 处。
- `lib/core/Vec.h.ct:115`、`:196-197`：库源码仍以 `__ct_elem_retain` / `__ct_elem_release` 作为内建名书写。
- `selfhost/ct-ast/emit/EmitterCore.type.ct:50`：`export_name` 已对 `ct_` / `_ct_` / `__ct_` 三种前缀做免重复前缀，说明三套拼写并存是当前实现的真实状态。

### 不利于 A 的锚点（至少一条）

- `bootstrap/ct-ast/EmitWriters.c:4839`：当前 seed 中"以 `__ct_` 开头的 token"是 **`strcmp` 的字符串实参**，不是 C 标识符。J-2 字面看"是否真正消除 C99 保留标识符"：`__ct_*` 标识符**在 A 之前就已经是 0**，A 在这里修的是一个已经不存在于标识符层面的问题。
- `test/ast/sh132_cleanup.sh:172-179`（CQ-12）：门禁已经要求 TEST-30 语料的 `--emit-c` 产物中 `grep -o '__ct_[A-Za-z0-9_]*'` 计数为 **0**，否则报 `FAIL ... __ct_* occurrence(s)`。A 对"用户程序生成 C 的 C99 合规"没有增量。
- `selfhost/ct-ast/grammar/ParseSupport.h.ct:1014`：A 若把保留前缀改为 `ct_int_`，是**语言可见**变更；B/C 可以完全不碰它。`reserved_global_name.ct:2`、`reserved_fn_name.ct:2`、`reserved_type_name.ct:2`、`reserved_field_name.ct:2`、`into_recv_reserved.ct:4` 这 5 个负例都依赖 `__ct_` 被保留，A 必须同步其期望输出。
- `bootstrap/ct-ast/Mem2Writes.h:37`：`struct Vec_grammar__ct__mem2__arg {` 说明 `__ct_` 目前大量以**内部子串**形式存在（mangle 标记），这些名字不是保留标识符，A 不应改动它们（否则会引起大范围无关 diff）。

## 3. E3 可证伪预测

若 A（`__ct_* → ct_int_*`）按 §4 范围落地并两段自举，则应得到：

1. **P1（seed）**：`grep -rhoE '\b__ct_[A-Za-z0-9_]*' bootstrap/ | wc -l` = **0**，且 `grep -rho '__ct_' bootstrap/ | wc -l` = **0**。
2. **P2（源/发射器）**：`grep -rhoE '\b__ct_[A-Za-z0-9_]*' lib/ | wc -l` = 0；`grep -rn '__ct_' selfhost/ct-ast/emit/EmitWriters.h.ct` 中的识别字符串改为 `ct_int_*`（允许保留注释/历史说明）。
3. **P3（ABI 不动）**：`grep -rln "__ct_" $(find test docs selfhost -name '*.nm' -o -name '*.abi.h' -o -name 'expected.nm')` 仍为空；`.abi.h` hash、`ABI_HASH`、p39 `expected.nm`、`nm -g` 导出集合与 HEAD 相同（A 不新增/删除导出符号）。
4. **P4（门禁）**：`bash selfhost/check-seed.sh` rc=0（128 `.c` + 130 `.h` 两轮逐字节）；`bash test/ast/sh132_cleanup.sh <seed>` 的 CQ-12 仍为 0；`bash selfhost/check-all.sh` rc=0（19 hard gates）。
5. **P5（语义）**：新负例 `int ct_int_g = 0;`（或 `ct_int_fn`/`ct_int_T`/`ct_int_f`）报 `identifier 'ct_int_' is reserved for the compiler`；`__ct_*` 用户标识符仍因通用 C 保留规则被拒（不再依赖专用分支）。
6. **P6（范围不扩散）**：trait vtable 计数不变：`grep ... '_vptr$' | wc -l` 仍为 7,495 次 / 181 个不同名；`__arg` 仍为字符串而非常量标识符；`_ct_tmp*` 块作用域局部不变。

**证伪条件**：P1–P5 任一不成立即说明 A 的实施有遗漏/回归；P3 不成立说明 A 碰了 ABI，应判 rejected；若 `ct_int_` 已被用户代码占用（实施前扫描 `ct_int_` 用户标识符，预计 0，本轮未跑），P5 需改为先迁移该占用者，否则 A 的"新增保留前缀"会误伤既有程序。

## 4. E4 代价量化

### 改动文件/行数（估算，可核对）

| 面 | 文件 | 量 |
| --- | --- | --- |
| Ct 库内建名 | `lib/core/Vec.h.ct`、`Result.h.ct`、`String.h.ct`、`Option.h.ct`、`Box.h.ct` | 5 文件、51 token |
| 发射器旧别名 | `selfhost/ct-ast/emit/EmitWriters.h.ct` | 6 处比较 + 1 处注释（7 行） |
| 保留前缀/诊断 | `ParseSupport.h.ct`（4 处）、`Parser.h.ct`（1）、`Symbols.type.ct`（4），及 `EmitterCore.type.ct:50`、`LowerExpr.type.ct`、`LowerTypes.type.ct`、`TBuilder.type.ct`、`BuildChecks.type.ct` 的 `__ct_` 分支 | 约 10 文件、15–25 行 |
| 测试 | 5 个 `reserved_*` 负例 + `test/ast/sh132_cleanup.sh` 注释/断言；新增 `ct_int_` 负例 | 6–7 文件 |
| 文档/决策 | SH-192 卡、SH-132（CQ-12 措辞）、D-031（§1.3/§3 的 `__ct_*`）、D-064（§2/§8 的 `__ct_tmpN`）、`test/ast/sh132_cleanup.sh` 头注释 | 4–5 处 live 文档；历史评审不改写 |
| seed | 128 `.c` + 130 `.h` + `bootstrap/MANIFEST.sha256`；两段自举（旧 seed 编新编译器 → 重签） | 全量重签 |
| 合计 | 约 15–17 个源码/测试文件 | 约 80–120 行编辑（不含 seed 重签） |

### 影响门禁

`check-seed`（两轮逐字节）、`check-all` 19 hard gates、`p161_ptrtmp`（`_ct_tmpN` 局部）、`p39` r3/r8、`lib_contract`、`source_audit_gate`、`libc/charstr` ratchet、`g1`/`g7`、`oo-gates`、`sh132_cleanup` CQ-12、`p88_metrics`（发射 C 行数预计不变，字符串若换行则需同步）、`check-goldens-ast`。**不涉及**：版本号/`CTC_VERSION`/tag、ABI_HASH、`--emit-c` 产物集、`ct_runtime.*`、顶层目录布局。

### 回退

1. `git revert` 实现提交（与测试/文档提交分离时按序回退）；
2. 用回退前编译器重新两段自举 `bash selfhost/gen-seed.sh`，恢复 `bootstrap/` 与 `MANIFEST.sha256`；
3. `bash selfhost/check-seed.sh`、`test/ast/sh132_cleanup.sh`、`check-all` 应仍绿；无 ABI/版本回退项。
   因为 A 只改内部/非导出名，回退不触发版本或用户 ABI 迁移。

## 5. E5 对 B/C 最强论点的 steelman 回应

> 反对席尚未提交 `counter.md`；以下引用 `question.md` 的方案原文与卡面/判据原文。

### 对 B

B 原文（`question.md`）：「只迁移内部非 ABI/非导出生成名，保留少量 ABI 可见/既有决策指定的 `__ct_*` 并登记例外。」

Steelman：B 是最稳的范围切割——不碰语言保留前缀和负例，避免用户可见诊断变化；对无法确认是否 ABI 可见的名字先登记例外，风险最小。

回应：
1. **B 的例外集合在本案为空**。E1.4 已证明 `.abi.h`/`expected.nm`/p39 夹具中没有 `__ct_*`；E1.5 证明以 `__ct_` 开头的生成标识符为 0（仅剩字符串与 Ct 内建名）。因此 B 与 A 在"实际要改的 C 名字"上完全重合，B 的"保留 ABI 例外"没有对象。
2. B 的真正强点不在 ABI，而在**不动语言保留前缀**。A 承认这一点：若 5 个 `reserved_*` 负例被迁移，确实有用户可见诊断变化。我的回应是把 A 的语言面收窄为「保留 `__ct_` 的 C 保留规则拒绝 + 新增 `ct_int_` 保留」，不使任何原先合法的程序变非法（除非它已使用 `ct_int_`，实施前扫描，预计 0）；这是可回滚、可单提交隔离的，而不是否定 B 的安全诉求。
3. 反过来说，B 若保留 `__ct_*` 发射器别名与 20 处 `"identifier '__ct_'"` 文案，会留下同一语义的两套拼写与两处入口，SH-132 CQ-12 的"单下划线收敛"就仍是半成品；A 是唯一把命名族收口的选项。

### 对 C

C 原文（`question.md`）：「本轮不改，登记为 P3 余项并说明理由。」

Steelman：C 有最强的事实支撑——E1.1/E1.2/E1.5 显示生成 C 中不存在 `__ct_*` 标识符，1,834 是子串计数（含 142k 重复前置声明与 mangle 内部标记）；`test/ast/sh132_cleanup.sh:172` 已经用门禁保证用户生成 C 中 `__ct_*` 为 0。既然 C99 违规面为 0，本轮改它就是在做无红证的卫生重构，且 A 仍留下 181 个 vtable 保留标识符，"消除保留标识符"并不因 A 而成立。D-64 窗口紧（01-19～01-23），应把窗口给有红证的 SH-192 切片（前置声明已 A）。

回应（承认 + 重划争点）：
1. **完全接受 C 的计量事实**：A 不宣称修复 C99 违规，A 的 J-2 答案是"`__ct_*` 标识符为 0（本来如此）；剩余 181 个 `__*_vptr` 与本次范围无关"。我也认为 1,834 应在 SH-192 卡上更正为"子串"口径（卡修改属 EDITOR/REQ，本席不越权）。
2. 但争点不是"有没有违规"，而是"是否让 `__ct_*` 命名族在 source/emitter/diagnostic/seed 中收口"。当前状态是**三套前缀并存**：`EmitterCore.type.ct:50` 接受 `ct_`/`_ct_`/`__ct_`，`EmitWriters` 同时认 `_ct_` 与 `__ct_` 旧别名，Ct 源码仍写 `__ct_*`。这本身就是 SH-132 CQ-12 的未完成项，A 是把该卡收口，而非新增需求。
3. **成本可承受且可失败回退**：§4 合计约 15–17 文件、80–120 行 + seed 重签；不改 ABI、不改版本/tag。若窗口（01-19～01-23）不足，A 仍应拆成"内建名 + 发射器别名"与"保留前缀/负例"两个相邻提交，先落前一提交，后一提交按 D-64 窗口排；这不等于 C，只是 A 的分期。
4. **若裁判采信"本轮零改动"**，最小可接受退路是 C + 明确重开条件：SH-192 卡更正计量口径，并把 `__ct_*` 收敛挂到 SH-132 CQ-12 的下一个 seed 窗口；但本轮主张席仍主张 A，因为它把残留的两套拼写和旧别名一次收口，且无 ABI 代价。

### 对 B/C 共同的最强点：A 反而动了语言/测试面

回应：A 的**收益与成本分离**——真正的 C 合规收益为零（诚实承认），收益在消除 legacy 别名与双拼写；如果 EDITOR 认为这个收益不值 5 个负例的迁移成本，则 A 的最小化版本（只改 lib 内建名 + EmitWriters 别名 + seed，不改保留前缀/负例）仍优于 B/C：它零用户可见变化、零语言变更，同时补齐 SH-132 CQ-12 的发射器面。**我愿在第二轮把 A 按此最小化版本修订**（若裁判允许），而不是退回 C。

## 6. 范围边界与残余风险（含对己方不利的登记）

- **A 的目标拼写**：`ct_int_*`（小写开头、无前导下划线、无 `__`），用于 `__ct_elem_retain`→`ct_int_elem_retain`、`__ct_elem_release`、`__ct_elem2_retain`、`__ct_elem2_release`、`__ct_Box_payload_release`、`__ct_Box_copy`。
  - 不选 `_ct_*` 的理由：C99 §7.1.3 不仅保留 `__` 开头，也保留**文件作用域下所有 `_` 开头**的标识符；生成 helper 是文件作用域的 `static` 函数/数据，`_ct_*` 仍然被保留，选它不能满足 J-2。`ct_int_*` 不触发任何保留规则，且不与 SH-131 的公开 `ct_*`、块作用域局部 `_ct_tmp*` 冲突。
  - 块作用域局部 `_ct_tmp*`/`_ct_fmt*` 不属 `__ct_*` 且不在文件作用域保留规则内，本轮**不迁移**（避免无谓全量 re-pin）。
- **不改**：`__<unit>_<trait>ops_vptr`（181 个）、`__attribute__` 等编译器内建、`Vec_*__ct__*` mangle 内部标记、`.abi.h`/ABI_HASH、导出集合、`--emit-c` 产物集、`ct_runtime.*`、版本/tag。
- **残余风险**：
  1. A 完成后生成 C 仍有 181 个 `__*_vptr` 保留标识符（E1.5），C99 §7.1.3 违规面**不为零**；若 J-2 要求"真正消除全部 `__` 保留标识符"，A 需扩围或另开 battle，不能在 A 内静默扩。
  2. 保留前缀改为 `ct_int_` 是语言可见变更；若用户/测试中已有 `ct_int_` 标识符（未扫描，预计 0），需先迁移占用者。
  3. 旧别名删除后，若仍有未重签的 seed 用 `__ct_elem_*` 编译新 lib，会编译失败；必须以两段自举顺序落地（旧 seed → 新编译器 → 新 seed），不得一步跳。
  4. 20 处诊断文案更新会影响 `reserved_*` 负例的期望输出；这属于 A 的显式测试成本，不隐藏。
- **重开/升级**：若第二轮证据证明 `ct_int_` 已被大量用户占用，或 `__*_vptr` 必须与 A 同批，则在 `claim-r2.md` 提请 EDITOR 按 §7.10 出 C/open-question，不擅自扩范围。

## 7. 自评（逐条判据）

| 判据 | 本席结论 | 证据 |
| --- | --- | --- |
| J-1 真实数量/分布可复现 | **成立**（修正卡面口径） | E1.1–E1.5：子串 146 / 1,860；标识符起始 26（全在字符串）；`__ct_*` 生成标识符 0；lib 51；ABI 0 |
| J-2 是否消除保留标识符/还剩哪些 | **部分成立**：`__ct_*` 族为 0，但 181 个 `__*_vptr` 仍在 | E1.5；A 不宣称全清 |
| J-3 ABI/决策/用户兼容 | **成立且无 ABI 变更**；语言面有 `reserved_*` 负例与 `ct_int_` 前缀成本 | E1.4、E2、E4；D-031/D-064 仅引用更新 |
| J-4 成本/窗口/owner/新决策 | **可行，约 15–17 文件/80–120 行 + seed；无需新 ADR**；若扩到 vtable 则需新决策 | E4 |
