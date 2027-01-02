# SH-135 · 默认 `ct build` 自用可执行产物裁剪（运行时，缓存安全）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/module 的 `br_emit`、backend/emit） |
| 定性 | 自用产物质量/体积；不改语言语义、运行时行为与 `--lib` 契约面 |
| 严重度 | **High（P1；与 SH-133 同一口径，覆盖默认构建）** |
| 锚点 | `7cfdb2a3a`（v1.2.6）；`Module.h.ct` 5295 已强制重发内置单元 |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批；排在 [SH-133](sh133-emit-c-dead-code-elimination.md) 之后） |
| 负责人 | DEV（`br_emit` / 计划传递）；REV（keep-set 口径与 golden）；VERIFY（缓存/符号证据） |
| 依据 | 默认 `ct build` 仍按单元整发：`hello_str` 在用到的 `String.c` 里带全部约 30 个方法。自用产物（给用户运行）没有 ABI 义务，应当裁到入口可达集；`--lib` 是契约面，保持全量 |
| 关联 | [SH-133](sh133-emit-c-dead-code-elimination.md)、[TEST-31](../testing/test31-emit-size-budget.md)、[TEST-32](../testing/test32-lib-contract-full-surface.md)、[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)、[REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md) |

## 1 范围

1. 默认 `ct build`（不带 `--lib`）走 `br_emit`：把 [SH-133](sh133-emit-c-dead-code-elimination.md) 的运行时 keep-set 同样用于**每个内置单元的 `.c` 与 `.h`**，未触达的函数/方法/vtable 槽不打印。
2. **只裁内置层**：用户单元完整保留（`main` 之外的 `pub` 函数仍可被 C 宿主或 raw 文本调用）；用户代码裁剪是第二阶段，见 §4。
3. **`--lib` 不在此卡**：契约面全量，由 [TEST-32](../testing/test32-lib-contract-full-surface.md) 守卫；`br_lib` 不得读取 keep-set。
4. **`--emit-c` 不在此卡**：两种形态由 SH-133 覆盖；两卡共用同一 keep-set 计算，避免两套口径。
5. 头文件与定义同口径：被裁的函数不写原型；保留项原型齐全，跨单元编译不因缺声明失败。

## 2 缓存正确性（本卡的关键约束）

内置单元的产物内容现在取决于**整个程序**的 keep-set，而不再只取决于单元自身。现有的缓存规则刚好支持这一点：

- [Module.h.ct](../../selfhost/ct-ast/frontend/module/Module.h.ct)：`if (self->is_builtin_unit(r->u)) r->dirty[r->u] = 1;`——内置单元每次都强制重发，注释写明其内容依赖消费者；
- 因此内置层裁剪**不需要**改缓存键：入口变化后下一次构建会重新生成内置 `.c`；
- **用户单元**若将来也裁，单元素 `.c` 会依赖全程序图，必须把 keep-set 摘要（mode + 可达 decl id 集合）纳入 `cache_key_of`，否则会复用旧的死代码/缺函数产物。本卡**不做**用户单元裁剪，先把这条写死。

验证：改 `main` 增删一次 `println` 后直接重建（不 clean），内置 `.c` 必须同时反映「出现/消失」两种变化，且两次产物与 clean 构建逐字节一致。

## 3 处置

1. SH-133 产出的 keep-set 以 `(unit, decl)` 位图或 id 列表挂在 `LModulePlan` 上；`emit_unit` / `write_unit_header` 在 `is_builtin_unit` 为真的单元里按位图过滤。
2. vtable 与 Drop/Handback 沿用 SH-133 的规则（无派发不发；隐式 drop/retain 是根）。
3. 保守规则同 SH-133：`approximate`、raw 文本、shim 引用无法解析时保留目标单元全部 decl。
4. 不在本卡引入用户单元的可达性摘要；如果实测显示用户单元死代码占比显著，另立卡并先做摘要。

## 4 用户单元裁剪（第二阶段，默认不做）

只有同时满足以下条件才开启：

- `cache_key_of` 纳入 keep-set 摘要；
- 根包含 `main`、所有 `pub` 用户函数、`#ct-raw` / raw 文本按名引用、shim 引用、取地址（`&f`）的函数；
- 有「删除一个未使用用户函数后产物减少、行为不变」的正例与「取地址后保留」的反例。

