# REF-1 W2（P1）交付报告：基础类型与叶子入口

> 中文 · 性质：**W2 交付证据**（DEV 起草；红证由 VERIFY 认定、范围由 EDITOR 签、独立复核由 REVIEW 做）。
> 基线 `5fe53c35c`（W1 P0 交付签收）；本波**不 bump 版本、不 tag、不 push**，版本仍 `1.3.1`。
> 卡：[REF-1 工作流](ref1-workstream.md)（`v1-PH-5` 已于 2026-12-05 撤销，REF-1 改为无 phase 维护工作流）；
> 路线：[§3 W2](selfhost-refactor-roadmap.md)；方案：[P1](selfhost-refactor-plan.md)；
> 决策：[D-044](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-044.md)（seed 重钉；REV 逐文件认定已签，EDITOR 范围待签）。
>
> **本版（REV/REVIEW 复核轮，2026-12-05）**：REVIEW 独立复跑红证、门禁、J-5 与 D-044 逐文件；
> 补 §11（结论、sha 映射、复核更正、未决项）。复核只改治理/报告文本，不改源码、版本、tag；
> 原报告指向已撤销 `v1-PH-5` 卡的两处死链在本轮修复。

## 0 结论

W2 的实现与证据已完成，**DEV 不宣称「P1 交付」已签**：

- **R2-1**：`Lexer`/`Arena` 在基线与本波都**没有 >500 行函数**（条件为空，无拆分）。
  `Lexer.h.ct` 482 行、`Arena.h.ct` 359 行的最大值见 §7；无实现提交。
- **R2-2**：`Pos`/`Span`/`LineIndex`/`SourceFile` 落 `runtime/text`（module `source`，一类型一单元）；
  全树 120 个函数、202 处声明、**736** 个 ct-ast 调用点（另 8 处 test）的
  `(int line, int col)` → `struct Pos`；`grep` 计数 **198 → 0**。
- **R2-3**：`TokenStream` 落 `frontend/lex`（peek/next/expect/mark/reset/span）；
  21 个单元 2,754 处 `self->lex->` 直读 → `lex_*` / `ts_*` 入口；J-1 计数
  **1,975 → 0**（1,916 是 R2-2 之后、R2-3 迁移前的值）。
- **R2-4**：`NodeRef` 落 `runtime/arena`；`arena_node` 入口替换 **4,178 处** `->arena->nodes[i]`；
  J-1 计数 **3,876 → 0**。
- **R2-5**：`Lexer`/`Arena` 不透明（头只有 tag，`module_check --opaque` 绿）；J-5 三件齐（§8）。
- **R2-6**：本报告；REVIEW 已复核通过（§11）；VERIFY/EDITOR 签收待补。

四类直读合计 **8,746 → 2,895**（P1 上限 8,400，已达 P3 的 5,500 以下）；用户语料生成 C 逐字节不变
（25 goldens 4/4、`test/cases`/`examples` 全过）。

## 1 任务状态（路线 §3 W2）

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R2-1 | 先拆 `Lexer`/`Arena` 内 >500 行函数（如有） | **条件为空**（0 个） | §7；`fn_size --all --max 500` 在该两单元无命中 |
| R2-2 | 四类型落 `source`；198 组位置参数替换 | 完成 | §3 红证；§4.2；§7 |
| R2-3 | `TokenStream` 落 `lex`；`lex->` 直读改入口 | 完成 | §3 红证；§4.3；§7 |
| R2-4 | `NodeRef` 落 `ast`；`nodes[` 改入口 | 完成（bulk 走 `arena_node`，`NodeRef` 为索引+kind 视图） | §3 红证；§4.4；§7 |
| R2-5 | 叶子不透明 + J-5 三件 | 完成 | §8；`module_check --opaque` |
| R2-6 | P1 证据与签收 | **证据完成；签收待三家** | 本文件 §9 |

## 2 提交链（本分支实际，基线 `5fe53c35c`）

| # | 提交 | 内容 |
| --- | --- | --- |
| 1 | `2120f1994` | test(ref1): R2-2 红 |
| 2 | `51d2b8666` | feat(source): R2-2 四类型 + 202 处参数（提交原题写 897 调用点；实为 736） |
| 3 | `535206a25` | test(ref1): R2-4 红 |
| 4 | `5fb110331` | refactor(ast): R2-4 NodeRef + arena_node（4,178 处） |
| 5 | `5c98c1118` | test(ref1): R2-3 红 |
| 6 | `5a1c98680` | refactor(lex): R2-3 TokenStream + lex_*（2,754 处） |
| 7 | `94a847028` | test(ref1): R2-5 红 |
| 8 | `5da53eca2` | refactor(ast): R2-5 Arena 入口补齐（197 处） |
| 9 | `8334192e2` | refactor(ast): R2-5 Arena 不透明 |
| 10 | `9b7e98fc6` | refactor(lex): R2-5 Lexer 不透明 |
| 11 | `2a93d539a` | refactor(lex): R2-5 J-5 ②③（入口开销、单叶回滚） |
| 12 | `f7ef5b7af` | chore(seed): W2 重钉（D-044；203 个变更文件 = 197 改 + 6 新增，seed 共 206） |
| 13 | `32fb3bb13` | fix(probes): J-5 迁移后的 p86/行锚点校准 |
| 14 | `7d371b92e` | fix(ref1): 夹具/基线跟随入口化与不透明化 |
| 15 | `f00112d2a` | fix(probes): 白盒夹具改用定义单元/指针 API |
| 16 | `1afe1260e` | docs(ref1): R2-6 W2 P1 交付报告 |
| 17 | `0c263f4b4` | test(ref1): R2-5 J-5 ③ 回滚演练改用真实 git revert |

