# TEST-32 · 契约面全量守卫（`--lib` 不得按调用图/消费者裁剪）

| 项 | 值 |
| --- | --- |
| 模块 | testing（`--lib` / ABI 契约面） |
| 定性 | 门禁/契约不变量，不是语言特性 |
| 严重度 | **High（P1；D-038 的双面规则需要硬守卫）** |
| 锚点 | `7cfdb2a3a`（v1.2.6）；`br_lib` 不调用 `setup_builtin_live`（`Module.h.ct` 5319 只在 `br_emit`） |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批；可先于 SH-133 转绿，锁住现状） |
| 负责人 | TEST（脚本/夹具）；VERIFY（符号快照）；REV（契约面签收） |
| 依据 | 2026-12-04 实测：只用 `String` 的 lib 仍归档 Vec/Option/Result/Str/String/U16Str/U16String 七单元，`nm` 有 `ct_String_*` 28、`ct_Str_*` 20、`ct_U16String_*` 38；`--lib` 当前已是全量，但无门禁锁住 |
| 关联 | [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)、[SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md)、[SH-135](../selfhost/sh135-default-build-dead-code-elimination.md)、[REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md) |

## 1 范围

1. 新增 `test/ast/lib_contract.sh` 与夹具目录 `test/ast/lib_contract/`。
2. 夹具形状（与 `lang51_export_layout.sh` 的 `--lib` 用法一致）：
   - `a/lib/x.h.ct`：`namespace lib;` + `pub int answer(void)`，函数体只用 `String.println()` / `release()`；
   - `b/lib/x.h.ct`：导出的 `answer` 签名相同，但私有实现刻意不同（只做 `Str` 操作、不构造 `String`），用于证明**契约面与内部调用图无关**；
   - `c/lib/x.h.ct`：导出的结构体/返回类型提到 `Vec<String>`，用于证明类型引用把层单元带入契约面。
   - 每个夹具以 `ct build --lib -I . lib/x.h.ct --outdir abiout` 构建。
3. 断言：
   - outdir 中 7 个已加载层单元（Vec/Option/Result/Str/String/U16Str/U16String）的 `.c`/`.o` 全在，且全部进归档；
   - `nm -g --defined-only`（去平台前缀 `_`）含各层符号族；逐族计数与 `test/codegen-baseline.tsv` 的 `G6` 行一致；
   - `a` 与 `b` 的 `nm` 符号集合完全相同，`.abi.h` 逐字节相同；
   - `c` 的归档含 `Vec`/`String`/`Str` 符号（类型引用不因「内部没调用」而丢层）；
   - `.abi.h` 仍遵循 LANG-51：只前向声明 tag，不带布局；`nm` 与 p39 r5 白名单一致。
4. 反向断言（防误裁）：`--lib` 构建不得读取任何 consumer 输入；脚本不提供 consumer 文件，只在库自身目录构建，重复两次产物一致。

## 2 现状证据（2026-12-04）

```console
$ ct build --lib -I . lib/l.h.ct --outdir abiout
$ ls abiout
Option.c Option.h Option.o Result.c Result.h Result.o Str.c Str.h Str.o
String.c String.h String.o U16Str.c U16Str.h U16Str.o U16String.c U16String.h U16String.o
Vec.c Vec.h Vec.o l.abi.h l.c l.h l.o libl.a
$ nm -g --defined-only abiout/libl.a | grep -c ct_String_        # 28
$ nm -g --defined-only abiout/libl.a | grep -c ct_Str_           # 20
$ nm -g --defined-only abiout/libl.a | grep -c ct_U16String_     # 38
```

（macOS 的 `nm` 前缀 `_` 在脚本里归一化；计数以实际基线文件为准。）

## 3 处置

1. 脚本先对当前 v1.2.6 跑绿，生成 `G6` 基线行；这一步证明「现状已是全量」。
2. 把 `lib_contract.sh` 接入 `selfhost/check-all.sh` 的 `run_gate`，与 `test/security/run.sh` 同级；缺失套件 fail-closed。
3. 之后 SH-133 / SH-135 的每次提交都必须保持本门禁绿；任何 `--lib` 符号面变化都必须单独提交并由 REV 签收，不得夹带在自用面裁剪里。
4. 若契约面确实需要减小，只能走链接期（consumer 侧），不在归档里裁；本门禁不提供「按消费者裁剪」的开关。

## 4 验收判据

| # | 判据 | 命令 / 阈值 |
| --- | --- | --- |
| A1 | 7 个已加载层单元的 `.c`/`.o` 全在 outdir，且 `ar t` 列出全部目标文件 | `ls`/`ar t` 断言 |
| A2 | 各层符号族计数与 `G6` 基线一致；无缺族 | `nm -g --defined-only` + 基线 `diff` 为空 |
| A3 | `a` 与 `b` 的内部实现不同，但 `nm` 集合与 `.abi.h` 完全相同 | `comm`/`diff` 为空 |
| A4 | 类型引用（`Vec<String>`）把对应层带入契约面 | `c` 的 `nm` 含 `ct_Vec*`/`ct_String_*`/`ct_Str_*` |
| A5 | `.abi.h` 无布局、tag 完整；p39 r5 白名单通过 | `grep -q '{'` 为假；`sh test/ast/lang51_export_layout.sh` 全绿 |
| A6 | 重复构建两次产物一致；不读取 consumer 输入 | `cmp` 为空；脚本无 consumer 文件 |
| A7 | 接入 `check-all.sh`，缺失套件 fail-closed | `grep -n lib_contract selfhost/check-all.sh`；删套件注入测试非 0 |

