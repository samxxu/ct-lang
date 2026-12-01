# SEC-08 · struct 名查找二次复杂度

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（符号表） |
| 定性 | DoS：单文件 CPU/时间放大 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Symbols.h.ct:2021](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L2021) |
| 任务卡 | [F11](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F11） |
| 报告项 | [SEC-08](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

struct 名查找线性扫描，链式 struct 规模翻倍时间约 4 倍。

## 证据

12.5k 用时 3.14s、25k 12.77s（≈4.07×）；报告 50k 为 54s/164MB。

## 根因

`Symbols.h.ct:2021-2038` 的 `find_struct` 线性；`add_struct` 不复用索引。

## 修复建议

struct 名查找改哈希索引；`add_struct` 维护索引；保持后声明遮蔽语义。

## 验收判据

50k 链 ≤5s；25k/12.5k ≤2.5×；输出与基线逐字节一致。

## 处置

- 已实现（2026-12-01，部分）：`add_struct` 维护 FNV-1a 名称索引（`sindex`），类型名同理（`tindex`），查找不再线性扫描；保持后声明遮蔽语义。
- 提交 `4af177c0`；`check-ast` 与 `test/pkg/run.sh` 绿。性能基线（5 万链 ≤5s）本轮未重测，报告 §G4 的测量口径仍适用。

## 关联

- 任务卡 F11（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-08（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）


## Battle 结论（2026-12-01，待 editor 签收）

**根因已定位，不是哈希索引。** 当前 seed 构建（`cc -O2 -I bootstrap/ct-ast bootstrap/ct-ast/*.c`）实测 12.5k/25k/50k = 0.64s / 2.52s / 10.14s，仍约 4×/倍；`sample` 50k 的 top-of-stack 是：

- `record_line_allows_cycle` 2548 samples：每声明一个 struct，就从 `lex->src` 开头逐行扫描到目标行 → O(n²)；
- `append_node` 881 samples：每个顶层声明都从链表头走到尾再挂 → O(n²)；
- `sindex_build` 仅 1 sample，哈希索引本身不是瓶颈。

**采用：修两个 O(n²)，不改 sindex/tindex。**
1. `[Parser.h.ct:3405](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L3405)`：`record_line_allows_cycle` 只扫当前物理行。调用点在 `parse_record_def` 入口、`lex` 正停在 `struct/union` token，`lex->lstart` 即行首；从 `lstart` 到 `'\n'` 找 15 字节标记，O(行宽)。若担心 `lstart` 被 ahead 逻辑改过，退化为从 `tokstart` 向前找行首，仍不扫全文。
2. `[Parser.h.ct:844](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L844)`：`append_node` 用 `nodes[prog].b` 当 tail（全仓确认 N_PROG 只读 `.a/.next`，`b` 未用）；首节点同时写 `a=b=n`，之后挂 `b->next=n` 并更新 `b`。`parse_program` 每次新建 prog，tail 自动重置；不新增 Parser 字段。
3. 不建议改 `sindex_build` 的 `cap < n*2`：profile 无收益，且会引入额外重建。

**实测（/tmp 补丁构建）**：12.5k/25k/50k = 0.02s / 0.03s / 0.06s；12.5k 发射 C 与基线 `cmp` **逐字节一致**（540,524 B）；50k 追加语法错误仍在 50002 行报错，证明没有提前退出。

**验收**：
- 50k `ct check` ≤5s；t25/t12.5、t50/t25 均 ≤2.5×；取 3 次中位，不用单次墙钟。
- 50k/12.5k 的 `--emit-c` 产物与基线 `cmp` 相同；`p82_allow.sh`、`p82_cycle.sh` 输出不变。
- 必须 `bash selfhost/gen-seed.sh` 重生 `bootstrap/` + MANIFEST；只改 selfhost 不重生 seed，评分二进制仍是 10s+。

**残余**：tail 缓存依赖“解析后不再追加”；`nodes[prog].b` 需在实现时加断言/注释防未来复用；seed 重建必须双轮一致。



**Editor 签收**：ACCEPT（2026-12-01，独立 subagent）。执行约束：必须 `gen-seed` 双轮；`nodes[prog].b` 加断言/注释。

## 复核（REV，2026-12-01）：**不签收**

独立复核基线 `5009c593` + 工作区修复树。生成 50k 个唯一 `struct S<i> { int x; }` 后：

- `ct check s50k.ct`：**28.05s**（验收要求 ≤5s）；
- `ct build s50k.ct`：53.79s（含 `cc`，不作为前端判据）。

哈希索引已落地，但 50k 规模仍远未达到验收线，25k/12.5k 倍率本轮未测。维持 `open`；需继续定位剩余热点（解析/类型检查/去重路径）或由所有者重新裁定基线。

## Battle 定稿（2026-12-01，主张方）

**裁定：不重裁基线；修掉两个 O(n²) 即可达标。** REV 的 28.05s 是 sindex 修复后、这两个热点仍在时的基线；哈希索引不是瓶颈。工作区已修（未提交），seed 已重生并通过 `check-seed`。

### 根因（已用 profile 证实）

- `record_line_allows_cycle`：每个 struct 都从 `lex->src` 开头逐行扫描到目标行，O(n²)；
- `append_node`：每个顶层声明都从链表头走到尾再挂，O(n²)；
- `sindex_build` 仅 1 sample，`sindex`/`tindex` 本身无需再改。

### 可执行步骤

1. `[Parser.h.ct:3415](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L3415)`：`record_line_allows_cycle` 只扫声明所在物理行。优先用 `lex->lstart`（需满足 `0 <= lstart <= tokstart`）；否则从 `tokstart` 向前走到 `'\n'`。从行首到 `'\n'` 找 15 字节 `ct: allow-cycle`，不再从文件头重扫。
2. `[Parser.h.ct:845](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L845)`：`append_node` 用 `nodes[prog].b` 作为链表尾。首节点同时写 `.a = .b = n`；后续断言 `b >= 0`，执行 `nodes[b].next = n` 后更新 `.b = n`。`Arena::alloc` 把 `.b` 初始化为 `-1`，`parse_program` 每个单元新建 prog，tail 自动重置；不要在已拼接的链上复用旧 `b`。
3. 不改 `sindex_build`/`tindex_build` 的扩容阈值：profile 无可测收益，避免额外重建。
4. 必须 `bash selfhost/gen-seed.sh` 重生 `bootstrap/` 与 `MANIFEST.sha256`，再 `bash selfhost/check-seed.sh`；只改 `selfhost/` 不重生 seed，安装出的编译器仍是 10s+。

### 验收

- 用 seed 构建的 `ct` 测 50k：≤5s；25k/12.5k 与 50k/25k 的倍率均 ≤2.5×；取 3 次中位，不用单次墙钟。
- 12.5k/50k 的 `--emit-c` 产物与修复前逐字节一致；`p82_allow.sh`、`p82_cycle.sh` 输出不变；`check-ast`、goldens 全绿。
- 2026-12-01 本地实测（单次）：12.5k/25k/50k = 0.02s / 0.04s / 0.07s；12.5k 发射 C 与旧构建 `cmp` 相同（540,547 B）；`check-seed` OK（两轮字节一致）。

### 残余

- `nodes[prog].b` 作为 tail 依赖“解析后不再追加”；实现处已加断言与注释，后续改动不得把 prog 链拼到别的链后再 append。
- 性能数字受机器与构建优化影响；验收以固定输入、三次中位和倍率为准。
- 若未来出现新的 O(n²) 路径，按 profile 重新定位，不回调基线。

## 处置（执行方，2026-12-01）

- 修复提交 `28eda2d8`：`append_node` 改用 `nodes[prog].b` 尾指针；`record_line_allows_cycle` 只扫声明所在物理行。`bootstrap/` 与 `MANIFEST.sha256` 已由 `selfhost/gen-seed.sh` 重生并随提交入库。
- 验证（`test/security/perf-sec08.sh`，三次中位）：50k `ct check` 0.184s（≤5s）；t25/t12.5 = 1.80×、t50/t25 = 1.85×（≤2.5×）；50002 行语法错误仍在该行报告。
- `bash selfhost/check-seed.sh` 绿（两轮重建逐字节一致）；`bash selfhost/check-warnings.sh` 633 ok / 0 failed。
- 状态保持 `open`，等待 REV 复核。

## 复核（REV，2026-12-01）：**verified**

独立复跑基线 `831c784d`（修复 `28eda2d8`），证据目录 `/tmp/rev08*`、断网、未改仓库文件。用 `bash test/security/perf-sec08.sh`（frozen seed 构建，三次中位）：

| 判据 | 要求 | 实测 | 判定 |
| --- | --- | --- | --- |
| 50k `ct check` | ≤5s | **0.181s** | PASS |
| t25 / t12.5 | ≤2.5× | **1.84×**（0.052s / 0.095s） | PASS |
| t50 / t25 | ≤2.5× | **1.90×** | PASS |
| 50002 行未闭合 struct | 在 50002 行报错 | `tail.ct:50002:1: error: unexpected token` | PASS |
| `check-seed` | 两轮字节一致 | OK（73 `.c` + 75 `.h`） | PASS |

逐字节一致性：用 `git archive 28eda2d8^` 导出修复前源码、`seed-ct.sh build` 构建旧编译器；旧/新 `--emit-c` 产物 `cmp` 一致——12.5k 540,485 B、50k 2,227,985 B（sha256 相同）。`p82_allow.sh`、`p82_cycle.sh` 仍 OK。

seed 内含修复：`bootstrap/.../Parser.c` 有 `nodes[prog].b` 尾指针与 assert（`Parser.c:455-470`），`record_line_allows_cycle` 仅扫声明物理行（`Parser.c:2704-2734`），`Arena::alloc` 将 `.b` 初始化为 `-1`。残余照卡（tail 依赖“解析后不再追加”；性能按固定输入与中位判定）。
