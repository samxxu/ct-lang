# SH-136 · `ct_spell_plan_add_mappro` 的 `reach[64]` 对 >64 单元构建越界写

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（`frontend/module/Module.h.ct` 的 `ct_spell_plan_add_mappro`） |
| 定性 | **内存安全**：栈数组越界写（CWE-121，UB）；不改语言语义、ABI 与正常输入下的产物内容 |
| 严重度 | **P1**（SH-135 实现提交已把它登记为既有缺陷并注「另报」；自举 95 单元必现） |
| 锚点 | `a1f2d30ce`（v1.2.6）；[`Module.h.ct:1385`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1381-L1389) `int reach[MAX_UNITS]`，[`MAX_UNITS = 64`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L125)，单元表已按需倍增（[`ensure_unit_capacity`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L2810-L2835)） |
| 状态 | **verified** |
| 窗口 | v1.2.6 fix（版本位不动，仍 1.2.6；seed 重新生成） |
| 负责人 | DEV（模块层修复 + seed）；REV（越界/释放路径复核）；VERIFY（sanitizer 红绿） |
| 依据 | [SH-135](sh135-default-build-dead-code-elimination.md) §9：默认自举构建在 ASan/UBSan 下暴露 `ct_spell_plan_add_mappro` 的 `int reach[MAX_UNITS]` 栈溢出；本卡单独立案修复 |
| 关联 | [SH-135](sh135-default-build-dead-code-elimination.md)、[SH-126](sh126-selfhost-large-unit-split-backlog.md)（S1a-0 C1 单元表倍增）、[D-033](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-033.md)（Q-7 map prologue） |

## 1 现象与根因

[S1a-0 C1](sh126-selfhost-large-unit-split-backlog.md) 把 `Module.units` 从
`MAX_UNITS`（64）改成按需倍增到 `CAP_LIMIT`（65536），`build_main` 的
`inputs` / `dirty` / `cstate` / `corder` 也随之改为堆块。但 Q-7 S4 新增的
`ct_spell_plan_add_mappro` 仍按旧的 64 单元上限声明可达性行：

```c
static int ct_spell_plan_add_mappro(struct Module *self, int unit)
{
    char seen[64][256];
    char line[256];
    int reach[MAX_UNITS];       /* MAX_UNITS == 64，而 self->nunits 可以是 95 */
    ...
    for (i = 0; i < self->nunits; i++) reach[i] = 0;   /* 第 65 个单元起越界写 */
```

`reach` 只用于本函数内的导入闭包（`self->units[d].depu[]`），与单元表同长，
却没有跟 `ensure_unit_capacity` 一起增长。自举的 `selfhost/ct-ast` 是 95 个
单元，函数在每个单元的计划阶段都会被调用，因此**每次自举构建都发生 31 次
int（124 字节）的栈越界写**；普通构建不报错只是因为越界落在相邻栈槽上，
属于未定义行为，不能依赖。

ASan 的栈帧对象布局（`bootstrap/ct-ast/Module.c` 中的种子编译器）：

```text
This frame has 3 object(s):
    [32, 16416) 'seen'
    [16672, 16928) 'line'
    [16992, 17248) 'reach' <== Memory access at offset 17248 overflows this variable
```

## 2 最小复现

基线 `a1f2d30ce`。以冻结 seed 构建一个 ASan/UBSan 版 ct-ast（不读工作树
当前产物），再跑一个 70 单元的 `--emit-c` 构建：

```console
$ CC=clang CFLAGS="-Wall -Wextra -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer" \
      sh selfhost/seed-ct.sh build /tmp/sh136/ct-asan
$ ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
      /tmp/sh136/ct-asan build --emit-c <夹具>/fix/main.ct -o /tmp/sh136/out
selfhost/ct-ast/frontend/module/Module.h.ct:5529:9: runtime error: index 64 out of bounds for type 'int[64]'
    #0 ... in ct_spell_plan_add_mappro
    #1 ... in ct_shell_plan_add_program
    #2 ... in ...br_emit
SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior selfhost/ct-ast/frontend/module/Module.h.ct:5529:9
# exit 134
```

（种子 C 的 `#line 1` 把生成 C 的行号映射回源文件；`5529` 对应本树
`Module.h.ct:1389` 的 `reach[i] = 0`。同一构建把 UBSan 设为非中止时，ASan
直接给出 `stack-buffer-overflow`：）