在此之前，用户单元保持整发；这已覆盖本卡要解决的「运行时 600 行死代码」问题。

## 5 验收判据

| # | 判据 | 命令 / 阈值 |
| --- | --- | --- |
| A1 | 默认构建 `hello_str` 的 outdir 中，`ct_String_len` / `ct_String_slice` / `ct_String_copy` / `ct_String_concat` / `ct_Str_byte_index_of` 定义数为 0；`ct_String_println` / `ct_String_release` / `ct_String_as_str` 存在 | `grep -cE '^(static )?(struct (String|Str)|int|void|char \*) ct_String_(len|slice|copy|concat)\(' "$out"/*.c` = 0；正向 `grep -c` > 0 |
| A2 | 可执行运行输出 `Hello, Ct!`、退出码 0 | 运行断言 |
| A3 | 缓存安全：改 `main` 增删 `println` 后直接重建，内置 `.c` 同步变化；与 clean 构建逐字节一致 | `cmp` 两次产物为空；不 clean 的第二次构建 `rc=0` |
| A4 | `--emit-c` 两形态仍满足 TEST-31 预算（共用 keep-set 未回退） | `sh test/ast/emit_size.sh` 全绿 |
| A5 | `--lib` 契约面不变：所有加载单元仍归档，`nm`/`.abi.h` 与 TEST-32 基线一致 | `sh test/ast/lib_contract.sh` 全绿；`nm` 集合 `diff` 为空 |
| A6 | 行为不变：同一批夹具裁剪前后 stdout/stderr/退出码一致；ASan/UBSan 0 报告 | `diff` 为空；sanitizer 无输出 |
| A7 | 确定性：同输入两次构建（不同 outdir）路径归一后逐字节一致 | `cmp` 为空 |
| A8 | 全量门禁零失败；golden 由编译器重生成、REV 签收 | `bash selfhost/check-all.sh 2>&1 \| tail -3` |

## 6 风险与依赖

- **缓存正确性**是最大风险：只裁内置层（已强制重发）是安全边界；不要在摘要落地前裁用户单元。
- **头/定义不一致**：过滤必须同时作用于 `emit_unit` 与 `write_unit_header`；A1 同时检查定义与原型。
- **调用解析**：跨单元调用的 keep-set 必须包含被调 decl；`approximate` 保守保留。
- **契约面勿动**：`br_lib` 不读 keep-set；A5 与 TEST-32 双重守卫。
- 依赖 SH-133 先给出 keep-set 与测试夹具；本卡不重复实现可达性。

## 7 范围外

- 不裁用户单元（第二阶段，条件见 §4）。
- 不改 `--lib`、`.abi.h`、`--emit-c` 两形态的实现归属（分别由 TEST-32 / SH-133 负责）。
- 不改编译模式（`ct hello.ct -o x.c`）的 shim 展开。
- 不做 LTO / `-ffunction-sections` 的构建命令改写。

## 8 红证（DEV，test 提交，先于实现）

`baseline: 69a11cc8e`（v1.2.6；本 test 提交是实现提交的父提交）。

新增 `test/ast/sh135_default_trim.sh` 与 `test/ast/sh135/user_unit.ct`，
覆盖 A1（定义 + 原型同口径）、A2（行为）、A3（原地重建 / clean 逐字节 /
用户单元完整）、A5（`--lib` 全量面）、A7（两 outdir 逐字节）。构建方式：
冻结 seed 构建 ct-ast（`sh selfhost/seed-ct.sh build`），再以该二进制运行
（**不是**用工作树当前产物；`baseline` 上唯一可用的是 baseline 自身）。

