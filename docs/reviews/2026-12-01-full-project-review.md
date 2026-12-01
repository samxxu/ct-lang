# ct-lang 全项目评审报告（v1.2.0 · 2026-12-01）

| 项 | 值 |
| --- | --- |
| 基线 | `a00c8037`（v1.2.0；工作区仅有文档/示例改动，代码与 HEAD 一致） |
| 日期 | 2026-12-01 |
| 席位 | REV（只读评审；不改代码、不改测试） |
| 对象 | 编译器 `selfhost/ct-ast` 与 `bootstrap` 种子、`lib/core`、CLI 与包管理器、`test/**` 与门禁、`docs/**`、`examples/**`、`install.sh`/`dist`/CI、性能与规模 |
| 方法 | 6 个独立评审单元 W1–W6 静态走查 + 干净树 seed 自举 + 隔离 PoC（`/tmp`、断网），汇总去重后由 REV 统一裁定 |
| 环境 | macOS 27.2 / arm64；Apple clang 21.0.0；`ct v1.2.0` |
| 结论 | **未发现 P0**；**3 项 P1** 需在 v1.3 前清；主链路门禁可跑且本轮全绿，但安全/性能/负向夹具存在“绿而不阻断”的系统性缺口 |

> 本报告只记录评审结论与证据，不含代码修改。所有命令在隔离临时目录执行，仓库文件未改动。

---

## 0. 结论摘要

**强项**

1. **架构纪律性好**：`selfhost/ct-ast` 72 个单元约 88.8k 行，单元级 import 图 788 条边、**0 环**；`.ct` 源码 **0 处 TODO/FIXME**，473 个 `static` 函数全部被引用；容量常量由 `Limits.h.ct` 单一权威 + 109 处镜像零漂移。
2. **主链路门禁真实可跑且本轮全绿**：`check-docs` OK（4573 链接 / 2310 锚点 / 60 诊断码）；`test/security/run.sh` 10 PASS；`p_sec22` 13/0；`lang46_iface_escape` 15/15；`perf-sec08` 50k 中位 0.21s、倍率 1.72–1.97×；`test/run.sh` 4 套全过。
3. **语言规范与实现抽验一致**：trait 默认方法、泛型单态化、`?`/errdefer、ADT/match 穷尽、`String`/`Str`、`ref`/`out`、切片、`own`/`defer` 共 8 项黑盒验证 8/8 符合。
4. **安全面闭环**：SEC-01…SEC-26 全部 `verified`，`open` 数为 0；安装器具备 tag 白名单、归档 sha256、Ed25519 验签、`tar --no-same-owner` 与符号链接拒绝。
5. **性能线性可控**：50k 唯一 struct 的 `ct check` 中位 0.213s，相邻规模 1.79–2.15×；深嵌套/超大输入均以清晰诊断拒绝，无 SIGSEGV。
6. **文档体系完整**：`docs/**` 552 个 Markdown、约 12.5 万行，21 组中英镜像；抽样 4 条可执行声明全部与实测一致。

**主要风险**

1. **巨型函数与双份语义拉高演进成本**：单函数最长约 1658 行，24/72 文件超 1000 行；LIR 层有 6 处“必须与发射器一致”的镜像谓词。
2. **门禁“绿而不阻断”**：安全回归与性能基准以 `|| true` 只报告；`perf-sec08` 未接任何 CI；`test/errors` 61 组负例没有驱动。
3. **文档/台账存在账实不符**：码表正文计数陈旧、issue 正文与表格状态冲突；英文镜像删掉了中文版的安全警告。
4. **发布“最后一公里”靠人工**：`install.sh` 默认 `ref=v1.1.0`；`packages.yml` 两个 job `if: false` 永久空转；所有 workflow 无总超时。
5. **安全残余 8 项**（均已随卡记录）：检查到删除之间的 TOCTOU、`$top` 链接豁免、跨进程同名碰撞、慢速滴流等。

---

## 1. 评审范围与方法

