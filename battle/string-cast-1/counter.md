# battle/string-cast-1 — 反对席（REVIEW）主张 B

| 项 | 值 |
| --- | --- |
| 席位 | REVIEW（反对 A） |
| 主张 | B：普通实参不做隐式转换；`String`/`Str` 保持 `.as_str()`/`.to_string()`；cast 糖若做，必须显式、单方向、写明所有权 |
| 基线 | 题面写 `fede1033`；实测工作树 HEAD `f67acc02`（`git describe` = `v1.1.0-473-gf67acc02`，比 `fede1033` 多 134 个提交），关键探针在两处输出逐字相同。E2 行号按实测 HEAD；`fede1033` 上对应位移如 §4.76 段 3721、`Expr.h.ct:4296`、`TypeCheck.h.ct:436`、`String.h.ct:140` |
| 环境 | Darwin arm64 / Apple clang 21.0.0；ct-ast 由 `bootstrap/ct-ast/*.c` 现编；探针在 `/tmp/sc1`，一次性 |
| 纪律 | 未读 `claim.md`；未改源码/规范/测试 |
| 结论 | 当前 A 提案下 B 胜出；胜出条件与失效条件见 §7 |

## 1. B 的边界：所有权与生命周期
- `String` 是 owning 句柄 + 8 字节 refcount 头，`use Drop`（`lib/core/String.h.ct:43-46,213-227`）；`Str` 是同一布局的 borrowed view，无 Drop、从不拥有（`lib/core/Str.h.ct:6-10,21-24`）。
- 两个方向不对称：`as_str()` 是 O(1) 视图（`String.h.ct:113-115`）；`to_string()` 走 `ct_str_alloc`，每次一个新 refcount=1 的堆块（`String.h.ct:58-78,142-144,232-234`）。一条隐式规则无法同时表达“零成本借出”和“有释放义务的新分配”。
- 按值传参的契约是“入口 retain、被调方所有出口 release”（spec 3183-3188）；调用方传入的 owning 临时量仍须**调用方**释放，当前发射器没有这一步（§2 P4：`temp live=1`）。
- `Str` 不能作字段 / `Map` 键；非 immortal `Str` 存入 `Vec`/`ADT`/全局有 LANG-22 warning（spec 3198-3206）。视图会不会活过调用，取决于被调方是否存储；类型系统不追踪，逃逸 lint 只看本单元的 return/bind（spec 3171-3177）。
- 所以 B 的边界：①普通实参不转换，保持 §4.76 四类绑定点（spec 3734-3736）；②跨越只经 `.as_str()`/`.to_string()`，U16 对同（spec 3157-3159）；③若加 cast 糖，必须显式、单方向、名字里能读出分配/借用，并复用逃逸 lint；不许默认开启实参转换。

## 2. E1 命令与原始输出

构建与夹具（`R` 为仓库根；夹具全文即下列 `printf` 的每一行，可原样重建）：

```console
$ mkdir -p /tmp/sc1/c; R=/Users/samxx/dsh-ws/ct-lang; T=/tmp/sc1/ct-ast
$ cc -Wall -Wextra -std=c99 -I $R/bootstrap/ct-ast $R/bootstrap/ct-ast/*.c -o $T
$ cd /tmp/sc1/c && export CT_CORE_DIR=$R/lib/core CT_C_BOUNDARY=allow
$ printf '%s\n' '#include <stdlib.h>' 'int main(void){ String s=str_dup("x"); Str v=s.as_str(); Str v2=(Str)s; String b=(String)v; int r=v2.len()+b.len(); b.release(); s.release(); return r==2?0:1; }' > cast.ct
$ printf '%s\n' '#include <stdlib.h>' 'void tv(Str v){v.len();}' 'int main(void){ String a=str_dup("x"); Str v=a.as_str(); tv(a); tv(v); a.release(); return 0; }' > arg.ct
$ printf '%s\n' '#include <stdlib.h>' 'Str f(void){ String s=str_dup("x"); return (Str)s; }' 'int main(void){ Str v=f(); return v.byte_at(0)==120?0:1; }' > esc_cast.ct
$ printf '%s\n' '#include <stdlib.h>' 'Str f(void){ String s=str_dup("x"); return s.as_str(); }' 'int main(void){ Str v=f(); return v.byte_at(0)==120?0:1; }' > esc_explicit.ct
$ printf '%s\n' '#include <stdlib.h>' 'void take_own(String s){ (void)s.len(); }' 'int main(void){ String a=str_dup("x"); String b=a.to_string(); String c=a.copy(); printf("same a=%d b=%d c=%d live=%d\n",a.refs(),b.refs(),c.refs(),ct_str_live_count()); b.release(); c.release(); a.release(); String lit="x"; Str lv="x"; String cp=lv.to_string(); printf("lit owner=%d copy=%d live=%d\n",lit.refs(),cp.refs(),ct_str_live_count()); cp.release(); Str v="hello"; take_own(v.to_string()); printf("temp live=%d\n",ct_str_live_count()); return 0; }' > probe.ct
```

