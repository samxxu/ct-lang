# SH-153 · `ct_str_live` 非原子全局计数导致跨线程数据竞争

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core` / String |
| 严重度 | P1 |
| 状态 | **verified** |
| 窗口 | **F2：12-13～12-14；目标 v1.7.2** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-1 |

## 现象

`String.h.ct`：

```c
static int ct_str_live = 0;
```

每次堆字符串分配/释放都 `++/--`，非原子。

即使两个线程分配**完全独立**的 `String`，也会竞争同一全局计数。

## 影响

- C 侧多线程使用 `String` 时存在数据竞争（UB）；
- 与“RC 非原子”不同，这是调试计数器引入的**额外**竞争；
- 单线程编译不受影响。

## 修复方向

- 改为 `_Atomic int`；或
- 仅在 `CT_STR_LIVE` 调试构建启用；或
- 用线程局部计数 + 汇总。

不改变 RC 本身“非原子”的契约。

## 验收

- TSan 夹具：两线程独立 `String` 分配/释放无 race；
- 单线程 `ct_str_live_count` 语义不变；
- 不改变 `String` 布局/ABI；
- ASan/UBSan 干净。

## 红证（DEV，2026-12-11）

`baseline: 469fded7d`（v1.7.1 HEAD；红提交 `6279c29f9` 的父提交）。
夹具 `test/ast/sh153_str_live_race`：两个线程各自循环 4000 次分配并释放
**互不相干**的 `String`，唯一共享状态是 `ct_str_live`；`selfhost/check-tsan.sh`
用 `-fsanitize=thread` 编译运行：

```console
$ TMPDIR=/tmp/sh153-work/tmp sh selfhost/check-tsan.sh
FAIL sh153_str_live_race: tsan/run rc=0
  ==================
  WARNING: ThreadSanitizer: data race (pid=80591)
    Read of size 4 at 0x000104248000 by thread T2:
      #0 ct_worker sh153_str_live_race.c

    Previous write of size 4 at 0x000104248000 by thread T1:
      #0 ct_str_alloc sh153_str_live_race.c:1298
      #1 ct_Str_to_string sh153_str_live_race.c:583
      #2 ct_worker sh153_str_live_race.c:1312

    Location is global 'ct_str_live' at 0x000104248000

    Thread T2 (tid=108340413, running) created by main thread at:
      #0 pthread_create ...
      #1 main sh153_str_live_race.c:1325

    Thread T1 (tid=108340412, running) created by main thread at:
      #0 pthread_create ...
      #1 main sh153_str_live_race.c:1324

check-tsan: 2 passed, 1 failed
exit=1
```

说明：两个 `String` 的 payload/refcount 完全独立，红只落在全局
`ct_str_live` 上；p41_cancel_flag / p41_refcount 仍通过。

## 处置（DEV，2026-12-11）

`fixed` 主张，实现提交 `f0f8a98fa`（基于红提交 `6279c29f9`）：

- `lib/core/String.h.ct` 的 `static int ct_str_live` 改为
  `static atomic int`（C11 `_Atomic(int)`，emitter 以 seq_cst `__atomic_*`
  内建实现；`atomic` 是语言既有拼写）。
- 新增文件内 `static void ct_str_live_add(int)`：`ct_atomic_load` +
  `ct_atomic_cas` 循环完成 `+1` / `-1`；`ct_str_alloc`、`Str.concat`、
  `String.release`、`Drop` 四处更新全部走它，`ct_str_live_count()` 走
  `ct_atomic_load`。整条路径不再有裸 `++` / `--` / 读。
- 不加锁、不引入线程局部；`String`（16 字节）/ `ct_str_hdr`（8 字节）布局、
  `String` 的 C ABI 与用户语法不变；`ct_str_hdr.refs` 仍是非原子 RC，
  “同一句柄不得被两个线程同时持有”的契约不变。
- 单线程语义不变：计数仍严格等于存活堆缓冲数；既有 `ct_str_live_count()`
  夹具（p80/p81/lang30/lang36/329 等）输出逐字不变。
- single 形态回归：`--emit-c=single` 把 `_ct_atomic_*` helper 块发射在用户段，
  而调用点在 runtime tail；用户段的静态内联死代码裁剪把 helper 当死 C 裁掉，
  产物报 `call to undeclared function '_ct_atomic_load_int'`。实现提交
  `8dedd59f1` 增加 `ct_AmalgamTrim.keep_inline`，只在 `trim_single` 的用户段
  豁免 `static inline`（multi 用户单元仍按原规则裁剪，发射行数不变）。
- 非原子产品回归：解析层只要见过 `ct_atomic_*` 就把 helper 块写进每个产品，
  导致 plain 程序出现 `_Atomic`、显式 gnu99 被拒、cc 行从 c99 抬到 c11。
  实现 `e6486aeb6`：`program::Unit.atomic_used` 按单元捕获，build 形态的
  `ShellWriter` 只给本单元写块；compile 形态仍用全局（一个 `.c`）；C11 扫描
  识别 emitter 的 `#define _Atomic(T) T` 兼容行，删除基于全局标记的
  c99→c11 抬升。plain 程序 multi/single 无 helper、gnu99 通过；无兼容行的
  raw `_Atomic` 仍在 gnu99 下报红；String 的 c99 产物可构建运行。

绿证（`CTC_VERSION 1.7.2`，seed 重钉后）：

```console
$ TMPDIR=/tmp/sh153-work/tmp sh selfhost/check-tsan.sh
check-tsan: 3 passed, 0 failed

$ sh test/ast/sh130_emit_modes.sh <ct-ast>
ok   single product keeps the atomic helpers its runtime calls
ok   single product builds by itself
ok   single product runs
sh130-emit-modes: 25 passed

$ TMPDIR=/tmp/sh153-work/tmp bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical,
hand-edit negative red)

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct-ast>
check-goldens-ast: 33/33
```

门禁：`check-all` 10、seed 两轮逐字节、goldens 33/33、emit 4/4、pkg、
security、`check-sanitizers`、`check-tsan`、`check-docs`、`g0/g1/g2/g4/g5/g6/g8/g9`
见交付报告（`v1.7.2` 提交）。未 push、未打 tag。
