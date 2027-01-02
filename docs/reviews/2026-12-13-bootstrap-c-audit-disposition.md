# Bootstrap C 审计处置（2026-12-13）

| 项 | 值 |
| --- | --- |
| 对象 | 外部《Bootstrap Seed C Code Review Report》（`bootstrap/ct-ast/` + MANIFEST） |
| 报告基线 | `cdaad5296`（`ct v1.7.11`，248 文件，8.91 MB / 267,276 行） |
| 报告环境 | Debian 12 x86_64，GCC 12.2.0，1 vCPU，954 MiB RAM |
| 本地核查环境 | macOS（Apple clang 21），同基线 + 当前 worktree 双版本复测 |
| 处置决定 | [D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md)（USER 2026-12-13 签） |
| 立案 | SH-183～192（10 张新卡）+ SH-155 / LANG-64 证据回填 |

## 1 报告结论（原样概括）

结构性纪律与安全面良好：manifest/shim 完整、格式串卫生 0 警告、
`gcc -fanalyzer` 0 发现、`system()` 全站单引号转义。发现 5 P1 / 7 P2 / 3 P3。

## 2 事实核查（13 项抽查）

| # | 报告发现 | 核查方式 | 结论 |
| --- | --- | --- | --- |
| R-1 | P1-1 scratch 无界增长 → 718 MiB OOM | 同基线同命令本地实测 | ⚠️ 机制属实（keep-all + 仅 `main.c:707` 退出释放 + 64 KiB/次）；**量级不可复现**：峰值 RSS ≈ 101 MiB、11.5s、rc=0（基线与当前一致）；完整 check-seed（两轮 fixpoint + 6 负例）全绿 |
| R-2 | P1-2 StmtMatch `-Wformat-truncation`（GCC 12） | 读码 + clang 编译 | 引文属实（`StmtMatch.c:987/1025/1033`）；clang 0 警告；GCC 12 待复核 → SH-191 |
| R-3 | P2-2 `#line` 漂移 | 机制比对 | 属实（仅顶部一条 `#line 1` + ~550 行前置声明）；证据回填 LANG-64 |
| R-4 | P1-4 Cache `" A0"` 中段截断 | 读码 `Cache.c:600` | ✅ 确认 → SH-183 |
| R-5 | P1-5 realpath 4096 栈缓冲 + shim 重复 | 读码 `ModuleBoundary.c:712-713` | ✅ 确认 → SH-184 |
| R-6 | P2-1 ct_runtime 缺 LICENSE.EXCEPTION | `head` 对比 | ✅ 确认 → SH-185 |
| R-7 | P2-5 rtag 未初始化 | 读码 `EmitWriters.c:6152` | ✅ 确认 → SH-186 |
| R-8 | P2-7 PkgStore 无 ferror | grep 全文件 0 处 | ✅ 确认 → SH-187 |
| R-9 | P1-3 Vec::push 无上限 | 读码 `ct_runtime.c:622/709`（set guard `:585`） | ✅ 确认 → SH-188 |
| R-10 | P2-3/P2-4 空结构体 + `foo()` 原型 | 读码（多行形式 `main.c:561-562`） | ✅ 确认 → SH-189 |
| R-11 | P3 前置声明 38% / `__ct_*` / attribute / CT_ROR | 计量（本地 1,834 vs 报告 1,860） | ✅ 量级一致 → SH-192 |
| R-12 | PASS 类：manifest/shim/格式串/system 转义 | 本地 check-seed + grep | ✅ 与本地一致 |
| R-13 | 基线 commit | `git log cdaad5296` | ✅ 存在（12-12 docs 提交） |

## 3 本地复现模拟记录（R-1 证据）

```console
$ cc -O1 -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ct-seed
$ /usr/bin/time -l /tmp/ct-seed build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/out
        12.12 real        10.93 user         0.74 sys
        105889792  maximum resident set size        # ≈ 101 MiB，rc=0
$ git archive cdaad5296 ... && cc -O1 ... -o /tmp/ct-seed-base   # 报告基线原样提取
$ CT_CORE_DIR=... /usr/bin/time -l /tmp/ct-seed-base build --emit-c ...
        11.47 real        10.55 user         0.70 sys
        105824256  maximum resident set size        # ≈ 101 MiB，rc=0
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

对照报告：其环境 109.3s user CPU（本地 10.5s，≈10 倍慢）、954 MiB 容器、
718.2 MiB RSS OOM。量级差异判定为环境特异（分配器/cgroup/缓存路径），
机制层面的无界增长仍值得按设计改进处理（SH-190，触发式定性）。

## 4 元发现

`check-seed.sh` 的 warning-free 门未钉工具链：clang 绿、GCC 12 可能红（R-2）。
跨编译器结论不可迁移；SH-191 复核时一并评估 CI 工具链钉。

## 5 立案与窗口

见 [D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md) §2/§3 与 [master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) §5.2/§5.3：
快赢包 01-13～14（GATE-SEC 窗前置段）、SH-189 02-07～08、SH-190/191/192 触发式。