```console
$ ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=0 \
      /tmp/sh136/ct-asan build --emit-c <夹具>/fix/main.ct -o /tmp/sh136/out
==ERROR: AddressSanitizer: stack-buffer-overflow on address ...
WRITE of size 4 at ... thread T0
    #0 ... in ct_spell_plan_add_mappro
    #1 ... in ct_shell_plan_add_program
    [16992, 17248) 'reach' <== Memory access at offset 17248 overflows this variable
SUMMARY: AddressSanitizer: stack-buffer-overflow in ct_spell_plan_add_mappro
# exit 134
```

自举构建（95 单元）用同一编译器也复现；SH-135 实现提交的验证段已记录该
现象，本卡把它变成独立红证与回归夹具。

## 3 影响

1. **自举必现**：`ct build -I selfhost/ct-ast selfhost/ct-ast/main.ct` 加载
   95 个单元，`reach[64..94]` 越界写 124 字节；这是发行版编译器自身的构建
   路径，不是边缘输入。
2. **所有 >64 单元的用户构建**：S1a-0 C1 明确支持超过 64 个单元；从第 65 个
   单元起越界写，越界长度随单元数线性增长（4 × (`nunits` - 64) 字节）。
   普通构建通常不崩，但已破坏栈上相邻对象，属 UB；关闭/打开优化、换编译器
   或栈布局变化都可能变成错误结果或崩溃。
3. **门禁盲区**：`check-sanitizers.sh` 此前只跑小型夹具与 L0，不跑 build 模式
   的自举/多单元构建，因此该越界在门禁上一直是绿的；本卡补夹具。
4. **不涉及不可信输入**：单元数由源码 import 图决定，不是攻击面；定性为
   P1 内存安全/构建可靠性，而不是远程可利用漏洞。

## 4 处置

1. `reach` 改为按 `self->nunits` 的堆块：
   `int *reach = (int *)calloc((size_t)self->nunits, sizeof(*reach));`；
   分配失败走 `self->fail("out of memory")`，不静默退化成 64 容量。
2. 遍历语义完全不变（导入闭包、顺序、去重、io mask 都不动）；不截断。
3. 所有错误返回（两处 `lmod_spell_add < 0`）与成功返回都 `free(reach)`。
4. `seen[64][256]` **评估结论：同类，一并修**。它没有越界（写入有
   `nseen < 64` 守卫），但有两处静默截断：①第 65 条不同行起不再记忆，
   之后同一条行会重复发射；②`snprintf(seen[nseen], 256, ...)` 只记前
   255 字节，长行重复时认不出。实测（2 单元夹具）重复的 70 号宏、重复的
   `<stdint.h>` 和重复的超长 `#define` 都出现两次。改为
   `const char **seen` 指针表：N_PP 行直接指向 interned 文本，shim 行用
   `ct_scratch_fmt` 生成；容量从 8 起倍增，所有行都按全文比较。去重结果
   与顺序不变，仅去掉“64 行 / 255 字节”这两个与语言无关的上限。
5. 不改语言/类型检查/发射选择；不改 `bootstrap` 内容手写，修复后由
   `selfhost/gen-seed.sh` 用本树新编译器重新生成 `bootstrap/ct-ast` 与
   `MANIFEST.sha256`。

## 5 验收判据

| # | 判据 | 命令 / 阈值 |
| --- | --- | --- |
| A1 | >64 单元构建在 sanitizer 下 exit 0、无任何 sanitizer 报告 | `bash test/ast/sh136_reach_overflow.sh <asan-ct>` 的 A 段 = 0 |
| A2 | 夹具确实加载 >64 单元（不是把闭包截断成 64 来“变绿”） | 同一脚本：`*.c`（不含 `ct_runtime.c`）数量 ≥ 70，且 `u69.c` 存在 |
| A3 | 映射去重：>64 条不同行后仍去重；超长行按全文记忆；重复 include 只发一次；只差尾部 255 字节外的兄弟行都在 | 同一脚本的 B 段 5 条断言全过 |
| A4 | 自举 95 单元构建在 sanitizer 下 exit 0、无报告 | `ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 <asan-ct> build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o <dir>` |
| A5 | 全部硬门禁零失败 | `bash selfhost/check-all.sh` → `check-all: OK` |
| A6 | seed 仍是不动点，未手改 | `bash selfhost/check-seed.sh`（两轮逐字节 + 手改负例） |
| A7 | sanitizer 门禁整体绿，且包含本夹具 | `bash selfhost/check-sanitizers.sh` → `check-sanitizers: OK` |
| A8 | 版本不动（1.2.6），用户程序产物/行为不变 | `grep CTC_VERSION`；goldens/emit-size/lib-contract 全绿；p88 度量同步 |

