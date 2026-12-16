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

## REV 复核（2026-12-16，席位）——夹具与 runner 确实绿，但**两者都没有接入任何门禁链**

本段只记独立复现与缺口，**不改** `status`（仍 `open`），也不改写上面 DEV 处置段的主张。

### 1 复现：DEV 的绿证成立

种子编译器在仓外现编（不用仓内 `bootstrap/` 成品、不用工作树遗留对象）：

```console
$ cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ct-rev/ct
rc=0
$ TMPDIR=/tmp/ct-rev bash test/gates/test34_tsan_negative.sh /tmp/ct-rev/ct; echo rc=$?
ok   the shared-handle negative exists
ok   the negative still writes a non-atomic field from two workers
ok   test/thread/run.sh carries a TSan probe
ok   TSan reports the data race in the shared-handle negative
test34_tsan_negative: OK
rc=0
$ TMPDIR=/tmp/ct-rev bash test/thread/run.sh /tmp/ct-rev/ct; echo rc=$?
thread probes: 13 passed, 0 failed
rc=0
```

TSan 侧确认：TSan 可用时非原子计数器负例**确实报**
`WARNING: ThreadSanitizer: data race`（进程以 `Abort trap: 6` 结束，属 TSan 预期行为，
夹具只判 stderr 是否含该行）。

### 2 缺口：两条产物都不在任何门禁链上

```console
$ grep -rn "test34" tools/ selfhost/ .github/ test/*.sh
（无输出）
$ grep -rn "thread/run.sh\|test/thread" selfhost/*.sh tools/*.sh .github/workflows/*.yml
（无输出）
```

即：`test/gates/test34_tsan_negative.sh` 与 `test/thread/run.sh` **只能靠人手跑**。
`selfhost/check-all.sh` 的 `run_gate` 清单（1/7/8/9/10/11/12/13/13b/14/15）与
`.github/workflows/ci.yml` 都没有引用二者。这与 SH-193 的教训同型——
「接到空处的检查器只会报告空」：DEV 处置段说「若某次回归让竞争变良性…套件仍绿」，
但当套件本身无人运行时，**它对回归的防护等于零**。

这不是 DEV 处置段说错，而是本条 §2 验收「负例可复现」只要求「可复现」，
没有要求「在门禁链里复现」。两者是不同承诺，本段只登记后者未达成。

### 3 建议处置（DEV；不代议，窗口仍 12-17～19）

1. **接线**：把 `bash test/gates/test34_tsan_negative.sh "${CT_AST_KEEP}"` 挂进
   `selfhost/check-all.sh` 的既有编号块（**不得新增 `run_gate` 行**——`test/docs/check-docs.py`
   把 `run_gate "` 出现次数当硬门禁数，与 README/`docs/README`/`docs/glossary`/`issues/README`
   四处声明比对；可直接并入 13c 或另起 banner 块，保持计数 11）。
   `test/thread/run.sh` 是 13 条探针的常驻证据，是否升级为产品门禁按 `test/thread/README.md:123-124`
   留给 REQ/ARCH 决定——但**至少** `test34_tsan_negative.sh` 必须先接上。
2. **补接线负例**：同 `test/gates/s701_oo_negative_wiring.sh` 的做法，断言门禁链里仍引用
   `test34_tsan_negative.sh`，删掉接线时必红。
3. **TSan 不可用的判定**（低优先）：夹具第 3 检在 `-fsanitize=thread` 探测失败时
   `skip`，整条仍可 `OK`。在 TSan 真不可用的宿主上这是诚实的，但若探测因
   **其它原因**失败（如临时目录不可写），会被误报成「宿主不支持 TSan」。
   建议探测失败时把编译器 stderr 打出来，避免把环境故障读成能力缺失（不阻断本卡）。
4. 本条 `status` 归 REV/REQ，DEV 不改。

- 复核：REV（2026-12-16，本会话席位）
