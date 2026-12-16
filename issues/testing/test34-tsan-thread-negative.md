# TEST-34 · TSan 与线程契约负例扩展

| 项 | 值 |
| --- | --- |
| 模块 | testing（并发/线程） |
| 定性 | 测试覆盖缺口：TSan 覆盖有限 |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open** |
| 窗口 | **12-17～12-19（test-only 并行线，2026-12-16 USER 批准提前；原 backlog 与 02-03～05 并行排法作废）** |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 目标

- 增加 TSan 夹具；
- 覆盖 `atomic`/线程入口/context；
- 增加非原子 RC 跨线程误用负例；
- 验证线程契约文档。

## 2 验收

- TSan 夹具至少覆盖：
  - atomic 计数；
  - 函数指针 + context；
  - 共享句柄误用；
- 负例可复现；
- 不把线程运行时引入语言；
- 不改变 C ABI。

## 处置（DEV，2026-12-16）

**红证** `afc63695d`（baseline `a8b802b87`）：`test/gates/test34_tsan_negative.sh`
两条 FAIL——`test/thread/run.sh` 无 TSan 探针、`thread_shim.h` 未随 `ct build` 进入包含路径。

**缺口确认**：`test/thread/05_contract_shared_handle.ct` 是「一个非原子计数器被两个
worker 共享」的禁止形态，但 runner 只 `compile_only`——**「按构造就是数据竞争」这句
从未被竞态检测器验证过**。若某次回归让竞争变良性（例如字段被改成 atomic、或两个
worker 被串行化），套件仍绿。

**修复**：

1. `test/thread/run.sh` 新增 `== TSan race negative (TEST-34) ==` 段：先探测
   `-fsanitize=thread` 可用性（不可用则**显式 skip**，不假装通过）；可用则
   `ct build --emit-c` 出树，与 `thread_shim.c` 一起用 TSan 重编并运行，
   **必须出现** `WARNING: ThreadSanitizer: data race`。
2. 新增独立夹具 `test/gates/test34_tsan_negative.sh`（4 检），钉住：负例形态仍在、
   runner 带 TSan 探针、TSan 可用时报告竞争、悬挂探针不被静默吞掉。

**绿证**：

```console
$ bash test/thread/run.sh /tmp/ct-lb2
== TSan race negative (TEST-34) ==
  ok    ThreadSanitizer is available
  ok    the shared-handle negative races under TSan (TEST-34)
thread probes: 13 passed, 0 failed
$ bash test/gates/test34_tsan_negative.sh /tmp/ct-lb2; echo rc=$?
ok   the shared-handle negative exists
ok   the negative still writes a non-atomic field from two workers
ok   test/thread/run.sh carries a TSan probe
ok   TSan reports the data race in the shared-handle negative
test34_tsan_negative: OK
rc=0
```

**契约遵守**：不引入线程运行时（探针只用既有 `thread_shim.c`）、不改 C ABI、
不改编译器——纯测试面改动。

**已覆盖**（TEST-34 §2）：atomic 计数（`02_atomic_all`）、函数指针 + context
（`03_thread_entry`）、共享句柄误用（`05`，本批补上 TSan 实跑）。