## 5 风险与依赖

- 契约面全量会让归档变大，这是有意的权衡；脚本只锁「符号面/单元集合」，不设体积上限。
- `nm` 计数受平台（macOS `_` 前缀、`llvm-nm` 输出列）影响：脚本必须先归一化，再与基线比；基线按平台存两份或在脚本内归一化到无前缀。
- 与 SH-133/SH-135 的顺序：本卡可先绿，锁住 `--lib` 现状；之后自用面裁剪不得触碰本卡的断言。
- 依赖 `lang51_export_layout.sh` 的 ABI 口径；若 LANG-51 后续调整，本卡随之更新。

## 6 范围外

- 不评估归档体积是否合理（契约面全量是决策，不是缺陷）。
- 不为 `--lib` 提供 consumer 侧裁剪开关；链接期裁剪由 consumer 自己加 `-ffunction-sections` / `--gc-sections`。
- 不覆盖普通 `ct build` 或 `--emit-c` 的体积（分别由 SH-135 / TEST-31 覆盖）。

## 7 DEV 处置（TEST-32，v1.2.6 现状锁定）

实现与证据：

- `test/ast/lib_contract.sh` + `test/ast/lib_contract/{a,b,c}/lib/x.h.ct`；
- `test/codegen-baseline.tsv` 新增 7 条 `G6` 行（`ct_Vec_` 11、`ct_Option_` 0、
  `ct_Result_` 0、`ct_Str_` 20、`ct_String_` 28、`ct_U16Str_` 8、
  `ct_U16String_` 38；`baseline: 2826ed3b9`）；
- `selfhost/check-all.sh` 新增硬门禁 15（缺失套件 fail-closed），
  文档门禁条数同步 9 → 10。

绿证（`baseline: 2826ed3b9`，本卡先绿锁现状）：

```console
$ sh test/ast/lib_contract.sh ./.temp/ct-dev
ok   build a
ok   build b
ok   build c
ok   layer unit Vec: .c/.o/header present
... (7 units)
ok   archive lists the 7 layer objects + the library object
ok   symbol family ct_Vec_ = 11 (baseline)
... (7 families)
ok   a and b have the same archive symbol set
ok   a and b have the same .abi.h
ok   a and b really have different private call graphs
ok   c archive carries ct_Vec_ (22)
ok   c archive carries ct_String_ (28)
ok   c archive carries ct_Str_ (20)
ok   .abi.h carries no layout body
ok   lang51 export-layout gate green
ok   two builds have the same symbol set and .abi.h

lib-contract: OK (27 checks)   # exit 0
```

负例（门禁可失败，非空转）：

```console
$ sed 's/...28.../...99.../' test/codegen-baseline.tsv > /tmp/bad.tsv
$ LIB_CONTRACT_BASELINE=/tmp/bad.tsv sh test/ast/lib_contract.sh ./.temp/ct-dev
FAIL lib-contract: symbol family ct_String_ = 28 (baseline 99)
lib-contract: FAIL (26 passed, 1 failed)   # exit 1
```

## 8 REV 复核与收口（2026-12-04，DCE 批次）

独立复核报告：[2026-12-04 DCE 批次复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) §6。
结论：**verified**，A1–A7 全部满足。

- 独立复跑 `lib-contract: OK (27 checks)`：7 个已加载层单元的 `.c/.o/.h` 与归档、
  7 个 `G6` 族计数、`a` / `b` 符号集与 `.abi.h` 相同且私有调用图确实不同、
  `Vec<String>` 类型边、`.abi.h` 无布局 + `lang51_export_layout.sh` 绿、两次构建一致。
- 负例（门禁非空转）：把 `G6` 的 `ct_String_` 基线改成 99 后
  `lib-contract: FAIL (26 passed, 1 failed)`，exit 1。
- 接线：`check-all.sh` 硬门禁 15，缺失套件 fail-closed。
- 已登记缺口（不阻断本卡）：脚本锁单元集合、符号族与 `.abi.h`，**不锁 vtable 内容**；
  `--lib` vtable 整表全量只有 SH-133 复核时的一次手工验证（临时 lib 夹具 `.greet` /
  `.bye` 两槽都在），未入库为自动回归。该缺口与 SH-133 的 U2 同属「keep-set 进
  `LModulePlan`」后续项，不在本批扩面。

版本仍 `1.2.6`；未 push、未 tag；`1.3.0` 仅「仓库内已准备」，发布动作由所有者手工执行。
