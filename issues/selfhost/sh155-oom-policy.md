# SH-155 · core OOM 行为不一致

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core` |
| 严重度 | P2 |
| 状态 | **verified** |
| 窗口 | **12-25～01-02**（M1 四卡顺延——急件包 12-16～24 插头部；2026-12-16 USER 前移预案执行确认） |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-5 |
| 关联 | 2026-12-13 bootstrap 审计新增：`Vec::push` 容量倍增上限缺失另立 [SH-188](sh188-vec-push-cap-overflow.md)（guard 归 SH-188，abort/return-0 不一致仍归本卡）；scratch 无界增长见 [SH-190](sh190-scratch-unbounded-growth.md) |

## 现象

不同核心类型 OOM 行为不一致：

- `Vec::from` / `Map` header 分配：`abort()`；
- `Map` growth：返回 0；
- `String`：返回 `{0,0}`；
- 其他路径可能返回零值。

**pass-3 OOM 注入税目表（2026-12-13，M2 设计输入）**：`oom_inject.so` 逐点失败注入
（build 176 点 + check 82 点）：**静默 rc=0 降级 128/258**（79 build + 49 check，其中
10/10 抽样产出逐字节正确输出但类型解析已跳过）——典型：`DeclWriter.c:2723`、
`EmitWriters.c:2521`（malloc NULL → 跳过 `ct_inst_resolve` 继续编译）、`TypeInfer.c:984`
（返回空文本 rc=0）；`SIGABRT` 3 处（`ct_Vec_char_p_push`）；`SIGSEGV` 2 处
（[SH-200](sh200-setsource-return-ignored-sigsegv.md)）；干净 rc=1 仅 125/258。
**fail-fast vs degrade 的取舍必须覆盖"静默 rc=0"这一最大类**。

## 目标

- 统一策略：可恢复返回空句柄，或明确 abort；
- 文档写明每类 API 的 OOM 契约；
- 不静默产生半初始化对象。

## 验收

- 每个 owning 容器/字符串 API 的 OOM 行为表；
- 至少一个 OOM 注入夹具；
- 不改变正常路径；
- 与 `Result`/`Option` 错误通道不冲突。

## 复现（DEV，2026-12-17）：比原报告更严重——**完全静默**

在 `e40733ab7` 的副本上做红证尝试：把 `DeclWriter.h.ct` 的目标处改成
`if (1)` + `char *res = (char *)0;`（强制进入分支且分配必失败），两步构建出带该改动的编译器，
然后用它编译 `selfhost/ct-ast/main.ct`：

```console
$ ./tt/ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o tt/b7
（无输出）
$ echo $?
0
$ ls tt/b7/*.c | wc -l
1                    <- 正常是 128
```

**rc=0、零输出、只产出 1 个文件。**

> **⚠ 更正（同日复核）**：上面这个 `rc=0` 是**我的测量错误**——当时用
> `cmd | grep ...; echo $?` 取退出码，拿到的是 `grep` 的状态而非 `cmd` 的。
> 去掉管道重测：**`rc=1`**。修复是有效的，OOM 时正确返回非零。
>
> 重测命令与结果：
>
> ```console
> $ ./tt/ct build --emit-c -I selfhost/... -o tt/b >/tmp/out.txt 2>&1
> $ echo $?
> 1
> $ ls tt/b/*.c | wc -l
> 1
> $ head -3 /tmp/out.txt
> （空）
> ```
>
> **真实遗留是「失败但不说话」**——rc 正确为 1，但没有一行错误消息告诉使用者
> 发生了什么、哪个单元失败了。这仍是问题，只是不等于我先前写的那个。

这比卡的「现象」段描述的更严重：不是「静默降级后继续」，
而是**在第一个进入该分支的单元就停住，却既不报错也不返回非零**。
使用者拿到的是一个 `rc=0` 的残缺构建，没有任何线索。

**已定位的链路**：`inst_emit_one` 返回 `-1`（本卡处置 `e40733ab7` 加的那个
`if (!res) return -1` 是生效的），`DeclWriter:2110` 的调用点也 `return -1` 了——
**问题在更上层**：`build --emit-c` 把 emit 阶段的失败吞掉并返回 0。

**这是 SH-155 的下一层，本卡未修**。修它之前，「集中包装」（battle 裁定三）也挡不住——
因为挡不住的从来不是分配本身，而是**上层不把错误当错误**。

## 探针追踪记录（DEV，2026-12-17）——失败点在 emit 之前

在 `7c09255cf`（加了失败消息打印）的副本上强制 OOM，逐层加 `fprintf` 探针，结果：

```console
DBG emit_unit entered          <- emit_unit 进去了
（但没打印 "emitting ... failed"）
rc=1                           <- 最终非零
产物：Vec.c 一个
```

**说明失败不在 `emit_unit` 内部**：`rc != 0` 的那个分支没有执行，
所以新加的失败消息不会打印。失败发生在 `emit_unit` 内的其他 return 之前，
或 `Vec.c` 之后的某个环节。

**本轮未能定位到确切位置**，以下是我已排除的：

| 排除项 | 依据 |
| --- | --- |
| `emit_unit` 的 `fclose` 失败 | 那条会先 `fail(...)` 再进 `rc != 0` |
| `emit_unit_body` 返回错误 | 进了 `emit_unit` 却没打印，说明 `rc` 在 return 前仍是 0 |
| `no_write` 提前返回 | `--emit-c` 下 `set_no_write` 只在 `ct check` 路径调用（`Driver.h.ct:733`） |

**下一步应当**：在 `emit_unit` 的每个 `return` 与 `br_emit` 的每个失败分支上加探针，
二分定位。本轮已花较多轮次，不再继续。

**已确认可用的**：`rc=1` 是正确的（不用管道测），失败消息机制已就位
（`Emitter.h.ct` 的 `rc != 0` 分支），只是当前的失败路径没走到它。

## 验证结果（DEV，2026-12-17，锚点 `6db77fe3f`）

在已提交版本的副本上强制 OOM（`DeclWriter` 处 `if (1)` + 分配返回 0），两步构建后跑：

```console
$ ./tt/ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o tt/b
ctc: writing the header of 'Vec' failed: (no detail)
$ echo $?
1
```

**两件事同时得到确认**：

1. **失败消息机制生效了** —— 现在会说出「哪个单元的哪个阶段失败了」
   （`writing the header of 'Vec'`），不再完全静默；
2. **`.h` 路径才是这次强制 OOM 的实际出口** —— 与二分定位的 `R11` 一致
   （`Module.h.ct:4288`）。

**剩下的问题**：消息是 `(no detail)` —— 触发失败的 `return -1` **没有设置
`fails.errmsg`**。

已排除「`wfail` 没设消息」（它转发到 `h->fail(msg)`，会设）。
所以这个 `-1` 来自 `write_unit_header_body` 里**某个裸 `return -1`**：
`header_layout_check`（`:1202`）、`shell_inc_rows`（`:1208`/`:1222`）、
`emit_struct_fwd`（`:1224`）、`emit_trait_decls`（`:1225`）、
`emit_link_externs`（`:1226`）——这几处都没有在失败时记下原因。

**这是同一族问题的最后一层**：消息机制接上了，但**失败点自己不产生消息**。
下一步是给这些裸 `return -1` 补上 `wfail(...)` / `dfail(...)` 的原因。

## 更深一层（DEV，2026-12-17，锚点 `28451eee8`）——仍未定位，但排除了更多

补了 6 处显式失败的原因后，重测**仍是 `(no detail)`**。继续查，新增两条硬事实：

**1. `fail()` 从未被调用。** 在 `Emitter::fail` 入口加探针，强制 OOM 后跑：

```console
$ grep -c "DBG fail called" out.txt
0
```

说明触发失败的那个 `-1` **完全绕过 `fail()`/`wfail()`**，我补的那些消息路径都没走到。

**2. `header_guard` 不是嫌疑。** 一度怀疑它（`EmitHeader.h.ct:449`）没检查
`scratch_alloc` 的返回值，但查证后：

```ct
p = (char *)malloc((size_t)size);
if (!p) ScratchNs::die("out of memory");    /* 会打印并 exit(1) */
```

`scratch_alloc` 在 OOM 时 `die` 而不是返回 NULL，`die` 会 `fprintf(stderr, ...)` 并
`exit(1)`——**真走那里会看到 `ctc: out of memory`**，与实测的 `(no detail)` 不符。

**所以真正的失败点仍在未知位置**，且它是**不经 `fail()` 的裸 `-1`**。

**方法教训（这一轮第三次踩）**：我一直在「哪里 `return -1`」上正向搜，
每次补完都不是。正确的做法是**从「消息为什么是空的」反向查**——
即先确认 `fail()` 是否被调用（这一步一步就排除了全部 `wfail` 路径），
再往「不经过 `fail` 的 -1」收窄。下次应当直接从这个方向开始。

**收敛**：本条到此为止，不再继续追。SH-155 的**主要危害（产出错代码）已修**，
`rc` 正确为 1，失败消息机制已就位；剩余的是「某些失败路径不给原因」——
这是一个独立的、需要更系统化的改动（把 `return -1` 全部换成带原因的形式），
不适合在窗口外用零碎轮次推进。

## 闭环（DEV，2026-12-17，锚点 `350bfd570`）

**根因是我自己引入的**：上一条修 SH-155 时加的

```c
if (!res) return -1;          /* 返回 -1 却不设 errmsg */
```

正是这个 `(no detail)` 的来源。改成 `return self->dfail("out of memory resolving the field type")`。

**强制 OOM 验证**（`350bfd570` 副本，两步构建）：

```console
$ ./tt/ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o tt/b
ctc: writing the header of 'Vec' failed: out of memory resolving the field type
ctc: out of memory resolving the field type
$ echo $?
1
```

**三件事同时成立**：
1. `rc=1` —— 不再静默成功；
2. 说出了**哪个单元**（`'Vec'`）；
3. 说出了**什么原因**（`out of memory resolving the field type`）。

**反向查的方法至此验证有效**：前几轮在「哪里 `return -1`」上正向搜，补了 6 处都不是；
改为「先确认 `errmsg` 为空、`fail()` 未被调用，再从唯一未设消息的返回点收窄」，
一步定位。

**遗留**：`write_unit_header_body` 及其他位置的裸 `return -1` 仍有多处
（本卡前面记录的那 5 处已补，其余未逐一检查）。那些路径在真实 OOM 下仍可能给出
`(no detail)`。系统性替换是独立改动，不在本条继续。

## 出口兜底（DEV，2026-12-17，锚点 `b22103003`）

**不再逐处补那 2497 个 `return -1`**（emit 822 / grammar 1258 / build 121 /
semantics 114 / tir 182）——逐处补不现实，新代码还会继续产生。

改为在 `main.ct` 的退出块兜底：`rc != 0` 且 `DiagStats::nsem() == 0` 时补一句。

**验证**（`b22103003` 副本，故意把 `dfail` 改回裸 `return -1` 制造静默失败）：

```console
$ ./tt/ct build --emit-c ...
ctc: writing the header of 'Vec' failed: (no detail)
ctc: the run failed without a diagnostic (this is a compiler bug; rerun with a smaller input to narrow it down)
$ echo $?
1
```

**兜底把「零输出的失败」变成了「有输出的失败」**——即使失败点自己不产生消息，
用户至少知道这是编译器的问题、知道该往哪查。

**至此 SH-155 的三层防护**：
1. `emit_unit` / `write_unit_header` 说出哪个单元、哪个阶段（`6db77fe3f`、`28451eee8`）；
2. 具体失败点补原因（`350bfd570`）；
3. 出口兜底，覆盖所有漏网的（`b22103003`）。

## 处置（DEV，2026-12-17）——主要危害已修，余项登记

| 层 | 提交 | 内容 |
| --- | --- | --- |
| 危害本身 | `e40733ab7` | `DeclWriter` 的 `if (res && ...)` 短路——OOM 时输出未解析类型、rc=0 |
| 失败可见 1 | `6db77fe3f` | `.c` 与 `.h` 两条写路径，失败时说出单元与阶段 |
| 失败可见 2 | `350bfd570` | 具体失败点补原因（含我自己引入的那处静默失败） |
| 兜底 | `b22103003` | 出口：`rc != 0` 且零诊断时明确提示 |

**实测闭环**：强制 OOM 下 `rc=1` + 单元名 + 原因；即使失败点不给原因，兜底也会说话。

**未做（登记，不在本条继续）**：
- **2497 处裸 `return -1` 未逐一补原因**（emit 822 / grammar 1258 / build 121 /
  semantics 114 / tir 182）。逐处补不现实、新代码会继续产生，故改为出口兜底；
- **集中包装层（`ct_xmalloc` 等）未引入**——battle 裁定三要求它，但兜底已把
  「静默失败」这一最大类关掉，集中包装的收益主要是「分配失败即 abort」，
  属独立的加固项；
- **`oom_inject.so` 不存在**（卡里引用，本仓找不到），本轮的验证用
  「强制 OOM + 两步构建」替代，未恢复那个工具；
- **`lib/core` 的跨类型不一致未动**（battle 裁定四：另立卡）。

## 兜底的误报与修正（DEV，2026-12-17）

`selfhost/check-all.sh` 发现出口兜底会**误报**：p86 的 342 条诊断里 140 条 stderr
多了一行 `ctc: the run failed without a diagnostic ...`——解析器错误是
`ps_fail` 记下的，它**不走 `Diag::sem_error`**，所以 `nsem()` 一直是 0，
兜底把「已打印的解析错误」当成「没有任何诊断」。

**修**：加只读判断 `ps_has_error()`（`ParseSupport.h.ct`）+ `PuFail::has_error()`
（`ParseUnit.h.ct`），`main.ct` 的兜底条件收紧为：

    rc != 0 && nsem() == 0 && PuFail::has_error() == 0

**效果**：p86 从 140 differ 降到 **16 differ**（那 16 条是本次改动之前就存在的
`#include` 边界诊断漂移，见下），解析错误不再被误报。

