# SH-167 · `.m.ct` 宏 ABI 错位与 `ABI_HASH` 只哈希名字

| 项 | 值 |
| --- | --- |
| 模块 | build / ABI |
| 严重度 | **High** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | 01-21～22（master-schedule §5.2） |
| 来源 | [边界审计](../../docs/reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) B-4 |

## 现象

`.m.ct`/`.shim.h`：

```c
#define float double
```

导致：

- `.abi.h` 声明 `float ct_lib_scale(float)`；
- `.o` 实际编译成 `double ct_lib_scale(double)`；
- consumer 调用约定错位；
- 无警告。

`ABI_HASH` 只哈希函数名：

```c
int api(int);
double api(const char*, long, double);
```

hash 相同，无法检测签名破坏。

## 修复

- `.m.ct`/`.shim.h` 禁止重定义 C 关键字/导出符号；
- `--lib` 编译一个 `#include ".abi.h"` 的验证 TU；
- `ABI_HASH` 纳入返回类型/参数类型/arity/qualifier；
- `nm` 与 `.abi.h` 交叉校验。

## 验收

- `#define float double` 负例被拒绝；
- 同名不同签名 → `ABI_HASH` 不同；
- consumer 正例；
- 不改变合法映射。

## 补充（2026-12-11）

- `{a, bc}` 与 `{ab, c}` 产生相同 `ABI_HASH`；
- 同名不同签名（`int calc(int,int)` vs `double calc(const char*)`）hash 相同；
- 需按 entry 分隔哈希 return/name/params。

## 处置（DEV，2026-12-21）

- `EmitHeader.write_abi_header` 的 FNV-1a 摘要改为按条目折叠：名字 → 返回类型 → 每个参数类型，字段间插入 `0x1f`/`0x1c` 分隔符，跨条目不串味（`{a,bc}` 与 `{ab,c}` 在类型序列上本就同签名，参数名不是 C ABI 的一部分，故不参与）。
- 关键字重定义项实测已由既有 `.shim.h` 校验拒绝（`#define double float` 构建非零退出）。
- 红证：`test/ast/sh167_abi_hash_sig.sh`（`baseline: fdc5a31ea`；同名不同签名与参数类型变化两项 hash 相同）。
- 绿灯：夹具 4/4；`check-seed` 两轮逐字节；`g1`；p39 `lib.expected.abi.h` 重签（`0x9a138d92`）；p88 `emitted_after` 重 pin 193407；`check-all` 16 硬门禁通过。

## 处置补记（DEV，2026-12-25）——checker 打回后补 A1

Checker（`checker-sh167`，D-60②）对 `ec77a99e6..afcb2ff86` 的复核：**红**。
唯一硬性未满足 = 验收第一条「`#define float double` 负例被拒绝」：

- 事实：shim 头从不被编译器读取，`--lib` 构建 rc=0；`.abi.h` 声明
  `float ct_x_x_scale(float)`，而 `out/x.c`（含 shim 的 `#define float double`）
  预处理后是 `double ct_x_x_scale(double)`。原处置「既有 `.shim.h` 校验拒绝」
  不成立。
- 原夹具只跑反向写法 `#define double float` 且只断言非零退出；它失败的真实
  原因是系统头里的 `long double` 被换成 `long float`（偶然红），不是关键字
  校验。红证 `test/ast/sh167_abi_hash_sig.sh`（`baseline: d8f476538`，红提交
  `c7dcfbf68`）→ 4 passed, 2 failed。
- 修复：`CstdScanNs::shim_keyword_macro(FILE *)`
  （`build/ModuleBoundary.type.ct`）逐行读 shim 的 `#define` 名字（跳过注释与
  字面量）并匹配 C 关键字完整集合；`lu_register`（`build/Module.h.ct`）在
  发现 shim 时调用，报 `the shim header '…' redefines a C keyword as a macro`。
  行缓冲用 `Vec<char>`，未新增 `char *` 拼写或固定 `char` 缓冲。
