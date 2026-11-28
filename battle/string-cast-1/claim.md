# battle/string-cast-1 — 主张 A（REQ）

| 字段 | 值 |
| --- | --- |
| 主张 | 允许 `(String)str` / `(Str)string` 作为 `to_string()` / `as_str()` 的语法糖，并允许普通 in 实参自动转换 |
| 仓库 / 实测 HEAD | `/Users/samxx/dsh-ws/ct-lang` @ `f67acc02`（问题陈述写 `fede1033`；工作树已是其后代，本文件所有行号/输出以实测树为准） |
| 规范 / 实现 | `docs/language-spec.md` §4.70（3151–3159）、§4.76（3659–3762）、§4.78；`lib/core/String.h.ct`、`lib/core/Str.h.ct` |
| 证据复现 | 编译器由冻结种子构建：`cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/sc1/ct-ast`（exit 0，`ct-ast v1.2.0`）；夹具与全部输出在 `/tmp/sc1/e1/` |

> 前置说明：问题陈述的 HEAD `fede1033` 已被 DOC-103 去代际化提交推进到 `f67acc02`；E1/E2 全部在 `f67acc02` 复跑，锚点行可直接核对。`fede1033` 上同一语句的行号需用 `git show fede1033:<file>` 平移。

## 1. A′ 规则（语法 / 语义 / 所有权 / 生命周期 / 实参）
**S1 cast 糖（只保留两个字形）。**
- `e : Str` 时 `(String)e` ≡ `e.to_string()`：新独立缓冲 `ct_str_alloc`（`lib/core/String.h.ct:232`），`refs = 1`，调用者拥有并 `release()`；生成物与显式 `.to_string()` **逐字节相同**。
- `e : String` 时 `(Str)e` ≡ `e.as_str()`：`ct_str_view` 零分配借用（`lib/core/String.h.ct:113`），无 retain/release/Drop；视图寿命 = owner 寿命。
- 其他 operand 一律硬错，不猜语义：同句柄、`char *` 字面量（`(String)"x"` 必须写 `String s = "x";`，§4.70:3151）、标量、指针、`U16String`/`U16Str`（跨编码只走显式工厂，§4.70:3157）。
- 优先级同 C cast：postfix 先结合，`(Str)s.len()` = `((Str)s).len()`，`(String)v.as_str()` = `(String)(v.as_str())`。不新增 AST kind：检查器把节点改写成既有 `N_CALL`。
- **S1 的独立前提**：任何到 struct 的 C cast 必须在 `ct check` 层硬错，而不是今天"check 通过、cc 拒绝"（E1-a）。这段修复不依赖 flag，B 也可接受。

**S2 普通实参（仅 in 位置）。**
- 形式 `String`、实际 `Str` → 插入一次 `to_string()`；临时 owner 由调用点持有，调用返回后 `release()`（复用 `Expr.h.ct:780` 的 statement-expression 模式）；callee 按 D-013 §3 入口 retain / 出口 release；净效果 **每调 1 次 malloc + 1 次 copy**。
- 形式 `Str`、实际 `String` → 插入一次 `as_str()`；**零分配**；owner 在调用表达式内必存活；callee 若存储该视图，归 §4.70/§4.69 契约与 ASan，不由语法防。
- 其余类型对、变参、`out`、`.data`、C 边界、泛型待定、函数指针变量调用：不转换（保持 §4.76:3734 边界）。
- 精确型别优先；若将来有重载，隐式转换不参与裁决；只有转换候选且 >1 → 硬错列候选。转换是全函数，无 `Option`；malloc 失败沿用 `ct_str_alloc` 的空 String 语义。
- 可审计：`--types` 输出转换后的类型；新增 `-Wstring-conversion`（**默认关**）逐点提示 `Str->String (copy)`，作为对 B 的可见性让步。

| 静态写法 | 结果 | 分配 | refcount | 释放者 | 生命周期 |
| --- | --- | --- | --- | --- | --- |
| `(String)v`（v:Str） | String | 1 malloc+copy | 1 | 调用者 | 正常 owner |
| `(Str)s`（s:String） | Str | 0 | 不变 | 无 | s 的 owner |
| `f(view)`，形参 String | String 临时 | 1/调 | 临时 1 + callee 增减 | 调用点 | 本次调用 |
| `g(owner)`，形参 Str | Str 视图 | 0 | 不变 | 无 | 本次调用（callee 不得存） |
| `(String)"x"` / `(Str)"x"` | 硬错 | — | — | — | — |