> 本表为 rebase 后 `HEAD` 实际链；报告旧稿的 rebase 前 sha 与逐项映射见 §11.3。

## 3 红证（T-7，真实父提交 + 归档复跑）

复跑口径：`git archive <baseline> | tar -x -C .temp/...`，把该片**红色提交**的 `test/ref1/`
覆盖上去，`mkdir -p .temp` 后跑 `TMPDIR=<tmp> sh test/ref1/run.sh <task>`；不使用工作树当前产物。

| 任务 | 红提交 | baseline（红提交父） | 命令 | 复跑计数 | rc |
| --- | --- | --- | --- | --- | --- |
| R2-2 | `2120f1994` | `5fe53c35c` | `sh test/ref1/run.sh R2-2` | **1 passed, 7 failed** | 1 |
| R2-4 | `535206a25` | `51d2b8666` | `sh test/ref1/run.sh R2-4` | **0 passed, 6 failed** | 1 |
| R2-3 | `5c98c1118` | `5fb110331` | `sh test/ref1/run.sh R2-3` | **0 passed, 5 failed** | 1 |
| R2-5 | `94a847028` | `5da53eca2` | `sh test/ref1/run.sh R2-5` | **3 passed, 2 failed** | 1 |

**原始输出（摘录）**：

```console
== R2-2 ==
  FAIL  source/Pos.type.ct exists: missing   (Span/LineIndex/SourceFile 同)
  FAIL  0 bare (int line, int col) parameter pairs: 198 remain
  FAIL  types.tsv 222 rows ...: types.tsv has 218 rows, expected 222
  FAIL  source fixture ...: w2_source: fixture did not build: cannot resolve import 'runtime/text/Pos'
  -> 1 passed, 7 failed

== R2-4 ==
  FAIL  arena_node entry declared: missing
  FAIL  0 direct nodes[] reads: 3847 remain
  FAIL  types.tsv 223 rows: 222 rows, expected 223
  FAIL  ast fixture ...: cannot resolve import 'runtime/arena/NodeRef'
  -> 0 passed, 6 failed

== R2-3 ==
  FAIL  TokenStream is a session type: declaration missing
  FAIL  0 direct self->lex-> field reads: 1916 remain
  FAIL  types.tsv 224 rows: 223 rows, expected 224
  FAIL  lex fixture ...: cannot resolve import 'frontend/lex/TokenStream'
  -> 0 passed, 5 failed

== R2-5 ==
  FAIL  module_check --opaque Lexer,Arena: Lexer is `pub struct` (fields exported) ...
  FAIL  emitted headers carry tags only: Lexer.h/Arena.h still carry the full layout
  -> 3 passed, 2 failed
```

## 4 交付细节

### 4.1 R2-1（条件为空）

基线 `5fe53c35c` 上 `Lexer.h.ct` 482 行、`Arena.h.ct` 359 行，单函数最大 <500；
本波新增/搬迁函数全部 ≤257 行且经 `fn_size --prefix lex_,ts_,arena_,noderef_ --max 200`
约束（J-5 ② 拆分数字扫描为 `lex_scan_digit` 后亦 ≤200）。无“先拆”实现提交。

### 4.2 R2-2（`source` 四类型）

`runtime/text/{Pos,Span,LineIndex,SourceFile}.h.ct` 一类型一单元（unit-name lint：一个主类型）。
- `Pos { line, col }`（1-based，列按字节）；`Span { start, end }` 半开区间；`LineIndex`
  记录每行起点，offset ↔ (line, col) 二分；`SourceFile` 借用 text/path、独占 index，
  `source_file_slice` 返回借用视图。
- 120 个函数/202 处声明（含 trait 原型与 impl）的 `(int line, int col)` → `struct Pos`；
  **736** 个 ct-ast 调用点（另 8 处 test）用 `runtime::text::pos_new(...)` 包装；
  43 个文件补 import。旧稿的 897 不可复算，复核更正见 §11.4 D。
- `test/ref1/w2_source.ct`：双实例、双向映射、切片；`test/ast/cap_path_diag.c` 同步新签名。

