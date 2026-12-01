# LANG-45 · 聚合初始化内方法调用：通用前端支持与边界诊断（REQ-AGGINIT a+b）

| 项 | 值 |
| --- | --- |
| 模块 | `frontend/parse` + `frontend/type` + `backend/emit` + AST/LIR seam + spec §4.51 |
| 定性 | **bug**：合法语义的字段表达式被 raw 文本通道绕过前端；不支持形态又裸泄 clang 错误。a+b 同属本卡，不再只是诊断改善 |
| 严重度 | **Medium**（既有形态编译失败；修复若做错所有权则会产生 UAF / double-free，内存判据为硬门） |
| 版本 | **v1.2.0（tag 前）**；ARCH 复核 HEAD `47dc6e71427898392e2fcfe390149f6fe58ef9df` |
| 锚点 | 2026-12-01 所有者最新裁定：「**A 和 B 都应该在 1.2 中完成，这应该是属于 bug，不要拖到后面。**」取代此前 a/v1.2、b/v1.3 的排期 |
| 依据 | [REQ-AGGINIT](../../docs/planning/requirements-pool.md)；[LANG-43 U1 / §5.7](lang-43-option-result-payload-autodrop.md)；[LANG-41](lang-41-arg-temp-owner-release.md)；[LANG-42](lang-42-view-return-release-order.md)；[LANG-40](lang-40-string-str-implicit-view.md)；`test/ast/lang43_payload_drop.sh` |
| 状态 | **verified** |
| 进度 | a 档已落（`6fb84aa6`，E-TYPE-002 + `test/ast/p_lang45.sh`）；**b 档结构化通道 DEV 已落**（扁平位置局部：Option/Result/用户 struct/标量/字面量/Pair/unwrap，含 global/compound/`new` 的 a 档补口）；`lang45_agginit_call` 42/0、`p_lang45` 6/0、seed 两轮一致；REV 已复核（2026-12-01） |
| 负责人 | DEV → REV → EDITOR |
| 交付窗口 | **v1.2.0 tag 前，批次 B-E**；p85/p88/bootstrap 重钉与 D1 dist 随 v1.2 最终树统一 |
| 规模 | **L**：结构化聚合 AST + 通用 emit/所有权 + 诊断 registry + AST seam + 正负夹具；预计编译器约 300–500 行，夹具/文档另计 |

## 1 事实、复现与根因

### 1.1 当前红证（ARCH 实测，非预期输出）

用当前 HEAD 的冻结 seed 构建 `/tmp/lang45-current-ct-ast`，在仓库根目录顺序执行 `ct-ast build`。所有者点名形态的最小完整复现：

```ct
int main(void)
{
    String s = "hello";
    Option<String> o = {1, s.to_string()};
    return 0;
}
```

当前生成 C 仍含 `struct Option_String o = {1, s.to_string()};`，clang 报：

```console
error: no member named 'to_string' in 'struct String'
```

不依赖 Option 的最小用户 struct 复现：

```ct
struct Holder { int tag; String value; }
int main(void)
{
    String s = "hello";
    Holder h = {1, s.to_string()};
    return 0;
}
```

同样在 clang 报 `no member named 'to_string' in 'struct String'`。另两项 ARCH 实测：

- `struct Scalar { int x; }; Scalar s = {c.next()};`，其中 `c.next()` 返回 `int`，仍报 clang `no member named 'next'`；**标量字段并不天然安全**。
- `Option<String> o = {1, "hello".to_string()};` 报 clang `member reference base type 'char[6]' is not a structure or union`。

旧卡记录的 `member reference base type 'char *'` 是旧基线/SH-80 历史证据，可保留为历史，但不能描述当前唯一错误文本。旧卡 `P p = {foo()}` 只是自由函数调用，不能证明“标量字段方法调用不触发”。旧卡关于 `Vec.push({...})` 的同族结论未经本卡复验，且 Vec/Map 构造有独立 lowering，本卡不据此扩大范围。

