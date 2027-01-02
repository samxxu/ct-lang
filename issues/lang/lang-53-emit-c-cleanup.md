# LANG-53 · `--emit-c` 清理：声明同裁、compile 模式 shim、用户单元 DCE

| 项 | 值 |
| --- | --- |
| 模块 | `backend/emit` / `frontend/module/LModulePlan` / compile 模式 / `tool/cache` + tests |
| 定性 | **代码生成质量债（P2）**，不是新语言特性；不改用户语法、C ABI、诊断码或运行时行为 |
| 严重度 | **P2**：影响生成 C 的可读性与 compile 模式体积；`--lib` 契约面不受影响 |
| 锚点 | v1.3.0 发布后复核：U2 用户段 `extern` 声明无定义；compile 模式 `ct hello.ct --emit-c=single` 约 910 行；用户单元仍整发 |
| 状态 | **verified** |
| 窗口 | **1.3.1（已交付）**（[v1-PH-3 第二阶段](../../docs/phases/v1-PH-3/card.md)；原 `1.4.0` 已于 2026-12-04 并入，phase 4 暂不排期） |
| blocked-by | 空（[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 已授权自用面裁剪；`--lib` 契约面不动） |
| 负责人 | REQ（口径）；DEV（发射器/LModulePlan/缓存）；VERIFY（声明/定义、缓存、体积）；REV（golden 签收） |
| 依据 | [REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md#req-emitsize-1--生成-c-的体积必须与真实依赖成比例) 的已知边界；[DCE 复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) U2/compile 模式/用户单元三项；[LANG-53 REV 复核](../../docs/reviews/2026-12-04-lang53-rev.md)（`6761f225f`）；[LANG-52](lang-52-print-data-channel.md) 后的 `print/println` 数据路径已无格式化 kernel |
| 关联 | [SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md)、[SH-135](../selfhost/sh135-default-build-dead-code-elimination.md)、[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)、[TEST-31](../testing/test31-emit-size-budget.md)、[TEST-32](../testing/test32-lib-contract-full-surface.md) |

## 1 背景

v1.3.0 已把运行时 DCE 做到 decl 级，`hello_str --emit-c=single` 从 636 行降到 99 行。但复核留下三个明确边界：

1. **U2**：用户段仍有 `extern void ct_U16String_Drop_drop(...)` / `ct_String_Drop_drop` 之类声明，文件里没有对应定义。基线已有，不影响构建/运行，但违反了“声明与定义同裁”。
2. **compile 模式**：`ct hello.ct --emit-c=single` 仍把整段 `*.shim.h` 展开，约 910 行；SH-133 明确把它排除在自用面 DCE 之外。
3. **用户单元 DCE 第二阶段**：SH-135 只裁运行时，用户单元仍整发；一旦要裁用户函数，单个 `.c` 就依赖全程序可达集，必须把 keep-set 摘要纳入缓存键。

这三项合起来是“生成 C 清理批”，不改变语言语义，属于 `1.3.1`（v1-PH-3 第二阶段）的工程质量窗口。

## 2 需求与范围

- **需求**：自用面生成 C 中，任何 `extern` 声明必须要么有定义，要么属于明确登记的外部符号白名单；compile 模式不应为简单 hello 展开整段 shim；用户单元的不可达私有函数/方法可裁，且增量缓存不能复用旧产物。
- **契约面不变**：`ct build --lib` + `.abi.h` 仍全量，所有已加载单元、`pub`、实例/vtable 都保留；本卡只动自用面。
- **不引入新语法**；`--emit-c` 仍不是稳定 C ABI。

## 3 任务

| 任务 | 交付 | 验收 |
| --- | --- | --- |
| S1 | U2：用户段 Drop/生命周期前置声明改为走 keep-set；声明与定义同源 | `--emit-c` 用户段无“有声明无定义”；`hello_lit` 不再出现 `ct_U16String_Drop_drop` 空声明 |
| S2 | compile 模式：复用 `LModulePlan` 的 keep-set / 按需 shim，不再整段展开 `*.shim.h` | `ct hello.ct --emit-c=single` 行数预算（建议 ≤150 行，最终以实测签收）；行为与 stdout 不变 |
| S3 | 用户单元 DCE：以 `main` / 导出面 / 取地址 / raw / shim 引用为根，裁不可达私有函数和方法 | 死函数 0（白名单除外）；`pub` 与 C 宿主可调用符号保留 |
| S4 | 缓存：keep-set 摘要进入 `cache_key_of`；增删调用后增量构建与 clean 构建一致 | 增删 `println` 的缓存矩阵通过；无旧死代码复用 |
| S5 | 测试与 golden：新增 U2/compile/用户单元/缓存夹具；更新受影响 goldens 与 P85 哈希 | `check-emit-size`、`check-warnings`、`p85` / `p88`、goldens 全绿 |

顺序：S1 → S2 → S3 → S4 → S5。S1/S2 可独立先做；S3 必须在 S4 之前完成缓存设计。

映射：本卡 S1–S5 = [v1-PH-3 第二阶段](../../docs/phases/v1-PH-3/card.md) S8–S12；
验收并入 `E3-9…E3-15`。

## 4 验收判据

| # | 判据 | 命令 / 锚点 |
| --- | --- | --- |
| A1 | `--emit-c` 用户段没有“无定义的非白名单 `extern`” | 新增夹具逐行扫描；白名单只允许 libc/宿主符号 |
| A2 | U2 回归：`hello_lit` / `hello_str` 不再出现 `ct_U16String_Drop_drop` / `ct_String_Drop_drop` 的空声明 | `grep` + 编译链接通过 |
| A3 | compile 模式 hello 行数达标且 stdout 不变 | `ct hello.ct --emit-c=single -o ...`；行数预算 + 运行 diff |
| A4 | 用户单元不可达私有函数/方法被裁；`pub`、取地址、raw、shim 引用保留 | 正/负例；`nm` 或生成 C 符号检查 |
| A5 | 缓存正确：增删调用后增量构建与 clean 构建逐字节一致 | `cmp` 为空；缓存矩阵 |
| A6 | `--lib` 契约面不变：所有层单元归档，A/B 变体 `nm` 与 `.abi.h` 同 | TEST-32 回归 |
| A7 | 全量关键门禁：`check-emit-size`、`check-warnings`、`p85` / `p88`、goldens、`check-docs` | 逐项绿；golden 由 REV 签收 |

## 5 风险

| 风险 | 缓解 |
| --- | --- |
| 缓存键漏掉 keep-set，复用旧产物 | S3 前先定摘要格式；增量 vs clean 矩阵作为硬判据 |
| 误删 C 宿主可调用的 `pub` 或取地址函数 | 根集合显式包含 `pub`、取地址、raw、shim 引用；解析不确定时保守保留 |
| compile 模式 shim 展开影响行为 | 只改“是否展开/按需包含”，不改 shim 语义；stdout/错码逐项 diff |
| 与 `--lib` 契约面混淆 | 本卡只动自用面；TEST-32 作为反向守卫 |
| 用户单元 DCE 让生成 C 不再逐字节稳定 | `--emit-c` 已由 D-038 放弃逐字节契约；golden 更新需 REV 签收 |

## 6 不做什么

- 不改 `--lib` / `.abi.h` 的全量契约。
- 不新增用户语法、不改诊断码、不改运行时行为。
- 不做完整 IR/优化器。
- 不重开 SH-134（`String` / `CharStr` 单元拆分）；`Str.shim.h` 的单元级 include 不在本卡范围。
- 不把 `--emit-c` 提升为稳定 C ABI。

## 7 来源

v1.3.0 发布后复核（[DCE 报告](../../docs/reviews/2026-12-04-dce-batch-rev.md) §10/§11；[v1-PH-3 卡 §6](../../docs/phases/v1-PH-3/card.md)）+ 用户 2026-12-04 要求把后续边界排进下一个窗口；
同日所有者决定并入 v1-PH-3 第二阶段（`1.3.1`），phase 4 暂不排期。

## 8 处置（DEV，2026-12-04）

> 本节只写 DEV 的处置与证据；`status` 仍归 VERIFY/REV。窗口 1.3.1，版本仍
> `1.3.0`（bump/tag/release 留给父会话收口）。每片按 T-7 先红后绿，红证在
> 各自 `test(...)` 提交正文里。红证基线是该片 test 提交的父提交（S1
> `e6b634a31`、S2 `d9e45ed63`、S3 `733b6fec9`、S4 `229a13fad`，见 §8.1；
> E5 订正了旧文“统用 e6b634a31”的口径）。

### 8.1 S1–S5 状态

| 任务 | 状态 | 提交（test 红 → 实现） | 红证 baseline | 验收证据 |
| --- | --- | --- | --- | --- |
| S1 U2 / 声明同源 | 实现完成，待 VERIFY | `4ae32aef3` → `d9e45ed63` | `e6b634a31` | `test/ast/lang53_u2.sh`：`lang53-u2: OK (10 checks)`；`hello_lit` 两形态无 `ct_U16String_Drop_drop` 声明 |
| S2 compile 模式 keep-set | 实现完成，待 VERIFY | `317694eac` → `733b6fec9` | `d9e45ed63` | `lang53-compile: OK (7 checks)`：`hello_single` compile-mode single **1300 → 111 行**；stdout/退出码与 `ct build` 逐字节同；`--line`/普通 compile 与基线逐字节同（`--emit-map` 的 `.c` 口径见 E3 订正） |
| S3 用户单元 DCE | 实现完成，待 VERIFY | `d80b54100` → `229a13fad` | `733b6fec9` | `lang53-dce: OK (12 checks)`；`check-warnings: 711 ok, 0 failed`；自举 `--emit-c` 产物行数口径与两轮不动点见 §8.7（E5 订正） |
| S4 缓存 keep-set 摘要 | 实现完成，待 VERIFY | `08940dd67` → `c5ccfdcea` | `229a13fad` | `lang53-cache: OK (6 checks)`：默认 build 与 `--emit-c=single` 的增删 `println` 矩阵均增量 == clean；同 outdir 两形态 `main.c.key` 不同 |
| S5 夹具/golden/P85/P88 | 完成（golden 待 REV 签收） | `6761f225f`（各片 test + 收口） | 各片 test 提交的父提交 | 4 个 `lang53_*.sh` 已接 check-ast；`check-goldens-ast: 25/25` + `check-emit-goldens: 4/4`；`p85_m0: 4 passed`；`p88` 自举不动点见 check-ast |

顺序与卡一致：S1 → S2 → S3 → S4 → S5；S3 的缓存结论先于 S4 落地。

> E1 订正：本表原引 `issue/lang53` 的 8 个提交（`3c3f828c7`…`dc1df961a`），
> 它们不在本分支 HEAD 的祖先里；上表已换成 HEAD 实际链。四个 test 提交的
> 父提交即各自 baseline，且都是 HEAD 的祖先（逐一
> `git merge-base --is-ancestor <baseline> HEAD` 为真）。

### 8.2 实现口径（与任务卡的对应）

- **S1**：`Drop` 的跨单元 extern 行改在 `ct_unit_dead_builtin(owner)` 处跳过，
  与 runtime amalgam 的 live 过滤同源；`--lib` 的 `computed_live == 0` 分支
  不动，所以契约面仍是全量。
- **S2**：emit 器在 `self_trim` 下给内置层来源的函数体/方法体/全局/原型写
  `/*@ct-lib*/`；`ct_amalgam_trim_compile` 用 SH-133 的名字闭包裁剪，未打标
  的条目是根（用户代码、typedef、glue、raw）。驱动只在会裁剪的形态打开标记；
  `--line` 与不经 `build` amalgam 的普通 compile 产物逐字节不变。**S3 之后**
  `--emit-map` / `--emit-model` 的 `.c` 不再逐字节不变：S1 去掉空 extern、S3
  裁私有函数，E3 之前还多出 raw keep 注释；同形 JSON 仍逐字节不变。
- **S3**：用户单元新增 mode 2——只有 `static` 函数（原型或定义）可裁，其余
  条目是根；raw 块在裁剪期间用 `/*@ct-keep*/`…`/*@ct-endkeep*/` 包围，最终
  产物由 `ct_amalgam_strip_tags` 剥离标记（E3），同一单元只在 dirty 时裁一次，
  缓存命中复用已裁好的最终文件；constructor/destructor 属性函数按语义保留；
  vtable 由专用 pass 裁，用户 pass 不再动表/槽。
- **S4**：`cache_key_of` 增加 `keep_digest()`（`--emit-c` 时折叠 layout + 全部
  非 mapping 单元的路径与源码 stamp），`CacheOps.key` 仅在 keep != 0 时追加
  ` A<digest>`；默认 build 的键保持 L2 拼写逐字节不变。
- **S5**：`check-emit-size` 预算与 `test/codegen-baseline.tsv` 的 G5/G6 行按
  实测收紧/重钉（G6 的 `ct_Str_` 21、`ct_String_ 29` 是 1.3.0 已发布的计数，
  基线停在 `2826ed3b9` 已漂移；`ct0` 在 `e6b634a31` 上同样报 21/29）。

### 8.3 门禁（最终 seed，2026-12-04）

| 门禁 | 结果 |
| --- | --- |
| `check-seed`（gate 13） | OK（95 .c + 97 .h，两轮逐字节，手改负例红） |
| `check-emit-size` | OK（37 checks；116 / 26 / 86 / 19 / 3） |
| `check-warnings` | 711 ok, 0 failed |
| `check-goldens-ast`（gate 12） | 25/25；sh130 `check-emit-goldens: 4/4`；archive-manifest OK |
| `check-codegen-quality`（硬） | OK（G1-T1 0 warnings、G1-T2 ≤ baseline、G2/G3、3 goldens） |
| `p85_m0` / `p85_*` / `p88` | 见 check-ast；语料编译模式哈希未变 |
| `lib_contract`（TEST-32） | OK（27 checks；重钉 G6 后） |
| `check-semantics` / `check-docs` / `security` / `pkg` | OK |
| `g0` / `g1` / `g2` / `g4` / `g5` / `g7` / `g8` / `g9` | OK |
| `check-ast`（gate 8） | **1845 passed, 0 failed, 6 skipped** |
| `check-sanitizers` | OK（711 checks，无 sanitizer 报告） |
| `test/run.sh`（L0） | 4 passed, 0 failed |
| `check-all`（10 硬门禁一次跑） | 见 §8.6 |

### 8.4 未做与移交

- 版本不 bump：`CTC_VERSION` 仍 `1.3.0`，`v1.3.1` 的版本移动、tag 与 release
  由父会话收口（本工作树不 push、不 tag）。
- golden 签收：`test/goldens/ast/sh130/*`（4 文件）与
  `test/goldens/codegen/{greeter,match_adt}.c` 的更新需要 REV 按 S5 复核；
  diff 只含 S1 的 U16String 空声明消失、compile-mode single 的 shim/层裁剪与
  字面量 id 漂移（`ct0` 同样产出 8611）。
- `--lib`/`.abi.h`、用户语法、诊断码、运行时行为未改；`--emit-c` 仍不是稳定
  C ABI（D-038）。

### 8.5 S5 夹具/基线调整（都因 S1–S3 的产物变化，非放宽判定）

| 文件 | 调整 | 理由 |
| --- | --- | --- |
| `test/ast/lang53_dce/prog.expected.out` | 新增 `5 2 7 4` | check-ast 的通用夹具循环要求 expected.out |
| `test/ast/p42_private.sh` | `get()` 调 `secret()` | 死私有方法被裁；让被检查的方法可达，保住 linkage 断言 |
| `test/ast/p42_generic.sh` | 断言改为"出现则必须 static" | 泛型 impl 内不便自调用；DCE 后缺席也是合法结果 |
| `test/ast/p64_on_demand.sh` | Option 存活以 `ct_runtime.h` 的完整布局为准 | 活单元的函数可被 SH-133/S3 裁空，布局仍在 |
| `test/ast/p_lang27_cascade.sh` | `vis` 用 `own ... *` + `delete`；`vis2` 断言 glue 在 import 闭包内 | 让 glue 可达；S3 只裁"本 TU 内不可达的静态副本" |
| `selfhost/check-ast.sh`（mmv） | `type %d %d` 断言改为 LANG-52 的 ternary 形状 | 1.3.0 的 `print/println` 拆分把 `Str` 接收者降为 ternary；`ct0` 同样如此，属基线漂移 |
| `docs/history/p88_metrics.md` | `emitter_after=1655`、`emitted_before/after=49115/126414` | P88 指标复算（S1–S4 的生成 C 变化） |
| `test/codegen-baseline.tsv` | G5 收紧到 116/26/86/19/3；G6 `ct_Str_` 21 / `ct_String_` 29 | G5 是实测下降；G6 是 1.3.0 已发布计数，旧 pin 停在 `2826ed3b9` |
| `test/modules/p39_lib/expected.internal` | 补 `ct_Str_printf` / `ct_String_printf` | 同 G6：1.3.0 已发布，`ct0` 同样多这两个符号 |
| `test/modules/p39_lib/baseline.sha` | 用本提交编译器重钉 | S1/S3 改变 `--emit-c` 产物（空 extern 消失 + 私有函数裁剪） |

`--emit-map` / `--emit-model` 的 JSON、`--line` 与普通 compile 产物与基线
`cmp` 逐字节相同；`--emit-map --emit-c` 的 `.c` 因 S1 的空 extern 消失与 S3
的私有函数裁剪而与基线不同（E3 已把 raw keep 标记从最终产物剥离，不再是
差异项）；`--lib` 契约面 `lib_contract` 27/27。

### 8.6 收口跑（2026-12-04）

`selfhost/check-all.sh`（10 道硬门禁一次跑，软项 codegen-quantity / emit-size 同跑）：

```
check-all: OK (10 hard gates green)
```

其中：gate 8 `1845 passed, 0 failed, 6 skipped`；gate 9 warnings `711 ok`；gate 10
semantics `24 assertions`；gate 11 docs `check-docs: OK`；gate 12 goldens
`25/25` + `check-emit-goldens: 4/4`；gate 13 seed 两轮逐字节；gate 14 security
`10 PASS, 0 EXPECTED-FAIL`；gate 15 `lib-contract: OK (27 checks)`；codegen
quality（硬跑）`OK (15 corpus, clang 21.0.0)`；emit-size `OK (37 checks)`。
`check-sanitizers: OK (711 checks)`。

### 8.7 红证基线复跑与可复现计数（E5）

四个基线都是对应 `test(...)` 提交的父提交，且都是 HEAD 的祖先。复跑不
使用工作树当前产物：按 baseline 逐个 `git archive <baseline> | tar -x`，
用该树的 `bootstrap/ct-ast` 构建 ct-ast，再把该片 `test(...)` 提交里的
测试脚本/夹具覆盖进归档树后运行。原始输出：

```console
$ bash test/ast/lang53_u2.sh <e6b634a31 构建的 ct-ast>
lang53-u2: FAIL (0 passed, 10 failed)          # exit 1
$ bash test/ast/lang53_compile.sh <d9e45ed63 构建的 ct-ast>
FAIL lang53-compile: A3a compile-mode hello_single <= 150 lines: 1300 lines
FAIL lang53-compile: A3e unreached shim helper ct_str_find_n absent: 4 line(s)
lang53-compile: FAIL (5 passed, 2 failed)      # exit 1
$ bash test/ast/lang53_dce.sh <733b6fec9 构建的 ct-ast>
FAIL lang53-dce: A4a {multi,single,default}: ... still: ct_dead_private ct_Widget_dead
lang53-dce: FAIL (9 passed, 3 failed)          # exit 1
$ bash test/ast/lang53_cache.sh <229a13fad 构建的 ct-ast>
FAIL lang53-cache: A5d keep-set digest separates the two shapes: the default and --emit-c builds share one key
lang53-cache: FAIL (5 passed, 1 failed)        # exit 1
```

**自举行数口径（替换旧文“153,954 → 152,919”）。** 在 `6761f225f` 树
（S1–S4 均已落地）上，用 `e6b634a31` 的冻结 seed 构建 ct0，再分别以 ct0
与 `6761f225f` 的 ct-ast 跑同一条命令，数 `*.c` 总行数：

```console
$ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE       -I <e6b634a31>/bootstrap/ct-ast <e6b634a31>/bootstrap/ct-ast/*.c -o ct0
$ ct0     build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/self0
$ ct-head build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/self1
$ cat /tmp/self0/*.c | wc -l
  127942
$ cat /tmp/self1/*.c | wc -l
  126414                                                # -1,528（-1.2%）
```

旧文的 153,954 → 152,919 无法用上述口径复现（未说明是否计入 `.h`、是否
包含不同输入集合），已删除；后续计数一律用这条命令。E2/E3 修复后的树用
同一命令为 128,002 → 126,474（源码自身增加约 60 行，DCE 差值仍约 1,528）。

## 9 REV 发现 E1–E5 处置（DEV，2026-12-04）

> 本节提交都在 `6761f225f` 之后；DEV 收口时 `status` 仍归 VERIFY/REV，版本仍 `1.3.0`
> （REV 复核与 `v1.3.1` 发布见 §10）。每项独立提交，先红后绿；E1/E5 为纯文档（`no-test:`）。

| # | 处置 | 提交（test 红 → 实现/修复） | 证据 |
| --- | --- | --- | --- |
| E1 | §8.1 的 8 个 SHA 换成 HEAD 实际链，逐片写明父提交 baseline | `5de724589`（doc） | §8.1 表 + ancestry 检查 |
| E2 | 用户单元在写 key 前裁剪，`br_trim_users` 删除 | `1b3ef0a02` → `29959972e` | `lang53-cache: OK (8 checks)`；A5e 二次 build mtime 不动 |
| E3 | 最终产物经 `ct_amalgam_strip_tags` 剥离 keep 标记；multi 只裁 dirty 单元并重存 key | `603c33b24` → `0d587387c` | `lang53-dce: OK (15 checks)`；三形态 + map 无 `@ct-keep` |
| E4 | `p42_generic` 恢复无条件 `static` 断言，夹具用 pub 包装让私有实例可达 | `ef4edeb30` → `d9278e6b3` | `p42/generic: 1 passed, 0 failed` |
| E5 | 红证 baseline 逐片改用各片父提交并复跑；计数改可复现命令；p88 live pin 重钉 | `6f77edcfb`（doc） | §8.7 + `p88metrics: 9 passed` |
| 汇总 | E1–E5 处置与最终门禁 | `eee38431f`（doc） | §9.1 |

> **SHA 口径。** 上表是本分支 HEAD 实际链。同内容的 `issue/lang53` 等价提交
> `9656f3ff5` / `da3dbe6cb`→`40f652a84` / `0acb6440e`→`ee478a202` /
> `02f6d38ec`→`b3db03c3b` / `94848c1e5` 不在 HEAD 祖先；逐对
> `git patch-id --stable` 相同，见 §10。红证块同样按 HEAD 的 test 提交复跑。

**红证 baseline。** E2/E3/E4 的 `test(...)` 提交正文记的是本批起点
`6761f225f`。为排除“后续修复顺带变红”的歧义，另用起点冻结 seed 构建的
ct-ast（未含 E2/E3/E4）原样重跑三个 test 脚本：

```console
# E2（1b3ef0a02 的 lang53_cache.sh）
FAIL lang53-cache: A5e the trimmed unit is a cache hit on the next build: util.c was rewritten (key/digest mismatch)
lang53-cache: FAIL (7 passed, 1 failed)        # exit 1
# E3（603c33b24 的 lang53_dce.sh）
lang53-dce: FAIL (12 passed, 3 failed)         # A4e multi/single/default
# E4（ef4edeb30 的 p42_generic.sh）
FAIL p42/generic: private instance not static
p42/generic: 0 passed, 1 failed                # exit 1
```

### 9.1 门禁（最终树，`TMPDIR=/tmp/lang53fix-tmp`）

| 门禁 | 结果 |
| --- | --- |
| `check-all`（10 硬门禁） | `check-all: OK (10 hard gates green)` |
| `check-ast` | `1845 passed, 0 failed, 6 skipped` |
| `check-warnings` | `711 ok, 0 failed` |
| `check-semantics` | `OK (24 assertions)` |
| `check-docs` | `OK (… v1.3.0, 10 hard gates, 73 phase status …)` |
| `check-goldens-ast` / `check-emit-goldens` | `25/25` / `4/4` |
| `check-seed` | `OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| `security` | `10 PASS, 0 EXPECTED-FAIL` / `OK` |
| `lib_contract`（TEST-32） | `lib-contract: OK (27 checks)` |
| `test/pkg/run.sh` | `165 passed, 0 failed` |
| `check-emit-size`（硬跑） | `OK (37 checks)` |
| `check-codegen-quality`（硬跑） | `OK (15 corpus, clang 21.0.0)` |
| `check-sanitizers` | `OK (711 checks, no sanitizer report)` |
| `test/run.sh`（L0） | `4 passed, 0 failed` |
| `g0` / `g8` | OK |

LANG-53 四个夹具：`u2` 10、`compile` 7、`dce` 15、`cache` 8 checks；
`p42_private` / `p42_generic` 各 1 passed。

### 9.2 边界

- DEV 收口时版本仍 `1.3.0`；未 push、未 tag、未改版本；`v1.3.1` 由父会话发布（见 §10）。
- `bootstrap/` 由 `selfhost/gen-seed.sh` 重生成，非手改（seed 两轮不动点 +
  手改负例红）。
- 未改 `--lib` / `.abi.h` / 用户语法 / 诊断码 / 运行时行为：`lib_contract`
  27/27、`semantics` 24、`warnings` 711/0、L0 4/0 均守原判据。

## 10 REV 复核与收口（2026-12-04）

| 项 | 值 |
| --- | --- |
| 复核报告 | [2026-12-04-lang53-rev](../../docs/reviews/2026-12-04-lang53-rev.md)（复核树 `6761f225f`） |
| 复核结论 | 功能与门禁通过，无阻断未过项；建议 `verified`（报告 §1、§12） |
| E1–E5 | 全部处置：E1 `5de724589`；E2 `1b3ef0a02`→`29959972e`；E3 `603c33b24`→`0d587387c`；E4 `ef4edeb30`→`d9278e6b3`；E5 `6f77edcfb`；汇总 `eee38431f` |
| 等价提交 | E1–E5 的 `issue/lang53` 原提交与 HEAD 链逐对 `git patch-id --stable` 相同（8/8）；§9 表与红证块已改用 HEAD SHA |
| 发布 | tag `v1.3.1` → `2d444630f`（annotated）；`CTC_VERSION` 1.3.1 |
| 判据 | E3-9…E3-14 通过（报告 §2–§8）；E3-15 由 `v1.3.1` 发布补齐 |
| 边界 | `--emit-c` 仍不是稳定 C ABI（D-038）；`--lib` / `.abi.h` 契约面全量不变；不改用户语法/诊断码/运行时行为 |

最终记录（EDITOR 收口复跑，2026-12-04）：

```console
$ bash tools/check.sh g6
g6: OK (408 issues; verified=385 rejected=14 deferred=6 superseded=3)      # open=0
$ python3 test/docs/check-docs.py
check-docs: OK (5169 relative links in 568 files, ... v1.3.1, 10 hard gates, 73 phase status ...)
$ bash tools/check.sh g0 / g1 / g2 / g8
g0: OK (block 1.18.0, session-map present)
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 78 card(s), 78 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
g2: OK (9 interface doc(s), 25 ACC row(s))
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

> 本次收口只改文档与 issue：未改源码、版本号、tag，不 push。`--emit-c` 的
> 非稳定 C ABI 边界保持不变；`--lib` 契约面仍按 TEST-32 全量。
