<!-- SPDX-License-Identifier: MIT; see ../LICENSE.EXCEPTION -->

# test/ — 分层地图

> 中文

`test/` 下每个子目录的**归属层级**、**数据形状**与**驱动脚本**如下。两套负例约定**不同**：
`errors/` 用 `<name>.ct` + `<name>.expected-err`，按 `active`（非零退出 + 位置诊断 + 固定行）
与 `retired`（当前已接受或诊断已与原规则无关）分组，由 `errors/run.sh` 驱动；`ast/errors/`
是 365 个 `.ct`（`ls test/ast/errors/*.ct | wc -l` 实测；362 个裸负例 + 3 个
`p37_sig_*` warning-only），由 `check-ast.sh` 逐个断言「非零退出 + 带位置诊断」。
诊断码不再只靠形状：`test/ast/test28_diag_codes.sh` 用 `--diag-codes` 把 362 个裸负例
逐个与 [`ast/errors/diag-codes.tsv`](ast/errors/diag-codes.tsv) 比对，其中 27 个具体码
同时用 `grep -Fq` 钉关键文案；3 个 `p37_sig_*` 的 `[W-TRAIT-002]` 由
`test/ast/p37_probe.sh` 在 build/compile/check 三路断言。

| 目录 | 层级 | 形状 | 驱动脚本 |
| --- | --- | --- | --- |
| `run.sh` | L0（历史入口） | 现为 gate 1：seed 构建 + `cases/` + 一个示例；L0 十层已随 SH-119 退役，不再驱动 `errors/` | 自身 |
| `unit/` | L0（历史） | 白盒单测 `test_helpers.c`；L0 已随 SH-119 退役，文件保留为历史夹具，不再进 gate 1 | — |
| `cases/` | L0 | golden 正例：扁平文件对 `<name>.ct` + `.expected.c` / `.h` / `.out` | `run.sh` 的 cases 层 |
| `errors/` | L0 历史 / Ct 线驱动 | 负例：扁平文件对 `<name>.ct` + `<name>.expected-err`；`active` 35 组 + `retired` 26 组（理由见 `errors/retired.tsv`） | `test/errors/run.sh`（`check-ast.sh` gate 8）+ `selftest.sh` |
| `archive/` | L0（历史） | Phase 0.3 移出的越位特性 fixture，Phase 2–5 的对差基线，**不跑** | `selfhost/check-archive.sh` |
| `modules/` | Ct 线 | 特性/多单元探针：一目录一用例（输入 + `.expected.*` + 可选 `<mode>.args` 驱动提示，可含 `src/`） | `selfhost/check-ast.sh`、`selfhost/check-archive.sh` |
| `ast/` | Ct 线 | 行为探针 `01..122`（编号有跳号，另有 `loop_*` / `own_shadow_return` 等具名用例；当前共 316 个目录，含 `errors/`；行为探针 315 个；`find test/ast -mindepth 1 -maxdepth 1 -type d` 实测）：一目录一用例（`prog.ct` + `prog.expected.out`）；`ast/errors/` 为裸负例 | `selfhost/check-ast.sh` |
| `patterns/` | Ct 线 | 设计模式用例：一目录一 `prog.ct` + `expected.out`（编译 → 零告警构建 → 运行 → 比对） | `selfhost/check-ast.sh` |
| `bindings/` | Ct 线 | 声明式 C 库 binding 夹具：`mock-hal`（假 HAL，端到端）与 `posix-socket`（shim 演示）；2026-11-13 由顶层 `bindings/` 迁入 | `selfhost/check-ast.sh`、`selfhost/check-warnings.sh` |
| `acceptance/` | 跨层 | 端到端验收清单（`ast_spike.ct` / `ast_parse_spike.ct`）；`PENDING` 属预期、**不阻断** | `test/acceptance/run.sh` |
| `pkg/` | 跨层 | 包管理器 `ct get` / `ct update` / `ct install` / `ct verify` 用例（含比较器范围、显式索引、构建元数据） | `test/pkg/run.sh` |
| `coverage/` | Ct 线（报告型） | gcov 行覆盖：`run.sh` 生成 `summary.txt`/`summary.tsv` 与原始 `.gcov`；`selftest.py` 校验 nightly 接线并能被删除/漏传 artifact 的变异弄红 | `test/coverage/run.sh`、`test/coverage/selftest.py`（`run.sh` 的 coverage 层） |

`run.sh` 现驱动 **seed-built `ct`**；Ct 线（`selfhost/ct-ast/**`）的关卡由 `selfhost/check-all.sh` 聚合，
见 [selfhost/README.md](../selfhost/README.md) 的门禁表。

> **当前实测（2026-11-23，v1.0.0）**：`sh test/run.sh` → `165 passed, 0 failed`；
> `bash selfhost/check-ast.sh` → `1623 passed, 0 failed, 6 skipped`。计数随夹具变化，以命令输出为准。
> **前提（Linux GCC ≥ 8）**：直接跑 `test/run.sh` 可能因 `-Wformat-truncation` 在 L0 零告警项上失败；
> `check-all.sh` 在检测到 GCC 时会自动加 `-Wno-format-truncation -Wno-implicit-fallthrough`。
> 手工直跑时请使用 `selfhost/check-all.sh`，或按 `selfhost/README.md` 说明补这两个 `-Wno-*`。
> 上面的目录/用例数是夹具口径，与这两条 runner 的 passed/skip 不同。

> `*.expected.*` 一律由编译器生成后人工核对，**禁止手写**；只有在确认编译器行为变更是有意为之
> 之后，才重新生成它们（见 [AGENTS.md](../AGENTS.md) §6）。
>
> `--emit-c` 自 [SH-130](../issues/selfhost/sh130-single-file-emit-layout.md) 起有两套 golden：
> 默认多文件（用户 `.c` + `ct_runtime.c/.h`）与 `--emit-c=single`（单文件，运行时段后置）；
> 两套同样必须由编译器生成后人工核对，默认形态的运行时文件按内容哈希入快照。
