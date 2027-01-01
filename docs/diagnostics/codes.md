# 诊断码 registry（LANG-25）

> 中文 · [English](codes.en.md)
>
> **状态：最小实现（v1.2 子集）**。对应 [LANG-25](../../issues/lang/lang-25-diagnostic-code-registry.md)；
> 码表是唯一真相，`test/docs/check-docs.py` 会校验本文与源码里的码字面量集合一致、无重复、格式合法。
> 本文只登记**已经实现并接入**的码；未接入的诊断暂不编造码。

## 目录

- [1 码制](#1-码制)
- [2 双通道契约](#2-双通道契约)
- [3 码表](#3-码表)
- [4 扩展与查重规则](#4-扩展与查重规则)
- [5 边界与非目标](#5-边界与非目标)

## 1 码制

格式：`E-<域>-<三位编号>` / `W-<域>-<三位编号>`。

| 段 | 规则 |
| --- | --- |
| 前缀 | `E` = 默认 error，`W` = 默认 warning；它是**编译/构建模式的默认严重级**，`ct check` 仍可按既有策略把同一码升为 `error`，码本身不变 |
| 域 | 大写下划线，当前为 `PARSE` / `DRIVER` / `LOWER` / `TYPE` / `TRAIT` / `NAME` / `MEM` / `LANG` / `IR` |
| 编号 | `001`–`899` 为具体码；`999` 是**该域的未分类兜底**，一个域只允许一个。当前仅 `PARSE` 实装 `999`，其余域按需补，不得自行发明新域 |
| 稳定性 | 码只追加，不重编号、不复用；删掉一条诊断时把码标 `retired` 并保留行，编号永久空缺 |

## 2 双通道契约

| 通道 | 行为 |
| --- | --- |
| 默认文本 | **逐字节不变**：不输出码（LANG-10 的快照门禁仍按原字节比较） |
| `--diag-codes` 文本 | 行尾追加 ` [<code>]`，位置、级别、消息文字都不动 |
| `--diagnostics=json` | 每条记录**必带** `"code":"<code>"`；解析错误文档与 warning 文档同名同值 |
| 共享对象 | 文本与 JSON 从同一个 `ct_diag_code_for_error()` / `ct_diag_warn_code()` 取值，禁止各自拼字符串 |

示例（同一条 warning）：

```console
$ ct-ast --diag-codes prog.ct -o /tmp/x.c
prog.ct:4: warning: potential leak: 'p' (S*) allocated but never deleted [W-MEM-001]
$ ct-ast --diagnostics=json prog.ct -o /tmp/x.c
{"warnings":[{"code":"W-MEM-001","type":"potential_leak",...}]}
```

## 3 码表

| code | 默认级别 | 含义 | 首次版本 | 样例 | 对应测试 |
| --- | --- | --- | --- | --- | --- |
| E-PARSE-001 | error | 语法结构不成立（通用 token 失配） | v0.88.3+（未发版） | `error: unexpected token` | test/ast/p_lang25.sh |
| E-PARSE-002 | error | 需要表达式的位置没有表达式 | v0.88.3+（未发版） | `error: expected an expression` | test/ast/p_lang25.sh |
| E-PARSE-004 | error | 引用了未声明的变量 | v0.88.3+（未发版） | `error: use of an undeclared variable` | test/ast/p_lang25.sh |
| E-PARSE-006 | error | `defer` body 内做控制转移 | v0.88.3+（未发版） | `error: a defer block cannot transfer control` | test/ast/p38_defer_control.ct |
| E-PARSE-007 | error | `errdefer` body 内做控制转移 | v0.88.3+（未发版） | `error: an errdefer block cannot transfer control` | test/ast/errors/p40_errdefer_control |
| E-PARSE-008 | error | `break` 不在循环或 switch 内 | v0.88.3+（未发版） | `error: break is only allowed in a loop or switch` | test/ast/p_lang25.sh |
| E-PARSE-009 | error | `continue` 不在循环内 | v0.88.3+（未发版） | `error: continue is only allowed in a loop` | test/ast/p_lang25.sh |
| E-PARSE-010 | error | 跳转之后的语句不可达 | v0.88.3+（未发版） | `error: unreachable code after a jump` | test/ast/p_lang25.sh |
| E-PARSE-011 | error | auto-drop 需要行首的 `}` | v0.88.3+（未发版） | `error: auto-drop requires the closing '}' at the start of a line` | test/ast/p_lang25.sh、test/modules/autodrop_layout |
| E-PARSE-012 | error | `goto` 跨过带 `defer` 的块 | v0.88.3+（未发版） | `error: a goto cannot cross a block with defer` | test/ast/errors/p38_goto_cross.ct |
| E-PARSE-013 | error | `errdefer` 回滚 `own` 对象 | v0.88.3+（未发版） | `error: an own object cannot be rolled back by errdefer` | test/ast/errors/p40_errdefer_own |
| E-PARSE-014 | error | 闭包通过 `return` 逃逸 | v0.88.3+（未发版） | `error: a closure cannot escape through 'return'` | test/ast/p_lang25.sh |
| E-PARSE-015 | error | 源文件含内嵌 NUL 字节（SEC-21/F19a） | v1.2.0+（未发版） | `error: the source contains an embedded NUL byte` | test/ast/p_sec19a.sh |
| E-PARSE-016 | error | 块注释到文件尾未闭合（SEC-21/F19a） | v1.2.0+（未发版） | `error: an unterminated block comment reaches the end of the file` | test/ast/p_sec19a.sh |
| E-PARSE-017 | error | 字符串/字符字面量含裸换行（SEC-22/F19a） | v1.2.0+（未发版） | `error: a string or character literal contains a bare newline; use '\n'` | test/ast/p_sec19a.sh |
| E-PARSE-018 | error | 字面量含连续两个 `?`，C 可能按 trigraph 解释（SEC-22/F19a） | v1.2.0+（未发版） | `error: a literal contains two '?' characters, which C may read as a trigraph; escape one` | test/ast/p_sec19a.sh |
| E-PARSE-019 | error | 字符串/字符字面量到文件尾未闭合（SEC-21/F19a） | v1.2.0+（未发版） | `error: an unterminated string or character literal reaches the end of the file` | test/ast/p_sec19a.sh |
| E-PARSE-020 | error | 整型字面量超出 `long`（SEC-21/F19a） | v1.2.0+（未发版） | `error: an integer literal is too large for 'long'` | test/ast/p_sec19a.sh |
| E-PARSE-021 | error | 声明名是 C 关键字、标准宏或 GNU 拼写（SEC-22/F19a） | v1.2.0+（未发版） | `error: identifier is a C keyword or standard macro; rename it` | test/ast/p_sec19a.sh、test/ast/p_sec22.sh |
| E-PARSE-022 | error | 两个源名生成同一个 C 名（SEC-22/F19a） | v1.2.0+（未发版） | `error: 'a::b::c' and 'a_b_c' both generate the C name 'a_b_c' (first at x.ct:1); rename one` | test/ast/p_sec22.sh |
| E-PARSE-023 | error | 范围上界越界（SEC-21/F19a） | v1.2.0+（未发版） | `error: a range bound is out of range` | test/ast/p_sec19a.sh |
| E-PARSE-024 | error | 显式 `unsafe` 块不能作为无花括号控制结构的 body（LANG-71 S1b） | v1.9.0+（未发版） | `error: an unsafe block cannot be the body of a brace-less 'if'; add braces around the body` | test/ast/lang71_unsafe.sh |
| E-TYPE-001 | error | 用聚合字面量伪造 `use Drop` 句柄（SEC-17/F06） | v1.2.0+（未发版） | `error: a handle cannot be initialized by a brace list` | test/security/cases/agg_string.ct |
| E-TYPE-002 | error | 聚合初始化含方法调用：扁平位置局部已支持（LANG-45 S1b），不支持形态在此拒绝（S1a） | v1.2.0+（未发版） | `error: an aggregate initializer with a method call is not supported yet; assign each field after the declaration` | test/ast/lang45_agginit_call.sh、test/ast/p_lang45.sh |
| E-TYPE-003 | error | LANG-57：导出函数的返回/参数或导出 `pub struct` 字段按值使用非 `pub` 的 ADT/struct（直接或经 `Vec` / `Map` 等按值泛型实例）；要求声明 `pub` 或改非导出面 | v1.3.6+（未发版） | `error: exported function 'make_vals' uses non-pub type 'Val'; declare 'Val' pub or move this use off the exported surface` | test/ast/lang57_export_diag.sh |
| E-TYPE-004 | error | LANG-57：`match` 主语表达式的静态类型无法推断（如条件表达式）；先把主语赋给中间值再 `match` | v1.3.6+（未发版） | `error: cannot determine the type of the match subject` | test/ast/lang57_export_diag.sh |
| E-PARSE-999 | error | 解析/语义错误的未分类兜底 | v0.88.3+（未发版） | `error: unclosed #ct-raw (expected #ct-endraw)` | test/ast/p_lang25.sh |
| E-DRIVER-001 | error | import 无法解析 | v0.88.3+（未发版） | `error: cannot resolve import 'x/Y'` | test/ast/p_lang25.sh |
| E-DRIVER-002 | error | 输入文件打不开 | v0.88.3+（未发版） | `ctc: cannot open the input file` | test/ast/p_lang25.sh |
| E-DRIVER-003 | error | `.m.ct` 单元不产生输出 | v0.88.3+（未发版） | `ctc: a .m.ct unit produces no output` | test/ast/p_lang25.sh |
| E-DRIVER-004 | error | 输出文件或输出目录不可写、不可创建 | v0.88.3+（未发版） | `ctc: cannot write ...` | test/ast/p_lang25.sh |
| E-LOWER-001 | error | 临时接收者不在语句/赋值起点，无法安全物化 | v0.88.3+（未发版） | `error: a method call on a temporary is only allowed at the start of a statement or of an assignment` | test/ast/p_lang25.sh |
| E-LOWER-002 | error | （退役）S1a-0 C1 起 MAX_HOISTS 动态倍增，无“hoist 过多”上限 | v0.88.3+（未发版） | `error: too many hoisted receivers in one statement`（无产出路径） | — |
| E-LOWER-003 | error | 条件表达式无法提升为 C99 语句：临时类型不可推断、`do-while` 条件、`for` 初始化/步进等极端形态 | v1.3.1+（未发版） | `error: cannot lift a conditional expression to C99: ...` | test/ast/sh131_portability.sh |
| E-LOWER-004 | error | SH-111 I1：清理边形状/控制转移/环 | v0.88.3+（未发版） | `error: lowering invariant I1: ...` | test/ast/p111_invariants.sh |
| E-LOWER-005 | error | SH-111 I2：同一条边上 defer 晚于释放 | v0.88.3+（未发版） | `error: lowering invariant I2: ...` | test/ast/p111_invariants.sh |
| E-LOWER-006 | error | SH-111 I3：errdefer 出现在正常出口 | v0.88.3+（未发版） | `error: lowering invariant I3: ...` | test/ast/p111_invariants.sh |
| E-LOWER-007 | error | SH-111 I4：接收者临时缺失或重名 | v0.88.3+（未发版） | `error: lowering invariant I4: ...` | test/ast/p111_invariants.sh |
| E-LANG-001 | error | LANG-36：整结构拷贝会浅拷贝 owning `String` 字段——赋值（局部 / 全局 / 成员 / 解引用 / 下标目标）、声明初始化（含 `for`）与从形参 / 全局 / 字段 / 解引用 / 下标 place 的非局部 `return`；右值 place 递归判定：条件表达式取两臂、逗号表达式取末项；局部变量 `return` 是 move，不报（条件 / 逗号的臂不享受该 move）；内置 `Vec` / `Map` 的实例方法体是容器 glue 协议，除外（按方法作用域，不外溢到同单元 / 后续单元） | v1.2.0+（未发版） | `error: whole-struct assignment would shallow-copy its owning String field; copy each owning field explicitly (for example dst.s = src.s.copy())`；return 形态为 `whole-struct return would shallow-copy …` | test/ast/lang36_s2.sh |
| E-LANG-005 | error | LANG-67 M2：1.x 不提供 `Arc<T>` / `Weak<T>`（2.0 才实现）；`Rc<T>` 别名静默 | v1.8.1+（未发版） | `error: 'Arc<T>' is not available in Ct 1.x; it lands in 2.0`（`Weak` 同式） | test/ast/lang67_rc_alias.sh |
| E-LANG-002 | error | LANG-77 / LANG-71 U1：strict 单元里调用 `.m.ct` 映射方法必须在 `unsafe` 块/函数内（`--unsafe-level=error` 时的硬错形态） | v1.9.0+（未发版） | `error: a call to the C mapping 'len' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| E-LANG-003 | error | LANG-77 / LANG-71 U2：strict 单元里调用 `unsafe` 声明的 Ct 函数必须在 `unsafe` 块/函数内（`--unsafe-level=error` 时的硬错形态） | v1.9.0+（未发版） | `error: a call to the unsafe function 'danger' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| E-LANG-004 | error | LANG-77 / LANG-71 U3：strict 单元里 `void *`/整数到指针的 cast 必须在 `unsafe` 块/函数内（字面量 `0` 除外；`--unsafe-level=error` 时的硬错形态） | v1.9.0+（未发版） | `error: a cast from 'void *' to 'struct S *' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| E-MEM-001 | error | REQ-MEM-2：未标 `borrow` 的形参被写入全局/字段/容器（调用点） | v1.2.0+（未发版） | `error: call to 'put': parameter 'c' is stored outside the call (write at line 4); declare the parameter 'borrow'` | test/ast/errors/mem2_n1_write_global.ct |
| E-IR-101 | error | TIR V1：表达式/声明缺 `TypeId`，或类型参数逃出模板体（`v1.2.0+` 未发版） | v1.2.0+（未发版） | `error: TIR expression has no type id` | test/ir/run.sh |
| E-IR-102 | error | TIR V2：值类别不合法（赋值目标 / `++`/`--` / 取址要求 place） | v1.2.0+（未发版） | `error: assignment target is not a place` | test/ir/run.sh |
| E-IR-103 | error | TIR V3：调用无解析目标，或虚槽不属于接收者 trait、recipe 无 key | v1.2.0+（未发版） | `error: call has no resolved target` | test/ir/run.sh |
| E-IR-104 | error | TIR V4：实例缺模板/实参，或实例闭包成环 | v1.2.0+（未发版） | `error: instance has no open template` | test/ir/run.sh |
| E-IR-105 | error | LIR V5：临时未声明、重名，或在不属于它的块里使用 | v1.2.0+（未发版） | `error: a temporary is used outside its declaring block` | test/ir/run.sh |
| E-IR-106 | error | LIR V6：出口清理集与按 §4.3 重算的 exit() 不一致 | v1.2.0+（未发版） | `error: the cleanup set does not match the recomputed exit order` | test/ir/run.sh |
| E-IR-107 | error | LIR V7：正常边出现 errdefer，或同一出口重复清理条目 | v1.2.0+（未发版） | `error: an errdefer runs on a normal exit` | test/ir/run.sh |
| E-IR-108 | error | LIR V8：同一出口双重 drop/release，或 drop 未声明对象 | v1.2.0+（未发版） | `error: the exit drops the same object twice` | test/ir/run.sh |
| E-IR-109 | error | LIR V9：终结符非法、跳转目标不存在、break/continue 指向非循环块，或 void 函数返回值 | v1.2.0+（未发版） | `error: terminator jumps to a block that does not exist` | test/ir/run.sh |
| E-IR-110 | error | LIR V10：raw C 行为空、origin 非法，或未受信 raw 引用编译器局部名 | v1.2.0+（未发版） | `error: untrusted raw C names a compiler-local helper` | test/ir/run.sh |
| W-TYPE-001 | warning | 实参个数与签名不符；`ct check` 升为 error | v0.88.3+（未发版） | `warning: arity mismatch: 'f' takes 2 argument(s), 1 given` | test/ast/p_lang25.sh |
| W-TYPE-002 | warning | 实参类型与签名不符；`ct check` 升为 error | v0.88.3+（未发版） | `warning: type mismatch: 'f' argument 1: ...` | test/ast/p_lang25.sh |
| W-TYPE-003 | warning | 接口值借用自动存储期局部对象并被存入更长寿命容器（LANG-46）；`ct check` 升为 error | v1.2.0+（未发版） | `warning: interface value of the local 'l' is stored where it outlives this frame ...` | test/ast/lang46_iface_escape.sh |
| W-TRAIT-001 | warning | 两个 trait 同名方法，取 `use` 顺序首个 | v0.88.3+（未发版） | `warning: ambiguous method: 'f' declared by 'A' and 'B'` | test/ast/p_lang25.sh |
| W-TRAIT-002 | warning | impl 方法签名与 trait 不一致 | v0.88.3+（未发版） | `warning: signature mismatch: ...` | test/ast/p_lang25.sh |
| W-TRAIT-003 | warning | `methods` 块自有方法与宿主 `use` 的 trait 方法同名：自有方法优先，trait 方法被遮蔽（LANG-74）；`ct check` 按既有策略升为 error | v1.9.0+（未发版） | `warning: method 'f' is declared by trait 'T' and shadowed by the own method; the own method is used` | test/ast/lang74_methods.sh |
| W-NAME-001 | warning | 内层 `loop` 遮蔽外层隐式计数器 | v0.88.3+（未发版） | `warning: inner loop shadows ...` | test/ast/p_lang25.sh |
| W-NAME-002 | warning | 声明名落在 C 实现保留族（`__*` / `_[A-Z]*`，SEC-22/F19a） | v1.2.0+（未发版） | `warning: declaration name '__foo' is reserved for the C implementation` | test/ast/p_sec22.sh |
| W-DRIVER-001 | warning | 项目 `vendor/std` 遮蔽内置容器层 | v0.88.3+（未发版） | `warning: the built-in Vec/Map supersede ...` | test/ast/p_lang25.sh |
| W-MEM-001 | warning | 分配后从未释放 | v0.88.3+（未发版） | `warning: potential leak: 'p' (S*) allocated but never deleted` | test/ast/p_lang25.sh |
| W-MEM-002 | warning | 条件返回路径上可能泄漏 | v0.88.3+（未发版） | `warning: potential leak: ... may leak on a return path` | test/ast/p_lang25.sh |
| W-MEM-003 | warning | 借用指针通过 `return` 逃逸 | v0.88.3+（未发版） | `warning: a borrowed pointer escapes through 'return'` | test/ast/p_lang25.sh |
| W-MEM-004 | warning | 切片视图随局部数组逃逸 | v0.88.3+（未发版） | `warning: slice escape: ...` | test/ast/p_lang25.sh |
| W-MEM-005 | warning | `Box<X>` 字段直接成环 | v0.88.3+（未发版） | `warning: ... direct cycle ...` | test/ast/p82_cycle.sh |
| W-MEM-006 | warning | 借用 `Str` / `U16Str` 视图逃逸 | v0.88.3+（未发版） | `warning: borrowed 'Str' view escapes ...` | test/ast/p_lang25.sh |
| W-MEM-007 | warning | 直接成环分析触到每 struct 64 条出边的窗口，结果不完整（SH-128 FR-13）；行数不再有窗口（动态图），`ct check` / `leaks = error` 升为 error | v1.2.5+ | `warning: the direct-cycle analysis keeps at most 64 Box<X> edges per struct ...` | test/ast/p128_capacity.sh |
| W-LANG-001 | warning | `box<T>` 弃用别名（LANG-24）；LANG-24 Stage B 起为硬错误，警告路径已不可达（TEST-33 记为 dead） | v0.88.3+（未发版） | `warning: 'box<T>' is deprecated; write 'Box<T>'` | test/ast/p81_box/alias.ct |
| W-LANG-002 | warning | LANG-77 / LANG-71 U1：strict 单元里调用 `.m.ct` 映射方法；`--unsafe-level=error` 升为 `E-LANG-002`，`ct check` 不升级本族 | v1.9.0+（未发版） | `warning: a call to the C mapping 'len' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| W-LANG-003 | warning | LANG-77 / LANG-71 U2：strict 单元里调用 `unsafe` 声明的 Ct 函数；`--unsafe-level=error` 升为 `E-LANG-003`，`ct check` 不升级本族 | v1.9.0+（未发版） | `warning: a call to the unsafe function 'danger' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| W-LANG-004 | warning | LANG-77 / LANG-71 U3：strict 单元里 `void *`/整数到指针的 cast（字面量 `0` 除外）；`--unsafe-level=error` 升为 `E-LANG-004`，`ct check` 不升级本族 | v1.9.0+（未发版） | `warning: a cast from 'void *' to 'struct S *' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |

## 4 扩展与查重规则

1. **先登记后实现**：新码先加本表一行，再在 `tool/diag/Diag.h.ct` 的两个映射函数里落字符串；两边集合必须相等。
2. **查重是门禁**：`test/docs/check-docs.py` 断言本表无重复 code、格式合法、级别前缀一致、每格非空、行数 ≥ 20，并扫描 `selfhost/ct-ast/**/*.ct` 的码字面量集合与本文逐项相等。少一行、多一行、拼错大小写都红。
3. **不得复用**：一个 code 的语义变了就新增 code；旧码保留并在本表标注 `retired`（`retired` 不删除行，但源码不得再引用）。
4. **一批只做一批**：本表登记 9 个域共 **74** 个已接入的码（`E` 54 + `W` 20：PARSE 23, DRIVER 5, LOWER 7, IR 10, TYPE 7, LANG 9, MEM 8, NAME 2, TRAIT 3）；未映射的既有诊断走各域 `999` 兜底，不得自行发明新域。
5. **测试**：每个 code 至少一个可复跑命令（上表最后一列）；新增码必须同时加正例或负例，不能只改文档。

## 5 边界与非目标

- 不改严重级、不改退出码；`--diag-codes` 只影响文本行尾。
- 不把 `--diag-codes` 设为默认：默认文本必须与 LANG-10 的逐字节快照一致。
- 解析/驱动错误目前没有 `sem_error` 的 JSON 通道（LANG-10 7b 只覆盖记录在 `ParseSupport` 的失败）；JSON 的 `code` 覆盖已进入 JSON 的两类记录（parse failure 与 warning store）。
- 不做 LSP、不做诊断国际化；LSP 字段映射归后续能力。