### 4.3 R2-3（`TokenStream` + `lex_*`）

- `frontend/lex/TokenStream.type.ct`：`token_stream(l)` + `ts_next/peek/expect/mark/reset/span/
  line/col/trunc`；`mark` 保存全部可变游标字段，`reset` 逐字恢复。
- `Lexer.h.ct` 增加 `lex_init/lex_next`、17 字段 getter/setter、`tokstr/toksuffix` 子字段
  入口、`lex_tok_is/tok_prefix/tok_copy/tok_cstr/tok_first`。
- `ParseSupport` 持 `TokenStream`，`lex_next/accept` 走会话；`ct_parse_bind` 构造会话。
- `test/ref1/w2_lex.ct` 在字面源码上断言 peek/next/expect（不匹配不前进）/mark/reset/span。

### 4.4 R2-4（`NodeRef` + `arena_node`）

- `arena_node(arena, i)` 返回 `struct Node *`，越界 0；`NodeRef { arena, index }` +
  `noderef_new/index/kind`（kind 越界 -1）。
- 4,178 处 `->arena->nodes[expr]` → `(*arena_node(recv->arena, expr))`；TGraph 自己的
  `nodes` 行表（不同型）未动。
- `test/ref1/w2_ast.ct` 双节点断言：指针视图、kind 视图、越界。

### 4.5 R2-5（不透明 + J-5）

- `Lexer/Arena` 去掉 `pub struct`：公开头只有 tag + 指针 API；完整布局只在各自 `.c`。
- Arena 其余成员（池计数、改写表、字面池、`alloc/reset`）经 `arena_*` 入口，23 单元
  197 + 578 处迁移；两叶各一个 `refactor` 提交，可单叶 `git revert`。
- J-5 见 §8。

## 5 门禁（HEAD 复跑）

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all（10 道） | `bash selfhost/check-all.sh` | **PASS**（W2 交付时；修复轮复跑见 §12.5） |
| AST 编译器 | `bash selfhost/check-ast.sh` | `1845 passed, 0 failed, 6 skipped` |
| seed | `bash selfhost/check-seed.sh` | `OK (102 .c + 104 .h, 两轮逐字节, 手改负例红)` |
| goldens | `sh test/goldens/check-emit-goldens.sh <新编译器>` | `4/4` |
| pkg | `bash test/pkg/run.sh` | PASS（check-all 内） |
| security | `bash test/security/run.sh` | PASS（check-all 内） |
| sanitizer | `bash selfhost/check-sanitizers.sh` | PASS（见 §5.2） |
| REF-1 | `sh test/ref1/run.sh` | `56 passed, 0 failed`（W2 交付时；修复轮 R2-7/R2-8 后 **58 passed**，见 §12.5） |
| 文档 | `python3 test/docs/check-docs.py` | OK |
| 治理 g0…g9 | `bash tools/check.sh g0`… | g0/g1/g2/g4-g9 绿；g3 非该脚本子命令（构建由 check-all/check-ast 覆盖） |

### 5.1 `check-all` 原始输出（结尾）

```console
== summary: 1845 passed, 0 failed, 6 skipped ==
check-seed: OK (102 .c + 104 .h, two rebuild rounds byte-identical, hand-edit negative red)
security probes: 10 PASS, 0 EXPECTED-FAIL
check-all: OK (10 hard gates green)
```

### 5.2 sanitizer

```console
check-sanitizers: OK (711 checks, no sanitizer report)
```

## 6 回滚

- 一任务一提交（rebase 后实际链）：R2-2 `51d2b8666`、R2-4 `5fb110331`、R2-3 `5a1c98680`、
  R2-5 每叶 `8334192e2`（Arena）/`9b7e98fc6`（Lexer）；J-5 ②③ `2a93d539a`。
- J-5 ③ 演练：`sh test/probes/j5_rollback.sh` 在临时 git worktree 中对两片不透明提交
  执行真实 `git revert -n`（只有 p88 live-pin 文档冲突，保留 HEAD 文档），重建后两头恢复
  完整布局且 `-Wall -Wextra` 编译通过。
- seed 与源提交同批回滚（D-044 §2.6）；只退 seed 会让 `check-seed` 红。

## 7 指标（before → after）

| 指标 | 基线 `5fe53c35c` | HEAD | 口径 |
| --- | ---: | ---: | --- |
| 四类直读合计 | 8,746 | **2,895** | `direct_read_check --json`（行） |
| `self->lex->` | 1,975（J-1 基线；R2-2 后 1,916） | **0** | 同上 |
| `->arena->nodes[` | 3,876 | **0** | 同上 |
| `->sup->` / `->sym->` | 2,261 / 634 | 2,261 / 634 | W3/W4 范围，本波不动 |
| `(int line, int col)` 签名 | 198 | **0** | 原始 `grep` |
| types.tsv 行数 | 218 | **224** | `module_check --types` |
| 新类型最大字段 | — | 16（`TokenStream`，W2）；R2-8 后 17 | ≤30（W2） |
| 本波新函数最大行数 | — | ≤200 | `fn_size --prefix` |
| 编译器自发射 C | 127,742 | 129,295（R2-8 后 129,308） | `p88metrics` |
| seed | 99+101 / 155,590 行 | 102+104 / 158,231 行（R2-8 后 158,245） | `check-seed` |

