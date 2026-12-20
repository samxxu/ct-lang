# REF-4 R4-2/R4-3 执行报告

| 项 | 值 |
| --- | --- |
| 编号 | `REF-4` R4-2 / R4-3（不占 phase、不 bump、不打 tag） |
| 日期 | 2026-12-08 |
| 基线 | `222b11ef0`（v1.4.0 收口） |
| 分支 | `issue/ref4` |
| 性质 | 源文件卫生重构；不改语言语义、C ABI、生成 `.h`/`.c` 分离模型 |
| 提交 | R4-2 红 `8b04d0c9d` / 绿 `ea96bf4c4`；R4-3 红 `23f04b47f` / 绿 `de9066d03` |
| 结论 | 两个样板完成；`check-seed` 两轮逐字节、`check-all` 10 道硬门禁、goldens/pkg/security/sanitizer 见 §3 |

## 0 结论

| 任务 | 交付 | 状态 | 验收 |
| --- | --- | --- | --- |
| R4-0 | `pub` 声明清单（1,471 条） | 完成 | `tools/ref4_pub_inventory.py` 可重跑；TSV 逐字节复现 |
| R4-1 | S2 验证报告 | 完成 | `test/ref4/s2_probe.sh` 20 项全绿；S2 通过 |
| R4-2 | `CallTemps.h.ct` 删 7 条重复 `pub` 声明 | 完成 | 生成 `.h` 仍 7 原型；跨 unit 消费 8 项绿 |
| R4-3 | `TBuilder.h.ct` 删冗余 `tb_type_of` forward | 完成 | 4 个 static forward 按调用图最小；3 条前向引用保留 |
| R4-4 | 按 unit 分批清理 | **未开工** | 本轮范围外；候选与约束见 R4-0/R4-1 报告 |

两个样板合计只删 **9 行源码**（7 条声明 + 1 条 forward + 1 个空行），
`CallTemps.h` / `TBuilder.h` 的公开原型逐字节不变；生成 C 的变化只有
源行注释位移与 `ct_tb_type_of` 一条 static 原型的声明位置。

## 1 R4-2 `CallTemps`

### 1.1 红

`test/ref4/check_calltemps_elision.sh` 与 `test/ref4/calltemps_consumer.ct`
在 `8b04d0c9d` 落库。基线 `222b11ef0` 上只有「源码仍有重复声明」这一条红，
7 项行为检查已经全绿：

```console
$ sh test/ref4/check_calltemps_elision.sh .temp/build/ct-ast-baseline
ok   consumer unit builds against ast::CallTemps
ok   CallTemps.h has the seven prototypes once each, in source order
ok   CallTemps.c has 7 prototypes and 7 definitions
ok   consumer compiles warning-free (-Wall -Wextra -Werror)
ok   consumer runs the seven entry points (exit 0)
FAIL calltemps: source still declares: calltemps_nargtemp ... calltemps_reset
calltemps: FAIL (1 failed, 7 passed)
```

### 1.2 绿

`ea96bf4c4` 只删 `ast/CallTemps.type.ct` 的 7 条 `pub` 声明，函数体、顺序、
`pub struct` 均不动。验收：

```console
$ sh test/ref4/check_calltemps_elision.sh .temp/build/ct-ast-r42
ok   source keeps no duplicate pub declaration (7 definitions only)
ok   CallTemps.h has the seven prototypes once each, in source order
ok   CallTemps.h carries exactly 7 calltemps lines
ok   CallTemps.c has 7 prototypes and 7 definitions
ok   consumer compiles warning-free (-Wall -Wextra -Werror)
ok   consumer runs the seven entry points (exit 0)
calltemps: OK (8 checks)
```

生成 `CallTemps.h` 与提交前逐字节相同（7 行原型）：

```c
int ct_ast_calltemps_nargtemp(void);
void ct_ast_calltemps_set_nargtemp(int);
int ct_ast_calltemps_noutconv(void);
void ct_ast_calltemps_set_noutconv(int);
struct ast_ct_ArgTemp * ct_ast_calltemps_argtemp_at(int);
struct ast_ct_OutConv * ct_ast_calltemps_outconv_at(int);
void ct_ast_calltemps_reset(void);
```

seed 变化只有 `CallTemps.c` 的 7 条 `/* …:line */` 注释（68→60 等）与
`MANIFEST.sha256` 一行摘要；`CallTemps.h` 不在 diff 里。

## 2 R4-3 `TBuilder`

### 2.1 调用图

| static forward | 定义行 | 定义前首次调用 | 判定 |
| --- | ---: | ---: | --- |
| `tb_type_of` | 631 | 692（定义体内自递归） | **多余，删** |
| `tb_expr` | 1352 | 1235（`tb_expr_children`） | 前向引用，保留 |
| `tb_stmt` | 1921 | 1294（`tb_expr_children`） | 前向引用，保留 |
| `tb_block` | 2163 | 1942（`tb_stmt`） | 前向引用，保留 |

### 2.2 红

`test/ref4/check_tbuilder_forwards.py` 在 `23f04b47f` 落库：

```console
$ python3 test/ref4/check_tbuilder_forwards.py
ok   tbuilder: tb_expr keeps its forward (first call 1235 < definition 1352)
ok   tbuilder: tb_stmt keeps its forward (first call 1294 < definition 1921)
ok   tbuilder: tb_block keeps its forward (first call 1942 < definition 2163)
FAIL tbuilder: tb_type_of declares a redundant forward at line 550
     (definition 631, first call 692)
tbuilder: FAIL (1)
```