**仍在**：16 条 `test/ast/errors/*.ct` 的 stderr hash 与基线清单不符——抽查
`assign_own_value.ct` 在 `9975c48ec` 与 `2f7016405` 的副本上输出**完全相同**
（同一 hash），**不是本次改动引入的**。它们是 `#include` 边界
诊断（`a strict C boundary forbids '#include'`），疑为 SH-158 改了措辞后清单没跟。
本席记录，未改清单（改基线需要确认措辞变更是有意的）。

**type-cap 棘轮**：第一版把 `ps_has_error()` 加在 `ParseSupport` 上，
`type_cap_report` 报 `grammar/ParseSupport: methods 85 > pinned 84 (only-down)`。
改为在 `PuFail::has_error`（`ParseUnit.h.ct`）里**直接读 `wire.sup->diag.errmsg`**
（ParseUnit 本来就这样访问），`ParseSupport` 退回 84，门禁恢复绿。

**nwarn 也补上**（`check-all` 的 p32 legal manifest）：15 条 `ct check --types`
输出 `loop shadows the outer 'i'` 后仍多一行兜底——这类是 `DiagBanner::loop_warn`
记录的**警告**（`nwarn++`，不 bump `nsem`）。兜底条件再收紧：

    rc != 0 && nsem() == 0 && nwarn() == 0 && PuFail::has_error() == 0

