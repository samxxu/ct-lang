# SH-190 · scratch 分配器无界增长（自举 RSS 上界）

| 项 | 值 |
| --- | --- |
| 模块 | source / Sh（scratch）、main |
| 严重度 | **P1（定性收口 2026-12-13：Linux 1 GiB 实测 OOM，根因三处实锤）** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 78238cf2b（受控复现）、2fad09879（红证）、10a300b1d（修复 1725→325 MB）、598297d20、36113e206、1483181ec（大输入压力夹具）、e0ce1799d（battle 裁决）；REV 复核窗签收挂账。
| 窗口 | **SEC 批 02-03～02-05**（2026-12-16 USER 批准 D-24 定序：S7 已于 12-16 收口，原"S7 后队列"触发已满足；D-094 条款继续有效——受控容器复现→P1 插队、不复现→P2 并入 M2 OOM 语义评估） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-1（外部报告 P1-1） |

## 现象（机制属实，量级未复现）

- 机制：`Sh.c` 的 `scratch_dup/scratch_alloc/scratch_fmt` 每次 `malloc` 后入
  `keep` 列表；`main.c:707` 仅进程退出调用一次 `scratch_free_all`；
  parser/emitter 热路径每次调用分配满 `TEXT_LIMIT`（64 KiB）缓冲；
- 外部报告：954 MiB 容器（GCC 12）自举构建 718.2 MiB RSS 被 OOM-kill（rc=-9）；
- **本地复现（2026-12-13）**：同基线 `cdaad5296` 与当前 worktree 两版 seed，
  同命令 `ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct` 均
  **峰值 RSS ≈ 101 MiB、11.5s、rc=0**；完整 `check-seed.sh`（含两轮 fixpoint）全绿；
- **pass-3 定性收口（2026-12-13，方向 A）**：Linux 954 MiB 主机自举构建实跑
  `VmSize=2,989 MiB / VmRSS=760.9 MiB` → OOM-kill（rc=-9）。峰值 RSS 时间线：
  Parse+TypeCheck 段平稳（77 MiB），**emit 段 +709 MiB**（EmitWriters/ShellWriter
  `scratch_alloc(65536)`），**AmalgamTrim 段 24s 内 VmSize +2,200 MiB**——头号元凶
  `AmalgamWriter::item_name`/`uses_by_value` 每顶层 C 项永久泄漏 8,448 B（`prog_alloc`
  → 永久 scratch，AmalgamWriter.h.ct:192-202/782/1077），次凶 `ShellWriter::impl_emit_method_inner`
  64 KiB/方法（ShellWriter.h.ct:1943/2128）。**三数之谜结案**：churn ≠ 峰值
  （`TypeInfer` 966 MiB/example 全为即用即释流量）；macOS demand-zero 大页 + 16 GiB
  RAM 吸收 VmSize，Linux brk 堆连续落盘 RSS——101 MiB（macOS）与 760.9 MiB（Linux）并存自洽。
  修复方向不变（临时缓冲改栈/malloc+free 或按单元 scratch reset），S7 后队列实施（[D-098](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-098.md)）。

## 修复方向（定性后细化）

- 按编译单元 / 按函数发射设 scratch mark/reset 检查点；
- 短字符串路径避免分配满 `TEXT_LIMIT` 缓冲。

## 验收（定性后按 P1/P2 分别定）

- 复现环境红证 → 修复后峰值 RSS 显著下降且不再 OOM；
- 不复现 → 设计改进 + 大输入压力测试（合成 10× 自举语料）RSS 有界。

## 定性复现实验（D-32 提前窗 12-18～24，DEV，2026-12-17）

**结论：在受控 Linux 容器内复现成功——自举构建峰值 RSS 789 MiB，被 OOM-kill（SIGKILL）。**

### 环境

| 项 | 值 |
| --- | --- |
| 容器 | `docker.io/gcc:12`（`--platform linux/amd64`），**GCC 12** |
| 内存 | `--memory=1g --memory-swap=1g` |
| 宿主 | macOS arm64，24 GiB；**podman VM 总内存 2048 MB**（`MemTotal: 1938 MB`） |
| 代码 | `git archive HEAD`（`76c446de5` 时点），种子 126 个 `.c` |