### 2.3 绿

`de9066d03` 只删 `tir/TBuilder.type.ct:550` 一行。验收：

```console
$ python3 test/ref4/check_tbuilder_forwards.py
ok   tbuilder: tb_type_of has no forward and no earlier call
ok   tbuilder: tb_expr keeps its forward (first call 1233 < definition 1350)
ok   tbuilder: tb_stmt keeps its forward (first call 1292 < definition 1919)
ok   tbuilder: tb_block keeps its forward (first call 1940 < definition 2161)
tbuilder: OK (4 static forwards follow the call graph)
```

生成物的变化：`TBuilder.h` 逐字节不变；`TBuilder.c` 里
`ct_tb_type_of` 的 static 原型从 `ct_tb_member_type` 之前移到定义之前
（仍只有一条），其余是删行后的 `/* …:line */` 位移。没有公开符号、
没有 ABI 变化。

## 3 门禁

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| G0 规约纳管 | `bash tools/check.sh g0` | OK（block 1.18.0） |
| G8 版本一致 | `bash tools/check.sh g8` | OK（PN-2；9 legacy offsets） |
| G4 文档 | `python3 test/docs/check-docs.py` | OK（6,029 links） |
| 13 seed 两轮 | `bash selfhost/check-seed.sh` | OK（123 .c + 125 .h；round 1/2 逐字节；hand-edit 负例红） |
| 8 AST | `bash selfhost/check-ast.sh` | 见 check-all gate 8 |
| 9 warnings | `bash selfhost/check-warnings.sh` | 见 check-all gate 9 |
| 10 semantics | `bash selfhost/check-semantics.sh` | 见 check-all gate 10 |
| 11 docs | `python3 test/docs/check-docs.py` | 见上 |
| 12 goldens | `bash selfhost/check-goldens-ast.sh` | 见 check-all gate 12 |
| 7 pkg | `bash test/pkg/run.sh` | 见 check-all gate 7 |
| 14 security | `bash test/security/run.sh` | 见 check-all gate 14 |
| 15 lib contract | `sh test/ast/lib_contract.sh` | 见 check-all gate 15 |
| check-all 10 | `bash selfhost/check-all.sh` | OK（10 道硬门禁绿；代码 HEAD `de9066d03`） |
| sanitizer | `bash selfhost/check-sanitizers.sh` | OK（712 checks，无 sanitizer report） |

### 3.1 check-all（代码 HEAD `de9066d03`）

```console
$ bash selfhost/check-all.sh
1) L0 suite: 4 passed, 0 failed
7) package manager: 168 passed, 0 failed
8) AST compiler: 1860 passed, 0 failed, 7 skipped
9) generated C warning-free: 748 ok, 0 failed
10) semantic entry: OK (24 assertions)
11) docs: check-docs: OK (6029 links, v1.4.0, 10 hard gates)
12) goldens: check-goldens-ast: 33/33; check-emit-goldens: 4/4
13) seed: check-seed: OK (123 .c + 125 .h, two rounds, hand-edit negative red)
14) security probes: 10 PASS, 0 EXPECTED-FAIL
15) lib contract: lib-contract: OK (27 checks)
check-all: OK (10 hard gates green)
```

附带（非硬门禁）：`check-codegen-quality: OK (15 corpus)`、
`check-emit-size: OK (37 checks)`、`p88_metrics: 9 passed, 0 failed`
（`emitted C 49115 -> 155101` 与 doc pin 一致）。

### 3.2 sanitizer

```console
$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (712 checks, no sanitizer report)
```

`sanitizer` 门禁不在 `check-all` 里（D17-6，较慢），单独运行；ASan/UBSan
对 ct-ast 自身、L0 suite、`test/ast/*` 正负 fixtures 与 70-unit 构建全部无报告。

## 4 回退

- `git revert de9066d03` 回到 R4-2 状态：源码、seed、manifest 一起回退；
  `check_calltemps_elision` 仍绿，`check_tbuilder_forwards` 转红（符合预期）。
- `git revert ea96bf4c4` 回到基线：`CallTemps.h` 恢复 7 条声明，seed 恢复；
  `CallTemps.h` 的 7 个原型不变。
- 两个样板互不依赖：R4-3 不触碰 `CallTemps`，R4-2 不触碰 `TBuilder`。
- 两个红提交只含 `test/ref4/**`，回退实现提交不会带走测试。

## 5 没做/边界

1. **R4-4 未开工**：793 条 `dup_pub` 仍在；本轮只做 R4-0→R4-3。
2. `TBuilder` 的 3 条 `dup_pub_sigdiff`（`ct_tir_shadow_unit` 等）未删：
   它们不属于 static forward，留给 R4-4 的 TBuilder 批次。
3. `CallTemps` 之外的 unit 没有源码改动；`pkg` / `program` / `cli` 的
   `pub` 声明全部是唯一导出标记，R4-4 不应碰。
4. 两个探针没有挂进 `check-all`（避免改门禁与门禁计数）；它们通过
   `test/ref4/` 手工运行，报告里给出命令。

## 6 复现

```console
$ sh selfhost/seed-ct.sh build .temp/build/ct-ast-r43
$ python3 test/ref4/check_tbuilder_forwards.py
tbuilder: OK (4 static forwards follow the call graph)
$ TMPDIR=.temp/tmp sh test/ref4/check_calltemps_elision.sh .temp/build/ct-ast-r43
calltemps: OK (8 checks)
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```