| 单元 | 范围 | 主要方法 |
| --- | --- | --- |
| W1 架构与代码质量 | `selfhost/ct-ast/**`、`lib/core`、`tools/`、`bootstrap/` | 规模统计、依赖方向、重复/巨函数、全局状态、容量表 |
| W2 语言一致性 | `language-spec`、`diagnostics/codes`、`Diag.h.ct`、`conformance`、`issues/lang` | seed 自举 + 8 条规范黑盒验证 + 码表比对 |
| W3 测试与门禁 | `test/**`、`selfhost/check-*.sh`、`check-all.sh` | 门禁盘点 + 6 道实跑 + 覆盖缺口分析 |
| W4 文档体系 | `docs/**`、`README*`、`examples/README*` | 地图统计、镜像比对、4 条声明实测、新鲜度抽查 |
| W5 工程化/发布/安全 | `install.sh`、`dist/`、CI、`keys/`、`bootstrap`、SEC 卡 | 发布链走查、workflow 审计、残余汇总 |
| W6 性能与规模 | 1k–50k struct、深嵌套、函数/trait 规模 | 三次中位、RSS、倍率、容量余量 |

**未覆盖声明**：未跑完整 `check-all.sh` 与全量 `check-ast.sh`（超出单单元预算）；未实机运行 Renode/QEMU/TSan；未联网验证 CI 远端与签名闭环；性能仅在 macOS + clang + `-O0` 下测量；未逐行通读 72 个编译单元，巨函数/重复结论基于静态扫描与抽样。

---

## 2. 门禁实跑结果

| 门禁 | 结果 | 耗时 | 备注 |
| --- | --- | --- | --- |
| `python3 test/docs/check-docs.py` | **OK** | 3.0s | 4573 链接 / 2310 锚点 / 60 码 / 0 bare CT |
| `bash test/run.sh` | **4 套 passed / 0 failed** | 9.6s | README 中的历史计数已过期 |
| `bash test/security/run.sh` | **10 PASS / 0 EXPECTED-FAIL** | 59.7s | 但 `check-all` 以 `|| true` 调用 |
| `bash test/ast/p_sec22.sh` | **13 ok / 0 failed** | 1.3s | 已接入 `check-ast.sh` |
| `bash test/ast/lang46_iface_escape.sh` | **15 ok / 0 failed** | 2.7s | 已接入 `check-ast.sh` |
| `bash test/security/perf-sec08.sh` | **OK**（1.72× / 1.97×） | 1.9s | **未接入任何门禁** |

> 注意：`bash test/docs/check-docs.py` 会因解释器不匹配失败（rc=2），正确入口是 `python3`；入口文档未说明。

---

## 3. 维度评价

| 维度 | 评级 | 理由 |
| --- | --- | --- |
| 架构与代码质量 | **B** | 零环导入、无 TODO、容量治理成熟；巨函数、AST/LIR 双实现、全局单例拖后腿 |
| 语言规范一致性 | **A-** | 8/8 黑盒一致；码表计数与机制描述陈旧 |
| 测试与门禁 | **B-** | 覆盖面广、探针质量高；三类门禁不阻断，负向断言偏弱 |
| 文档体系 | **B+** | 分层清晰、链接全绿、抽样准确；英文镜像与索引漂移 |
| 工程化与发布 | **B** | 验签/校验链完整；默认 ref 陈旧、packages 空转、无总超时 |
| 性能与规模 | **A-** | 近似线性、护栏清晰；性能门禁未自动化 |
| 安全 | **B+** | 26 卡闭环、残余有记录；残余集中在安装器 TOCTOU 与跨进程边界 |

---

## 4. 发现汇总

### 4.1 P1（3 项）

| ID | 位置 | 证据 | 影响 | 建议 |
| --- | --- | --- | --- | --- |
| FR-01 | `selfhost/ct-ast/frontend/parse/Expr.h.ct`、`backend/lir/Lower.h.ct`、`frontend/module/Module.h.ct` | `parse_postfix` 约 1658 行、`parse_primary` 约 1509、`build_main` 约 1299、`lw_one_stmt` 约 1016；110 个函数 ≥100 行；24/72 文件 >1000 行 | 认知负荷与回归面过大，评审/改动成本高 | 按表达式形态拆子函数 + 表驱动；先拆 `parse_postfix` |
| FR-02 | `backend/lir/Lower.h.ct` | 6 处注释声明“必须与发射器的 `sb_*` 一致”，`lw_tir_rhs_place`/`lw_container_body`/`lw_ret_unsafe_place` 各对应一个发射器谓词 | 两条路径语义漂移时同一程序判定不一致 | 抽共享谓词单元，或加 AST/LIR 对拍 fixture |
| FR-03 | `selfhost/check-all.sh`、`test/security/perf-sec08.sh`、`test/errors/` | 安全套件已 10 PASS 仍 `|| true`；`perf-sec08` 无调用点；`test/errors` 122 个文件（61 组）无任何驱动 | 安全/性能/负向文案回归不会阻断合并 | 安全套件转硬门禁；`perf-sec08` 接入 nightly；恢复或删除 `test/errors` 并订正 README |