用户语料：25 goldens 4/4；`p88emit` 87 文件逐字节；`check-ast` 的 1,254 文件语料通过。

## 8 J-5 三件

1. **生成 C diff**：`sh test/goldens/check-emit-goldens.sh <新编译器>` → 4/4，用户语料发射 C
   逐字节不变（差异 0，无需逐条签收）；编译器自身 C 变化只进 seed（D-044）。
2. **调用开销探针**：`sh test/probes/j5_leaf_overhead.sh` 在两棵发射树上编译同一
   1,000 万次夹具（-O2，5 次取最小）：`lex_next` **2.768 → 2.724 ns/op（−1.6%）**，
   `arena_get` **0.438 → 0.437 ns/op**；≤3% 通过。
3. **回滚路径**：`sh test/probes/j5_rollback.sh` 在临时 worktree 里 `git revert` 两片不透明
   提交（仅文档冲突保留 HEAD），重建通过、两头恢复布局；每叶单独提交。

## 9 未闭环（不得写成已签）

| # | 项 | 状态 | 去向 |
| --- | --- | --- | --- |
| 1 | VERIFY 认定红证、EDITOR 签范围、REVIEW 独立复核 | REVIEW **已复核通过（2026-12-05，§11）**；VERIFY/EDITOR 待签 | J-12 |
| 2 | D-044 seed 重钉（REV 逐文件 / EDITOR 范围） | REV **逐文件认定通过（2026-12-05，D-044 §6）**；EDITOR 范围待签 | 本表 + D-044 |
| 3 | `NodeRef` 被 parser 热路径采用 | **未做**（当前是入口 + 值视图，bulk 走 `arena_node`） | W3+ |
| 4 | `TokenStream::mark/reset` 被 parser 各回溯点采用 | **未做**（API 与夹具在，回溯点仍用入口存取） | W3+ |
| 5 | `SourceFile`/`LineIndex` 进入编译器闭包 | **未做**（只由 `test/ref1` 夹具导入，故不进 seed） | W3+ |
| 6 | `fn_size --all --max 500`（全树） | **仍红 8 个存量 >500**（`lw_expr_body` 等） | W3/W5 既有计划 |

## 10 复跑命令

```console
sh test/ref1/run.sh
bash selfhost/check-ast.sh
bash selfhost/check-seed.sh
sh test/goldens/check-emit-goldens.sh .temp/ref1-w2-ct-ast2
python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv
python3 tools/module_check.py --types --expect 224
python3 tools/module_check.py --opaque --leaves Lexer,Arena
python3 tools/direct_read_check.py --check --max 8400
python3 tools/fn_size.py --prefix lex_,ts_,arena_,noderef_ --max 200
bash selfhost/check-all.sh
sh test/probes/j5_leaf_overhead.sh
sh test/probes/j5_rollback.sh
```

## 11 REV/REVIEW 复核（2026-12-05）

> 席位：REV（D-044 逐文件认定）兼 REVIEW（W2 独立复核）。本仓单会话；按 J-12 §3.1.3
> 标 `self-review`，不冒充自然人独立签名，用户补签待。
> 复核树 `0c263f4b4`；复核轮只改治理/报告文本（本 §11、两处 `v1-PH-5` 死链、D-044 §3/§6、
> J-12 W2 行），不改源码、版本、tag、seed。

### 11.1 结论

**W2「P1 交付」：REVIEW 判通过（按卡面 E5-3 的机械判据）。** 四类型/三入口落位、`Lexer`/`Arena`
布局不透明、J-5 三件、本波函数/类型上限、REF-1 56/0、红证、seed、goldens、sanitizer 均复现；
无按 E5-3 机械判据的失败项。按 J-12，VERIFY/EDITOR/REQ 三行与用户补签仍未齐，D-044 的 EDITOR 范围待签，
故**不得写「W2 收口」或「P1 四方签收」**。
**未决（不改变 E5-3 字面判定，但须在 W3 前裁定）**：D-040 D3 的对外入口上限、路线 §2.2 的
「触及对象 ≤500」口径、新类型未消费边界（§11.4 F/G/H）。

### 11.2 复核命令与结果