**B 的不利证据一：方法更啰嗦，用户明确要优雅。** `test/ast` 语料有 154 个显式跨越点，每点 9–12 字符：

```console
$ sed -n '7p' $R/battle/string-cast-1/question.md
| 触发理由 | 用户认为方法调用可读性/优雅性不足，希望 cast 糖与参数隐式转换；要求 battle |
$ grep -rho '\.as_str()' $R/test/ast --include=*.ct | wc -l
78
$ grep -rho '\.to_string()' $R/test/ast --include=*.ct | wc -l
76
$ printf '%s\n' 'take_view(a);' 'take_view(a.as_str());' 'take_own(v);' 'take_own(v.to_string());' | awk '{print length($0), $0}'
13 take_view(a);
22 take_view(a.as_str());
12 take_own(v);
24 take_own(v.to_string());
```
**B 的不利证据二：cast 拼写今天被接受，但生成的 C 不合法。** B 不能只说“用方法”，必须把它诊断掉：

```console
$ $T cast.ct -o cast.c; echo rc=$?
rc=0
$ grep -n "(struct Str)(" cast.c
660:    struct Str v2 = (struct Str)(s);
$ cc -std=c99 -Wall -Wextra cast.c -o cast.bin 2>&1 | head -3
cast.c:660:21: error: used type 'struct Str' where arithmetic or pointer type is required
  660 |     struct Str v2 = (struct Str)(s);
      |                     ^           ~~~
```

支持 B 的原始输出（普通实参被拒；同一逃逸，显式写法报错而 cast 放行；显式临时量漏释放）：

```console
$ $T arg.ct -o arg.c; echo rc=$?
arg.ct:3:58: error: type mismatch: 'tv' argument 1: expected 'struct Str', got 'struct String'
ctc: 1 error(s) generated
rc=1
$ $T check esc_explicit.ct; echo rc=$?
esc_explicit.ct:2:44: error: borrowed 'Str' view escapes 'return': the local 'String' owner's lifetime ends with this frame; return an owning 'String' or a caller-owned view
rc=1
$ $T check esc_cast.ct; echo rc=$?
rc=0
$ $T probe.ct -o probe.c && cc -std=c99 -Wall -Wextra probe.c -o probe.bin && ./probe.bin
same a=2 b=1 c=2 live=2
lit owner=-1 copy=1 live=1
temp live=1
```

（`probe.c:680` 为 `take_own(Str_to_string(&v));`：被调方入口 retain/出口 release 配对后，调用方临时 owner 无人释放。）

## 3. E2 `file:line`（实测 HEAD `f67acc02`）

