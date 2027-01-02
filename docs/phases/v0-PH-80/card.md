---
phase-id: v0-PH-80
version-minor: 80
---

# Phase 80 — `String` / `Str`（S5）

> 命名注记（LANG-24 Stage A）：本文件是历史快照，正文保留当时的 `box<T>` 拼写；v1.0 起规范拼写为 `Box<T>`（见 docs/language-spec.md §1.2）。

> 迁移注记（v1-PH-5 S2c，2026-12-09）：`v1.5.0` 起静态方法调用统一写 `Type::name(...)`；本文件是历史文本，正文里的点形态按原样保留，不随迁移改写。


<!-- g2:interface -->

> **状态：完成**（2026-11-20 立项并开卡；D-013 签收后 S5a-1…4、S5b-1 删旧迁移与 S5b-2 文档
> 均已交付 `v0.80.0`；E80-1…8 全通过，C-7 回滚演练与外部 dry-run 见 §7.7/§7.8）。
> **签收：EDITOR 2026-11-20**（主编统一签收；卡作者 REQ）。
> **施工闸门（D-013 修订）**：C-1…C-6 已过（D-013 入库签收、卡/计划消歧、`.data` 裁定、P-7.3 在
> `c3f2e0ea` 重放 16/16、P-7.4 五项隔离原型、retain 合同），P-7.4-7 的 `box<String>` 移出 S5a 入口
> （回填 = v0-PH-81 收口），P-7.4-6 已在 S5b 用外部/独立副本 dry-run 关闭；C-7 回滚演练见 §7.7。
> **前置**：P-7.3 最小垂直切片；v0-PH-79 切片表示收口 ✅；D-013 已签收。
> **布局说明**：phase-ID 迁移已执行（DOC-74 / DOC-83，D-019），本卡位于 `docs/phases/v0-PH-80/card.md`。
> **依据**：[提案 v2 §3/附录 C](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md)、[D-011](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-011.md)、
> [phase 安排](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-phase-plan.md)。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 编号 | v0-PH-80（`docs/phases/v0-PH-80/card.md`） |
| 目标 | UTF-8 `String` owning / `Str` 借用；UTF-16 `U16String`/`U16Str`；L1 字面量；不可变；std::str 逃生层 |
| 范围 | 内建类型、16 字节句柄 + refcount 头、字面量、转换、码点/字节/UTF-16 下标、核心方法集、std 迁移 |
| 非目标 | 正则/locale/normalize（走 shim）；借用检查；`box/new`；切片本体（v0-PH-79） |
| 交付物 | 编译器/内建层、`test/ast/p80_*`、std/跨仓迁移、文档 |
| 任务清单 | §2（S5a/S5b） |
| 退出判据 | E80-1…E80-8（§3） |
| version-minor | 80（v0-PH-80，`d=0`） |
| 已知风险 | R80-1…R80-6（§4） |

## 1 需求与边界

```ct
String s = "abc";                  /* UTF-8 owning；L1 immortal 字面量 */
Str v = s.as_str();                /* UTF-8 借用视图 */
u8 b = v.byte_at(0);
u32 cp = v.codepoint_at(0);
Str ch = v[0];                     /* 单码点视图，只读 */

U16String js = U16String.from_utf8("abc");
u16 c = js.char_code_at(0);
U16Str jc = js[0];                 /* UTF-16 code unit 视图，只读 */
```

- `String`/`Str` UTF-8；`U16String`/`U16Str` UTF-16；跨编码只走显式工厂。
- `String` 字面量 L1 immortal（`refs=-1`，只读区，Drop 不释放）；`Str` 字面量是借用视图。
- `String` 不可变：`s[i] = ...` 永远不合法；内容变化返回新值。
- UTF-8 用户接口用码点下标；`byte_*` 提供字节级 O(1) API。
- `String[i]` 返回单码点 `Str` 视图；`U16String[i]` 返回单 code unit `U16Str` 视图；都只读。
- `.data` 只读且不保证 NUL；`cstr()` 是 C 边界唯一出口。
- U16 首轮只做 JS 核心子集（snake_case）；`match`/locale/normalize 走包 + shim。
- `String`/`Str` 内建化，迁出 std；旧 owning `Str` 在兼容窗口内仅以 `std::str::Str` 限定名存在。

### 1.1 分期

| stage | 内容 | 入口 |
| --- | --- | --- |
| S5a 内建层 | `String/Str` + `U16String/U16Str` 类型、L1 字面量、核心方法、旧 `Str` 限定名并存 | P-7.3；v0-PH-79 收口 |
| S5b 删旧/迁移 | 删旧 `Str`、std 消费者迁移、索引/包版本、README/spec/roadmap 三处同步 | P-7.4；S5a 收口 |

### 1.2 P-7.4 入口证据清单（施工前补齐）