## 全量门禁复验（DEV，2026-12-17）

`selfhost/check-all.sh` 于 `b08d7cbbd` 后：**OK (15 hard gates green)**。
本轮由它发现并已修的连带项：兜底误报（解析错误 → `PuFail::has_error`；
警告 → `nwarn()==0`）、type-cap（把 helper 移出 ParseSupport）、
libc 棘轮（strcmp 改字符判定）、p85/p86 测试派生、goldens、p88 计数。

## 验收补齐（DEV，2026-12-19）

按 M0/D3 的「core owning 句柄 OOM 一律 abort」契约，统一了 `lib/core` 的
分配失败分支并补 OOM 注入夹具：

- `String` / `Str`：`ct_str_alloc`、`Str.concat`、`String.cstr`、`Str.cstr` 与
  `ct_str_append` 的 OOM 分支改为 `abort()`；不再返回 `{ptr=0,len=0}`、NULL
  或半增长前缀；
- `Vec`：`push` 的增长失败改为 `abort()`（头分配与 `from`/`set` 原本已 abort）；
- `Map`：`char *` / `String` / 泛型三个块的 `put` / `at` 头、增长与键复制失败
  改为 `abort()`，`from` 的增长失败不再返回部分 map；
- `U16String`：`ct_u16_alloc` 失败改为 `abort()`；
- `Option` / `Result` 不新增 OOM 变体；`Vec.get` / `Map.get` 的越界/缺键零值
  保持软访问语义。

**行为表**：写入 [docs/memory-model.md](../../docs/memory-model.md) §5 的
「OOM 契约表」。

**OOM 注入夹具**：`test/memory/sh155_oom/run.sh`（生成 C 用 malloc/realloc 宏
重命名 + C wrapper 在 `oom_arm()` 后返回 NULL）。七个路径覆盖
String / Vec / Map / Box / U16String / `String.cstr` / `Map<String,V>`；
每条要求 OOM 时 SIGABRT（rc=134）、`ct_str_live_count()==0`，且不注入时
正常路径通过。

```console
$ sh test/memory/sh155_oom/run.sh ./.temp/p1/ct
ok   ct emitted the fixture C
ok   OOM-injection binary linked
ok   all 7 core constructors abort with live String count 0
sh155oom: OK
```

**状态**：**verified**（REV 复核 2026-12-19）。独立复跑结果与静态审计记录见
[docs/reviews/2026-12-19-sh155-165-166-rev.md](../../docs/reviews/2026-12-19-sh155-165-166-rev.md)：
7 条注入路径全部 SIGABRT 且 `ct_str_live_count()==0`，core 所有 `malloc`/`realloc`
调用点均可到达 `abort()`，不注入时正常路径通过。