| 方向 | 锚点 | 事实 |
| --- | --- | --- |
| 利 B | `docs/language-spec.md:3734-3736` | 表达式内（算术、**普通实参**、条件、下标）不转换；D-020 的刻意边界 |
| 利 B | `selfhost/ct-ast/frontend/parse/Expr.h.ct:4409` | 普通实参上的可转换类型报 “conversion is only allowed at a binding site … argument N is not one” |
| 利 B | `selfhost/ct-ast/backend/emit/EmitExpr.h.ct:1572` | cast 发射为 `(<type>)(<expr>)` 的 C 强转；无所有权语义 |
| 利 B | `selfhost/ct-ast/frontend/type/TypeCheck.h.ct:384-390` | cast 的静态类型就是写下的 type text，不查源→目标是否可转 |
| 不利 B | `test/ast/231_str_ops/prog.ct:9-27` | 5 个 `.as_str()`、6 处 compare、5 个 `.release()`；简单操作也满屏显式转换 |
| 不利 B | `test/ast/p80_methods/prog.ct:19,43-51` | 3 个显式转换与 `cp_own.release()`；作者必须自己记释放 |
| 不利 B | `docs/language-spec.md:3149-3152` | `String a = "x"` 是 immortal（refs=-1），`to_string()` 副本 refs=1：同一类型，释放义务不同 |
| 不利 B | `selfhost/ct-ast/frontend/parse/Expr.h.ct:1690-1738` | `(T)e` 对任意 type text 都建 `N_CAST`；B 的现状会接受 `(Str)`/`(String)`，直到 cc 才炸（§2） |

## 4. E3 可证伪预测与反例

B 的强形式（可一次验证）：

- **P1**：语料没有 cast 形式的跨越，禁止它不破坏程序——`grep -rnE '\((Str|String|U16Str|U16String)\)[[:space:]]*[A-Za-z_"(]' --include=*.ct test examples selfhost lib | wc -l` = `0`。
- **P2**：`test/ast` 语料全部显式跨越（§2 的 78+76），普通实参一条都进不来（`arg.ct` rc=1）。
- **P3**：若 B 成立，危险的视图跨越都应被逃逸 lint 抓住。
- **P4**：若 B 成立，显式 owning 转换的所有权应在调用点被处理干净。
- **P5**：若 B 成立，`(T)e` 仍是纯 C cast，没有所有权副作用。

反例（均已跑）：

| # | 反例 | 实测 | 打破了什么 |
| --- | --- | --- | --- |
| C1 | `return (Str)s;` vs `return s.as_str();` | cast 版 `check` rc=0；显式版 rc=1 且报 `borrowed 'Str' view escapes 'return'` | P3：cast 形式绕过 lint |
| C2 | `take_own(v.to_string())` | `temp live=1`；`probe.c:680` 无调用方释放 | P4：显式写法也不自动处理所有权 |
| C3 | `(Str)s` / `(String)v` | ct-ast rc=0，cc rc=1（§2） | P5：cast 对 struct 不是纯 C cast，已是坏拼写 |
| C4 | 同一程序打印 `a/b/c` 的 refs | `same a=2 b=1 c=2 live=2`：`to_string()` 深拷贝，`copy()` 才 retain | A 的 `(String)str ≡ to_string()` 对同类型不是恒等 cast |

B 因此退到弱形式：显式方法能覆盖**正确书写**的代码，但覆盖不了坏 cast 拼写（C3）、调用方临时 owner 的释放（C2）、cast 形式的 lint 绕过（C1）。这三件要用诊断/lint 补；A 的隐式化会把它们全部继承，并额外去掉源码里的提示。

## 5. E4 代价与回退

| 成本 | A（cast 糖 + 普通实参隐式） | B（拒绝 + 方法） |
| --- | --- | --- |
| 触及文件 | ≥3：`Expr.h.ct`(5268) 的 cast 分支与实参检查、`TypeCheck.h.ct`(1691)、`EmitExpr.h.ct`(6029)；还要新临时/释放路径 | 2–3：cast 分支拒绝 + 诊断；若加 lint，扩 `Stmt.h.ct`/p106 |
| 行数 | 估 150–350 行 + 8–12 夹具；调用方 release 若做进控制流（`?`/errdefer/提前 return）另加 50–150 | 估 10–25 行 + 2–4 负例；现存 cast 用例 0，不生成 C 变化 |
| 语义风险 | `f(view)` 每次静默 malloc；`g(temp_owner)` 视图可能悬垂；`(String)a` 从恒等变深拷贝 | 保留啰嗦；坏 cast 拼写若不诊断会继续在 cc 阶段炸 |
| 门禁 | `check-ast`（新语料/生成物）、p106（隐式转换的 lint 覆盖）、G3/G5/G8 | `check-ast` 负例、G3/G5/G8；goldens 不动 |
| 回退 | 关 flag（仿 `CT_BINDING_CONVERSION`）+ revert；若已加调用方释放，必须重跑 ASan/leaks | revert 一个提交；不碰生成物 |