P-7.3 最小切片已 rebase 到 `5736f0d5` 并重放 **16/16**，产物 [`j6-evidence/p73/p73-rebased-5736f0d5.patch`](https://github.com/samxxu/ct-governance/blob/main/docs/planning/j6-evidence/p73/p73-rebased-5736f0d5.patch)；它替换了旧 `lib/std/Str.h.ct`，只作 S5a 参考，不直接合并。

| # | 项 | 通过方式 |
| --- | --- | --- |
| P-7.4-1 | `.data` 最终类型裁定（`const char *` + lint 或保留 `Str` 视图） | 证据里固定一种，负例覆盖 `printf("%s", s.data)` |
| P-7.4-2 | 旧 owning `Str` 仅 `std::str::Str` 限定名；裸名 `Str` 是借用 | 同单元并存、限定名解析、迁移正例 |
| P-7.4-3 | 既有测试套件全绿，或列出经批准的迁移清单 | `test/ast` / `examples` / std 消费者逐项记录 |
| P-7.4-4 | `Map<Str,V>` key 块、`str_slice`/`str_dup` 命名迁移 | 编译 + 运行 + 行为等价 |
| P-7.4-5 | UTF-8 码点/`byte_*` API 与 U16 核心 JS 方法全量清单 | 方法逐个正例/负例 |
| P-7.4-6 | 外部消费者 `Str`→`String` dry-run | 至少一个跨仓/外部工程可编译、行为等价 |
| P-7.4-7 | A.3.1–A.3.3 全绿 + ASan/UBSan | 原始输出与退出码 |

## 2 任务

| 任务 | 交付 | 验收 | effort |
| --- | --- | --- | --- |
| S5a-1 类型/布局 | 16 字节句柄 + 8 字节头；immortal 空串/字面量 | `p80_layout` | M |
| S5a-2 字面量/转换 | L1 字面量；`to_string`/`as_str`；UTF-16 工厂 | `p80_literal` | M |
| S5a-3 方法/下标 | UTF-8 码点/字节 API；U16 核心 JS 方法；只读 `s[i]` | `p80_methods` | M |
| S5a-4 C 边界 | `.data` 只读、`cstr()`、printf 负例 | `p80_cstr` | S |
| S5b-1 迁移 | 删旧 `Str`、std 消费者、包版本/索引 | `p80_migrate` | M |
| S5b-2 文档 | README/spec/roadmap 三处同步 | `p80_docs` | S |

每项任务先提 `test(<scope>): <task-id> 红`（含 `baseline: <sha>`），实现提交随后转绿；S5b-2 为纯文档任务，写 `no-test:` 并由 REVIEW 签字。

## 3 退出判据

| ID | 断言 |
| --- | --- |
| E80-1 | `String`/`Str` 16 字节句柄；refcount 头对齐；`_Static_assert` 进 golden |
| E80-2 | `String s = "x"` L1 immortal；`Str v = "x"` 借用；`U16String` 仅工厂 |
| E80-3 | `String` 不可变；`s[i]` 只读单码点；`U16String[i]` 只读单 code unit；写操作硬错 |
| E80-4 | UTF-8 码点下标 + `byte_*`；`String.slice` 新 `String`，`Str.slice` 视图 |
| E80-5 | `.data` 只读不保证 NUL；`cstr()` 补 NUL；printf 子视图负例 |
| E80-6 | U16 核心 JS 方法 snake_case；`match/locale/normalize` 不在内建 |
| E80-7 | S5a 旧 `Str` 限定名并存；S5b 删旧 + std 消费者迁移 dry-run |
| E80-8 | README/spec/roadmap 三处同步；`check-all`/ASan 通过 |

## 4 风险与回滚

| ID | 风险 | 缓解 |
| --- | --- | --- |
| R80-1 | 旧 `Str`/新 `Str` 名字冲突 | 裸名新借用；旧 owning 仅 `std::str::Str`；窗口结束删除 |
| R80-2 | refcount 非原子 | 文档写死非线程安全；作者同步；lint 直接全局 |
| R80-3 | `.data` 被误当 NUL | `.data` 只读不保证；`cstr()` 唯一出口 |
| R80-4 | UTF-8 码点操作 O(n) | 文档写清；`byte_*` O(1) |
| R80-5 | S5b 外部迁移阻塞 | S5a/S5b 分期；外部迁移 dry-run 为 S5b blocking |
| R80-6 | 内建化改 std 身份 | 包版本/索引/消费者清单；不删旧 store |

回滚：S5a 可回退到旧 `Str`；S5b 与外部迁移绑定，不能整体单回滚。

## 7 收口对照（S5a，2026-11-20）

> 本表按 6.6 T-3/T-6 逐项对应 §2 任务与 §3 判据；红证 baseline `7b1bdf90`（`v0.79.2`，实现前 HEAD），
> 绿证由 `bash selfhost/check-ast.sh` 构建的 ct-ast 产出。S5b 红证见 §7.2b，C-7 演练见 §7.7。

### 7.1 任务与验收

| 任务 | 交付 | 验收命令 | 状态 | 原始输出（摘要） |
| --- | --- | --- | --- | --- |
| S5a-1 类型/布局 | `lib/std/Str.h.ct`（16 字节句柄 + 8 字节头、immortal 字面量块）、`Emitter`/`Module`/`Driver` 内建层 5 单元 | `sh test/ast/p80_layout.sh <ct-ast>` | ✅ 通过 | `ok abi (layout + refcount trace)` / `ok trace` / `ok neg_borrow_no_drop` / `ok neg_ptr_read` / `ok trace -fsanitize=address` / `ok asan sensitivity` / `p80_layout: OK` |
| S5a-2 字面量/转换 | L1 immortal 字面量、`as_str`/`to_string`、UTF-16 仅显式工厂、实参位字面量绑定 | `sh test/ast/p80_literal.sh <ct-ast>` | ✅ 通过 | `ok literal (immortal String, borrowed Str, conversions, UTF-16 factories)` / `ok neg_utf16_literal` / `ok neg_u16str_literal` / `p80_literal: OK` |
| S5a-3 方法/下标 | UTF-8 码点/字节 API、U16 核心 JS 方法 31 项、只读 `s[i]` | `sh test/ast/p80_methods.sh <ct-ast>` | ✅ 通过 | `ok methods (UTF-8 codepoint/byte API + UTF-16 JS core subset)` / `ok neg_write_index` / `ok neg_u16_write` / `p80_methods: OK` |
| S5a-4 C 边界 | `.data` 只读 `const char *`、`cstr()`、printf 与逃逸负例 | `sh test/ast/p80_cstr.sh <ct-ast>` | ✅ 通过 | `ok cstr (.data byte view, cstr() terminator, sub-view has no NUL)` / `ok neg_printf_data` / `ok neg_data_value` / `ok neg_data_write` / `p80_cstr: OK` |
| S5a 并存（E80-7 前半） | 旧 owning `Str` → `std::str::Str`（`StrLegacy.h.ct`），12 个旧消费者迁移 | `sh test/ast/p80_migrate.sh <ct-ast>` | ✅ 通过（兼容窗口） | `ok coexist build mode` / `ok coexist compile mode` / `ok std_smoke` / `ok embedded` / `ok neg_release_view` / `ok neg_legacy_borrow_api` / `p80_migrate: OK` |
| S5b-1 迁移 | 删旧 `str`、std/示例/测试消费者、外部 dry-run（P-7.4-6） | `sh test/ast/p80_migrate.sh <ct-ast>`；外部 dry-run 见 §7.8 | ✅ 通过 | `p80_migrate: OK`（`compat unit deleted` / `no legacy namespace` / `post` / `post_compile` / `neg_legacy_gone`）；外部 dry-run 两种模式输出 `v bytes=6 chars=5 cp1=233` … |
| S5b-2 文档 | spec §4.70、README、roadmap、lib/std/README、卡 §7 | `sh test/ast/p80_docs.sh` | ✅ 通过 | `ok spec has the String/Str section (4.70)` … `ok five CTC_VERSION 0.80.0` / `p80_docs: OK` |

### 7.2 红证（baseline `7b1bdf90`，`v0.79.2`）

```console
$ mkdir -p .temp/p80base && git archive 7b1bdf90 | tar -x -C .temp/p80base
$ sh .temp/build-ct-ast.sh "$PWD/.temp/p80base" "$PWD/.temp/p80base/build"
$ cp -R test/ast/p80_* .temp/p80base/test/ast/
$ cd .temp/p80base && sh test/ast/p80_layout.sh "$PWD/build/ct-ast"
FAIL p80/layout: abi compile
  test/ast/p80_layout/abi.ct:21:1: error: no method 'refs' for type 'String'
FAIL p80/layout: trace compile
  test/ast/p80_layout/trace.ct:58:1: error: struct 'String' does not use trait 'Drop'
FAIL p80/layout: neg_borrow_no_drop
  accepted a negative
FAIL p80/layout: neg_ptr_read
  accepted a negative
exit=1

$ sh test/ast/p80_literal.sh /tmp/p80base/build/ct-ast
FAIL p80/literal: literal compile
  test/ast/p80_literal/literal.ct:38:22: error: use of an undeclared variable
FAIL p80/literal: neg_utf16_literal
  missing diagnostic: ... error: no method 'len' for type 'U16String'
exit=1

$ sh test/ast/p80_methods.sh /tmp/p80base/build/ct-ast
FAIL p80/methods: methods compile
  test/ast/p80_methods/prog.ct:77:32: error: use of an undeclared variable
FAIL p80/methods: neg_write_index
  missing diagnostic: ... error: no method 'len' for type 'String'
exit=1

$ sh test/ast/p80_cstr.sh /tmp/p80base/build/ct-ast
FAIL p80/cstr: cstr compile
  test/ast/p80_cstr/prog.ct:11:1: error: no method 'as_str' for type 'String'
FAIL p80/cstr: neg_printf_data
  missing diagnostic 'read-only raw view without a NUL guarantee'
FAIL p80/cstr: neg_data_value
  accepted a negative
exit=1

$ sh test/ast/p80_migrate.sh /tmp/p80base/build/ct-ast
FAIL p80/migrate: coexist build-mode compile
  test/ast/p80_migrate/coexist.ct:8:30: error: unknown qualified type name
FAIL p80/migrate: std_smoke compile
  test/ast/p80_migrate/std_smoke.ct:11:22: error: Map does not support key type 'String' (key types: int, long, char *, Str)
exit=1
```

### 7.2b S5b 红证（baseline `85a69bd0`，删旧前）

新断言（`p80_migrate` 删旧 + `p80_docs` 删旧文档）在删旧前必须是红的；夹具与探针先落（T-7），
实现随后。复跑用 `git archive 85a69bd0` 副本 + 当次编译器，命令行与 §7.2 相同。

```console
$ sh test/ast/p80_migrate.sh "$PWD/build/ct-ast"
FAIL p80/migrate: compat unit deleted
  lib/std/StrLegacy.h.ct still exists
FAIL p80/migrate: no legacy namespace
  lib/std/StrLegacy.h.ct:26:namespace std::str;
ok   no built-in source names the legacy API
ok   post
ok   post_compile
ok   std_smoke
ok   embedded
ok   neg_release_view (rejected: no method 'release')
FAIL p80/migrate: neg_legacy_gone
  accepted a negative
exit=1

$ sh test/ast/p80_docs.sh
...
FAIL p80/docs: spec does not mention 旧类型已删除
FAIL p80/docs: lib/std README deletion note
...
exit=1
```

### 7.3 绿证（`bash selfhost/check-ast.sh` 构建的 ct-ast）

六个探针全绿（`p80_layout` / `p80_literal` / `p80_methods` / `p80_cstr` / `p80_migrate` / `p80_docs`
各自 `OK`，`0` 条 `FAIL`），另 `bash selfhost/check-ast.sh` 内的
`p44_try_drop` / `p47_map` / `p64_on_demand` 三个旧探针已随迁移改绿（`p44/drop: 7 passed, 0 failed`、
`p47/map-str-key: 0 failure(s)`、`OK p64ond`）。

消费者迁移清单（S5a 兼容窗口内的机械迁移，语义与输出不变）：

| 文件 | 迁移 |
| --- | --- |
| `test/ast/225_generic_drop` / `232_str_own_pointer` / `examples/40_str_ownership` | 旧 owning 类型加限定名 `std::str::Str`（`Drop` / `own` / `delete` 证据不变） |
| `test/ast/227_vec_element_release` | `Vec<std::str::Str>`（元素 release glue 证据不变） |
| `test/ast/230` / `231` | 新 `String` / `Str` API（`str_dup` / `str_dup_len` / `str_slice` / `str_concat` / `str_compare` / `.cstr()`） |
| `test/ast/241` / `242` / `286` / `p50_sanitize` / `p50_str_has` / `p50_table` | `Map<Str,…>` → `Map<String,…>`（借用键查询、`str_dup_len` 造键；242 的分配计数不变） |
| `lib/std/Vec.h.ct` | 删旧 `impl<V> Map<Str,V>` 键块（`Map<String,V>` 在 `Str.h.ct`） |
| `test/ast/p44_try_drop` / `p47_map` / `p64_on_demand` | 断言名随迁移更新（`std_str_Str_*`、`Map_String_int_put`、`String` 层按需发射） |

### 7.4 E80 逐条状态

| ID | 断言 | 状态 | 证据 |
| --- | --- | --- | --- |
| E80-1 | 16 字节句柄；refcount 头对齐；`_Static_assert` 进 golden | ✅ 通过 | `p80_layout` 的 `abi.ct`：`sizeof(String)=16` / `sizeof(Str)=16` / `sizeof(header)=8`，`_Static_assert` 在生成的 C 里；`neg_ptr_read` 关闭 `.ptr` 读取 |
| E80-2 | `String s = "x"` L1 immortal；`Str v = "x"` 借用；`U16String` 仅工厂 | ✅ 通过 | `p80_literal`：`literal_refs=-1` / `empty_refs=-1` / 两处 UTF-16 隐式字面量硬错 |
| E80-3 | `String` 不可变；`s[i]` 只读单码点；`U16String[i]` 只读；写硬错 | ✅ 通过 | `p80_methods` 的 `neg_write_index` / `neg_u16_write`（`read-only subscript`）；`p80_cstr` 的 `neg_data_write`（`immutable`） |
| E80-4 | UTF-8 码点下标 + `byte_*`；`String.slice` 新 `String`，`Str.slice` 视图 | ✅ 通过 | `p80_methods` 的 `u8 …` 行；`p80_layout` 的 `slice refs=1 live=2`；`p80_migrate` 的 `str_slice`（借用）/ `str_dup`（拥有） |
| E80-5 | `.data` 只读不保证 NUL；`cstr()` 补 NUL；printf 子视图负例 | ✅ 通过 | `p80_cstr`：`subview=98,99,100`（无插入 NUL）、`cstr=abcd len=4 term=1`、`neg_printf_data` 硬错 |
| E80-6 | U16 核心 JS 方法 snake_case；`match/locale/normalize` 不在内建 | ✅ 通过 | `p80_methods` 的 31 行 U16 例（`p80_methods: OK`）；`lib/std/Str.h.ct` 无 `match`/`locale`/`normalize` |
| E80-7 | S5a 旧 `Str` 限定名并存；**S5b 删旧 + std 消费者迁移 dry-run** | ✅ 通过 | S5a：`p80_migrate` 并存（v0.79.2→本次之前）；S5b：`lib/std/StrLegacy.h.ct` 已删、`namespace std::str` 已无、12 个仓内消费者迁到 `String`/`Str`、外部 dry-run 通过（§7.8）；新断言 `neg_legacy_gone` 硬错。**E80-7 ✅ 通过** |
| E80-8 | README/spec/roadmap 三处同步；`check-all`/ASan 通过 | ✅ 通过（S5a 范围） | 文档三处已同步（`p80_docs: OK`）；`p80_layout` 内 ASan/UBSan + UAF 敏感性绿；`bash selfhost/check-all.sh` → `check-all: OK (11 hard gates green)`（§7.6） |

### 7.5 ABI / golden 变化

- `test/cases/*.expected.{c,h}`（51 个）与 `test/modules/p39_lib/lib.expected.abi.h` 只变 banner 版本 token（`v0.79.2` → `v0.80.0`）。
- `test/modules/p39_lib/baseline.sha` 重生成：每个 `--emit-c` 单元新增内建层结构体的前置声明
  （`ct_str_hdr` / `String` / `U16String` / `U16Str`，以及 `Vec<U16String>` 实例行），
  这是新字符串层进入内建层后的既有行为（HEAD 本来就为每个内建 struct 写前置声明）。
- `test/modules/p39_lib/expected.internal` 重生成：`ct build --lib` 把整个内建层导出，
  新层带来 91 个导出符号；r5 的固定 Drop 面从 `Str_Drop_drop` 改为
  `String_Drop_drop` / `U16String_Drop_drop` / `std_str_Str_Drop_drop`。

### 7.6 门禁原始输出

```console
$ bash selfhost/check-all.sh
...
8) AST compiler
  ok    v0-PH-80-S5a-1 layout (E80-1: 16-byte handle, 8-byte header, immortal, refcount trace)
  ok    v0-PH-80-S5a-2 literal (E80-2: L1 immortal, Str borrow, UTF-16 factories)
  ok    v0-PH-80-S5a-3 methods (E80-3/4/6: codepoint/byte API, U16 JS core, read-only s[i])
  ok    v0-PH-80-S5a-4 cstr (E80-5: .data read-only, cstr() NUL, printf negative)
  ok    v0-PH-80-S5a/S5b migrate (E80-7: legacy deletion, consumer migration)
  ok    v0-PH-80-S5b-2 docs (E80-8: spec 4.70, README, roadmap, card 7)
  ok    p39 r5
  ok    p39 r8
...
11) docs (links, version, gate count, phase status)
check-docs: OK (2096 relative links in 353 files, v0.80.0, 11 hard gates, 12 phase status, …)
VERDICT
check-all: OK (11 hard gates green)
exit 0

$ env -u CT_C_BOUNDARY bash selfhost/check-warnings.sh
...
ok    examples/48_string_steps
check-warnings: 490 ok, 0 failed
exit 0

$ bash selfhost/check-sanitizers.sh
...
check-sanitizers: OK (583 checks, no sanitizer report)
exit 0

$ bash tools/check.sh g0
g0: OK (block 1.17.0, session-map present)
$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)
$ python3 test/docs/check-docs.py
check-docs: OK (… v0.80.0, 11 hard gates, 12 phase status …)
```

### 7.7 C-7 回滚演练（S5a-1 后补做）

在主仓外的 `/tmp` 克隆里 `git revert --no-commit 80c18d0a`（只回滚实现提交，保留 `0b40fd8b`
的探针与文档提交），自举重建后跑探针与 `check-ast`；演练完删除副本，主仓未改动。

```console
$ git clone --depth 5 file://<repo> /tmp/p80c7 && cd /tmp/p80c7
$ git revert --no-commit 80c18d0a
$ git status --porcelain | head -3
M  lib/std/Str.h.ct            # 旧 owning Str 恢复
D  lib/std/StrLegacy.h.ct      # 新层文件消失
M  selfhost/ct-ast/.../Emitter.h.ct
$ sh .build-ast.sh /tmp/p80c7 /tmp/p80c7/build
built /tmp/p80c7/build/ct-ast

$ sh test/ast/p80_layout.sh build/ct-ast; echo exit=$?
FAIL p80/layout: abi compile
  test/ast/p80_layout/abi.ct:21:1: error: no method 'refs' for type 'String'
FAIL p80/layout: trace compile
  test/ast/p80_layout/trace.ct:58:1: error: struct 'String' does not use trait 'Drop'
FAIL p80/layout: neg_borrow_no_drop
  accepted a negative
FAIL p80/layout: neg_ptr_read
  accepted a negative
exit=1
（p80_literal / p80_methods / p80_cstr / p80_migrate 同样失败；六个探针共 23 条 FAIL）

$ bash selfhost/check-ast.sh
...
  ok    v0-PH-79-S3e docs (spec 4.69 + package-guide 7.6)
  FAIL  v0-PH-80-S5a-1 layout (E80-1: 16-byte handle, 8-byte header, immortal, refcount trace): FAIL p80/layout: abi compile
  test/ast/p80_layout/abi.ct:21:1: error: no method 'refs' for type 'String'
  FAIL  v0-PH-80-S5a-2 literal (E80-2: L1 immortal, Str borrow, UTF-16 factories): FAIL p80/literal: literal compile
  FAIL  v0-PH-80-S5a-3 methods (E80-3/4/6: codepoint/byte API, U16 JS core, read-only s[i]): FAIL p80/methods: methods compile
  FAIL  v0-PH-80-S5a-4 cstr (E80-5: .data read-only, cstr() NUL, printf negative): FAIL p80/cstr: cstr compile
  FAIL  v0-PH-80-S5a/S5b migrate (E80-7: std::str::Str coexistence, std consumers): FAIL p80/migrate: coexist build-mode compile
...
== summary: 1504 passed, 30 failed, 4 skipped ==
check-ast exit=1
```

**结论**：回滚把旧 owning `Str` 还原、新层消失，p80 探针与 `check-ast` 按预期转红——S5a 与旧
`Str` 的切换边界是真实的（不是只写在卡上的散文）。**限制**：本次演练只回滚实现提交，测试提交
里的探针/夹具/ABI 基线仍指向新层，因此 `check-ast` 必然红；"整相回滚到 v0.79.2 且 check-all 全绿"
需要同时回滚 `test` 与 `feat` 两个提交（`git revert 80c18d0a 0b40fd8b`），不在本次演练内。

### 7.8 外部消费者 dry-run（P-7.4-6）

本仓外的最小工程 `/tmp/p80-ext`（不复制任何 `lib/std`，只通过 `CT_STD_DIR` 使用编译器自带层）：

```console
$ cat /tmp/p80-ext/ct.pkg        # 本仓的包清单拼写是 ct.pkg（不是 ct.toml）
name = "p80ext"
version = "0.1.0"
$ cat /tmp/p80-ext/src/main.ct   # String / Str / U16String / U16Str 全用到
...

$ cd /tmp/p80-ext
$ CT_STD_DIR=<repo>/lib/std <ct-ast> --allow-c-boundary src/main.ct -o merged.c
$ cc -Wall -Wextra -std=c99 merged.c -o prog && ./prog
v bytes=6 chars=5 cp1=233
own=5 label=3
u16=5 one=1
exit=0

$ mkdir -p out && <ct-ast> build --emit-c --allow-c-boundary -I src src/main.ct -o out
$ cc -Wall -Wextra -std=c99 -I out out/*.c -o out/prog && ./out/prog
v bytes=6 chars=5 cp1=233
own=5 label=3
u16=5 one=1
exit=0
```

**限制**：本会话没有可用的第三方仓/网络，`/tmp/p80-ext` 是本机新建的独立目录（不是真外部仓），
只证明"仓外工程不需要复制内建层即可编译/运行"；真实跨仓迁移仍以本仓外的 CI/项目为最终判据。

### 7.9 未覆盖与残留风险

1. **自动 retain（D-013 §3）已在 v0.80.3 修复（SH-102 R1–R6，字段口径见 D-015）**：按值传参 /
   返回 / 字段赋值 / 重新赋值 / 作用域释放的自动半部落地；字段 `release` 只作用于确定定义的
   存储，无法证明的形状硬错（见 §7.9.7）。证据为 §7.9.1 的对照表与 `test/ast/p80_retain.sh`；
   `p80_layout` 的 `gap` 行改为 `param refs=2`（入口 retain 后）。显式 `copy`/`retain`/`release`
   与容器插入（`Vec`/`Map` 元素 glue）不变。
2. **字面量实参绑定只覆盖自由函数**：`str_dup("x")` 可用；`U16String.from_utf8("abc")`（静态方法
   实参）仍报 C 层错误，需先绑定到 `Str` 变量。卡 §1 的示例按此改写。
3. **`Map<Str,V>` 是存储位置**：借用类型不能作容器键；`Map<String,V>` 键块深拷贝借用键。
4. **字段/全局 `String` 无自动 Drop**：`own String *` / `delete` 可用，普通字段靠作者 `release`。
5. **回滚粒度**：只回滚实现提交时探针/ABI 基线仍指向新层，`check-ast` 必然红（§7.7）；整相回滚
   到 v0.79.2 需同时回滚 `test` 与 `feat` 两个提交。
6. **跨仓只有 dry-run**：`/tmp/p80-ext` 是本机独立目录，不是真外部仓（§7.8）；仓内 12 个消费者
   已全部迁移，但真实第三方工程的迁移仍以外部 CI 为准。
7. **自动 retain 的剩余边界（v0.80.3 后）**：`foreach` 的 `item`、`for` 初始化器里的句柄不会
   被登记（多声明符局部已修）；`goto` 与 local owning `String` / 含 owning 字段的 struct 共存
   改为硬错；泛型实例里 `T` 位置的局部只按容器 glue 的显式协议处理；字段 / 全局 `String` 仍无
   自动 Drop（第 4 条）；嵌套结构体字面量只按外层字段类型处理。字段位置的逐条去向见 §7.9.7，
   `p80_retain` 的 10 个正例 + 9 个负例覆盖命名位置。

### 7.9.1 自动 retain 对照（SH-102，v0.80.2）

修复前后同一组位置的行为对照；证据为 `test/ast/p80_retain/expected.retain.out` 与
`test/ast/p80_layout/expected.trace.out`。

| 位置 | v0.80.0（修复前） | v0.80.1（修复后） | 轨迹证据 |
| --- | --- | --- | --- |
| 按值传参 `String a` | 浅拷贝，`refs` 不变；被调方 `release()` 后调用方 UAF | 入口 `a = String_retain(&a)`，全部出口 `release`；被调方 `release()` 只释放自己那份 | `drop_param in=2` / `after drop_param refs=1 len=4` |
| 字段赋值 `h.tag = s` | 浅拷贝，`refs` 不变 | 右值为 place 时 retain（借用视图也 retain）；构造结果直接 move | `field refs=2 keep=2` / `field after keep release refs=1` |
| 非局部 owning return | 浅拷贝，调用方 release 后字段悬空 | retain 后再返回 | `stolen refs=3 field=3` |
| 局部句柄 return | 浅拷贝 | move（不 retain，作用域不释放该句柄） | `moved len=2 refs=1` / `pass refs=2 keep=2` |
| 局部副本 `String b = a` | 浅拷贝，双方 release 即双重释放 | retain + 作用域释放 | `copy refs=2 keep=2` / `after copy release keep=1` |
| 重新赋值 | 覆盖旧值，旧 buffer 泄漏 | 先 retain 右值再 release 旧值 | `after reassign keep=2 other=2 live=1` |
| 作用域结束 | 不释放 | 释放 owning 局部（无初始化器补 `= { 0 }`） | `scoped refs=1 live=2` / `after scope live=1` |
| `refs = -1` immortal | release 是 no-op | retain / release 两侧都跳过 | `immortal refs=-1 empty=-1 copy=-1` |
| 借用视图（`Vec.get`） | 浅拷贝，`.release()` 被拒 | 不 retain 也不 release（view 语义保持） | `vec push keep=2` / `vec elem len=2` |
| 逃逸 / 双重释放 | 借用视图可逃逸成 owning `String`（C 层类型错误） | 返回借用视图硬错；释放借用视图硬错 | `neg_escape` / `neg_double_free` |
| 嵌套 `break` / `continue`（次轮 R1） | 只释放最内层 block，外层循环体的句柄泄漏 | 块栈记循环体 / switch 体，跳转释放到对应基线 | `jump`：`after for/while/loop live=0` |
| 字段重赋（次轮 R2） | 旧字段不 release（`final live=1`） | 先 retain 新值再 release 旧值；未赋值字段不 release | `field_reassign`：`after2 tag=1 x=1 live=2` / `final live=0` |
| 结构体字面量（次轮 R3a） | 浅拷贝，源 release 后字段 UAF | place 元素按字段类型 retain（位置 / `.field =`） | `struct_lit`：`h.tag=3 x=3 p.a=2 p.b=3` / `final live=0` |
| 多声明符（次轮 R3b） | 浅拷贝，两个句柄共一个 ref | 每个声明符 retain 并登记 | `multi_decl`：`x=3 y=3 z=3` / `p=2 q=2` |
| `goto` 跨 owning 作用域（次轮 R3c） | 静默漏释放 / 可能释放未初始化句柄 | 硬错（`f_string_local` + `ngotos`） | `neg_goto`：`a goto cannot cross an owning String scope` |
| 分支 / switch 定义的字段重赋（R6a） | 无条件读旧字段再 release（ASan SEGV，随栈布局） | 旧值非确定定义 → 硬错；聚合 `{ 0 }` 视为已定义 | `field_branch0` / `field_branch_rt` / `field_switch` 编译拒绝 |
| 循环内字段重赋（R6b） | 旧值不 release，N 轮泄漏 N−1 | 确定定义后每轮 release 旧值 | `field_loop0` / `field_loop_pre` / `field_loop_long`：`final live=0` |
| 裸 struct 循环首赋（R6b） | 首轮 release 未定义存储 | 硬错（循环外声明、循环内首赋） | `field_loop_bare` 编译拒绝 |
| 整结构体赋值 / goto 越过 owning 字段（C-4） | 浅拷贝 / 跳过定义，UAF 或 BUS | 硬错 | `field_copy` / `field_goto_struct` |
| 同名遮蔽 / `p->tag` 别名（C-4） | 误配外层标记 / 按旧标记 release | owner 化键；箭头目标不自动 release（登记泄漏） | `field_shadow` ASan 通过；`field_ptr` ASan 通过、`live=2` |
| 已定义字段的条件更新（R7） | `{ 0 }` / 直线赋值已定义，条件更新后被误判为未定义并拒绝后续重赋 | 分支合并 `defined_after = defined_before \|\| (then && else)` | `field_branch_init` / `field_branch_straight` / `field_branch_else`：`final live=0` |
| 字段表压缩（SH-103） | 压缩时用 `snprintf(dst, n, "%s", dst)` 原地自拷贝（C 未定义）；macOS 恰好正确，glibc 返回空串 → 字段路径丢失，R6a/泄漏检查在 Linux 失效 | 仅 `j != i` 时复制；新增两字段夹具 | `field_branch_two`：`after ifelse a=1 b=1 live=2` / `final live=0`（Linux 容器 + macOS 均绿） |

三例 ASan 复现（修复前后，同一 `cc -fsanitize=address -g`）：

```console
# 修复前（baseline 02cf32d5）
$ ./gap   -> exit=134  ERROR: AddressSanitizer: heap-use-after-free … String_refs … main
$ ./field -> exit=134  ERROR: AddressSanitizer: heap-use-after-free … READ of size 1
$ ./ret   -> exit=134  ERROR: AddressSanitizer: heap-use-after-free … READ of size 1
# 修复后（v0.80.1）
$ ./gap   -> before refs=1 len=5 live=1 / param refs=2 / after refs=1 len=5 live=1  exit=5
$ ./field -> field refs=2 s=2 / field after s.release data0=116                      exit=3
$ ./ret   -> after return s=2 r=2 / r after caller release data0=114                 exit=3
```

#### 7.9.7 字段 release 的登记边界（D-015，v0.80.3）

按 [D-015](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-015.md) 的硬错路线，字段位置分三类：**自动 release**（确定定义）、
**硬错**（无法证明）、**登记泄漏**（不可精确的别名形状）。逐条：

| 形状 | 处置 | 去向 / 证据 |
| --- | --- | --- |
| 聚合初始化器 `{ … }` / `{ 0 }` 后的 member 重赋 | 自动 release 旧值 | `field_loop0` / `field_loop_long`：`final live=0` |
| 直线赋值（含循环之前）后的 member 重赋 | 自动 release 旧值 | `field_loop_pre`：`final live=0` |
| 分支 / `switch` / 循环体内**首次**条件定义的字段重赋 | **硬错** `field 'x.y' may be undefined before this assignment` | `field_branch0` / `field_branch_rt` / `field_switch` / `field_loop_bare` |
| 分支前已定义（`{ … }` / 直线赋值）的字段在条件更新后重赋 | 自动 release 旧值（分支合并 `defined_before \|\| (then && else)`） | `field_branch_init` / `field_branch_straight` / `field_branch_else` |
| 整结构体赋值 `h = other`（place 源） | **硬错** `whole-struct assignment … owning String field` | `field_copy` |
| `goto` 越过含 owning 字段的 struct 局部 | **硬错** `a goto cannot cross an owning String scope` | `field_goto_struct` |
| 同名遮蔽 `field_shadow` | owner 化键，内层不继承外层状态；不自动 release 内层 | `field_shadow`：ASan 通过、`final live=0` |
| `p->tag` / `(&h).tag` / 索引目标 | 不自动 release（别名不可精确）；旧值泄漏 | `field_ptr`：ASan 通过、`live=2` |
| 跨函数写 / 并发写 | 不自动 release；作者负责 | 本节登记，无夹具 |
| `foreach item` / `for` 初始化器 / 嵌套结构体字面量 / 泛型 `T` | 沿用既有边界（不登记 / 按外层字段）；作者负责 | 本节登记 |

硬错路线的出口写在诊断里：显式聚合零初始化器（`Holder h = { 0 };`）或显式 `release()`；
两者都不改变合法程序的生成 C（C-2/C-3 的机械检查因此以“编译拒绝”形态成立）。

#### 7.9.8 跨平台字段表（SH-103，v0.82.1）

字段定义表（`StrRetain.fpath/fowner/fdepth/fmaybe`）在块关闭与 if-arm 合并时**原地压缩**。
旧实现无论是否发生移动都调用 `snprintf(g_sb.fpath[j], MAX_TEXT, "%s", g_sb.fpath[i])`；
当 `i == j` 时是**重叠对象上的 `snprintf`**，C 标准未定义。macOS libc 原地复制；
Linux aarch64 glibc 返回空串，压缩后字段路径为空，`sb_field_if_merge` 插入无名条目：

- `field_branch_else` 的重赋查不到已定义字段 → 不 release 旧值（`final live=1`）；
- `field_branch0` / `field_branch_rt` / `field_switch` 查不到 `maybe` 条目 → 负例被接受。

修复：仅 `j != i` / `j2 != i2` 时复制，原地条目保持不变；同一份生成的 ct-ast C 在 macOS
与 Linux 容器各自编译后行为一致。回归夹具 `field_branch_two`（两个 owning 字段在 if/else
两臂分别定义后重赋）在普通 / ASan / UBSan 下钉住 `final live=0`；`p80_retain` 共 51 条 ok。

## ACC 映射

| ACC-id | 承诺 | 章节 | 判据/证据 |
| --- | --- | --- | --- |
| ACC-08 | `String` / `Str` 16 字节句柄 + 8 字节头，refcount 与 Drop 协议 | §1、§7.5 | `test/ast/p80_layout.sh`、`test/ast/p80_retain.sh` |
| ACC-09 | 字面量 `Str` 是视图（无 Drop），`String` 有 Drop，空串 immortal `refs=-1` | §1 | `test/ast/p80_literal.sh` |
| ACC-10 | `.data` 只读且不保证 NUL；`cstr()` 子视图；C 边界一律 `char *` | §1、§7.5 | `test/ast/p80_cstr.sh` |
| ACC-11 | UTF-8 码点 / `byte_*` API 与 U16 JS 核心方法；`s[i]` 只读 | §1、§7.4 E80-3 | `test/ast/p80_methods.sh` |
