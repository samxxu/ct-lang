# 代码生成 DCE 批复核报告：TEST-31 / SH-133 / SH-135 / SH-136 / TEST-32 / SH-134（2026-12-04）

| 项 | 值 |
| --- | --- |
| 对象 | TEST-31（体积预算）、SH-133（`--emit-c` decl DCE）、SH-135（默认 build 裁剪）、SH-136（`reach`/`seen` 越界）、TEST-32（`--lib` 全量面）、SH-134（拆分条件项） |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-finalrev`，分支 `issue/finalrev`，HEAD `fb5bcdde9` |
| 席位 | REV（只读复核；未改源码/版本/issue 状态；未 push/tag；只新增本报告） |
| 环境 | macOS 27.2 / arm64；Apple clang 21.0.0；seed `bootstrap/ct-ast`（95 `.c` + 97 `.h`）构建的 `ct v1.2.6` |
| 结论 | TEST-31 / SH-135 / SH-136 / TEST-32 **verified**；SH-133 **verified（机制偏差接受；3 项记账 + 1 项发布前必补）**；SH-134 **rejected（不执行拆分）**；10 门禁全绿；版本 1.2.6 |

> 版本仍为 **`1.2.6`**；批内 fix 未 bump PATCH（按所有者「1.3.0 待 bump」指令，归入
> [CHANGELOG](../../CHANGELOG.md) 的 `v1.3.0（未发布 / 待 bump）` 段；该段尚未列 SH-136）。临时产物只写 `.temp/rev/`，复核结束 `git status --porcelain` 只有本报告。

## 1 判据对照
| # | 任务判据 | 结论 | 证据 |
| --- | --- | --- | --- |
| 1 | TEST-31：37 checks、预算收紧 140/40/110/25/10、符号/vtable/行为/确定性 | **通过** | §2；37 checks，实测 126/28/91/20/3，红证 636/28/610/20/3 |
| 2 | SH-133：`--emit-c` decl DCE、keep-set 机制偏差、vtable、`--lib` 不裁、行为/确定性 | **通过（偏差接受）** | §3；emit-size 37 + lib-contract 27 + sh131 26 全绿，机制与 3 项记账见 §3.5 |
| 3 | SH-135：默认 build 内置层裁剪、缓存安全、用户单元完整、`--lib` 不裁、运行/体积 | **通过** | §4；20 checks，红 16/4，`String.c` 83、`Str.c` 32 行 |
| 4 | SH-136：>64 单元 `reach`/`seen` 动态、70 单元夹具、ASan/UBSan、seed | **通过** | §5；9 checks，红 2/7，95 单元自举 ASan exit 0 |
| 5 | TEST-32：`--lib` 契约面全表面 27 checks | **通过** | §6；27 checks，负例 26/1 |
| 6 | SH-134：按 TEST-31 实测判 deferred/rejected | **rejected** | §7；预算全达且按 API 按需已由 decl DCE 达成 |
| 7 | 门禁：check-all 10、1839、710、25/25+4/4、95/97、165、10、emit-size、lib_contract、sanitizer、1.2.6 | **通过** | §8–§9 全表 |

## 2 TEST-31：生成 C 体积/可达性预算
### 2.1 脚本、夹具与预算
- `selfhost/check-emit-size.sh` 对 `test/ast/emit_size/{hello_str,hello_lit,trait_vtbl}.ct`
  各发 `multi`/`single` 两形态，逐项检查行数、死符号、vtable、行为与确定性。
- 预算已收紧为 140 / 40 / 110 / 25 / 10（脚本
  [`check-emit-size.sh:65-69`](../../selfhost/check-emit-size.sh#L65-L69)），
  `test/codegen-baseline.tsv` 的 5 条 `G5` 行写实测 126 / 28 / 91 / 20 / 3。
- 夹具与卡片 §1 一致：两个 hello 与“A 只派发 `speak`、B 完全不派发”的 trait 夹具。

### 2.2 独立复现（绿）
```console
$ bash selfhost/check-emit-size.sh .temp/rev/emit ./.temp/rev/ct
ok   single hello_str lines <= 140 (126)
ok   multi hello_str user <= 40 (28)
ok   multi hello_str runtime <= 110 (91)
ok   single hello_lit lines <= 25 (20)
ok   multi hello_lit runtime <= 10 (3)
check-emit-size: OK (37 checks)          # exit 0
```
连续两次运行均为 `OK (37 checks)`；确定性 6 例（3 夹具 × 2 形态）逐字节一致。
### 2.3 独立复现（红，基线 `2826ed3b9`）
用基线自身的冻结 seed 构建编译器，再跑当前脚本（当前夹具、当前预算）：
```console
$ bash selfhost/check-emit-size.sh .temp/rev/emit-base ./.temp/rev/base2826/ct
FAIL single hello_str lines <= 140             636 lines
FAIL multi hello_str runtime <= 110            610 lines
FAIL multi dead ct_String_* definitions: 0     8 match(es)
FAIL multi dead ct_Str_byte_index_of: 0        2 match(es)
FAIL single/multi no-dispatch vtable B absent  2 reference(s)
FAIL single/multi vtable A omits the undispatched slot
check-emit-size: FAIL (27 passed, 10 failed)   # exit 1
```
与卡片 §7 红证逐项吻合（636/28/610/20/3、27+10；末尾两条把 single/multi 同类失败合并显示）。
符号正向项（`ct_String_println` / `release` / `as_str`）在红、绿两侧都通过，说明断言不是“全删即绿”。

### 2.4 接线与硬/软
- `check-all.sh` 以 `--soft` 调用（[`check-all.sh:141`](../../selfhost/check-all.sh#L141)）；
  macOS CI 硬跑（[`ci.yml:154`](../../.github/workflows/ci.yml#L154)）。
- 实测软路径在红树上 `exit 0`、硬路径 `exit 1`，A7 的“软不阻塞、硬失败非 0”成立。

**结论：TEST-31 verified。** A1–A8 全部满足；无未过项。

## 3 SH-133：`--emit-c` 运行时 decl 级裁剪
### 3.1 实现位置与口径
- 裁剪器在 [`RuntimeAmalgam.h.ct`](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct)：
  `tr_trim_core`（[`L1849`](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct#L1849)）、
  `ct_amalgam_trim_runtime`（[`L2072`](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct#L2072)）、
  `ct_amalgam_trim_vtables`（[`L2130`](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct#L2130)）、
  `ct_amalgam_trim_single`（[`L2158`](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct#L2158)）。
- 只由 `Module::br_amalgam` 调用（[`Module.h.ct:5524`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5524) 起）：
  `--emit-c` 写完合并产物后裁剪；`--lib` 在 `br_lib` 返回（[`Module.h.ct:5032`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5032)），
  普通 `ct build` 走另一条路径，compile 模式不进入。
- 保守根：类型/前向声明/预处理行恒保留；用户文本、raw 文本与已保留项中的标识符都成为根；
  名字无法唯一解析时“宁多勿少”。

### 3.2 绿证与行为
```console
$ bash selfhost/check-emit-size.sh .temp/rev/emit ./.temp/rev/ct
check-emit-size: OK (37 checks)                 # exit 0
$ sh test/ast/lib_contract.sh ./.temp/rev/ct
lib-contract: OK (27 checks)                    # --lib 全量面未变
$ sh test/ast/sh131_portability.sh ./.temp/rev/ct
sh131-portability: 26 passed, 0 failed          # A7 可移植性/符号卫生
```
- 行为：两个 hello 的 `multi`/`single` 产物均输出 `Hello, Ct!` / `hello`，退出码 0；
  `--emit-c` 产物编译、链接、运行通过；确定性 6 例路径归一后 `cmp` 为空。
- 默认 build 未改：分别用 `2826ed3b9`（SH-133 前）与 `69a11cc8e`（SH-133 后、SH-135 前）构建
  `hello_str`，`String.c`/`Str.c`/`String_.h`/`hello_str.c` 逐字节相同，A9 的默认 build 部分成立。

### 3.3 `--lib` 不裁（A7）
用基线（`2826ed3b9`）与 HEAD 分别构建 `test/ast/lib_contract/a`，比较 ABI 面：
```console
$ cmp <base>/x.abi.h <new>/x.abi.h && echo identical
identical
$ diff <(nm -g --defined-only <base>/libx.a ...) <(nm ... <new>/libx.a ...)
# 空
```
`.abi.h` 逐字节相同、`nm` 全局定义集合相同；`lib_contract` 的 7 个 `G6` 族计数
（11/0/0/20/28/8/38）与基线一致。另以临时 lib 夹具验证 `--lib` 的 vtable 仍是整表
（`.greet` 与 `.bye` 两个槽都在），确认 `br_lib` 未读取 keep-set。

### 3.4 vtable 槽裁剪
`trait_vtbl` 的 `multi` 产物中：`ct_B_Animal_vtable` 完全消失；`ct_A_Animal_vtable` 只保留
`.speak = ...`，`.eat` 槽缺省为 `NULL`，`main` 只经 `speak` 派发；`single` 同。裁剪后产物
编译运行正常；`--lib` 路径不受影响（§3.3）。

### 3.5 机制偏差判定（RuntimeAmalgam 而非 TGraph）
DEV 在 §7 声明：keep-set 落在“发射产物顶层项”的名字闭包上，未按卡片 §3.1 建
`TGraph` 的 decl→decl 图，也未挂到 `LModulePlan`。REV 判定：**接受该偏差**，理由：
1. D-038 的不变式是“自用面按入口可达性裁剪、契约面全量”，不是“图必须叫 TGraph”；
   A1–A9 全部通过，且 `--lib`/默认 build/compile 模式边界与 D-038 §2.5 一致。
2. 闭包是**过近似**（名字在文本中出现即保留、类型/前向/预处理恒保留），不会错删；
   代价是少量过度保留，不是行为风险。
3. 改动被限制在 `--emit-c` 消费面；TGraph/LModulePlan 重构的收益是消除下列残余，
   风险与工作量明显更大，不应在 v1.2.6 收口前追加。

同时必须记账的 3 项（不阻断 A1–A9，但属卡文/声明面未闭）：
1. **声明/定义同裁只完成了一部分**：`--emit-c` 用户段固定带 `extern void ct_U16String_Drop_drop(void *self);`（`hello_str`、`hello_lit`，两者运行时段都无定义）与 `extern void ct_String_Drop_drop(...)`（`hello_lit` 无定义；`hello_str` 有）。这不是 SH-133 引入的回归（基线同名行就在），但 §1.3 只对 `ct_runtime.h` 成立；真正修法是把 keep-set 移入 `LModulePlan`（卡片原机制）。
2. **shim 根未实现**：§3.1 根 #3 要求 `*.shim.h` 中出现的运行时符号进 keep-set；
   实现未读 shim 文本（D-038 规则 1 也列了 shim 引用）。当前仓库所有 shim 都不命名
   内置运行时符号（实测 `grep` 0 命中），故无现网影响；将来若命名，链接期会显式失败，
   不会静默错删。建议另立卡，不在本批扩面。
3. **用户 vtable 按 `--emit-c` 裁剪与卡文冲突**：SH-133 §1.4 写“仅对内置层的表生效”，
   但 TEST-31 §1.5 的夹具是用户 trait，D-038 规则 1 也写“vtable 槽”；实现按
   D-038/TEST-31 裁剪了用户表。建议 EDITOR 修订 SH-133 §1.4 措辞（“`--emit-c` 两种形态
   都裁；`--lib`/默认 build 不裁用户表”），而不是回退实现。

**结论：SH-133 verified（机制偏差接受）。** 发布前必补：CHANGELOG「已知边界」写明
`--emit-c` 不是稳定 C ABI、声明面会缩小、用户 vtable 未派发槽可能为 `NULL`（§5 的要求）。

## 4 SH-135：默认 `ct build` 内置层裁剪
- 实现：`ModuleOps.br_trim_builtin`（[`Module.h.ct:5671`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5671)），
  `br_emit` 在单元发射与缓存 stamp 之后调用（[`Module.h.ct:5453`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5453)）；
  多单元不动点复用 SH-133 的 `ct_amalgam_trim_units`。
- 红证（基线 `69a11cc8e`，用基线 seed 构建）：`sh135-default-trim: FAIL (16 passed, 4 failed)`，
  失败项正是 8+2 个死定义、4 条死原型与“删 `println` 后内置 `.c` 不变”。
- 绿证：`sh135-default-trim: OK (20 checks)`。覆盖 A1 定义+原型、A2 运行、A3 原地重建
  双向（删/加 `println` 均与 clean 构建逐字节一致）、用户单元完整（未调用的 `pub` 仍在）、
  A5 `--lib` 全量、A7 两 outdir 逐字节。
- 缓存：内置单元每次强制 dirty（[`Module.h.ct:5331`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L5331)），
  keep-set 不进 `cache_key`；实测增量与 clean 一致，缓存复用未把旧死代码/缺函数带回。
- 体积：`hello_str` 默认构建 `String.c` 393→83、`Str.c` 290→32（与 DEV 证据一致）；
  未调用的 `pub` 用户函数完整保留。
- 编译期自证：用被裁后的编译器默认构建自身（`ct build -I selfhost/ct-ast .../main.ct`）成功，
  `ct2 -v` 输出 `ct-ast v1.2.6`；再用 `ct2 build --emit-c` 重发自身，与
  `bootstrap/ct-ast` 逐字节一致（95 `.c`）。
- A6 sanitizer：ASan/UBSan 版 ct 默认构建 `hello_str` 为 0 报告、产物运行 `Hello, Ct!`、退出 0；全量门禁见 §8。

**结论：SH-135 verified。** A1–A8 全部满足。

## 5 SH-136：`reach` / `seen` 动态增长
### 5.1 修复点
- `reach`：`calloc(self->nunits, ...)`（[`Module.h.ct:1391`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1391)），
  分配失败走 `self->fail`；两处 `lmod_spell_add` 失败与成功返回都 `free(reach)`。
- `seen`：`const char **` 指针表、初值 8、`realloc` 倍增；N_PP 行指向 interned 文本，
  shim 行由 `ct_scratch_fmt`（malloc + 池，指针稳定）生成，全文 `strcmp` 去重；
  分配失败与两处 `lmod_spell_add` 失败同时释放 `seen`/`reach`。
- 遍历语义未变：导入闭包、首次出现优先、io mask、输出行集合不动。

### 5.2 红证（基线 `a1f2d30ce`，基线 seed 的 ASan/UBSan 构建）
```console
$ bash test/ast/sh136_reach_overflow.sh ./.temp/rev/basea1f/ct-asan
FAIL sh136: A: the 70-unit build failed (exit 134)
     Module.h.ct:5529:9: runtime error: index 64 out of bounds for type 'int[64]'
