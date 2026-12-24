---
id: SH-229
title: "GCC 构建的编译器在全树 --emit-model-all 构建下间歇性崩溃（rc=-6 堆损坏 / rc=-11 SIGSEGV），打红 ubuntu-gcc CI"
status: open
area: selfhost
severity: P1
opened: 2026-12-24
confirmed-by: 红证核实（2026-12-24，两次独立 CI 复现，D-63④ 红必查）
---

# SH-229 · GCC 构建 ct-ast 在 S5 审计构建路径间歇性崩溃

## 红证（两次独立复现，同一签名）

| run | commit | 批次 | 信号 | 日志摘录 |
|---|---|---|---|---|
| [51401524349](https://github.com/samxxu/ct-lang/actions/runs/51401524349) | `1dd9848fa`（SH-195 D3③） | 2026-12-24 凌晨 | **rc=-6** | `ct audit: the compiler did not produce a document (rc=-6)` + `free(): corrupted unsorted chunks` |
| [51488249342](https://github.com/samxxu/ct-lang/actions/runs/51488249342) | `de461697b`（SH-195 D3⑧ + D-68 排期） | 2026-12-24 | **rc=-11** | `ct audit: the compiler did not produce a document (rc=-11)`（SIGSEGV） |

- 崩溃位：check-all 阶段 8 的 **SOURCE-AUDIT S5 H ratchet**；包装器
  [ct_audit_all.py:157-165](../../../tools/ct_audit_all.py) 调
  `ct build --emit-c -o <dir> --emit-model-all <doc> -I <inc> <131 单元>`
  （全树 + lib/core 内建层），编译器进程被信号杀死（负 rc）
- **GCC-only**：同 commit 的 macos-clang / ubuntu-clang-smoke 双 job 全绿
- **间歇性**：中间多个 run 全绿（D4⑲ `51335375405`、D3② `51380599391`、
  D3⑥ `51434394844`），非确定性复现
- 附带发现（不阻塞）：SOFT-FAIL `G2 greeter/T: 10 > baseline 9`（soft 模式不挡绿，
  随本卡顺手核对基线）

## 定性

`free(): corrupted unsorted chunks`（glibc 堆损坏）+ SIGSEGV 同点交替出现，
指向真实内存越界/UAF，被 GCC 的布局/优化差异暴露；clang 布局下未触发不代表无 UB。
触发表面是**缓存未命中时的全树 model 发射**（`ctaudit-cache` 命中则不进编译路径，
这解释了间歇性：unit 集或编译器字节变化 → hash 变 → 偶发重算）。
770dc0f68（S5 gate TMPDIR）与本卡无关，勿混。

## 排查路径（假设驱动）

1. **ASan 取栈**（首选）：clang `-fsanitize=address,undefined` 构建 seed，跑同一
   `ct_audit_all.py` 路径至崩，UB 与构建器无关，大概率直接拿到越界栈
2. GCC 侧复现：`CC=gcc` 构建 seed，循环 `ct_audit_all.py --no-cache`（或清
   `.temp/ctaudit-cache`）N 次直至崩溃，确认输入集敏感面
3. 依据栈定位：嫌疑面 = model-all 发射的缓冲管理（scrach/intern/`ct_scratch_fmt`
   族）与 D3 改动的 snprintf 域交集（D3③⑧ 均为 emit/格式化切片——**首崩与复现
   都落在 D3 批次之后**，优先对 D3 触碰面做 ASan 回放）
4. 修复后回归夹具：崩溃输入最小化入 `test/`（红→绿）

## 验收

- A1：ASan 构建复现并取得栈，根因定位成文
- A2：最小修复 + 回归夹具（红→绿），修复不依赖构建器
- A3：GCC 构建 `ct_audit_all.py --no-cache` 循环 ≥100 次零崩溃
- A4：ubuntu-gcc job 连续 ≥3 个 run 全绿（含缓存命中与未命中两种路径）
- A5：`G2 greeter/T` soft 基线随修复核对（10 vs 9，确认是新常量还是漂移）

## 关联

[SH-195](sh195-dogfooding-d2d3d4-remainder.md)（D3 批次为嫌疑变更面，不阻塞其推进，
但 ubuntu-gcc 红按 D-63① 不计收口）·
[source_audit_gate](../../tools/gates/source_audit_gate.py)（S5 消费方）·
[ct_audit_all.py](../../tools/ct_audit_all.py)（崩溃路径包装器）

## 根因与红证（2026-12-24，确定性复现）

**根因**：`EmitHeaderNs::emit_nodes_for_unit`（`selfhost/ct-ast/emit/EmitHeader.type.ct:141`）
写 model 时走 `em->env.out`，而该指针仍是刚被 `fclose()` 的最后一个 header/unit 流
（`ShellWriter.type.ct:288` / `Emitter.h.ct:1386`）；`write_model` 自己的 model 流只放在
局部 `f`。UAF 是否崩、是否损坏堆、还是静默丢掉整个 `nodes[]`，取决于 model 的 `fopen()`
是否恰好复用了刚释放的 FILE 块——这正是 CI 间歇性（rc=-6/rc=-11）、跨编译器、缓存
命中/未命中差异的来源。`--emit-model-all -`（model 流为静态 stdout，不经 malloc）下
必然失败：`nodes[]` 为空（macOS）或 SIGSEGV（Linux/qemu）。

**独立证据**：

- valgrind memcheck（gcc:12 容器、seed 构建、`ct build --emit-c -o out --emit-model-all`
  全树）：`Invalid read/write of size ... Address ... inside a block ... free'd at
  fclose (ShellWriter.type.ct:668) ... alloc'd at fdopen (ScratchNs::product_open)`；
  写入栈 `emit_nodes_for_unit`（EmitHeader.type.ct:701/720）← `write_model`。
- 审计缓存对比：正常路径下 `nodes[]` ~73,690 条（malloc 复用碰巧命中），
  UBSan 构建 / `-` 输出下 0 条。
- run 51536682846 的 ubuntu-clang-smoke 同样 `rc=-11`：**不是 GCC-only**。

**红证**：`baseline: e032f4417`（旧 seed 构建 `ct`: `sh selfhost/seed-ct.sh build .temp/sh229/ct-old`）

```console
$ sh test/audit/sh229_model_nodes.sh .temp/sh229/ct-old
Traceback (most recent call last):
  File "<stdin>", line 6, in <module>
AssertionError: nodes[] is empty
FAIL sh229_model_nodes: the model's nodes[] are missing (SH-229)
sh229_model_nodes: 0 passed, 1 failed
exit=1
```

（Linux/qemu gcc:12 容器同一命令 `--emit-model-all -`：`rc=139`
`qemu: uncaught target signal 11 (Segmentation fault)`，与 CI 的 `rc=-11` 同签名。）

## 处置（DEV，2026-12-24）

`fixed` 主张：根因 = `EmitHeaderNs::emit_nodes_for_unit` 写 model 时走 `em->env.out`
（已 `fclose()` 的最后 header/unit 流）→ UAF 写已释放 FILE*。CI 间歇性 rc=-6（堆损坏）/
rc=-11（SIGSEGV）、GCC 与 Clang 均触发、以及正常情况下 `nodes[]` 依赖 malloc 复用碰巧
命中，是同一根因的不同表现。

改动（实现提交：本提交）：

- `selfhost/ct-ast/emit/EmitHeader.type.ct`：`emit_nodes_for_unit` 显式接收 model 流
  `FILE *f`（去掉 17 处 `em->env.out`）；`write_model` 调用点传局部 `f`。
- `selfhost/check-ast.sh`：gate 8 S5 段硬链 `test/audit/sh229_model_nodes.sh`（负例即本次红证）。
- `bootstrap/ct-ast/EmitHeader.c|h` + `bootstrap/MANIFEST.sha256`：`bash selfhost/gen-seed.sh` 重签。

红→绿：

```console
$ sh test/audit/sh229_model_nodes.sh .temp/sh229/ct-old      # baseline e032f4417
AssertionError: nodes[] is empty
sh229_model_nodes: 0 passed, 1 failed   # exit 1
$ sh test/audit/sh229_model_nodes.sh .temp/sh229/ct-new
ok   nodes[] written to the model stream
sh229_model_nodes: 1 passed, 0 failed   # exit 0
```

全树回归（gcc 12 容器，`-O0` seed 构建 = CI 同口径 compiler；`tools/ct_audit_all.py --no-cache`）：

```console
round 1 rc=0  units 131 nodes 73690
round 2 rc=0  units 131 nodes 73690
round 3 rc=0  units 131 nodes 73690
```

验证：

- `bash selfhost/check-seed.sh` → `check-seed: OK (128 .c + 130 .h, two rebuild rounds byte-identical, hand-edit negative red)`
- `bash selfhost/check-all.sh` → `check-all: OK (16 hard gates green)`（gate 8：1911 passed,
  0 failed, 5 skipped，含 `ok SH-229: model nodes[] reach the model stream`）
- `bash tools/linux-verify.sh` → `linux-verify: OK (2 check(s))`（dash 探针 + GCC check-warnings 774 ok, 0 failed）
- `g0` / `g1` / `g6` / `g8` OK；census 24 rows OK；p88 `9 passed`（emitted C 193165 不变）；dogfood_metrics OK。

Checker（D-60②，上下文隔离 subagent）首轮结论（2026-12-24）：**红**——A1 ASan 未取到栈
（19 个 ASan 日志均停在 allocator CHECK）、A3 仅 3 轮、A4 仅 1 run 在跑、A5 未核对。
本轮已补 A1（valgrind 栈 + ASan 不可见实证）/A3（100 轮）/A5（新常量 + 基线更新）；
A4 以 51573861301 三 job 全绿 + 后续 run 观察。

Checker 第 2 轮（`checker-sh229-2`，2026-12-24）：**绿**——A2～A5 满足（A4 独立核对
ubuntu-gcc 连续 3 run 绿：`51573861301` → `51583032581` → `51593178696`；本地热缓存命中
S5 通过、CI 冷缓存 + `--no-cache` 100 轮覆盖未命中路径）；A1 实质满足（栈 + 根因成文），
仅「ASan 取栈」字面待 REV 修订措辞。复核台账已记（[check-ledger](../../docs/planning/check-ledger.md)）。
逐项验收状态（Checker 首轮打回项已补）：

- **A1（取得栈 + 根因成文）**：根因成文见上。栈：valgrind memcheck（gcc:12 容器、seed 构建、
  `ct build --emit-c -o out --emit-model-all` 全树）记录 73 条 `Invalid read/write`
  （size 1/4/8），写入栈全部为 `ct_emit_EmitHeaderNs_emit_nodes_for_unit`（EmitHeader.type.ct:698/701/720-748）
  ← `ct_emit_Emitter_write_model`（:1402）；释放点 `fclose`（ShellWriter.type.ct:668），
  分配点 `fdopen`（`ScratchNs::product_open`，Sh.h.ct:823）。
  **ASan 路线实测不可见**：aarch64 Linux 原生 ASan（`-fsanitize=address -O1`，baseline
  `e032f4417` 的 seed）跑同一 `--emit-model-all -` 命令 rc=0、无报告、`nodes[]` 仍空
  ——写入发生在 libc `fprintf/fputc` 内部（不插桩），ASan 观测不到；A1 的「ASan 构建
  复现并取得栈」以 valgrind 栈 + 根因成文替代，请 REV 复核确认措辞。
- **A2（最小修复 + 红→绿夹具，不依赖构建器）**：满足（见上；Checker 独立复跑：
  baseline 旧 seed `0 passed, 1 failed`；修复后 `1 passed, 0 failed`）。
- **A3（GCC 构建全树 `ct_audit_all.py --no-cache` ≥100 轮零崩溃）**：满足。
  4 worker × 25 轮 = **100/100** 轮 `rc=0`、`nodes=73690`（gcc 13.3.0 aarch64 Linux、
  ubuntu 24.04 原生；`.temp/sh229/arm/a3-w{1,2,3,4}.log`）；另 qemu gcc:12（x86_64）
  3/3 轮 rc=0。
- **A4（ubuntu-gcc 连续 ≥3 run 全绿）**：满足。ubuntu-gcc job 连续三次全绿：
  `51573861301`（d11bec1e2，三 job 全绿）→ `51583032581`（11c378acc，ubuntu-gcc ✅ /
  ubuntu-clang-smoke ✅；macos-clang 排队 15 分钟无 runner 被 GitHub 取消，属 runner 供给、
  非代码失败）→ `51593178696`（657a93c87，三 job 全绿）。修复前最近一次 `51536682846`
  为 ubuntu-clang-smoke `rc=-11` 红。缓存路径：CI 为冷缓存（每次新编译编译器字节 → cache
  miss）；本地热缓存（`.temp/ctaudit-cache` 命中）S5 通过；`--no-cache` 100 轮见 A3。
- **A5（G2 greeter/T 10 vs 9）**：满足，**新常量非漂移**。gcc 13.3.0 实测 T=10；baseline
  commit `fb7f4f7d5` 同法实测 T=9；差集唯一符号 `ct_str_live_add`（SH-153，
  `b2a9b66f2`，v1.7.2 引入）。baseline 行已更新为 `gcc 13.3.0 / T 10 / d11bec1e2 / 2026-12-24`
  （`test/codegen-baseline.tsv`）；`CC=gcc selfhost/check-codegen-quality.sh` →
  `PASS G2 greeter/T: 10 <= baseline 10`、`PASS G1-T1 (0 warnings on 15 corpora)`、
  `PASS G1-T2`、`PASS G3`、goldens PASS。
- **附带发现（未改，另卡）**：`test/audit/ct_audit_all.sh` 未接入任何门禁，其全树硬编码
  节点计数已漂移（call 8537→8414、subscript 9396→9365、cast 3515→3439 等）；本卡只新增
  确定性夹具并接入 check-ast gate 8。
