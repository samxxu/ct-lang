# REF-3 O1 · `PkgInstall` 对象化执行报告

| 项 | 值 |
| --- | --- |
| 范围 | O0-b 设计的 M0–M5（`ct_GitFetcher` / `ct_InstallPlanner` / `Installer`） |
| 基线 | `7a65e7797`（O0-c 通过，v1.3.7） |
| 分支 | `issue/ref3o1` |
| 性质 | 每步一个提交、可单独 revert；不改 C ABI、用户语法、诊断、lock 字节 |
| 验收 | `python3 test/ref3/check_install_object.py`、`test/pkg/run.sh`（168）、`selfhost/check-all.sh`、seed 两轮 |

## M0 红（结构 + 6 个行为 characterization）

`test/ref3/check_install_object.py` 落库时，在基线 `7a65e7797` 上运行：

```console
$ TMPDIR=.temp/o1work/tmp python3 test/ref3/check_install_object.py
== structure (stage 4) ==
  info  baseline: 10 free function(s); pkgo_fetch_git = 396 lines
  info  Pkg fields: owned, lock, lockcap, locklen, nlocks, seen, recs, reccap, nrecs, quiet, json, force, refresh, giterr, giterrcap, check_requires, index, have_index, prog, version
  FAIL  M2 ct_GitFetcher record exists
  FAIL  M2 ct_GitFetcher has the six fetch steps: missing fetch, ensure_cache, sync, pick_tag, checkout, resolve_commit
  FAIL  M3 ct_InstallPlanner record exists
  FAIL  M3 ct_InstallPlanner methods: missing classify, split, resolve, seen_add, depth_ok, range_ok
  FAIL  M3 pkg_index_lookup takes the index path explicitly
  FAIL  M4 PkgInstall has no `int unused` shell
  FAIL  M4 PkgInstall methods are an impl
  FAIL  M4 no free functions in PkgInstall.h.ct (10 -> 0): pkgo_fetch_git, pkgo_get_git, pkgo_get_spec, pkgo_get_one, pkgo_remember_dep, pkgo_get, pkgo_install, pkgo_get_main, pkgo_install_main, pkg_migrate
  FAIL  M4 Installer method `get` exists
  FAIL  M4 ct_pkg_* constructs the Installer
  FAIL  M5 Pkg holds only owned/prog/version: lock, lockcap, locklen, nlocks, seen, recs, reccap, nrecs, quiet, json, force, refresh, giterr, giterrcap, check_requires, index, have_index
  FAIL  M5 Installer owns lock/report records
  ok    M2 every fetch step is <= 120 lines
== behaviour ==
  ok    ct-ast builds from the frozen seed
  ok    S1 directory source: recursive rows, store, default report
  ok    S2 git source: tag/commit/digest lock row and store
  ok    S3 seen: a dependency cycle stops after two rows
  ok    S4 depth bound: hard error before fetch/store
  ok    S5 failed get: ct.lock byte-identical, nothing stored
  ok    S6 default / -q / --json report bytes
check_install_object: FAIL (12 of 20)
```

- 红：`pkgo_fetch_git` 396 行、10 个 `pkgo_*`/`pkg_migrate` 自由函数、`PkgInstall { int unused; }`、`Pkg` 20 字段。
- 绿（characterization）：6 条行为在基线上全过，之后每一步必须保持逐字节一致。
- 该测试的阶段开关 `--stage 1..4` 让 M2/M3/M4/M5 各自单独转绿；默认 `--stage 4` 是最终形态。

## M1 记录对象（lock/recs）

- `PkgText.h.ct` 新增 `pub struct ct_LockBuffer { char *buf; int cap; int len; int rows; }`
  与 `pub struct ct_RecBuffer { struct PkgRec *buf; int cap; int n; }`；`struct Pkg`
  暂时内嵌这两个记录（M5 删除）。
- `PkgLock` 的 `pkgo_lock_reserve` / `pkgo_recs_ensure` 改为接收记录指针
  （`struct ct_LockBuffer *` / `struct ct_RecBuffer *`），不再读 `struct Pkg` 的四个字段；
  所有调用点改为 `&self->lock` / `&self->recs`。字节布局、增长规则与 CAP_LIMIT 不变。
- 验证：`test/pkg/run.sh` **168 passed**；`selfhost/check-seed.sh` 两轮逐字节相同；
  `selfhost/check-ast.sh` 仅两项环境/度量失败（TMPDIR 为相对路径、`p88_metrics`
  的 emitted C 行数 pin），改用绝对 TMPDIR 并刷新 pin 后两项单独复跑绿；
  其余 1857 项全绿。`docs/history/p88_metrics.md` 的 `emitted_after`
  由 152128 更新为 152372（源码增加两个记录带来的必然漂移）。

## M2 `ct_GitFetcher`（396 → 6 步）

- 新增 `ct_Cache` / `ct_Fetched` 记录、`GitFetcherOps` trait 与
  `pub struct ct_GitFetcher`（`arena` / `err_path` / `refresh` / `available`）。