## 2. E1 命令 + 原始输出
**E1-a（不利：C cast 到 struct 被 check 放行、cc 拒绝）**
```console
$ cd /Users/samxx/dsh-ws/ct-lang && /tmp/sc1/ct-ast --c-boundary=allow /tmp/sc1/e1/cast_str.ct -o /tmp/sc1/e1/cast_str.c; echo exit=$?
exit=0
$ /tmp/sc1/ct-ast check --c-boundary=allow /tmp/sc1/e1/cast_str.ct; echo check-exit=$?
check-exit=0
$ grep -n 'struct String t =' /tmp/sc1/e1/cast_str.c
663:    struct String t = (struct String)(v);
$ cc -Wall -Wextra -std=c99 /tmp/sc1/e1/cast_str.c -o /tmp/sc1/e1/cast_str; echo cc-exit=$?
/tmp/sc1/e1/cast_str.c:663:23: error: used type 'struct String' where arithmetic or pointer type is required
  663 |     struct String t = (struct String)(v);
      |                       ^              ~~~
1 error generated.
cc-exit=1
```
**E1-b（不利：§4.76 普通实参 / 绑定点都不转换）**
```console
$ cd /Users/samxx/dsh-ws/ct-lang && /tmp/sc1/ct-ast --c-boundary=allow /tmp/sc1/e1/implicit_arg.ct -o /tmp/sc1/e1/implicit_arg.c; echo exit=$?
/tmp/sc1/e1/implicit_arg.ct:7:5: error: type mismatch: 'take' argument 1: expected 'struct Str', got 'struct String'
ctc: 1 error(s) generated
exit=1
$ /tmp/sc1/ct-ast --c-boundary=allow /tmp/sc1/e1/bind_sites.ct -o /tmp/sc1/e1/bind_sites.c; echo exit=$?
/tmp/sc1/e1/bind_sites.ct:5:16: error: initializer: expected 'struct String', got 'struct Str'
ctc: 1 error(s) generated
exit=1
```
**E1-c（不利：每次 Str→String 都 malloc；显式临时实参泄漏）**
```console
$ cd /Users/samxx/dsh-ws/ct-lang && for f in alloc_probe temp_arg_live; do /tmp/sc1/ct-ast --c-boundary=allow /tmp/sc1/e1/$f.ct -o /tmp/sc1/e1/$f.c && cc -Wall -Wextra -std=c99 /tmp/sc1/e1/$f.c -o /tmp/sc1/e1/$f; done; echo build-exit=$?
build-exit=0
$ /tmp/sc1/e1/alloc_probe; echo exit=$?
exit=3
$ /tmp/sc1/e1/temp_arg_live; echo exit=$?
exit=1
```
**E1-d（不利：借用逃逸 UAF；调用实参无 lint，return/临时接收者有）**
```console
$ cc -Wall -Wextra -std=c99 -fsanitize=address -g /tmp/sc1/e1/escape_uaf.c -o /tmp/sc1/e1/escape_uaf; echo cc-exit=$?
cc-exit=0
$ /tmp/sc1/e1/escape_uaf 2>/tmp/sc1/e1/uaf.err; echo run-exit=$?
run-exit=134
$ grep -c 'heap-use-after-free' /tmp/sc1/e1/uaf.err
1
$ head -2 /tmp/sc1/e1/uaf.err
==72269==ERROR: AddressSanitizer: heap-use-after-free on address 0x603000001068 at pc 0x000103494094 bp 0x00016d3061d0 sp 0x00016d305970
READ of size 15 at 0x603000001068 thread T0
$ sed -n '/freed by thread/,+2p' /tmp/sc1/e1/uaf.err
freed by thread T0 here:
    #0 0x000103445368 in free+0x7c (libclang_rt.asan_osx_dynamic.dylib:arm64e+0x41368)
    #1 0x000102afc478 in String_release escape_uaf.c:411
$ cd /Users/samxx/dsh-ws/ct-lang && /tmp/sc1/ct-ast --c-boundary=allow /tmp/sc1/e1/escape_uaf.ct -o /dev/null; echo exit=$?
exit=0
$ /tmp/sc1/ct-ast --c-boundary=allow /tmp/sc1/e1/escape_tmp.ct -o /dev/null; echo exit=$?
/tmp/sc1/e1/escape_tmp.ct:4: warning: borrowed 'Str' view escapes this statement: the temporary 'String' owner's lifetime ends at the end of the expression; bind the owner to a local first
exit=0
```
> 读数说明：ASan 的 PID/地址随运行变化（上例 `==72269==`、`0x...`），稳定复跑判据是 `grep -c 'heap-use-after-free'` = 1 与 `String_release` 帧；bash 另会打印一行 `Abort trap: 6`（作业控制信息，非程序输出，PID 随运行变化），本块未计入。`escape_uaf.ct` 只含显式 `take(s.as_str())`，不含任何隐式转换。
>
> 夹具源码（`/tmp/sc1/e1/`，均无 `#include`）：`cast_str.ct` = `main{ String s="hello"; Str v=s.as_str(); String t=(String)v; t.println(); t.release(); return 0; }`；implicit_arg.ct = `void take(Str v){v.println();} void own(String s){s.as_str().println();} main{ String s="hello"; Str v=s.as_str(); take(s); own(v); return 0; }`；bind_sites.ct = `main{ Str lit="hi"; String s=lit.to_string(); String t=s.as_str(); Str v=s; t.println(); v.println(); return 0; }`；alloc_probe.ct = `main{ Str v="hello"; String a=v.to_string(); String b=v.to_string(); String c=v.to_string(); return ct_str_live_count(); }`；temp_arg_live.ct = `void takeo(String s){} main{ Str v="hello"; takeo(v.to_string()); return ct_str_live_count(); }`；escape_uaf.ct = `Str keep; void take(Str v){keep=v;} main{ Str lit="hello-world-abc"; String s=lit.to_string(); take(s.as_str()); s.release(); keep.println(); return 0; }`；escape_tmp.ct = `main{ Str lit="temporary"; Str v=lit.to_string().as_str(); v.println(); return 0; }`