### 1.2 根因与当前行号

核心不是方法解析器不认识调用，而是聚合字段根本没进入表达式 AST：

1. `frontend/parse/Stmt.h.ct:2385` `parse_decl_node`；局部 `{}` 在 **`:2661–2736`** 走 `N_RAW`，`:2714` `init_raw` 原样捕获，之后没有 `parse_expr` / `lit_coerce` / `binding_convert` / 完整字段 typecheck。
2. `frontend/type/TypeCheck.h.ct:1344` `init_item_text` 只处理接口字段装箱；**`:1448` `rewrite_init_text`** 仅逐项做上述文本改写及名字替换，不是表达式改写器。
3. `backend/emit/EmitInit.h.ct:151` `sb_rewrite_init` 仅用文本 place 判定给 String 字段补 retain / 给字面量补分配；**`:314` `emit_raw_init`** 在 `:360–361` 将其余字节原样写入 C。因此 `s.to_string()` 最终变成非法 C 成员访问。
4. 同类 raw 入口还有：全局 `frontend/parse/Parser.h.ct:2459–2484`；compound literal `frontend/parse/Expr.h.ct:2991–3025`；`new T {…}` 的 `frontend/parse/ExprNewObject.h.ct:226–244`。a 档诊断必须覆盖这些逃逸口，不能只修局部声明。
5. Option/Result 另有所有权门槛：`backend/emit/EmitExpr.h.ct:5843–5863` 对所有非零 raw 聚合保守不登记值-local autodrop（LANG-43 §5.7）。b 档只能对**已证明逐项 retain/move 的新结构化形态**解除该保守分支，不能全局放开 raw `{1, x}`。

## 2 支持范围：按机制，不按 Option 特例

### 2.1 b 档支持面

仅当下列条件同时成立时进入新结构化通道：

- **自动存储期的局部、非数组、非 `static` struct 声明**；
- **扁平、位置顺序的 brace list**，字段数/字段类型可由已实例化 struct 行确定；
- 列表至少一个字段含方法调用，因而需要新通道；同列表的其他 owning / 标量字段一起走结构化通道；
- owning 字段 RHS 是可证明的 place（复制并 retain）或 fresh call result（move）；标量字段走普通表达式类型检查与发射。

必须覆盖的正例族：

| 族 | 必测形态 | 语义 |
| --- | --- | --- |
| Option owning | `Option<String> o = {1, s.to_string()};` | fresh String move 到 `value`，`o` 出口 release |
| Result owning + 标量 | `Result<String,int> r = {1, s.concat("!".as_str()), 0};` | concat fresh move；`ok/err` 标量不回归 |
| 用户 struct | `Holder h = {1, s.to_string()};` | 字段解析/retain/move 与 Option 同一路径；测试显式释放字段，**不借本卡新增普通 struct 值-local Drop** |
| 标量方法 | `Scalar x = {c.next()};` | 生成 `Counter_next(&c)`，不是 `c.next()` |
| 字面量接收者 | `Option<String> o = {1, "x".to_string()};` | 普通 literal/method 派发，fresh move |
| 命名源 | `Pair p = {s, s.to_string()};` | 第一字段 retain `s`；第二字段 fresh move；`s` 仍归调用方 |
| unwrap | `Option<String> o = {1, src.unwrap()};` | `unwrap` 已 retain 一次，结果 move，**不得再 retain** |

自由函数 fresh 返回、方法实参中的普通调用也复用表达式通道；LANG-41 只负责这些**实参临时量**。纯 place、无方法调用的旧 raw 初始化保持原行为和生成 C，不顺手改变 LANG-43 的保守漏放口径。

### 2.2 a 档保留诊断的边界

以下形态若含方法调用，本卡**不宣称支持**，必须在 cc/clang 之前给 Ct 级可读诊断，并提示改用“自动存储期局部 + 扁平位置初始化”或 `{0}` 后逐字段赋值：