B 的回退是“删掉新诊断”，对合法程序零影响；A 的回退要同时撤类型检查、发射与（若有）清理路径，漏一处就留下“能编译但所有权不对”的中间态。

## 6. E5 steelman A 与逐条回应

A 的最强版本（原文，`question.md:15-24`）：“`(String)str` ≡ `str.to_string()`（owning 副本）”；“`(Str)string` ≡ `string.as_str()`（借用视图）”；“普通实参位置自动做上述转换”；“仍保留 `.as_str()` / `.to_string()` 作为显式写法”。其强处：

1. **映射唯一**：目标类型决定方向，没有用户自定义重载，编译器总能选出唯一转换——这是隐式转换风险最低的形态。
2. **框架一致**：§4.76 已在四个绑定点转换，普通实参是“最后一个缺口”；补上比另立规则更连贯。
3. **收益真实**：§2 的 154 个点、每点 9–12 字符；用户的诉求就是这一点。
4. **增量可开关**：显式方法保留，旧代码不破坏；可仿 `CT_BINDING_CONVERSION=0` 回退一步。

逐条反驳：

1. 唯一的是**方向**，不是**代价**：`(String)` 必然分配（C2），`(Str)` 必然借用（C1/C3）。编译器只能在“隐藏 malloc”和“隐藏可能悬垂的借用”之间选，不能两者都避免。
2. §4.76 的四个点都有“放转换结果的槽”（变量、赋值、return、带生命周期的 `out` 临时量，spec 3715-3726）；普通实参没有槽也没有清理点，补它要新造临时量+释放，是新的生命周期机制。且查找键是 `as`/`to`，不是 `as_str`/`to_string`（spec 3667-3669）——A 实际是给两个内建类型开特例，绕开注册表。
3. 收益只算一半：`take_own(v.to_string())` 24 字符但 `live=1`；安全写法 `String t=v.to_string(); take_own(t); t.release();` 62 字符。A 若自动补释放，就是把 62 字符藏成 24 字符（正是 B 反对的隐藏分配/借用）；不补就是 C2 的泄漏。
4. “增量”对同类型不成立：A 定义 `(String)a ≡ a.to_string()`，而 `a.copy()` 才是 retain（C4）。这让看似恒等的 cast 变成深拷贝；旧代码不破坏，新代码的所有权却被拼写误导。

## 7. 结论：B 胜出的条件

B 在**当前 A 提案**下胜出，因为 A 没有回答三件事：`f(view)` 的临时 owner 谁释放、`g(temp_owner)` 的视图会不会活过调用、`(String)a` 的深拷贝是否叫 cast。A 的 4 条只写了“≡ 方法 + 自动转换”，没有所有权/清理条款；按 J-1/J-2/J-3，这不足以进场。

B 胜出还必须自己补三条，否则 B 只是“更啰嗦的现状”：①`(Str)`/`(String)`（含 U16 对）cast 目标必须被诊断拒绝并指向 `.as_str()`/`.to_string()`，现状的“接受后在 cc 炸”（C3）不可接受；②owning 临时量作为按值 owning 实参必须有 lint/错误（“先绑定再释放”），覆盖 C2；③若将来做 cast 糖，只允许显式、单方向、名字可读出分配/借用，并复用 p106 逃逸 lint，不得默认开启普通实参转换。

B 失效条件：用户把“优雅”置于显式所有权之上，且 A 愿意补上调用方临时释放的发射 + 隐式转换的 lint 覆盖，并用 ASan/leaks 证明所有出口零泄漏。那时 A 可实现，但代价按 §5 计；在 A 补这些之前，B 胜。