### 命令与原始输出

```console
$ gcc -O2 -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/seed
seed ok
$ sh ./peak.sh /tmp/seed build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/out
peak_rss_kb=808140 rc=137
emitted: 126 files
```

- `peak_rss_kb=808140` → **≈789 MiB** 峰值 RSS；
- `rc=137` = **128 + 9** = 被 `SIGKILL`（OOM-killer），不是编译错误；
- 产物 `126 files` 说明发射**进行到了最后**才被杀——与卡内「emit 段 +709 MiB、
  AmalgamTrim 段再 +2,200 MiB」的时间线一致。

### 对照：放宽容器内存到 4 GiB 仍 OOM

```console
$ podman run --memory=4g ...
peak_rss_kb=802988 rc=137
```

**但这不是「4 GiB 不够」的证据**：podman VM 总内存只有 2048 MB，
`--memory=4g` 被 VM 上限截断，两次实际可用内存相同。**该对照无效，不能据此提高结论强度。**

### 与卡内既有数据的对照

| 来源 | 峰值 | 结果 |
| --- | --- | --- |
| 外部报告（2026-12-13） | 718.2 MiB | OOM-kill @954 MiB 容器 |
| pass-3 定性（2026-12-13） | 760.9 MiB | OOM-kill |
| **本轮（2026-12-17）** | **≈789 MiB** | **OOM-kill** |

三次独立测量落在同一量级（718/761/789 MiB），差异可归因于代码时点与编译选项。
**「量级未复现」的疑问至此关闭：量级已复现。**

### 未做到的部分（如实登记）

- **未能取得「内存充足时不 OOM」的对照**——podman VM 上限 2048 MB 无法调整
  （需写 `~/.config/containers/`，沙箱拒绝），故无法给出「RSS 有界」的正向证据；
- 未做 `VmRSS` 时间线分段（Parse/TypeCheck/emit/AmalgamTrim），只有峰值；
  卡内已有的分段结论（`EmitWriters`/`AmalgamWriter` 三处元凶）本轮未复核。

### 对窗口判据的结论

D-24/D-32 的判据是「受控容器复现 → P1 插队；不复现 → P2 并入 M2 OOM 评估」。

**本文给出的是「复现」**：GCC 12 + Linux 容器 + OOM-kill + 789 MiB 峰值。
按该判据，SH-190 应向 **P1** 处置（而非降级为 P2）。**最终定级归 REQ/REV**；
DEV 只提供测量与原始输出，不自行改 `status` 与严重度。

## 处置（DEV，2026-12-22）

**定位**：给 `scratch_alloc` 加尺寸探针后，一轮自举 emit 共 1,729,375 次分配，其中 4 KiB 桶 1,338,000 次、256 B 桶 335,336 次；用 `-g` + `__builtin_return_address` + 锚点换算 + `lldb image lookup` 归因到 `AmalgamWriterMergeOps::merge_source_to`（`AmalgamWriter.h.ct:1254/1255` 的 `prog_alloc(4096)` 与 `prog_alloc(1024)`）。

**决策**：battle `sh190-scratch-scope` 裁决 A→B：先逐点栈化/精确分配并逐点测量，达标即收口，未达标才引入 mark/reset。

**修复**：`build/AmalgamWriter.h.ct` 的 13 处 `prog_alloc(4096/1024/256)` 全部改为函数内栈数组（均为临时缓冲，不跨调用返回），并删除对应的空指针检查。

**效果**：自举 emit 峰值 RSS **1725 MB → 325 MB**（红证门槛 512 MB）。

**验证**：`sh190_emit_rss.sh` 通过；`check-seed` 两轮逐字节；`g1`、`source_audit`（0 over baseline）、`libc-ratchet`、`dogfood_metrics`（栈数组使 C 风格 `fixed_buf`/`array_field` 上升，按 battle A 的"按设计变更域"重写基线）、p88（`emitted_after` 193619）、`check-all` 16 硬门禁通过。

**遗留**：B 路线（scratch mark/reset）未启用；若后续再出现峰值回涨，按 battle 后半段独立开卡。

## 验收第二条（2026-12-22）