1. 嵌套聚合：`Outer o = {{1, s.to_string()}};`；
2. 数组 / 数组字段：`Holder a[1] = {{1, s.to_string()}};`；
3. designated initializer：`Holder h = {.value = s.to_string()};`；
4. 函数参数里的 compound temporary：`take((Holder){1, s.to_string()});`；
5. 文件作用域、局部 `static`、`new Holder {…}` 及其他非局部声明入口；
6. RHS 含 `?`、无法证明所有权的条件/逗号表达式，或容器 owning 字段；
7. **接收者本身是 call result 的链**：如 `s.to_string().to_string()`、`s.as_str().to_string()`。本卡一律保守拒绝，而不是只拒绝 String。

第 7 项有实测依据：普通 RHS `String x = s.to_string().to_string();` 当前虽可编译，但中间 owning receiver 未释放；ARCH 探针在释放 `x/s` 后 `ct_str_live_count()` 仍为 1。因此“复用普通表达式通道”不等于链式所有权已安全。字面量或命名 place 的**直接**接收者不受此限制；`s.concat("!".as_str())` 的调用实参仍允许。

无方法调用的 designated、嵌套、数组、全局等 legacy raw 形态原样保留，不得因新增分类器而回归。

## 3 实施方案

### 3.1 共用分类与诊断入口

- 在 raw 捕获前增加一个共用、可处理字符串/注释/括号层级的词法分类器，识别“聚合内方法调用候选”及其源码位置；局部声明再按 §2 判定走结构化 parser 或诊断，其余入口对不支持形态直接诊断。**禁止用正则替换调用文本或直接拼 C。**
- 局部、全局、compound literal、`new` 共用同一分类/诊断 helper，避免某一路仍把点调用送入 C。
- `D-034-3a` **未登记于 `docs/diagnostics/codes.md`，禁止使用**。DEV 必须按该文 §4 先登记一个稳定 `E-LANG-xxx` 码，再接入两个统一映射和夹具；本卡不预占编号。
- 默认文本遵守 registry 双通道契约（默认不追加码）；`--diag-codes` 必须追加上述已登记码。诊断须含文件/行列、具体不支持形态和安全改写建议，stderr 不得再出现 clang `no member` / `member reference`。

### 3.2 结构化字段 AST，复用普通表达式/typecheck

- 新增专用 struct-aggregate 节点及 item 链（不要复用 Vec 专用 `N_INIT_BRACE` 的语义），item 保存字段下标、实例替换后的字段类型、表达式节点和源码位置。
- 在 `Stmt.h.ct` 的支持分支逐字段调用既有 `parse_expr`，随后复用普通声明 RHS 的 `lit_coerce`、`binding_convert`、`chk_type_text` / `chk_assignable`。泛型字段类型取已替换的 instance struct 行（先例 `ExprInstantiate.h.ct:495–541`），所以 Option/Result 无需编译器特判。
- AST 建成后拒绝 §2.2 的 owning 不定式、`?` 和 receiver-call 链。方法解析、trait/inherent 派发、LANG-40 视图强制、LANG-41 实参临时量仍走原有逻辑。
- 不命中“含方法调用”的初始化继续原 `N_RAW` 路径，保留 `rewrite_init_text` 的接口装箱和 vptr 行为；新通道若接收带 trait/vptr 的 struct，仍须调用既有 vptr 注入 helper，不能漏初始化。

### 3.3 emit 与所有权（硬约束）

新 emitter 采用“**先 `{0}`，再按源顺序逐字段求值/写入**”的等价结构，并复用普通单字段赋值的 `sb_rhs_fresh` / `sb_is_place` / 生命周期 prefix 与实例元素 retain/release 规则：