## 6 红证（DEV，test 提交，先于实现）

`baseline: a1f2d30ce`（v1.2.6；本 test 提交是实现提交的父提交）。

新增 `test/ast/sh136_reach_overflow.sh`（A：70 个可导入单元 + `main`；
B：2 单元 + 一个含 >64 条 prologue 行的映射单元），走 `--emit-c`，并接进
[`selfhost/check-sanitizers.sh`](../../selfhost/check-sanitizers.sh)。
在 baseline 的冻结 seed 上构建 ASan/UBSan ct-ast 后运行：

```console
$ CC=clang CFLAGS="-Wall -Wextra -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer" \
      sh selfhost/seed-ct.sh build /tmp/sh136/ct-asan
$ ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
      bash test/ast/sh136_reach_overflow.sh /tmp/sh136/ct-asan
FAIL sh136: A: the 70-unit build failed (exit 134)
     ...Module.h.ct:5529:9: runtime error: index 64 out of bounds for type 'int[64]'
FAIL sh136: A: only 0 user .c files were emitted (need >= 70)
FAIL sh136: A: u69.c is missing
FAIL sh136: B: the repeated long line appears 2 times, want 1
FAIL sh136: B: SH136_M69 is emitted 2 times, want 1
FAIL sh136: B: 71 SH136_M macro lines, want 70
FAIL sh136: B: the duplicate include appears 2 times, want 1
sh136-reach-overflow: FAIL (2 passed, 7 failed)   # exit 1
```

同一命令把 `UBSAN_OPTIONS` 换成 `print_stacktrace=0` 时，ASan 追加：

```console
==ERROR: AddressSanitizer: stack-buffer-overflow ...
WRITE of size 4 at ... thread T0
    #0 ... in ct_spell_plan_add_mappro
    [16992, 17248) 'reach' <== Memory access at offset 17248 overflows this variable
SUMMARY: AddressSanitizer: stack-buffer-overflow in ct_spell_plan_add_mappro
```

test 提交只含夹具、sanitizer 门禁挂点与本条红证；实现提交随后转绿。

## 7 绿证（DEV，实现提交）

`baseline: a1f2d30ce`；红证父提交 `b6254dc1f`。实现位置：
[`Module.h.ct`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1381) 的
`ct_spell_plan_add_mappro`：

- `reach`：`int *` + `calloc(self->nunits, sizeof(*reach))`；分配失败走
  `self->fail("out of memory")`。两处 `lmod_spell_add < 0` 与成功返回都先
  `free(reach)`，没有一条错误路径漏放。
- `seen`：`const char **` 指针表，初值 8 行、满时 `realloc` 倍增；N_PP 行
  直接指向 interned 文本，shim 行由 `ct_scratch_fmt` 生成，全文 `strcmp`
  去重。两处 `lmod_spell_add` 失败与两处分配失败都同时释放 `seen` / `reach`。
- 闭包遍历、io mask、首次出现优先的顺序与输出行集合不变；只是去掉了
  `MAX_UNITS=64`、`seen[64]`、255 字节这三个与语言无关的上限。
- `bootstrap/ct-ast` 与 `MANIFEST.sha256` 由 `selfhost/gen-seed.sh` 用上一版
  冻结 seed 重新生成，未手改；`docs/history/p88_metrics.md` 的 live pin
  127487 -> 127515。

验证（新 seed 构建 ASan/UBSan ct-ast；全程独立 TMPDIR）：