### 4.2 P2（10 项）

| ID | 位置 | 证据 | 建议 |
| --- | --- | --- | --- |
| FR-04 | `install.sh` | 默认 `ref=${CT_REF:-v1.1.0}`，而源码/README/dist 均为 1.2.0 | 默认改 1.2.0，并纳入版本一致性门禁 |
| FR-05 | `.github/workflows/packages.yml` | 两个 job 均 `if: false`（第 56、98 行）；全部 workflow 无 `timeout-minutes` | 恢复或删除空转 job；每个 job 设总超时 |
| FR-06 | `docs/diagnostics/codes.md`、`codes.en.md`、`Diag.h.ct` | 正文称 57/48 码、PARSE 20/13，实测各 60 行、PARSE 21；`E-PARSE-020` 一码两义；`E-LOWER-002` 标 retired 仍被引用 | 更新计数并让门禁校验分域计数；拆码、删 retired 分支 |
| FR-07 | `issues/lang/lang-21…`、`lang-24…`、`lang-37…` | 正文仍写 `open`/`reopened`，表格均 `verified` | 以表格为唯一状态源，删除正文旧表述 |
| FR-08 | `test/conformance/` | 40 个文件全为包格式（manifest/index/digest），无语言条款 conformance | 增语言 conformance 子层，或更名以免误导 |
| FR-09 | `selfhost/check-ast.sh`、`test/goldens/ast` | 静态 golden 仅 25 个 cases；347 个 ast 用例为运行比 stdout；365 个裸负例只断言“非 0 + 定位正则” | 扩大静态 golden；负例加诊断码断言 |
| FR-10 | `docs/patterns.en.md`、`README.md`、`examples/README.md` | 英文版删去“接口值是借用视图”警告并称 zero warnings；README 导航指向错误 §；“tour 18 簇 35 样”实际 80 条 | 同步英文警告；修正导航与计数 |
| FR-11 | `issues/security/sec-14/22/24/08/26` | 8 项已记录残余：TOCTOU、`$top` 链接、跨进程同名、慢速滴流、归档 `..`、刷新非原子、tail 缓存、公开构造器 | 逐项排期，优先安装器 TOCTOU 与 `$top` |
| FR-12 | `selfhost/ct-ast/frontend` ↔ `backend` | frontend→backend 40 处（32 个 parse 单元依赖 `backend::mem::Memory`）；backend→frontend 178 处；70 个文件级 `static` 单例 | 把 `Memory`/`MapTable` 下移 shared 层；收敛显式 `Context` |
| FR-13 | `frontend/module/Module.h.ct`、`frontend/mem/Memory.h.ct` | `g_cycle_adj[256][64]` 超限静默截断（漏检循环依赖）；`own_*[4096]` 超限直接 `fail` | 改动态表，超限至少告警 |

### 4.3 P3（12 项，摘要）

- `codes.md` 称“各域 999 兜底”，实际仅 `E-PARSE-999`（FR-14）。
- FR-15（已补证，降级为文档项）：`bool` 原样发射、不注入 `<stdbool.h>`，生成的 C 不自足（`unknown type name 'bool'`）；但这是规范 §4.23 明示的透传设计（“声明原样发射，语义由 C 与对应头文件负责”），不是实现缺陷。真正的问题是 §4.23 的示例自身用了 `#include <stdbool.h>`，而默认 strict 边界禁止 `.ct` 内 `#include`，示例未注明需 `--c-boundary=allow` 或改放 shim。
- 7 处注释仍写“`MAX_FUNCS` 512”，实际已动态增长到 `CAP_LIMIT=65536`（FR-16）。
- 首次 arena 固定约 37 MiB，小输入也占满（FR-17）。
- 50k `ct check` 从 0.181s 漂到 0.211s（+15%），倍率仍线性（FR-18）。
- TSan 仅 2 个夹具；`test/gates` 5 个负例仅 1 个进 CI（FR-19）。
- `check-all.sh` 注释仍称“thirteen gates”，实际 8 道；`test/README.md` 数字过期（FR-20）。
- `bash test/docs/check-docs.py` 入口会失败，文档未注明须用 `python3`（FR-21）。
- `dist` 产物不含 `LICENSE`；`docs/dist.md` 称 11 项实际 13 项（FR-22）。
- `docs/README.md` 评审索引陈旧：`reviews/` 118 份仅注“v0.77 历史”（FR-23）。
- tutorial/spec/guide 有 5 个代码块逐字重复，规范值双维护易漂移（FR-24）。
- `bootstrap/` 121,612 行生成 C 与 `selfhost` 重复约 4.6M，regen 纪律成本高（FR-25）。