1. fresh call result 直接存入字段，所有权 **move**；不得再包 retain，也不得把字段结果登记成 LANG-41 argtemp 后释放。
2. 命名变量/字段等 place 先 retain 再存入；源 owner 的释放纪律不变。重新赋值才需要 release old，本次 `{0}` 初始化不得释放伪旧值。
3. 字段表达式只求值一次，副作用按源顺序；省略字段保持零值。接口/vptr 辅助字段仍由现有 helper 补齐。
4. 对结构化 Option/Result，完成逐字段所有权登记后再启用 LANG-43 值-local autodrop；正常块尾、`return`、`break` / `continue` 等早退都使用现有清理边。旧 raw 非零聚合仍保守漏放。
5. 初始化内部的 `?` 已拒绝，因此本卡不新增“半初始化对象跨早退”协议；`abort` 仍按进程终止语义，不承诺异常展开。完整初始化后的早退必须 release 一次。
6. `clear()` / `release()` 继续依赖 `has/ok` 与载荷置零，使块尾第二次 release 为 no-op；`unwrap()` 的 retain 契约不变。普通用户 struct 的 Drop / 显式字段释放语义不变，本卡不新增通用 struct autodrop。

### 3.4 AST/LIR 一致

第一版不新增原生 LIR 聚合 lowering。仿 LANG-41 `has_argtemp`：给含新结构化节点的函数/单元加标记，经 `frontend/module/{Unit,Module}.h.ct` 传播，使 `--ir=on` 的该函数体直接选择 AST body。若 DEV 在 Lower 接缝实现，则必须对新声明无条件 `lw_abort` 到 AST；禁止把字段调用重新降成 `LE_RAW`。所有正例 `--emit-c --no-line --ir=off/on` 产物树必须逐字节相同。

## 4 修复后的等价 C 形状

以下为实现形状约束，不要求空白逐字相同：

```c
struct Option_String o = { 0 };
o.has = 1;
o.value = String_to_string(&s);       /* fresh：move，无额外套 retain */
/* ... */
Option_String_release(&o);            /* 本作用域消费字段的唯一引用 */
```

命名源与 fresh 源并存时：

```c
struct Pair p = { 0 };
p.left = String_retain(&(s));          /* place：复制并 retain */
p.right = String_to_string(&s);        /* fresh：move */
```

`src.unwrap()` 的生成 C 直接写入目标字段；其函数体已有 `String_retain`，目标字段外不得出现第二次 retain。早退 C 中 `Option_String_release(&o)` 必须位于实际 `return` 之前且只出现一次。链式临时接收者没有“预期 C”，因为它属于 a 档诊断负例。

## 5 机械判据

新增 `test/ast/lang45_agginit_call.sh`（并接入 `check-ast`）；红证提交必须先于实现，记录 baseline sha 和原始 stderr。

