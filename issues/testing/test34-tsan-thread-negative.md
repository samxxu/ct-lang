# TEST-34 · TSan 与线程契约负例扩展

| 项 | 值 |
| --- | --- |
| 模块 | testing（并发/线程） |
| 定性 | 测试覆盖缺口：TSan 覆盖有限 |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **verified** |
| 证据 | REV 签收（2026-12-18 窗）：TSan 实跑报竞争 + 接线 8 检 + fail-open 已消除，见文末「REV 签收」 |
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

## 处置（DEV，2026-12-16，接线 + 接线负例 + 修 fail-open）

承接 §REV 复核 §3 的接线建议。本批只做接线与该建议第 3 条，不改探针内容、不动阈值。

**落点**：`selfhost/check-all.sh` 新增编号块 **13e) TSan thread negative (TEST-34)**，调用
`bash test/gates/test34_tsan_negative.sh "${CT_AST_KEEP}"`——**把 gate 8 的编译器传进去**，
否则夹具的竞态臂只会 `skip`。**不新增 `run_gate` 行**（同 13c/13d，计数保持 11）。

**接线负例**：新增 `test/gates/test34_tsan_wiring.sh`（8 检）：

| # | 断言 |
| --- | --- |
| 1 | `check-all.sh` 调用 `test/gates/test34_tsan_negative.sh` |
| 2 | 由编号 banner `13e) TSan` 宣告 |
| 3 | 调用未被 `\|\| true` 掩蔽（fail-open） |
| 4 | 调用**传入 `CT_AST_KEEP`**（否则竞态臂永远 skip） |
| 5 | `test/thread/run.sh` 仍带 TSan 探针 |
| 6 | `run_gate` 计数仍为 11 |
| 7 | **负例**：从副本删掉调用，检测器必须非零 |
| 8 | 副本保留正文（≥50 行），第 7 检才不是因副本为空而假通过 |

**同时修掉 §REV 复核 §3 第 3 条指出的 fail-open**：原夹具在「调用方**给了**一个不可执行的
编译器」时走 `skip "no ct-ast binary supplied"` 并整体 `OK`——门禁配置错误被读成宿主能力
缺失。现分开处理：**给了但不可执行 → `bad`（红）**；只有「完全没给参数」才保持源/接线臂。

**红证**（baseline `48e7c97ad`，接线前 HEAD）：

```console
$ bash test/gates/test34_tsan_wiring.sh; echo rc=$?
FAIL test34w: check-all.sh does not invoke 'test/gates/test34_tsan_negative.sh' (the probe runs nowhere)
FAIL test34w: the TSan fixture has no numbered 13e banner in check-all.sh
FAIL test34w: the TSan call does not receive CT_AST_KEEP; the race arm would skip
FAIL test34w: the negative copy is degenerate; assertion 1 would not be meaningful
test34_tsan_wiring: 4 failure(s)
rc=1
```

**绿证**：

```console
$ bash test/gates/test34_tsan_wiring.sh; echo rc=$?
ok   check-all.sh invokes the TEST-34 TSan fixture
ok   the TSan fixture is announced by a numbered 13e banner
ok   the TSan call is not masked with '|| true'
ok   the TSan call receives the ct-ast binary (CT_AST_KEEP)
ok   test/thread/run.sh still carries the TSan probe
ok   check-all.sh still declares 11 run_gate blocks (no count churn)
ok   deleting the wiring from a copy turns the detector red
ok   the negative copy keeps the file's body (assertion 1 is meaningful)
test34_tsan_wiring: OK
rc=0
$ bash test/gates/test34_tsan_negative.sh <seed-ct>; echo rc=$?
ok   the shared-handle negative exists
ok   the negative still writes a non-atomic field from two workers
ok   test/thread/run.sh carries a TSan probe
ok   TSan reports the data race in the shared-handle negative
test34_tsan_negative: OK
rc=0
```

**fail-open 修复的三路验证**：

```console
$ … test34_tsan_negative.sh /private/tmp/ctctx/ct   # 好二进制
ok   TSan reports the data race in the shared-handle negative      rc=0
$ … test34_tsan_negative.sh /nonexistent/ct         # 给了但不可执行
FAIL test34: the supplied ct-ast binary is not executable: /nonexistent/ct   rc=1
$ … test34_tsan_negative.sh                          # 不传参数
skip no ct-ast binary supplied; source and wiring arms only        rc=0
```

**注入验证**：人工从 `check-all.sh` 删掉 13e 的调用行后复跑夹具，3 检变红、rc=1；
恢复后复绿。13e 块单独模拟实跑：好二进制 → `block_fail=0`；坏二进制 → 块内 FAIL 并置
`fail=1`，会拉红整个 check-all。

- 处置：DEV（2026-12-16，本会话席位）

## REV 签收（2026-12-18 窗，`review-p42` 席位）

对应 [REV 复核窗](https://github.com/samxxu/ct-governance/blob/main/docs/planning/rev-review-window-2026-12.md) 12-18～24 窗
「SH-181/194/TEST-34 签收」。REV 侧独立复现，不沿用自述。

### 1 独立复现

```console
$ cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o rev-ct   # 种子现编
$ bash test/gates/test34_tsan_negative.sh ./rev-ct; echo rc=$?
ok   the shared-handle negative exists
ok   the negative still writes a non-atomic field from two workers
ok   test/thread/run.sh carries a TSan probe
ok   TSan reports the data race in the shared-handle negative     # 真实报告
test34_tsan_negative: OK
rc=0
```

即：非原子计数器负例**确实被 TSan 判为数据竞争**（进程以 `Abort trap: 6` 结束，
属 TSan 预期行为，夹具只判 stderr 是否含 `WARNING: ThreadSanitizer: data race`）。

### 2 接线与 fail-open

```console
$ bash test/gates/test34_tsan_wiring.sh; echo rc=$?
… 8 检全 ok …
test34_tsan_wiring: OK
rc=0
$ bash test/gates/test34_tsan_negative.sh /nonexistent/ct; echo rc=$?
FAIL test34: the supplied ct-ast binary is not executable: /nonexistent/ct
rc=1
```

即「调用方给了不可执行的编译器」现在**红**而非 `skip`——fail-open 已消除。

### 3 判定

| 判据 | 结果 |
| --- | --- |
| §2 验收：atomic / fn-ptr+context / 共享句柄误用 | ✅ 均覆盖（`02_atomic_all`/`03_thread_entry`/`05`，REV 实测 13 probes 0 failed） |
| 负例可复现 | ✅ 且**在门禁链内复现**（13e 块） |
| 不引入线程运行时 / 不改 C ABI | ✅ 纯测试面 + `thread_shim.c` |
| 失败不静默 | ✅ 缺编译器红；TSan 不可用时显式 skip 并打印 |

**`status: open` → `verified`**（REV 5.4 分权）。

- 签收：REV（本会话席位，`review-p42`；单会话偏离见 `AGENTS.md` 0.3）
