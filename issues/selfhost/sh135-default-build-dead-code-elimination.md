# SH-135 · 默认 `ct build` 自用可执行产物裁剪（运行时，缓存安全）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/module 的 `br_emit`、backend/emit） |
| 定性 | 自用产物质量/体积；不改语言语义、运行时行为与 `--lib` 契约面 |
| 严重度 | **High（P1；与 SH-133 同一口径，覆盖默认构建）** |
| 锚点 | `7cfdb2a3a`（v1.2.6）；`Module.h.ct` 5295 已强制重发内置单元 |
| 状态 | **open** |
| 窗口 | **v1.2.6**（代码生成批；排在 [SH-133](sh133-emit-c-dead-code-elimination.md) 之后） |
| 负责人 | DEV（`br_emit` / 计划传递）；REV（keep-set 口径与 golden）；VERIFY（缓存/符号证据） |
| 依据 | 默认 `ct build` 仍按单元整发：`hello_str` 在用到的 `String.c` 里带全部约 30 个方法。自用产物（给用户运行）没有 ABI 义务，应当裁到入口可达集；`--lib` 是契约面，保持全量 |
| 关联 | [SH-133](sh133-emit-c-dead-code-elimination.md)、[TEST-31](../testing/test31-emit-size-budget.md)、[TEST-32](../testing/test32-lib-contract-full-surface.md)、[D-038](../../docs/decisions/D-038.md)、[REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md) |

## 1 范围

1. 默认 `ct build`（不带 `--lib`）走 `br_emit`：把 [SH-133](sh133-emit-c-dead-code-elimination.md) 的运行时 keep-set 同样用于**每个内置单元的 `.c` 与 `.h`**，未触达的函数/方法/vtable 槽不打印。
2. **只裁内置层**：用户单元完整保留（`main` 之外的 `pub` 函数仍可被 C 宿主或 raw 文本调用）；用户代码裁剪是第二阶段，见 §4。
3. **`--lib` 不在此卡**：契约面全量，由 [TEST-32](../testing/test32-lib-contract-full-surface.md) 守卫；`br_lib` 不得读取 keep-set。
4. **`--emit-c` 不在此卡**：两种形态由 SH-133 覆盖；两卡共用同一 keep-set 计算，避免两套口径。
5. 头文件与定义同口径：被裁的函数不写原型；保留项原型齐全，跨单元编译不因缺声明失败。

## 2 缓存正确性（本卡的关键约束）

内置单元的产物内容现在取决于**整个程序**的 keep-set，而不再只取决于单元自身。现有的缓存规则刚好支持这一点：

- [Module.h.ct](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5295)：`if (self->is_builtin_unit(r->u)) r->dirty[r->u] = 1;`——内置单元每次都强制重发，注释写明其内容依赖消费者；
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