**读法（对 A 不利，逐条承认）：**
1. **E1-a：C cast 不是"已有能力"**：`(String)v` 过 `ct check`（exit 0）而 cc 拒绝（exit 1）——A 的 cast 字形必须新写重写规则，否则就是"检查器放行、构建器报错"的缺陷。
2. **E1-c：分配与泄漏都确凿**：`Str→String` 每次 1 次 malloc（`lib/core/String.h.ct:58`），3 次转换 = 3 个存活缓冲；今天连显式 `f(v.to_string())` 也泄漏 1，A 若只做文本替换会把泄漏放大到每个调用点，故必须先修调用点释放（S0）。
3. **E1-d：借用逃逸真实存在**：显式 `take(s.as_str())` 在 callee 存视图后 ASan 报 heap-use-after-free（exit 134），且 `ct-ast` 对该调用实参**零警告**——语法层（显式或隐式）都不防；A 不声称能防。
4. **E1-b：§4.76 边界是明文**：普通实参今天硬错（`type mismatch`），A 与 §4.76:3734 直接冲突，必须改规范。

## 3. E2 `file:line`（≥1 利、≥1 不利，均实测）
- **利** `lib/core/String.h.ct:113`（`pub Str as_str()` → `ct_str_view`，零分配）与 `:232`（`pub String to_string()` → `ct_str_alloc` 独立副本）：两向转换已有唯一实现，糖可 1:1 映射，不新增所有权规则。
- **利** `docs/language-spec.md:3155`：规范已把 `String.as_str() -> Str` / `Str.to_string() -> String` 定为唯一拼写；A 只增加拼写，不改语义。
- **不利** `selfhost/ct-ast/frontend/type/TypeCheck.h.ct:384`（`tc_expr_cast` 无条件取 cast 文本为类型）+ `selfhost/ct-ast/backend/emit/EmitExpr.h.ct:1572`（原样 `fprintf("(%s)(", ct)`）：struct→struct 被放行并生成非法 C，见 E1-a。
- **不利** `docs/language-spec.md:3734`：普通实参"不转换"是已定规范；且 `selfhost/ct-ast/frontend/parse/Expr.h.ct:4409` 的实参转换诊断只在类型有 `as` 时触发，而 `lib/core/String.h.ct` 无名为 `as` 的方法（`grep -n "pub .* as(" → 无命中`）——A 无法复用 D-021 三来源，只能加内置特例。
- **不利** `lib/core/String.h.ct:58`（`ct_str_alloc` 内 `malloc`）：`Str→String` 的每调用点成本由此行决定（E1-c）。