| 项 | 命令 | 结果 |
| --- | --- | --- |
| REF-1 | `sh test/ref1/run.sh` | `56 passed, 0 failed` rc=0 |
| 四类直读 | `python3 tools/direct_read_check.py --json` | total 2,895；`self->lex->` 0、`->arena->nodes[` 0、`->sup->` 2,261、`->sym->` 634 |
| 位置参数 | `grep -rE --include='*.ct' 'int +line, *int +col' selfhost/ct-ast` | 0 命中 |
| 类型 | `python3 tools/module_check.py --types --expect 224` | 224 rows rc=0 |
| 不透明 | `python3 tools/module_check.py --opaque --leaves Lexer,Arena`；`sh test/ref1/w2_opaque.sh` | rc=0；生成头只有 tag |
| 新类型上限 | `module_check.py --limits --fields 30 --methods 40 --type Pos --type Span --type LineIndex --type SourceFile --type NodeRef --type TokenStream` | TokenStream 16、LineIndex 4、SourceFile 4、NodeRef 2、Pos 2、Span 2；rc=0 |
| 函数上限 | `python3 tools/fn_size.py --prefix lex_,ts_,arena_,noderef_ --max 200` | 22 function(s)，max 188（`lex_next`），rc=0 |
| 全树 >500 | `python3 tools/fn_size.py --all --max 500` | 8 个存量 >500（`lw_expr_body` 891 等），均为 W3/W5/W6 债 |
| 红证 | `git archive <真实父提交>` + 红提交 `test/ref1/` 覆盖，`sh test/ref1/run.sh R2-*` | R2-2 1/7、R2-4 0/6、R2-3 0/5、R2-5 3/2，均 rc=1，与 §3 一致 |
| check-all | `bash selfhost/check-all.sh` | `check-all: OK (10 hard gates green)` rc=0 |
| check-ast | 同上 gate 8 | `summary: 1845 passed, 0 failed, 6 skipped` rc=0 |
| seed | `bash selfhost/check-seed.sh` | `OK (102 .c + 104 .h, two rebuild rounds byte-identical, hand-edit negative red)` rc=0 |
| goldens | `sh test/goldens/check-emit-goldens.sh .temp/ref1-w2-ct-ast` | `check-emit-goldens: 4/4` rc=0 |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `OK (711 checks, no sanitizer report)` rc=0 |
| pkg / security | check-all gate 7 / 14 | PASS（`pkg: OK`；`10 PASS, 0 EXPECTED-FAIL`） |
| docs（复核前） | `python3 test/docs/check-docs.py` @ `0c263f4b4` | **红**：2 处死链（本报告与 D-044 指向已撤销 `v1-PH-5` 卡） |
| docs（修复后） | 同上 | `check-docs: OK (5290 links … v1.3.1, 10 hard gates, 34 signoff(s))` rc=0 |
| 治理 | `tools/check.sh g0/g1/g2/g4/g5/g6/g7/g8/g9` | 逐条 rc=0（g3 无此子命令） |
| J-5① | goldens + check-ast 用户语料 | 4/4；用户语料发射 C 无差异 |
| J-5② | `sh test/probes/j5_leaf_overhead.sh` | baseline 2.8249 → head 2.6226 ns/op；`arena_get` 0.4366 → 0.4381；≤3% rc=0 |
| J-5③ | `sh test/probes/j5_rollback.sh` | `git revert restores both layouts; … compiles warning-free` rc=0 |
| D-044 | 203 行 TSV 逐行 + 206 行 manifest + `gen-seed.sh` 重跑 | 203/203、206/206、diff 0、rc=0 |

### 11.3 sha 映射（rebase 前后）与红证

本分支在报告写完后 rebase 到含 11 个 docs 提交的基线；旧 sha 仍在 `issue/ref1w2` 分支，
不在 `HEAD` 祖先链上。红证据按**新链真实父提交**复跑，计数与 §3 一致。

| 旧链（报告 §2/§3/§6） | 本分支实际 |
| --- | --- |
| `2120f1994` test R2-2 红 | `2120f1994` |
| `51d2b8666` feat R2-2 | `51d2b8666` |
| `535206a25` test R2-4 红 | `535206a25` |
| `5fb110331` refactor R2-4 | `5fb110331` |
| `5c98c1118` test R2-3 红 | `5c98c1118` |
| `5a1c98680` refactor R2-3 | `5a1c98680` |
| `94a847028` test R2-5 红 | `94a847028` |
| `5da53eca2` Arena 入口补齐 | `5da53eca2` |
| `8334192e2` Arena 不透明 | `8334192e2` |
| `9b7e98fc6` Lexer 不透明 | `9b7e98fc6` |
| `2a93d539a` J-5 ②③ | `2a93d539a` |
| `f7ef5b7af` chore(seed) | `f7ef5b7af` |
| `32fb3bb13` probes 校准 | `32fb3bb13` |
| `7d371b92e` 夹具/基线 | `7d371b92e` |
| `f00112d2a` 白盒夹具 | `f00112d2a` |
| —（报告提交） | `1afe1260e` |
| —（J-5③ 真实 revert） | `0c263f4b4` |