```console
$ CC=clang CFLAGS="-Wall -Wextra -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer" \
      sh selfhost/seed-ct.sh build .temp/reachfix/work/ct-asan-new
$ ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
      bash test/ast/sh136_reach_overflow.sh .temp/reachfix/work/ct-asan-new
ok   A: 70-unit build: exit 0, no sanitizer report
ok   A: unit table grew past MAX_UNITS (71 user .c files, need >= 70)
ok   A: the last unit (u69) produced its .c
ok   B: map-prologue fixture: exit 0, no sanitizer report
ok   B: a repeated long line is emitted once (seen remembers the full line)
ok   B: the long sibling line with a shared 255-byte prefix survives
ok   B: a line past the 64th distinct entry is still deduped
ok   B: all 70 distinct macros are emitted once
ok   B: a duplicate include is emitted once
sh136-reach-overflow: OK (9 checks)                # exit 0

$ ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
      .temp/reachfix/work/ct-asan-new build --emit-c -I selfhost/ct-ast \
      selfhost/ct-ast/main.ct -o .temp/reachfix/work/selfhost-emit
$ echo $?
0                                                  # 95 .c, sane
$ diff -r -q -x .ctcache bootstrap/ct-ast .temp/reachfix/work/selfhost-emit
# 空：seed 与自举发射逐字节一致

$ bash selfhost/check-seed.sh
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash selfhost/check-all.sh
  check-ast: summary: 1839 passed, 0 failed, 6 skipped
  check-warnings: 710 ok, 0 failed
  check-semantics: OK (24 assertions)
  check-goldens-ast: 25/25
  check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
  security probes: 10 PASS, 0 EXPECTED-FAIL
  check-emit-size: OK (37 checks)
  lib-contract: OK (27 checks)
  check-all: OK (10 hard gates green)              # exit 0

$ bash selfhost/check-sanitizers.sh
  ok    SH-136: 70-unit build, reachability row in bounds
  check-sanitizers: OK (710 checks, no sanitizer report)   # exit 0

$ bash test/ast/p88_metrics.sh .temp/reachfix/work/ct-ast
  p88metrics: emitted C 49169 -> 127515
  p88metrics: 9 passed, 0 failed

$ grep -n 'CTC_VERSION "' selfhost/ct-ast/main.ct
57:#define CTC_VERSION "1.2.6"
```

版本仍 `1.2.6`；未 push、未 tag。SH-136 状态 `verified`（REV 复核见 §9）。

## 8 范围外

- 不重写 `ct_spell_plan_add_mappro` 的闭包算法，不改 map prologue 的字节序
  与“首次出现优先”的去重顺序。
- 不改单元表 / 缓存 / 发射选择；不把 `seen` 变成第二套排序。
- 不 bump 版本、不 push、不 tag；不动 `docs/phases` 与 phase 退出判据。

## 9 REV 复核与收口（2026-12-04，DCE 批次）

独立复核报告：[2026-12-04 DCE 批次复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) §5。
结论：**verified**，A1–A8 全部满足。

- 红证：基线 `a1f2d30ce` 的冻结 seed 上 `sh136-reach-overflow: FAIL (2 passed, 7 failed)`，
  含 `Module.h.ct:5529:9: runtime error: index 64 out of bounds for type 'int[64]'` 与
  ASan `stack-buffer-overflow`；与卡片 §6 逐字吻合。
- 绿证：同一脚本 `sh136-reach-overflow: OK (9 checks)`；70 单元构建 exit 0、无 sanitizer
  报告，`u69.c` 存在、71 个用户 `.c` 证明单元表确已越 `MAX_UNITS`；B 段去重/长行/
  超 64 行断言全过。
- 自举：95 单元在 ASan/UBSan 下 `build --emit-c` exit 0、0 报告，重发结果与
  `bootstrap/ct-ast` 逐字节一致；`check-seed: OK (95 .c + 97 .h, two rebuild rounds
  byte-identical, hand-edit negative red)`；p88 pin `127487 -> 127515`，9/9 通过。
- 门禁：`check-sanitizers: OK (710 checks, no sanitizer report)`，显式含
  `ok SH-136: 70-unit build, reachability row in bounds`。
- 用户产物不变：修前 `a1f2d30ce` 与 HEAD 的默认 build 及 `--emit-c` 逐文件相同。
- 红证 sha 的侧支对应（U4）登记在 SH-133 §8.4：卡片引用的 `b6254dc1f` 在树干上为
  `611f39858`，两树逐文件相同。

版本仍 `1.2.6`；未 push、未 tag；`1.3.0` 仅「仓库内已准备」，发布动作由所有者手工执行。