- 绿证：夹具 **6 passed, 0 failed**（两个方向都要求诊断含
  `redefines a C keyword`，合法 shim 正例仍通过）；另测 `#define int long` /
  `#define switch 1` / `#define _Atomic(T) T` 均拒绝、`#define CT_X 1` 通过。
  夹具已接入 `check-ast` gate 8（此前未接任何门禁，checker 也指出这点）。
- 指标随批：`tools/gates/lang73-census.tsv`（行数）、
  `docs/history/p88_metrics.md`（emitted_after 194653 → 194825）；bootstrap seed
  重签（274797 行，`check-seed: OK` 两轮逐字节）；charstr/libc/dogfood/type-cap/
  p88 全绿。
- 残余：卡片「修复」段的导出符号重定义与 `--lib` 验证 TU / `nm` 交叉校验
  仍未做；验收四条不含这些项。

## 复核（2026-12-25）

- 首轮 Checker（`checker-sh167`，D-60②）：**红**——A1 未满足（`#define float
  double` 构建成功；原夹具靠反向宏的偶然失败通过）。
- 补 red→green 后第 2 轮 Checker（`checker-sh167-2`）：**绿**——A1～A4 与补充
  三项逐项满足；独立从 seed 构建 ct-ast，`sh167: 6 passed, 0 failed`；
  `#define float double` / `double float` / `int long` / `switch 1` /
  `_Atomic(T) T` 均真实拒绝并含 `redefines a C keyword`，合法 `#define CT_X 1`
  通过；`{a,bc}` vs `{ab,c}` 不再碰撞；p39 consumer 与 p65 合法映射正例通过；
  夹具已接 gate 8；`check-seed` 两轮逐字节、charstr/libc/dogfood/type-cap/p88/
  g1 与 `check-all: OK (18 hard gates green)` 全绿。D-61 不适用。
- 证据（worktree 同 HEAD `1d51921eb`）：`.temp/wt-sh167/.temp/checkall.out`、
  `.temp/wt-sh167/.temp/sh167-red.out`、`test/ast/sh167_abi_hash_sig.sh`、
  `selfhost/check-ast.sh` gate 8 接线、`bootstrap/MANIFEST.sha256`。

## 最终复核（checker-sh167-2 / REV，2026-12-27）—— 通过，verified

final HEAD `352a4e39b` 独立复验：A1～A4 与补充三项仍成立，无硬缺口。

- seed 重建 ct-ast（manifest 258 文件）零警告；`sh167_abi_hash_sig.sh`
  **6 passed, 0 failed**；`#define float double` / `double float` /
  `int long` / `switch 1` / `_Atomic(T) T` 均 rc=1 且诊断含
  `redefines a C keyword`，合法 `#define CT_X 1` 通过；`.m.ct` 同类宏被
  既有 strict 规则拒绝。
- 同名不同签名：`calc(int,int)`/`calc(const char*)` = `0x5cb0fb9c` /
  `0x7f1c5fd1`；`pair(int,int)`/`pair(int,long)` = `0x5af2d9c3` /
  `0xd105b67a`；p39 r6 consumer 与 p65 合法映射正例 OK。
- 夹具仍在 gate 8（`selfhost/check-ast.sh:10342-10350`）；`check-seed`
  两轮逐字节 OK；charstr/libc/dogfood/type-cap/p88/g1 全绿；
  `bootstrap/MANIFEST.sha256` 与 seed 一致。D-61 不适用。

## 队列收口复核（DEV，2027-01-02）

dev-loop 派发时本卡已 verified；在 HEAD `17905df95` 从冻结 seed 重建 ct-ast，
`test/ast/sh167_abi_hash_sig.sh` 实跑 **6 passed, 0 failed**（同名异签 `0x5cb0fb9c`
vs `0x7f1c5fd1`、参数类型 `0x5af2d9c3` vs `0xd105b67a`、`#define float double` /
`double float` 均含 `redefines a C keyword` 拒绝、合法 shim 通过）；`ws-scope`（multi）
与 `ratchets` 全绿。无新增实现改动，队列行 done 置 1。
