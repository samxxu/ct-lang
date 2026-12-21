# SH-172 · 指针星链 O(N²) 内存

| 项 | 值 |
| --- | --- |
| 模块 | semantics / types |
| 严重度 | **P2（DoS）** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | SEC 批 01-27～02-02（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-5 |

## 现象

`int ***...*p` 每层构建/驻留中间类型字符串：

- N=10k：114MB；
- N=20k：354MB → OOM；
- 20KB 源码可耗尽 350MB 限制。

## 验收

- 指针层数有上限或增量构建；
- 20KB 输入不 OOM；
- 合法类型输出不变；
- 加规模基准。

## 复现与定位（DEV，2026-12-21）

- 复现（峰值 RSS）：5000 层 32.0MB、10000 层 114.6MB、20000 层 462.3MB、40000 层被拒绝（3MB）。斜率呈 N²。
- 红证：`test/ast/sh172_pointer_star_memory.sh`（`baseline: 87e5aa780`；10000 层须在 2000 层的 8 倍内）。
- 已排除：`parse_type` 的连续 `*` 追加（把连续星号合并成一次 run 后内存**无变化**，改动已回退）；`type_append` 本身写的是调用方缓冲，不随层数复制。
- 采样显示分配落在 `parse_program → parse_decl_node` 一侧，但未锁定具体拷贝点；需 malloc 采样或按 N 逐段二分才能定位。
- 结论：本轮不盲目改实现；需要专项剖析后决定（上限拒绝与线性化两条路线）。内存 20000 层 462MB 但仍在 350MB 以上界线，**当前不 OOM 崩溃**，属 P2 债。

## 处置（DEV，2026-12-21）

- 定位：采样显示热点在 `parse_decl_node → ct_internf`；根因是 `Stmt.h.ct` 的 `for (si...) typebuf = ct_internf("%s *", typebuf)`——每多一个 `*` 就把整串类型重新复制并重哈希一次，`int ****...*p` 因此 O(N²)。
- 修复：改用 `source::TextNs` 构建器一次拼出 `base + " *"×stars` 再 intern（保留旧拼写：星号前有空格、末尾无空格），不再逐层复制。
- 效果（峰值 RSS）：5000 层 32.0MB→**4.3MB**、10000 层 114.6MB→**4.4MB**、20000 层 462.3MB→**4.6MB**（线性）。
- 红证：`test/ast/sh172_pointer_star_memory.sh`（`baseline: 87e5aa780`；10000 层超 2000 层 8 倍）。
- 绿灯：夹具 3/3；`check-seed` 两轮逐字节；`g1`、`type_cap_report --check`、p88（`emitted_after` 193453）、`check-all` 16 硬门禁通过。