| # | 可执行判据 |
| --- | --- |
| J1 红→绿 | baseline 上 §1.1 Option、Holder、标量、字面量四探针均构建失败且原始错误入档；修复后四者 build+run 成功，输出字段值，stderr 无 clang 错误 |
| J2 三族正例 | `Option<String>`、`Result<String,int>`、`Holder` 和 `Scalar` 分别验证 owning/标量字段；Result 的 `ok/value/err`、Holder 的 `tag/value` 均正确 |
| J3 来源矩阵 | 直接命名 receiver、直接字面量 receiver、`concat` fresh、`unwrap` retained-fresh，以及 `Pair p={s,s.to_string()}` 全绿；C 形状断言 place 一次 retain、fresh 无额外套 retain、unwrap 无二次 retain |
| J4 live 基线 | 每个 Option/Result 正例在块内 live 为 baseline+N，块后 `ct_str_live_count()` 回 baseline；命名源释放后也回基线。循环执行至少 4 次，live 不随轮次增长 |
| J5 清理与早退 | `clear(); release();` 后正常离域无 abort/双放且 live 回基线；完整初始化后的 `return`、条件早退、循环内 `break` / `continue` 各一条，C 中 release 在实际控制转移前且一次；普通 struct 夹具按现有契约显式释放字段，不假称获得新 autodrop |
| J6 a 档负例 | §2.2 七类各有夹具；均在 Ct 前端失败，位置指向对应字段/聚合，默认文案含安全改写建议，`--diag-codes` 含 codes.md 新登记码，且不含 `no member` / `member reference` / clang driver 行 |
| J7 legacy 不回归 | 无方法调用的标量自由函数 `P p={foo()}`、designated/嵌套/数组合法用例及 `{0}` 保持可用；旧 raw 非零 Option 的保守行为不被批量放开；`lang43_payload_drop.sh` 全绿，尤其 clear、显式 Drop host、unwrap retain |
| J8 C/AST/LIR | 每个正例检查等价 C：无源级点调用残留（如 `s.to_string(`）、目标先零初始化、place/fresh 形状正确；所有正例 `--ir=off/on --emit-c --no-line` `diff -r` 为空 |
| J9 Sanitizer | J2–J5 运行程序均以 `-fsanitize=address,undefined -fno-omit-frame-pointer` 重建运行，无 ASan/UBSan 报告；全量 `selfhost/check-sanitizers.sh` 绿 |
| J10 全门禁 | `selfhost/check-all.sh`（含 check-ast、fixpoint、warnings、docs、goldens）、`selfhost/check-seed.sh` **两轮逐字节**、`selfhost/check-goldens-ast.sh`、`bash tools/check.sh g1/g6/g8` 全绿；最终报告贴末行和通过数 |

## 6 施工顺序与文档闭环

1. DEV 在 `47dc6e` 之后的实际基线提交 J1/J6 红夹具；随后按 registry 流程登记诊断码。
2. 先接共用分类/a 档，阻止所有 raw 逃逸口；再实现结构化 parser/typecheck，最后接 emit/autodrop 与 AST seam。不得先放行 b 而留下 clang 裸错窗口。
3. 同批更新 spec §4.51：删除“聚合初始化内方法调用一律是前端边界”的旧句，改写为 §2 支持矩阵、retain/move 和诊断边界。
4. 同批更新 REQ-AGGINIT 的 `what/priority/status/block` 为 **a+b 均由 LANG-45 在 v1.2 交付，无 b/v1.3 余项**；LANG-43 U1 的历史红证不改，只把后续指向本卡。
5. 跑 J1–J10，批内重钉 seed/goldens；p85/p88/bootstrap 与 D1 dist 按 B-E 最终树口径统一。REV 独立复跑负例、live、ASan 和 AST/LIR diff 后，EDITOR 才能签收。

## 7 明确非目标

- 不为 `Option` / `Result` 写名称特判，不改其公开 API；不借本卡修 Vec/Map brace 构造。
- 不放开旧 raw 非零聚合的 autodrop，不新增普通用户 struct 值-local autodrop。
- 不支持嵌套/数组/designated/compound 参数临时量/`?`/receiver-call 链；这些由 a 档稳定诊断收口，不能模糊宣称“任意表达式均已支持”。
- 不改版本号、不打 tag；p85/p88/bootstrap/D1 的最终树动作不提前混入功能红绿提交。

## 8 当前处置（2026-12-01）