## 4. E3 可证伪预测 + 反例
**预测（A′ 落地后一次性可验）：**
- P1：`cast_str.ct` 的生成物含 `String_to_string` 调用、不含 `(struct String)(...)`，`cc -Wall -Wextra -Werror` exit 0；今天 cc exit 1（E1-a 已证伪"cast 零成本"的弱版本）。
- P2：1000 次 `takev(s)`（String→Str 形参）后 `ct_str_live_count()` 增量 = 0；显式 `takev(s.as_str())` 应同为 0（可作对照；本条是预测，E1 未跑 1000 次）。
- P3：`takeo(v)`（Str→String 形参）返回后 live 增量 = 0；今天显式 `takeo(v.to_string())` 增量 = 1（E1-c），故 P3 今天不成立——S0 是 A 的前置。
- P4：`printf("%s", v)` 仍硬错（今天原文：`cannot pass a 'Str' handle to C function 'printf': use cstr() at the C boundary`，exit 1）；A 不改变参。

**反例（A 若照字面实现就会失败的 4 例，均已实测）：**
- X1 `(String)v` 直通 C cast：check 0 / cc 1。A′ 必须改写为方法调用，不能"emit 原样 cast"。
- X2 `takeo(v.to_string())` 泄漏 1（E1-c）：A′ 必须加调用点释放，否则每次隐式转换漏一个缓冲。
- X3 `take(s.as_str())` 由 callee 存视图后 UAF（ASan exit 134，E1-d），且编译器零警告：A′ 不声称语法保护借用，只在 §4.70 契约中登记。
- X4 `(String)"x"`：解释成字面量绑定 = 0 分配/immortal，解释成 `to_string` = 1 分配；A′ 选择硬错，禁止静默二选一（`(Str)"x"` 同）。

## 5. E4 代价与回退
- **源文件/行数**：`frontend/parse/Expr.h.ct` cast 分支 1732–1738 + 实参前导 4389–4428（约 120–200 行）；`frontend/type/TypeCheck.h.ct:384`（约 40 行）；`backend/emit/EmitExpr.h.ct:1572` + 复用 `Expr.h.ct:780` 的临时量模式（约 60–120 行）。共 **3 个源文件、约 220–360 行**；`lib/core/String.h.ct` 零改动。不含 `bootstrap/ct-ast/{Expr,EmitExpr}.c` 与 `MANIFEST.sha256` 的再生（`selfhost/gen-seed.sh`，机械但必经）。
- **规范/测试**：§4.70 + §4.76 约 60–100 行；`test/ast/` ≥2 正例 + ≥2 负例及 `prog.expected.out`；`check-ast` 全量、345 诊断逐字、自举不动点（日常 2 轮 / tag 前 3 轮）。
- **门禁**：G3 `check-ast.sh`、`check-seed.sh`、`check-warnings.sh`、`check-sanitizers.sh`；G1 任务卡；G8（一提交一事、T-7 先红后绿）。
- **回退**：`CT_STR_CAST=0`，与 `CT_BINDING_CONVERSION` 同构（`frontend/parse/ExprPure.h.ct:137`），off 时与基线逐字节一致；按提交序列 revert（S0 临时释放 → S1 cast 硬错 → S2 糖/实参）；回退后重跑 `gen-seed.sh` 并确认 `check-ast` 逐字节一致；无数据/ABI 迁移。