```console
$ bash test/ast/sh135_default_trim.sh ./.temp/sh135/ct
ok   default build hello_str
FAIL sh135: A1 dead ct_String_(len|slice|copy|concat) definitions: 0 (8)
FAIL sh135: A1 dead ct_Str_byte_index_of definitions: 0 (2)
FAIL sh135: A1 dead prototypes in the generated headers: 0 (4)
ok   A1 reached ct_String_println/release/as_str stay
ok   A2 run: stdout 'Hello, Ct!', exit 0
ok   A3 cold build (println present)
ok   A3 cold build keeps ct_String_println
ok   A3 incremental rebuild after removing println: rc 0
FAIL sh135: A3 removing println drops ct_String_println from the built-in .c
     it is still defined (a stale or untrimmed product)
ok   A3 incremental (no println) == clean build
ok   A3 incremental rebuild after re-adding println: rc 0
ok   A3 re-adding println restores ct_String_println
ok   A3 incremental (println again) == clean build
ok   A3 user-unit build
ok   A3 user units stay whole (unused pub function survives)
ok   A3 user-unit build still prunes the built-in layer
ok   A5 --lib build
ok   A5 --lib keeps the full built-in surface (ct_String_len definition + prototype)
ok   A7 two outdirs are byte-identical

sh135-default-trim: FAIL (16 passed, 4 failed)   # exit 1
```

失败解释：基线默认构建按单元整发，`hello_str` 的 `String.c` 里 8 处
`ct_String_(len|slice|copy|concat)` 定义、`Str.c` 里 2 处
`ct_Str_byte_index_of`、`String_.h` 里 4 条对应原型仍在；删掉 `println()`
后内置 `.c` 也不变化（无 keep-set）。A2/A3 的 clean 对比、用户单元完整与
`--lib` 在基线上本来就绿，保留为「不得回退」的守卫。

test 提交只含脚本、夹具与本节红证；实现提交随后转绿（§9）。

## 9 DEV 处置（实现提交，v1.2.6 代码生成批）

实现位置：

- `selfhost/ct-ast/frontend/module/Module.h.ct`：新增 `ModuleOps.br_trim_builtin`；
  `br_emit` 在单元发射与缓存 stamp 之后、shim 复制之前调用（仅 `!self->emit_c`）。
- `selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct`：抽出
  `tr_trim_file_rt`，新增 `ct_amalgam_trim_units`（多单元不动点）；
  `ct_amalgam_trim_runtime` 改为调用前者，行为不变。闭包仍是 SH-133 的
  `tr_trim_core`：函数、方法、原型与 vtable 槽同一口径。

做法：

1. targets = 本 build 活着的内置单元 `.c` + `.h`；roots = 所有非内置单元的产品
   （`.c` 与 `.h`），只读不写。
2. 同一单元的 `.c`/`.h` 共用一个 group，互不作为 root：头里的原型会 root 住整个
   体内、反之亦然，一对文件永远裁不动。体内自带自原型块，单 TU 的前向引用不
   依赖头文件；`--emit-c` 的合并产物仍走 SH-133 原路径，不受影响。
3. 跨单元保留用不动点：每轮以「其它 group 的当前文本」为 root 跑同一个闭包，
   一轮无变化即停（上限 64 轮，截断时仍是 keep-set 超集，不会少删）。例：
   `ct_String_println -> ct_String_as_str -> ct_str_view` 跨 `String`/`Str` 两单元。
4. 用户单元完整（含未被调用的 `pub` 函数）；`--lib` 在 `br_lib` 返回，不经过
   `br_emit`；`--emit-c` 因 `emit_c` 为真跳过本路径，继续由 SH-133 裁合并产物。
5. 缓存：内置单元在 `br_cache` 已经强制 dirty 重发（`Module.h.ct` 5295），产物
   随全程序更新；keep-set 不进入 `cache_key`。本卡不裁用户单元，故不需要摘要。
6. `bootstrap/ct-ast` 与 `bootstrap/MANIFEST.sha256` 由 `selfhost/gen-seed.sh` 以
   本树新编译器（`CT_BOOTSTRAP_CT`）重新生成，未手改。

机制偏差（同 SH-133，须 REV 判定）：keep-set 仍落在发射产物的 decl 级名字闭包，
未迁入 `TGraph` / `LModulePlan`；两卡共用同一闭包，避免两套口径。

已知边界（同 SH-133 实现）：`*.shim.h` / `*.shim.c` 文本不加入 root 集合；实测
`selfhost/lib/test/examples` 下所有 shim 都不命名内置运行时符号（`grep` 无命中），
故当前不产生错删口子。若将来 shim 直接调用运行时符号，默认构建会在链接期显式
失败（不是静默错删），届时两卡需一起补 shim root。

证据（`baseline: 69a11cc8e`；test 提交 `94a9761b4` 是本提交的父提交）：