---

## 5. 跨维度系统性判断

1. **门禁“绿而不阻断”**：安全、性能、负向文案三类判定已存在，但都不阻断。这是当前最值得先修的系统性问题——它让其余质量结论只能“手动可信”。
2. **单一真相源缺失**：码表计数、issue 状态、README 计数、dist 清单各自漂移；文档门禁只校验链接与码集，不校验计数/状态一致性。
3. **演进成本集中在少数巨型单元与双实现**：巨函数与 AST/LIR 镜像谓词使“改一处、验两路”成为常态。
4. **发布链“最后一公里”靠人工**：默认 ref、空转 workflow、无总超时、许可文本缺失，均属流程而非能力问题。
5. **测试覆盖偏科**：行为级（运行比 stdout）强，静态 golden 弱；语言 conformance 名不副实。

---

## 6. 建议路线图

**立即（v1.2.x 热修）**

- FR-04 默认 `ref` 改 1.2.0；FR-06 码表计数与 retired 码；FR-07 台账状态收敛；FR-21 文档入口。
- FR-03 中“安全套件转硬门禁”与“`perf-sec08` 接入 nightly”成本低、收益最高，建议同批。

**v1.3 前（P1/P2）**

- FR-01 先拆 `parse_postfix`（单点最大）；FR-02 抽共享谓词并加对拍；FR-05/FR-10/FR-11 按卡排期。

**中期（P2/P3）**

- FR-12 分层下移 `Memory`/`MapTable`，收敛全局单例；FR-13 动态化容量表；FR-08/FR-09 补语言 conformance 与静态 golden。

---

## 7. 未覆盖声明

- 未运行 `check-all.sh` 全量、`check-ast.sh` 全量、`check-sanitizers.sh`、`check-tsan.sh`、`test/pkg/run.sh`、`test/fuzz/run.sh`；相关结论来自代码审阅与本轮 6 道实跑。
- 未实机执行 Renode/QEMU/TSan；`check-dist-install.sh` 在 macOS 会 skip。
- 断网，未验证 CI 远端、Renode/FreeRTOS 下载钉扎与发布签名闭环。
- 性能仅 macOS + clang + `-O0`；未测 gcc/Linux、`-O2`、多单元工程与包依赖规模。
- 未逐条复现 45 份 `issues/lang` 与 26 份 SEC 卡；状态统计来自卡片表格，残余项来自卡内自述。

---

## 附录 A · 关键证据

| 证据 | 结果 |
| --- | --- |
| `sh selfhost/seed-ct.sh build /tmp/w6/ct` | 4.13s，产物 2,161,072 B，峰值 RSS 176 MiB |
| 规模测试 1k/5k/12.5k/25k/50k `ct check` 中位 | 0.0124 / 0.0267 / 0.0566 / 0.1014 / 0.2125s |
| 深嵌套 | 表达式 1000 层通过、2000 层清晰拒绝；块 150 层通过、300 层在第 258 层拒绝 |
| 语言抽验 | 8 个条款 8/8 与规范一致 |
| 文档抽样 | tutorial §10.20、guide §1.1、patterns §1、memory-guide §3 均与实测一致 |
| CI 审计 | 4 个 workflow 的 `uses:` 全部钉 40 位 SHA；`permissions` 最小化；`timeout-minutes` 为 0 |
| 发布链 | `bootstrap/MANIFEST.sha256` 148 项校验；seed 双轮字节一致；dist 含 1.2.0 产物与签名 |
