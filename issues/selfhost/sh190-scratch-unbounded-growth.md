# SH-190 · scratch 分配器无界增长（自举 RSS 上界）

| 项 | 值 |
| --- | --- |
| 模块 | source / Sh（scratch）、main |
| 严重度 | **P1（定性收口 2026-12-13：Linux 1 GiB 实测 OOM，根因三处实锤）** |
| 状态 | **open** |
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
  修复方向不变（临时缓冲改栈/malloc+free 或按单元 scratch reset），S7 后队列实施（[D-098](../../docs/decisions/D-098.md)）。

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