红证（T-7）按实际链：`test` 提交是实现的父提交，`baseline` 是 `test` 的真实父提交且为 `HEAD` 祖先。

| 任务 | 红提交 | 真实父提交 | 复跑 | rc |
| --- | --- | --- | --- | --- |
| R2-2 | `2120f1994` | `1fa420b3c` | **1 passed, 7 failed** | 1 |
| R2-4 | `535206a25` | `51d2b8666` | **0 passed, 6 failed** | 1 |
| R2-3 | `5c98c1118` | `5fb110331` | **0 passed, 5 failed** | 1 |
| R2-5 | `94a847028` | `5a1c98680` | **3 passed, 2 failed** | 1 |

### 11.4 复核更正与未决项

| # | 项 | 复核结果 | 级别 |
| --- | --- | --- | --- |
| A | `0c263f4b4` 的 `check-docs` 实为红：本报告与 D-044 的 `../phases/v1-PH-5/card.md` 死链（该 phase 已于 2026-12-05 撤销） | 复核轮改为 `ref1-workstream.md`；`check-docs`/`g4` 复绿。报告 §5「文档 OK」在交付 HEAD 不成立 | 已修（治理文本） |
| B | §2/§3/§6 的提交 sha 是 rebase 前旧链 | 按 §11.3 映射；实际红证按新链父提交复跑通过 | 文档 |
| C | §0「J-1 计数 1,916」与 §7 `self->lex->` 基线 | J-1 基线（`5fe53c35c`）为 **1,975** 行（2,752 occurrence）；1,916 是 R2-2 后的值；四类合计 8,746 正确 | 文档（已改 §0/§7） |
| D | §0/§4.2/§2「897 个调用点」 | 实为 **736**（ct-ast）+ 8（test）= 744；`pos_new` diff 新增 734 行；位置参数对 198 处/24 文件。897 不可复算 | 文档（已改 §0/§4.2；§2 提交原题保留并注） |
| E | D-044 §3「198 个已跟踪文件 + 6 新增」 | 实为 **197 + 6 = 203**；3 个 `.shim.h` 未变，共 206。TSV 203/203 行哈希全对；已改 D-044 | 文档（已改） |
| F | D-040 D3「对外入口 `Lexer` ≤6 / `Arena` ≤5」 | **已澄清（D-045，待签）**：D3 计数是 G1 终局目标，W2/P1 只判不透明（字段私有 + 头只有 tag）；生成头实测 `Lexer` 40 / `Arena` 16，trait 6/8，收窄需迁移 2,148 / 226 处非核心入口调用，列为 G1 前任务 | **G1 债（D-045 待签）** |
| G | 路线 §2.2「本波触及对象 ≤500」 | W2 机械改动了 6 个存量 >500 函数：`emit_impls` 532、`em_expr_mcall` 660、`lw_expr_body` 891、`parse_type` 611、`parse_decl_node` 559、`run` 866（按 `git diff -U0` 与函数行区间求交）。按 R2-1 任务字面（仅 `Lexer`/`Arena`）不阻断；按 §2.2 严格口径应先拆 | **未决（EDITOR/REQ）** |
| H | 新类型未消费边界 | ① `SourceFile`/`LineIndex`：`line_index_pos(offset==len)` 夹到 `len-1`，`source_file_span(f,0,len)` 的 `end` 落在最后一个字节而非 one-past（复现：`"ab\ncd"` len 5 → end (2,2)，应为 (2,3)）；② `TokenStream::ts_reset` 在 `ts_mark` 前会回到构造默认值（pos 0/line 1/**tok=EOF**），且只支持单快照；③ `ts_span` 用 `lex_tokstr_len`，`toktrunc` 时 span 变短。三者均无生产消费者 | **已修（R2-7/R2-8，§12）** |
| I | `TokenStream` 双实例 | 计划 §2.2 的 `module_check --two-instance` 是 W6/G1 目标、命令尚未实现；W2 本轮在 `w2_lex.ct` 建两个 `TokenStream` 值并断言各自 mark/reset；J-1 spec 已加 W2 注 | **已改口径 + 夹具（§12）** |
| J | 文件行数 | 报告 §0 的 `Lexer.h.ct` 482 / `Arena.h.ct` 359 是 W2 基线值；HEAD 为 584 / 413（不设文件门禁，仅记录） | 文档（口径） |

### 11.5 未决签字

| # | 项 | 谁 | 状态 |
| --- | --- | --- | --- |
| 1 | J-12 W2 VERIFY 行（红证认定 + J-5 探针复跑） | VERIFY | 待签（本复核只复跑，不冒充 VERIFY） |
| 2 | J-12 W2 EDITOR 行（整批范围/证据） | EDITOR | 待签 |
| 3 | J-12 W2 REQ 行（J-11/版本口径） | REQ | —（本波不 bump；若按 J-11 需签字则未见记录） |
| 4 | D-044 EDITOR 范围 | EDITOR | 待签（REV 逐文件已签，见 D-044 §6） |
| 5 | D-040 D3 对外入口上限的口径/补救 | EDITOR / REQ | D-045 已起草（proposed，**待签**）；未签前按 D3 原文，W2 只写“计数未达” |
| 6 | 路线 §2.2「触及对象 ≤500」口径 | EDITOR / REQ | 未决（§11.4 G） |
| 7 | 新类型边界（EOF/reset/trunc）与双实例 DoD | DEV | **已修/已改口径**（R2-7/R2-8，§12）；`--two-instance` 命令留 W6/G1 |
| 8 | 用户对 `self-review` 的补签 | USER | 待补 |

### 11.6 复核复跑命令

```console
sh test/ref1/run.sh
python3 tools/direct_read_check.py --json
python3 tools/module_check.py --types --expect 224
python3 tools/module_check.py --opaque --leaves Lexer,Arena
python3 tools/module_check.py --limits --fields 30 --methods 40 \
  --type Pos --type Span --type LineIndex --type SourceFile --type NodeRef --type TokenStream
python3 tools/fn_size.py --prefix lex_,ts_,arena_,noderef_ --max 200
python3 tools/fn_size.py --all --max 500
bash selfhost/check-all.sh
bash selfhost/check-seed.sh
sh test/goldens/check-emit-goldens.sh .temp/ref1-w2-ct-ast
bash selfhost/check-sanitizers.sh
sh test/probes/j5_leaf_overhead.sh
sh test/probes/j5_rollback.sh
python3 test/docs/check-docs.py
tools/check.sh g0; tools/check.sh g1; tools/check.sh g2; tools/check.sh g4
tools/check.sh g5; tools/check.sh g6; tools/check.sh g8; tools/check.sh g9
```

## 12 W2 修复轮（2026-12-05，R2-7/R2-8/D-045/文档）

> 触发：W2 复核 §11.4 H（EOF/reset/trunc）与 I（双实例）、F（D3 口径），以及
> 报告 §2/§3/§6 的 sha 与计数漂移。基线 `e7cf01993`。只改 `runtime/text` 与
> `frontend/lex` 的夹具/实现、seed（D-044）、治理文本；**不改**用户语法/C ABI/诊断码，
> 版本仍 `1.3.1`，无 tag、无 push。

### 12.1 提交链

| # | 提交 | 内容 |
| --- | --- | --- |
| 1 | `96d11b2e4` | test(ref1): R2-7 source one-past 边界 红 |
| 2 | `613eaf08f` | fix(source): R2-7 位置与 span 的 one-past 边界 |
| 3 | `868ea60fd` | test(ref1): R2-8 TokenStream snapshot/trunc 边界 红 |
| 4 | `33fc4aa18` | fix(lex): R2-8 TokenStream reset 显式失败 + span 覆盖 toktrunc |
| 5 | `ac101af03` | chore(seed): R2-8 TokenStream reset/span 重钉（D-044，3 文件） |
| 6 | `9e80e1c94` | docs(ref1): R2-9 D-045 D3 对外面计数的 W2/G1 口径 |
| 7 | `9987027a5` | docs(ref1): R2-10 W2 报告/SHA/计数准确性 |
| 8 | 本提交 | docs(ref1): R2-11 D-045 收窄计数精确化（2,148） |

### 12.2 状态（1–4）

| # | 任务 | 状态 | 证据 |
| --- | --- | --- | --- |
| 1 | `SourceFile`/`LineIndex` one-past：`line_index_pos(len)`、`source_file_span(0,len)` | **完成** | §12.3；`613eaf08f` |
| 2 | `TokenStream` mark/reset：未 mark 显式失败、最近 mark、多快照边界、`ts_span` 处理 `toktrunc` | **完成** | §12.3；`33fc4aa18` |
| 3 | D-045：D3 `Lexer ≤6 / Arena ≤5` 是 W2 出口还是 G1 终局 | **已起草 proposed（EDITOR/REQ 未签）**；口径：G1 终局目标，W2 只判不透明 | [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) |
| 4 | 文档准确性（§2/§3/§6 sha、1,975、736、D-044 203、check-docs、`--two-instance`） | **完成** | §12.4；`check-docs` rc=0 |

### 12.3 红证（T-7，真实父提交）

| 任务 | 红提交 | baseline（红提交父） | 命令 | 红 | 绿 |
| --- | --- | --- | --- | --- | --- |
| R2-7 | `96d11b2e4` | `e7cf01993` | `sh test/ref1/run.sh R2-7` | `fixture returned 4`，rc=1 | `1 passed, 0 failed` |
| R2-8 | `868ea60fd` | `613eaf08f` | `sh test/ref1/run.sh R2-8` | `ts_reset` 仍是 `void`，5 处 `invalid operands to binary expression ('void' and 'int')`，rc=1 | `1 passed, 0 failed` |

原始输出（摘录）：

```console
== R2-7 ==
  FAIL  source one-past boundary (offset == len):
        w2_source: fixture returned 4
test/ref1: 0 passed, 1 failed

== R2-8 ==
  FAIL  lex snapshot/trunc boundaries:
        w2_lex: fixture did not build
test/ref1/w2_lex.ct:84:41: error: invalid operands to binary expression
    ('void' and 'int')
... 5 errors generated.
test/ref1: 0 passed, 1 failed
```

R2-8 的旧行为本身也可观察：未 mark 的 `ts_reset` 使 `ts_peek` 变 `T_EOF`（0），
70,000 字节 token 的 `ts_span` end.col 为 65,537 而非 70,001；实现提交分别改为
“返回 0 + 游标不动”和“用 `pos - tokstart` 的全长”。

### 12.4 文档更正

| 项 | 旧 | 新 | 位置 |
| --- | --- | --- | --- |
| 提交链 sha（rebase 前） | `cee77a692`…`7c72801ea` | 实际链 `2120f1994`…`f00112d2a`；§11.3 保留旧链映射 | 本报告 §2 |
| 红证 baseline | 旧链父提交 | `1fa420b3c` / `51d2b8666` / `5fb110331` / `5a1c98680` | 本报告 §3 |
| 回滚 sha | 旧链 | `51d2b8666` / `5fb110331` / `5a1c98680` / `8334192e2` / `9b7e98fc6` / `2a93d539a` | 本报告 §6 |
| `self->lex->` 基线 | 1,916 | **1,975**（J-1 基线；1,916 是 R2-2 后） | 本报告 §0/§7 |
| `pos_new` 调用点 | 897 | **736**（ct-ast；另 14 处 test，旧稿记 8） | 本报告 §0/§4.2 |
| D-044 变更文件 | 198/204 | **203**（197 改 + 6 新增；seed 206） | 本报告 §2、D-044 §3 |
| 编译器自发射 C | 129,295 | **129,308**（R2-8 +13） | 本报告 §7、`docs/history/p88_metrics.md` |
| `module_check --two-instance` | 计划命令不存在 | 标为 **W6/G1 目标**；W2 由 `w2_lex.ct` 双实例覆盖 | 方案 §2.2、J-1 spec §2.3、§11.4 I |
| `TokenStream` 字段 | 16 | 17（`marked`） | 本报告 §7 |

`check-docs`：`OK (5317 relative links in 583 files, ... v1.3.1 ...)`，rc=0；
无死链（复核轮已修的两处 `v1-PH-5` 死链未回退）。

### 12.5 门禁（本修复轮 HEAD）

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| REF-1 | `sh test/ref1/run.sh` | **58 passed, 0 failed**（新增 R2-7/R2-8） |
| check-all | `bash selfhost/check-all.sh` | **10 hard gates green** |
| check-ast | 同上 gate 8 | `1845 passed, 0 failed, 6 skipped` |
| seed | `bash selfhost/check-seed.sh` | `OK (102 .c + 104 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| goldens | `sh test/goldens/check-emit-goldens.sh .temp/ref1-w2-ct-ast` | `4/4` |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `OK (711 checks, no sanitizer report)` |
| p88 metrics | `bash test/ast/p88_metrics.sh .temp/ref1-w2-ct-ast` | `9 passed, 0 failed`（emitted C 129308） |
| 文档 | `python3 test/docs/check-docs.py` | `OK (... 5317 links ..., v1.3.1 ...)` rc=0 |
| 治理 | `tools/check.sh g0…g9`（g3 非该脚本子命令） | 逐条 rc=0 |
| J-5 探针 | `sh test/probes/j5_leaf_overhead.sh`；`sh test/probes/j5_rollback.sh` | rc=0（lex_next 2.7168 → 2.5006 ns/op；`git revert` 恢复两叶布局并编译通过） |
| 版本 | `grep CTC_VERSION selfhost/ct-ast/main.ct` | `1.3.1`（未 bump） |
| 工作树 | `git status --porcelain`（提交后） | 空；seed 由 `gen-seed.sh` 生成，无 `bootstrap/` 手改 |

### 12.6 未签

| # | 项 | 谁 | 状态 |
| --- | --- | --- | --- |
| 1 | D-045（D3 的 G1/W2 口径） | EDITOR / REQ | **未签**（proposed） |
| 2 | D-044 §7 的 R2-8 重钉（3 文件） | REV 逐文件 / EDITOR 范围 | **未签** |
| 3 | J-12 W2 VERIFY/EDITOR/REQ | 三席位 | 未签（前轮已记） |
| 4 | 路线 §2.2「触及对象 ≤500」（§11.4 G） | EDITOR / REQ | 仍待裁定 |
| 5 | 用户对 `self-review` 的补签 | USER | 待补 |