- 396 行 `pkgo_fetch_git` 拆为 `fetch`（79 行）编排 + `ensure_cache`（104）/
  `sync`（112）/ `pick_tag` / `checkout` / `resolve_commit`，每步 ≤120 行；
  `fetch` 只到 `ct_Fetched`，不写 store/lock（G7 之后的记账仍在调用方）。
- `giterr`/`giterrcap` 从 `Pkg` 移入 `ct_GitFetcher`；`PkgGit` 的
  `pkgo_git_run` / `pkgo_git_pick_tag` 改为显式接收 stderr 路径（内部签名，
  不改 `ct_pkg_*` C ABI）。`refresh` 仍是命令模式，由调用方传入 `init`。
- 验证：`test/pkg/run.sh` **168 passed**；`check_install_object --stage 1`
  **OK (12 checks)**（含 6 条 behavior）；`check-seed.sh` 两轮逐字节相同；
  `p88_metrics` 的 `emitted_after` 152372 → 152848 并复跑绿。

## M3 `ct_InstallPlanner`

- 新增 `PlannerOps` trait 与 `pub struct ct_InstallPlanner`：`seen`（完整身份
  `<publisher>/<name>`）、`index`/`have_index`、`depth_max`；文件内一个
  `static struct ct_InstallPlanner g_plan` 由 `pkgo_get` 初始化（P7：`migrate`
  不碰它）。
- 方法：`classify`（DIR/URL/INDEX/OFFICIAL 一次判定，P1）、`split`、`resolve`
  （DIR 的 file:// / 绝对 / 相对解析）、`seen_add`（I3/P2，先 seen 后递归）、
  `depth_ok`（P3）、`range_ok`（P5）、`index_path`（P6）。
- `pkg_index_lookup` 改收显式 `index` 路径，不再读 `g_pkg.index`；
  `pkg_lock_keep` 改收 `Vec<char *> *seen`，`Pkg.seen` 与 `owned_free` 的释放
  一并移除。
- 验证：`test/pkg/run.sh` **168 passed**（含索引优先级/`CT_INDEX` 用例）；
  `check_install_object --stage 2` **OK (15 checks)**；seed 两轮逐字节相同；
  `p88_metrics` 的 `emitted_after` 152848 → 153066 并复跑绿。

## M4 `Installer`（`struct PkgInstall`）

- `PkgInstall` 从 `{ int unused; }` 变为 Installer：`arena`、`lock`、`report`、
  `plan`、`git`、`force`/`check_requires`/`quiet`/`json`/`inited`；新增
  `PkgInstallOps` trait 与 `impl PkgInstallOps for PkgInstall`。
- 10 个自由函数（`fetch_git`/`get_git`/`get_spec`/`get_one`/`remember_dep`/
  `get`/`install`/`get_main`/`install_main`/`migrate`）改为方法；
  `PkgInstall.h.ct` 的自由函数 **10 → 0**。
- 新增 `init`/`dispose`/`commit`/`lock_append`/`report_append`：I1（1 行 lock
  ↔ 1 条 rec）、I2（store 提交后才记账）、I5（dispose 释放 lock/report/seen）
  收进单一位置；dir/git 两段 60 行近似重复合并为 `commit(kind, …)`。
- `ct_pkg_get`/`ct_pkg_install`/`ct_pkg_migrate` 构造 Installer、调用方法、
  `dispose()` 后再 `pkgo_owned_free(&g_pkg)`；C ABI 签名不变。
- 门禁随对象形状更新（非放宽）：
  - `tools/pkg_layout_check.py`：安装器 10 个名字必须是 `PkgInstall` 方法、
    不得再出现自由函数；`seen` 改为检查 `ct_InstallPlanner`；selftest 从 8
    条负例扩到 **9 条**（新增“安装器自由函数回归”）。
  - `tools/dogfood_baseline.json`：只把 `pkg.vec_op` 从 18 下调到 11（seen
    循环收进 planner，是设计预期的 L2 使用下降）；其余域不动。
- 验证：`test/pkg/run.sh` **168 passed**；`check_install_object --stage 3`
  **OK (20 checks)**；`check-seed.sh` 两轮逐字节相同；`check-ast.sh` 1857 项
  通过，两个探针（pkg_layout / dogfood）按新形状更新后单独复跑绿；
  `p88_metrics` 的 `emitted_after` 153066 → 153129。

## M5 清空壳/字段

- `struct Pkg` 只剩 `owned` / `prog` / `version` 三个字段；`lock`/`recs`/`quiet`/
  `json`/`force`/`refresh`/`check_requires`/`index`/`have_index` 删除。
  连同 M1 的记录化（lockcap/locklen/nlocks/reccap/nrecs）、M2 的
  giterr/giterrcap、M3 的 seen，共移除 17 个字段。