卡面第二条「大输入压力测试（合成 10× 自举语料）RSS 有界」已补：`test/ast/sh190_emit_rss_stress.sh`（`36113e206`）以 2,800 行单元素材测峰值。

| 编译器 | 峰值 RSS |
| --- | --- |
| 修复前（`l65v`） | 93 MB |
| 修复后（`s189b`） | 15 MB |

两者均 ≤ 1024 MB 门槛，故该夹具是**回归保护**而非红证——如实记录，不声称它证明了本卡的修复效果（本卡的红证是 `sh190_emit_rss.sh`，1725→325 MB）。

## 回归修复（2027-01-02，队列 SH-190 / FMT-LOCK2 穿插）

FMT-LOCK2 穿插期按卡面复跑验收夹具时，HEAD 的峰值 RSS 已回涨到门槛之上：

- 红基线 `005a55e80`（`bootstrap/ct-ast` 冻结 seed 构建的 ct-ast）：
  `bash test/ast/sh190_emit_rss.sh .temp/ct-sh190`；
  原始输出 `self-host emit peak RSS: 601 MB` / `FAIL sh190: self-host emit peak RSS 601 MB exceeds 512 MB`；
  退出码 `rc=1`（`baseline: 005a55e80`）。
- 归因（malloc/返回地址探针，t=100s live 597 MB）：`source::ct_scratch_fmt`
  以 1024 B 为底 `malloc` 后 `keep` 到进程结束，热调用点
  `tc_expr_member_or_arrow`（151,596 次 ≈ 155 MB）、`needs_layout`（89,325 次 ≈ 91 MB）、
  `preemit_insts_for`（41,740 次 ≈ 42 MB）、`keep_digest`（36,585 次 ≈ 37 MB）等；
  另有 emit 临时缓冲仍每次/每方法入 scratch 64 KiB：
  `EmitWriters::emit_value_for`（6,901 次）与 `ShellWriter::impl_emit_method_inner`（730 次）。
- 修复（承 battle `sh190-scratch-scope` 裁决 A「先逐点栈化/精确分配并逐点测量，达标即收口」）：
  1. `source/Sh.h.ct` `ct_scratch_fmt`：`vsnprintf(NULL, 0)` 求长后按 `n+1` 精确分配，仍 `keep`（生命周期不变）；
  2. `emit/EmitWriters.h.ct` `emit_value_for`：64 KiB 缓冲移入仅 slice 分支使用的栈数组；
  3. `emit/ShellWriter.type.ct` `impl_emit_method_inner` / `impl_emit_one`：`cuse` 改栈数组。
  4. seed 重签（129 `.c` + 132 `.h` / 152,994 行）；census、libc-ratchet 与 d2-tags pin 同步
     （只降不增：Sh.h.ct realloc 3→2、d2 C 3→2）。
- 绿证（同一夹具、默认 `seed-ct.sh build` 二进制）：
  `bash test/ast/sh190_emit_rss.sh .temp/ct-final2` → `self-host emit peak RSS: 199 MB` OK（O2 构建 214 MB）；
  `bash test/ast/sh190_emit_rss_stress.sh .temp/ct-final2` → `2800 lines, peak RSS 15 MB` OK。
  （seed 已 rebase 到 `53e7429ec`（含 D4a Parser 簇）后重签并复测；日志 `.temp/rss-final2-default.log`。）
- 门禁：g0/g1/g2/g4/g6/g8/g9、`ratchets`（charstr/libc/d2/adt/trait）、dogfood_metrics、
  ws-scope（domain=multi）、check-docs 绿。
  `check-seed` 以 `CC=clang CFLAGS="-O2 -Wall -Wextra -std=c99 -Wno-parentheses-equality"` 跑：
  OK（129 `.c` + 132 `.h`，两轮 rebuild byte-identical，日志 `.temp/check-seed2.log`）；
  **默认 clang CFLAGS 下的 warning-free 子项为红**（seed 有 27 条既有 `-Wparentheses-equality`，
  HEAD `005a55e80` 逐字同数，非本次引入；`tools/check.sh g7` 的 `check-warnings` 同因，Linux GCC 口径不变）。