FAIL sh136: A: only 0 user .c files were emitted (need >= 70)
FAIL sh136: A: u69.c is missing
FAIL sh136: B: the repeated long line appears 2 times, want 1
FAIL sh136: B: SH136_M69 is emitted 2 times, want 1
FAIL sh136: B: 71 SH136_M macro lines, want 70
FAIL sh136: B: the duplicate include appears 2 times, want 1
sh136-reach-overflow: FAIL (2 passed, 7 failed)   # exit 1
```
与卡片 §6 的 2/7 与 UBSan 行号 5529 逐字吻合；ASan 设 `print_stacktrace=0` 时
给出 `stack-buffer-overflow`（卡片 §2 的同一条）。

### 5.3 绿证
```console
$ bash test/ast/sh136_reach_overflow.sh ./.temp/rev/ct-asan
ok   A: 70-unit build: exit 0, no sanitizer report
ok   A: unit table grew past MAX_UNITS (71 user .c files, need >= 70)
ok   A: the last unit (u69) produced its .c
ok   B: map-prologue fixture: exit 0, no sanitizer report
...（B 段 5 条去重/长行/超 64 行断言）
sh136-reach-overflow: OK (9 checks)                # exit 0
```
- 95 单元自举：ASan/UBSan ct 执行 `build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct`
  exit 0、95 个 `.c`、日志 0 sanitizer 报告；重发结果与 `bootstrap/ct-ast` 逐字节一致。
- 用户产物不变：`a1f2d30ce`（修前）与 HEAD 的默认 build（`hello_str`）及 `--emit-c`
  `examples/08_map_binding` 逐文件相同（路径归一后）。
- seed：`check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)`；
  p88 pin `127487 -> 127515`，`bash test/ast/p88_metrics.sh` 9/9 通过。
- sanitizer 门禁：`check-sanitizers: OK (710 checks, no sanitizer report)`，显式含
  `ok SH-136: 70-unit build, reachability row in bounds`（[`L96`](../../selfhost/check-sanitizers.sh#L96)）。

**结论：SH-136 verified。** A1–A8 全部满足。

## 6 TEST-32：`--lib` 契约面全量守卫
- 脚本 `test/ast/lib_contract.sh` + `test/ast/lib_contract/{a,b,c}/lib/x.h.ct`；接为
  `check-all` 硬门禁 15（缺失 fail-closed，[`check-all.sh:162`](../../selfhost/check-all.sh#L162)）。
- 独立复现：`lib-contract: OK (27 checks)`；A1 七单元 `.c/.o/.h` 与归档、A2 七个 `G6`
  族计数、A3 `a`/`b` 符号集与 `.abi.h` 相同且私有体确实不同、A4 `Vec<String>` 类型边、
  A5 `.abi.h` 无布局 + `lang51_export_layout.sh` 绿、A6 两次构建一致。
- 负例（门禁非空转）：把 `G6` 的 `ct_String_` 基线改成 99 后重跑，
  `lib-contract: FAIL (26 passed, 1 failed)`，exit 1。
- 缺口：脚本锁单元集合、符号族与 `.abi.h`，不锁 vtable 内容；`--lib` vtable 全量只有本次手工验证（§3.3），无自动回归（见 §11）。

**结论：TEST-32 verified。** A1–A7 满足。

## 7 SH-134：拆分 `lib/core` 的 `String`/`Vec` 大单元
按卡片 §1 的执行条件实测：
| 条件 | 实测 | 判定 |
| --- | --- | --- |
| TEST-31 预算已达标 | 126/140、28/40、91/110、20/25、3/10 | 成立 |
| `ct_runtime.c` 无非导出的死定义 | 5 个定义（`ct_str_view`、`Drop_drop`、`as_str`、`println`、`release`）全部被保留项按名引用/保守 Drop；只剩静态 `ct_str_live`（只写不读）与用户段 extern 声明 | 基本成立（残余不可由拆分消除） |
| 拆分能带来按需收益 | 只调 `len()`：runtime 69 行，只含 `ct_String_len`/`release`/`Drop`；只调 `byte_slice()`：97 行，无打印单元 | **decl DCE 已达成，拆分无额外收益** |

`SH-134` 的 A1（runtime ≤ 120）、A2（只用 `len` 不出现打印/切片）在**不拆分**的当前树上已满足；拆分还要同步扩 9 槽表、加载循环、`bu[9]`/`bh[9]`、liveness 与 header 列表，风险与收益不对称。

**结论：SH-134 rejected（作为本批的体积杠杆，不执行拆分）。** 若将来预算目标低于
当前 69–97 行或明确以源码组织/编译期为目标，另立卡并以新的实测重新论证；不要复用
本卡的条件结论。状态落账由 REQ/USER 执行（REV 只写本报告）。

## 8 门禁（2026-12-04，HEAD `fb5bcdde9`）
| 门禁 | 末行 / 数字 | 结果 |
| --- | --- | --- |
| `check-all.sh` | `check-all: OK (10 hard gates green)` | 10/10 |
| `check-ast.sh` | `== summary: 1839 passed, 0 failed, 6 skipped ==` | 通过 |
| `check-warnings.sh` | `check-warnings: 710 ok, 0 failed` | 通过 |
| `check-semantics.sh` | `check-semantics: OK (24 assertions)` | 通过 |
| `check-goldens-ast.sh` | `check-goldens-ast: 25/25`；`check-emit-goldens: 4/4` | 通过 |
| `check-seed.sh` | `check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)` | 通过 |
| `test/pkg/run.sh` | `== summary: 165 passed, 0 failed ==` | 通过 |
| `test/security/run.sh` | `security probes: 10 PASS, 0 EXPECTED-FAIL` | 通过 |
| `check-emit-size.sh`（硬） | `check-emit-size: OK (37 checks)` | 通过 |
| `lib_contract.sh` | `lib-contract: OK (27 checks)` | 通过 |
| `check-sanitizers.sh` | `check-sanitizers: OK (710 checks, no sanitizer report)` | 通过（含 SH-136） |
| `check-codegen-quality.sh`（软） | `check-codegen-quality: OK (15 corpus, clang 21.0.0)` | 通过 |
| `tools/check.sh g0` / `g8` | `g0: OK (block 1.18.0, session-map present)`；`g8: OK (PN-2 version coherence; 9 legacy offsets)` | 通过（g0 块体比对因规范源不在场 skip） |

`check-all` 的 `emit-size` 与 `codegen-quality` 是软接线（`|| true`）；本次另以硬跑
`check-emit-size.sh` 取得 exit 0，并在红树上验证硬跑 exit 1（§2.4）。

## 9 版本
`CTC_VERSION "1.2.6"`（[`main.ct:57`](../../selfhost/ct-ast/main.ct#L57)）、`README.md:4`、
`docs/README.md:5`、`AGENTS.md:611` 四处一致；`ct -v` / `ct2 -v` 均为 `v1.2.6`。
未 bump、未 push、未打 tag。SH-136 是 `v1.2.6` tag 之后的 fix，按所有者指令保持
`1.2.6` 归入待 bump 的 1.3.0（CHANGELOG 的 fixes 列表尚未列 SH-136）；这是发布准备口径，不是本次复核的失败项。

## 10 未过项
| # | 级别 | 项 | 状态 |
| --- | --- | --- | --- |
| U1 | P2（发布前必补） | SH-133 §5 要求的 CHANGELOG「已知边界」未写：`--emit-c` 非稳定 C ABI、声明面缩小、用户 vtable 未派发槽可能为 `NULL` | 未过；补文档后转完成 |
| U2 | P3（范围项部分未达） | `--emit-c` 用户段仍声明 `ct_U16String_Drop_drop`（`hello_str`/`hello_lit`）与 `ct_String_Drop_drop`（`hello_lit`）而无定义；§1.3“声明与定义一起裁”只对 `ct_runtime.h` 成立（基线已有同名行，非本批回归） | 记账，建议另立卡（keep-set 进 `LModulePlan`） |
| U3 | P3（卡文冲突） | SH-133 §1.4“vtable 槽裁剪仅对内置层”与 TEST-31 §1.5、D-038 §2.5 及实现（`--emit-c` 裁用户表）冲突；实现按 D-038/TEST-31 | 待 EDITOR 修订卡文 |
| U4 | P3（证据链） | issue/提交引用的红证 sha `2b50418b9` / `94a9761b4` / `b6254dc1f` 不在 HEAD 祖先（分别在 `issue/sh133`、`issue/sh135`、`issue/reachfix` 侧支），实际树为 `93886c7bd` / `d4401dd4a` / `611f39858`（与本报告红证树逐文件相同）；实际父提交满足 T-7 的 SH-135/136，TEST-31 红与 SH-133 实现之间隔着 TEST-32 测试提交 | 记账；G5/G6 卫生项，不影响产品结论 |

## 11 未覆盖声明
1. **`--lib` vtable 整表**：TEST-32 只锁单元/符号/`.abi.h`，不锁 vtable 内容；本次只用
   临时 lib 夹具人工验证，未入库为回归。
2. **shim 根**：没有“shim 命名运行时符号时仍保留”的正例；当前仓库实测 0 命中，属潜在口子。
3. **“无声明-无定义”**：`--emit-c` 的声明面没有自动断言（U2 因此只能在复核中发现）。
4. **SH-135 默认 build 的 sanitizer**：`check-sanitizers.sh` 覆盖 SH-133 的 `--emit-c` 与
   SH-136，不跑默认 `ct build` 的裁剪路径；本次以一次 ASan 默认构建补证，非常态门禁。
5. **缓存矩阵**：只测 `hello_str` 删/加 `println` 的单点，未覆盖 builtin `.h` 的实例集变化、
   `--lib`/`--emit-c` 与默认 build 共用 outdir 等组合。
6. **SH-134 A2**：`len`-only / `slice`-only 的按需数据来自本次一次性夹具，未入 `test/ast`。
7. **间接槽引用**：vtable 槽“取地址但不调用”（若将来语言支持）不在夹具内；当前 Ct 的
   派发形态均为 `->slot(`，故风险是理论性的，但无负例。
8. **g0 块体逐字比对**：规范源不在场，`g0` 只校块头/落地字段，块体 equality 被 skip（`g0: warn`）。
9. **平台**：仅 Apple clang 21.0.0 / macOS arm64；GCC、Linux、Windows 未在本次复核重跑。

## 12 复核命令（可重跑）
```console
# 编译器（各基线 + HEAD）
sh selfhost/seed-ct.sh build .temp/rev/ct
git archive 2826ed3b9 | tar -x -C .temp/rev/base2826
SEED_CT_ROOT=$PWD/.temp/rev/base2826 sh selfhost/seed-ct.sh build .temp/rev/base2826/ct

# 卡片
bash selfhost/check-emit-size.sh .temp/rev/emit ./.temp/rev/ct
sh test/ast/lib_contract.sh ./.temp/rev/ct
bash test/ast/sh135_default_trim.sh ./.temp/rev/ct
CC=clang CFLAGS="-Wall -Wextra -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer" \
  sh selfhost/seed-ct.sh build .temp/rev/ct-asan
ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
  bash test/ast/sh136_reach_overflow.sh ./.temp/rev/ct-asan
bash selfhost/check-sanitizers.sh
bash selfhost/check-all.sh 2>&1 | tail -3
bash test/ast/p88_metrics.sh ./.temp/rev/ct
```
红证：分别归档 `2826ed3b9` / `69a11cc8e` / `a1f2d30ce`，用各自 seed 构建后跑同一夹具；§2.3、§4、§5.2 为原始输出摘录。