- `PkgInstall { int unused; }` 空壳在 M4 已变为真实字段，M5 不再保留任何
  占位；`PkgInstall.h.ct` 的自由函数 **0**、方法 **30**，全仓自由函数
  **2,530 → 2,520**。
- 设计文档 §6 的 `free_fn_check` 尚未落库（`tools/gates/free_fn_check.py`
  不存在），因此本轮不计它的门禁；`test/ref3/check_install_object.py`
  的 `--stage 3/4` 用结构断言把“单元内自由函数 10 → 0”固定住。
- 附带更新历史审计文档里一个因 `PkgText.h.ct` 缩短而失效的行锚
  （`docs/reviews/2026-11-17-pkg-index-audit.md`），指向 `seen_add` 的现位置。

## 最终结果

### 对象化状态

| 对象 | 落名 | 状态 |
| --- | --- | --- |
| `Installer` | `pub struct PkgInstall` + `impl PkgInstallOps` | 完成：`init`/`dispose`/`commit`/`lock_append`/`report_append` + 10 个原自由函数方法 |
| `GitFetcher` | `pub struct ct_GitFetcher` + `impl GitFetcherOps` | 完成：396 行拆 `fetch`(79) / `ensure_cache`(104) / `sync`(112) / `pick_tag` / `checkout` / `resolve_commit` |
| `InstallPlanner` | `pub struct ct_InstallPlanner` + `impl PlannerOps` | 完成：`classify`/`split`/`resolve`/`seen_add`/`depth_ok`/`range_ok`/`index_path` |
| `Pkg` | `owned`/`prog`/`version` | 完成：3 字段 |

### 不变量落点

- I1/I2：唯一写 lock/rec 的 `lock_append`/`report_append`，只由 `commit` 在
  store 提交成功后调用；`fetch` 不写 store/lock。
- I3：`ct_InstallPlanner.seen_add` 在依赖递归前写完整身份。
- I4：`get()` 重置 lock/report/seen；`--index` 由 per-instance planner 持有。
- I5：`dispose()` 释放 `lock.buf`/`report.buf`/`seen`；文本仍由 arena 统一释放。
- I6/I7：`force`/`check_requires`/`quiet`/`json`/`refresh` 只在 Installer/
  GitFetcher 内；`requires` 在 `commit` 前检查。
- G1–G9：`ct_GitFetcher` 的校验/缓存/来源/err 清理/commit 非空/refresh/digest/
  depth/identity 全部保留在拆分后的步骤里；digest pin 检查在 `commit` 中、
  `pkg_store_commit` 之前。

### 红/绿

| 步 | 提交 | 结构测试 | 行为/回归 |
| --- | --- | --- | --- |
| M0 | `9ca5970a8` | 基线红：12/20 FAIL（10 自由函数、396 行、空壳、20 字段） | 6 条 characterization 绿 |
| M1 | `61872431a` | — | pkg 168、seed 两轮、check-ast 1857 |
| M2 | `6df7d3f03` | `--stage 1` OK (12) | pkg 168、seed 两轮 |
| M3 | `20a351c3d` | `--stage 2` OK (15) | pkg 168、seed 两轮 |
| M4 | `491ab61e6` | `--stage 3` OK (20) | pkg 168、seed 两轮、check-ast 1857（两探针更新后绿） |
| M5 | `8f7dce82a` | `--stage 4` OK (22) | pkg 168、seed 两轮、check-all 10 道硬门全绿 |

### 门禁（M5）

```console
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
# 内含：L0、pkg 168、AST 1857、warnings、semantics、docs、goldens、
# seed 两轮、security 10 PASS、lib contract
$ G7_SANITIZERS=1 bash tools/check.sh g7
g7: OK (secret scan 0 hits; check-warnings green, sanitizers green)
$ bash tools/check.sh g0/g1/g2/g4/g5/g6/g8/g9
全部 OK
$ python3 test/ref3/check_install_object.py
check_install_object: OK (22 checks)
```

`check-sanitizers: OK (712 checks, no sanitizer report)`。

### 未完成/边界

- `free_fn_check`（含 `g1-free`）未落库，故不在本轮门禁里；见 M5 段。
- 设计文档的 M0 “396 行”按函数体计（基线 `pkgo_fetch_git` 47–442），与 O0-b
  表格一致；当前拆出的最大步骤 `sync` 112 行。
- 历史评审文档只修改了失效行锚，未改其审计结论。

## 步骤状态

| 步 | 交付 | 状态 |
| --- | --- | --- |
| M0 | 结构测试 + 6 characterization；基线红证 | 本提交 |
| M1 | `ct_LockBuffer`/`ct_RecBuffer`，`Pkg` 暂嵌 | 已完成 |
| M2 | `ct_GitFetcher`，396 行拆 6 步 | 已完成 |
| M3 | `ct_InstallPlanner`，显式索引路径 | 已完成 |
| M4 | `Installer` 方法化，10 自由函数归零 | 已完成 |
| M5 | 清空壳/字段，`Pkg` 只剩 3 个 | 已完成 |