```console
$ bash test/ast/sh135_default_trim.sh ./.temp/sh135/ct-seed
...
sh135-default-trim: OK (20 checks)          # exit 0

$ bash selfhost/check-all.sh
  check-ast: summary: 1839 passed, 0 failed, 6 skipped
  check-warnings: 710 ok, 0 failed
  check-goldens-ast: 25/25
  check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
  security probes: 10 PASS, 0 EXPECTED-FAIL
  check-emit-size: OK (37 checks)
  lib-contract: OK (27 checks)
  check-all: OK (10 hard gates green)        # exit 0

$ bash selfhost/check-emit-size.sh "$tmp/work" ./.temp/sh135/ct-seed
check-emit-size: OK (37 checks)              # 硬跑（非 --soft），exit 0

$ bash test/ast/p88_metrics.sh ./.temp/sh135/ct-seed
p88metrics: 9 passed, 0 failed               # live pin 127359 -> 127487

$ ./.temp/sh135/selfbuild/ct2 -v
ct-ast v1.2.6
$ ./.temp/sh135/selfbuild/ct2 build --emit-c -I selfhost/ct-ast \
      selfhost/ct-ast/main.ct -o "$tmp/out"
$ diff -r -q -x .ctcache bootstrap/ct-ast "$tmp/out"    # 空
```

体积与行为：`hello_str` 默认构建的 `String.c` 393 -> 83 行、`Str.c` 290 -> 32 行，
`String_.h` 只留 Drop/println/release 三条原型；A1 指定死符号定义与原型均为 0，
`println`/`release`/`as_str` 仍在。编译器自身用默认构建（`ct build -I
selfhost/ct-ast selfhost/ct-ast/main.ct`）成功、`-v` 正确，`Vec.c` 692 -> 523 行；
用它重发 `--emit-c` 与 `bootstrap/ct-ast` 逐字节一致。

范围外（未做）：不改 SH-134（不拆 lib/core）；不裁用户单元；不改 `--lib` /
`.abi.h` / `--emit-c` 两形态；不改 ABI，也不改程序可观察行为。版本仍为 1.2.6；
未 push、未 tag。SH-135 状态 `verified`（REV 复核见 §10）。

## 10 REV 复核与收口（2026-12-04，DCE 批次）

独立复核报告：[2026-12-04 DCE 批次复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) §4。
结论：**verified**，A1–A8 全部满足。

- 红证：基线 `69a11cc8e` 的冻结 seed 上 `sh135-default-trim: FAIL (16 passed, 4 failed)`，
  失败项正是 8 + 2 个死定义、4 条死原型与「删 `println` 后内置 `.c` 不变」；绿证
  `sh135-default-trim: OK (20 checks)`，覆盖定义/原型同口径、行为、原地重建双向、
  用户单元完整、`--lib` 全量与两 outdir 逐字节。
- 缓存：内置单元每次强制 dirty（`Module.h.ct`），keep-set 不进 `cache_key`；REV 实测
  增量与 clean 构建一致，未把旧死代码或缺失函数带回。
- 体积：`hello_str` 默认构建 `String.c` 393 → 83 行、`Str.c` 290 → 32 行；未被调用的
  用户 `pub` 函数完整保留。
- 自证与 sanitizer：用被裁后的编译器默认构建自身成功（`ct2 -v` = `ct-ast v1.2.6`），
  重发 `--emit-c` 与 `bootstrap/ct-ast` 逐字节一致；ASan/UBSan 默认构建 0 报告、
  产物运行 `Hello, Ct!`、退出 0。
- 已登记边界（不阻断本卡）：`*.shim.h` / `*.shim.c` 文本不加入 root 集合；当前仓库
  所有 shim 都不命名内置运行时符号（`grep` 0 命中），将来若命名会在链接期显式失败，
  不会静默错删；`--emit-c` 用户段的 `extern` 声明面问题（U2）登记在 SH-133 §8.2。
- 红证 sha 的侧支对应（U4）登记在 SH-133 §8.4：卡片引用的 `94a9761b4` 在树干上为
  `d4401dd4a`，两树逐文件相同。

版本仍 `1.2.6`；未 push、未 tag；`1.3.0` 仅「仓库内已准备」，发布动作由所有者手工执行。