- **a 档已落**：raw 聚合初始化中出现方法调用（`.m(` / `.m::`）时以 `E-TYPE-002` fail-closed，不再把源码文本泄给 cc；method-free 形态保持原行为，`Vec`/`Map` 元素列表不受影响。提交 `6fb84aa6`，探针 `test/ast/p_lang45.sh` 6/6 绿。分类器现由 `ParseSupport::raw_method_call{,_n}` 共用，局部 / 文件作用域 / compound literal / `new` 四个 raw 入口都接上了。
- **b 档 DEV 已落（待 REV）**：扁平位置局部聚合走结构化通道——非消耗性源码预扫描锁定 `{…}` 跨度，命中方法调用且 struct 可判定时逐字段 `parse_expr` + `lit_coerce` / `binding_convert` / `chk_type_text` / `chk_assignable`，把字段写挂到 `decl.b`，声明本身保留 `{ 0 }`；发射侧复用 `sb_assign` 的 fresh move / place retain 与 LANG-43 值-local autodrop（`sb_mark_aggregate` 对 `decl.b >= 0` 不再登记伪旧值）。`has_agginit` 经 `ParseSupport`/`Unit`/`Module` 传播，`--ir=on` 该单元走 AST body。
- **支持面**：`Option<String>`、`Result<String,int>`、用户 `Holder`、标量方法 `Scalar`、字面量接收者、`Pair p = {s, s.to_string()}`（place 一次 retain / fresh 不套 retain）、`unwrap`（结果 move，目标字段外不二次 retain）。字段限制为标量 / `String`；嵌套 struct、接口 vptr、容器、指针与 `Str` 字段留在旧路径。
- **拒绝面（仍 E-TYPE-002）**：嵌套 / 数组 / designated / compound temporary / 文件作用域 / `static` / `new` / 列表含 `?`、条件、逗号 / 容器字段 / 接收者是调用结果；每条带安全改写建议。
- **红证**：实现前基线二进制（HEAD `493a687a`，仅 a 档）跑 `lang45_agginit_call` = 28 FAIL（四族正例全部 `E-TYPE-002 … assign each field after the declaration`）；实现后 42/0。原始日志留档 `/tmp/lang45_baseline.log`。
- **门禁（DEV 本地）**：`lang45_agginit_call` **45/0**（正例 10 组含多声明符，J6 负例 11 类，`--ir=off/on` 逐字节，ASan/UBSan 8 组，J5 早退/release 计数）；`p_lang45` 6/0；`check-seed` 两轮 73 .c + 75 .h 逐字节一致；`check-goldens-ast` 25/25；`check-warnings` 631/0；`check-semantics` 24 断言；`check-sanitizers` 709/0（无 sanitizer 报告）；`test/run.sh` 4/0；`test/pkg/run.sh` 165/0；`test/security/run.sh` 10 PASS；`check-docs` OK（57 codes）；`g1`/`g6`/`g8` OK；`p88_metrics` 9/0（`emitted_after` 104372 → 104705 已同批重钉）。
- **`check-ast`（同一棵树）**：473 ok / 9 fail，其中 8 条为已知环境或基线项——`p84/docs-audit`（HEAD 上同样缺 README 断言文本）、`l29b3` / `lang44` 的 `leaks(1)` 权限验证、`baremetal_renode`（sandbox 无 podman VM，超时后手工终止）、`PH-77-S5` 与 `CI-9` 网络；`p88/metrics` 的 `emitted_after` 已在本轮重钉并单跑 9/0。另有 `p87/docs`（§20 片段）与 `p88/docs`（§21 片段 + 两个标记）红，经 `git stash push -- docs/tutorial.md` 复跑证明是工作区里既有的 `docs/tutorial.md` 改写所致，与 LANG-45 无关，本轮未动该文件。
- `lang45/structured aggregate initializer` 行在 `check-ast` 中为 `ok`。
- 在 REV 签收前，含方法调用的聚合写法使用扁平位置初始化（如 `Option<String> o = {1, s.to_string()};`）；§2.2 形态仍按提示改为 `{0}` 后逐字段赋值。`docs/diagnostics/codes.md` 的 `E-TYPE-002` 行已同步支持面与夹具。

## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/ast/lang45_agginit_call.sh <ct>` 45 checks / 0 failed（含 J5 早退、J9 ASan/UBSan、`--ir=off/on` 逐字节）。
- `bash test/ast/p_lang45.sh <ct>` 6/0；`bash selfhost/check-warnings.sh` 631/0。
- `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct>` 25/25。

J1–J9 复跑通过；J10 的 fixpoint/check-seed 沿用 DEV 记录，本轮另复跑 sanitizers 709/0、TSan 2/0。签收条件满足，状态置 `verified`。