## 6. E5 steelman B 与逐条反驳
**B 原文**（`battle/string-cast-1/question.md`）：
- :28「普通实参不自动转换；保持 §4.76 的“表达式内不转换”边界」；:31「理由：`Str` 是 borrowed view，`String` 是 owning；隐式转换会隐藏分配/借用/生命周期」；:30「如要做 cast 糖，只允许显式、无分配歧义的形态，并必须写清所有权」。

**Steelman（B 最强形态）**：B-a 统一规则——§4.76:3734 是明文统一边界，为两个类型开洞后 `Vec→Slice`、`U16String→U16Str` 都会来要同样的洞；B-b 隐藏成本——`g(owner)` 在调用点看不出分配，重演 C++ 隐式转换的审计灾难；B-c 借用安全——view 每次隐式生成都增加悬挂面，J-3 不可能靠语法糖解决；B-d cast 语义——C cast 不应被重载成分配；B-e 成本——J-6 的实现/回归/自举开销大于可读性收益，方法已经足够短。

**逐条反驳。**
- 对 B-a：§4.76 的禁令针对**开放登记**的转换源（用户 `as` / `map binding`，可携带任意 recipe 与失败语义）；A 只覆盖**封闭、全函数、编译器已知**的两对内置句柄，目标方法唯一。且 §4.70:3151 已把 `String s = "x"` 字面量绑定制成同类内置特例——A 是内置字符串层第二条同级规则，不是把 §4.76 的开放口子打开。
- 对 B-b：成本位置由**形式参数类型**决定（`String` 形参 = owning，声明处可见），不由调用点语法决定；传 owned String 也走 D-013 retain。A′ 另给默认关的 `-Wstring-conversion`，需要审计的代码可逐点看到拷贝。
- 对 B-c：E1-d 用**显式** `take(s.as_str())` 复现了 UAF（exit 134），同一段 E1-d 显示 lint 只在 return/临时接收者处报警、调用实参零警告——B 的"显式"并未提供保护，安全性差异不成立；真正防线是 callee 契约 + SH-106 + ASan。A 不新增可逃逸状态，`(Str)` 在 cast 位置仍受 SH-106 临时接收者警告。
- 对 B-d：今天 `(String)v` 没有任何可工作的程序（cc 必失败，E1-a），保留这两个字形不改变任何可编译源码的语义，兼容成本为零；A′ 对非同句柄 operand 一律硬错，不做位模式猜测。
- 对 B-e：E4 已量化（3 源文件、约 220–360 行、开关同构、无 ABI/数据迁移）；且 S0（临时泄漏）与 S1（check 放行非法 C）是**既有缺陷**，B 若反对 A 也须为它们另立 issue。A 保留全部显式方法，B 的替代方案不被删除。

## 7. 结论：A 胜出条件
A 不以原样成立——E1-a/c/d 已证明"cast 直通 + 文本替换"会产出非法 C、每调分配、并泄漏/悬挂。A′ 在以下条件全部满足时胜出（判据即验收命令）：

- **W1 语义唯一**：两向转换只映射到 `as_str` / `to_string`；`check-ast` 逐字节（糖 vs 显式）+ 自举不动点一致。
- **W2 安全前置**：S1 使 `ct check` 拒绝一切到 struct 的 C cast（今天 exit 0 → 必须非 0）；S0 使调用点临时 owner 调用后释放（今天 `takeo(v.to_string())` live=1 → 必须 0）。
- **W3 边界**：仅 in 实参、非变参、非 `out`、非泛型待定；`--types` 可见，`-Wstring-conversion` 可选。
- **W4 回退**：`CT_STR_CAST=0` 与基线逐字节一致；改动 ≤3 源文件（不含 seed）且 ≤400 行；回退演练通过。
- **W5 兼容**：不删除/不改变 `.to_string()` / `.as_str()`；不改 §4.76 既有 `as`/binding 行为；`(String)` 旧写法今天本就不编译，无源码迁移。

任一条 W1/W2 不可达（例如必须新增运行时或 AST kind，或无法在调用点释放临时量），或 W4 超预算 → **A 不成立，退回 B**。若仅争议"是否值得为可读性增加语言面"，A 的答案是：两个字形、两对类型、一个默认关的开关，是把增量压到最小的形态；B 保留全部显式方法作为退路。
