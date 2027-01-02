# REF-3 O0-b · `PkgInstall` 对象边界设计

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3` O0-b（不占 phase、不 bump、不打 tag） |
| 状态 | **提交 O0-c 审阅，未签**；未签不得开 O1 |
| 日期 | 2026-12-08 |
| 基线 | 工作树 HEAD `29419e5c0`（v1.3.7 `baa17657c` + O0 排期提交） |
| 性质 | 设计 + 规格；不改源码、不改版本、不打 tag |
| 依据 | [O0-a 审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) · [OO 单元评审](../reviews/2026-12-07-oo-unit-decomposition-review.md) |
| 范围 | `selfhost/ct-ast/pkg/PkgInstall.type.ct` 的 10 个自由函数；`free_fn_check` 规格 |
| 非目标 | 不冻结 600 行例外、不评审代码、不启动 O1 |

## 0 结论

`PkgInstall` 不是“一个太大的文件”，而是一条**有状态的安装工作流**：解析 spec → 取回 → 校验 → 入 store → 记 lock → 报表。它的 10 个函数共享同一组运行状态（lock 缓冲、记录表、seen 集合、模式位），并有跨函数不变量（lock 行与记录一一对应、seen 先于递归、`requires` 先于入 store）。因此边界必须按**状态所有权**划，而不是按行数切。

目标对象三个，全部留在 `PkgInstall.h.ct` 一个单元内（发射器限制：一个类型的 `impl` 不能跨单元，见 `Pkg.h.ct:12-20`）：

| 设计名 | 本单元落名 | 职责 |
| --- | --- | --- |
| `Installer` | `pub struct PkgInstall`（单元主类型） | 一次 `get`/`install`/`migrate` 的运行状态与编排 |
| `GitFetcher` | `pub struct ct_GitFetcher`（`ct_*` 附属记录） | git 取回：缓存、tag、checkout、commit、错误捕获 |
| `InstallPlanner` | `pub struct ct_InstallPlanner`（`ct_*` 附属记录） | spec 分类、索引解析、seen/depth、范围校验 |

`ct_*` 前缀不是装饰：`selfhost/unit-name-lint.sh` 把 `ct_*` 记录当作附属记录，单元仍只有一个主类型；新增两个普通 `pub struct` 会让 `PkgInstall.h.ct` 变成 3 个主类型并红。

**为什么不是文件切分**：见 §4。一句话——`SH-126 B1` 已经把 `Pkg` 切成 7 个单元（`PkgText` → `PkgMeta` → `PkgStore` → `PkgLock`/`PkgGit` → `PkgInstall` → `Pkg`），`PkgInstall` 仍有 10 个 `pkgo_*(struct Pkg *self, ...)` 和 396 行单函数；再切文件只会得到更多“读同一份 `Pkg` 的命名空间”。

## 1 现状证据

| 函数 | 位置 | 行数 | 现在做什么 | 目标 |
| --- | --- | ---: | --- | --- |
| `pkgo_fetch_git` | `PkgInstall.h.ct:47-442` | 396 | 校验 URL、缓存、clone/fetch、选 tag、checkout、commit、manifest、identity、digest、入 store、记 lock/rec | `ct_GitFetcher.fetch` + `Installer.commit_git` |
| `pkgo_get_git` | `:444-476` | 33 | 从 spec 推 publisher/name/url，转 `fetch_git` | `Installer.get_git` + `Planner.resolve` |
| `pkgo_get_spec` | `:478-529` | 52 | 分流：索引 / git / 本地目录 | `Installer.get_spec` + `Planner.classify` |
| `pkgo_get_one` | `:531-653` | 123 | 本地目录的 manifest/digest/store/lock/rec | `Installer.get_one` + `commit_dir` |
| `pkgo_remember_dep` | `:655-757` | 103 | 把 spec 写回 `./ct.pkg` 的 `dep =` | `Installer.remember_dep` |
| `pkgo_get` | `:759-907` | 149 | 重置运行状态、读旧 lock、合并、写 lock、打印 | `Installer.get` |
| `pkgo_install` | `:909-1131` | 223 | 校验 lock、展开 import、拼 `-I`/flags、打印命令 | `Installer.install` |
| `pkgo_get_main` | `:1133-1193` | 61 | `get` 的 argv 解析 | `Installer.get_main`（入口薄壳） |
| `pkgo_install_main` | `:1195-1390` | 196 | `install`/`pkg check` 的 argv 解析与检查编排 | `Installer.install_main` |
| `pkg_migrate` | `:1392-1620` | 229 | v1 lock → v2，写 `c-boundary = allow` | `Installer.migrate` |

现状事实（O0-a 同口径）：单元 1,620 行、10 个自由函数、0 个方法、0 个文件级 `g_*`、0 个静态 helper——除 `pkg_migrate` 直接用 `&g_pkg` 外，其余 9 个都通过 `struct Pkg *self` 读写 `Pkg` 的 20 个字段（`PkgText.h.ct:59-105`）。

必须一起搬的状态（字段 → 目标所有者）：

| `Pkg` 字段 | 现在被谁读写 | 目标 |
| --- | --- | --- |
| `lock` / `lockcap` / `locklen` / `nlocks` | `PkgInstall` 全部 + `PkgLock.pkgo_lock_reserve` | `Installer`（`ct_LockBuffer`） |
| `recs` / `reccap` / `nrecs` | `PkgInstall` + `PkgLock.pkgo_recs_ensure` | `Installer`（`ct_RecBuffer`） |
| `seen` | `PkgInstall` + `PkgLock.pkg_lock_keep` + `PkgText.pkgo_owned_free` | `ct_InstallPlanner.seen` |
| `force` / `check_requires` / `quiet` / `json` | `PkgInstall` | `Installer` |
| `refresh` / `giterr` / `giterrcap` | `PkgInstall` + `PkgGit.pkgo_git_run` | `ct_GitFetcher` |
| `index` / `have_index` | `PkgInstall` + `PkgMeta.pkg_index_lookup`（读 `g_pkg`）+ `Pkg.h` 重置 | `ct_InstallPlanner`，并改为显式传路径 |
| `owned` | 全部 pkg 单元 | 留在 `Pkg`（文本 arena） |
| `prog` / `version` | `Pkg` 入口与报表 | 留在 `Pkg`（启动身份，只读） |

`Pkg` 从 20 个字段缩到 3 个（`owned`/`prog`/`version`）是 O1 的**结果**，不是前置；迁移中每一步都要绿。

## 2 对象边界

### 2.1 `Installer`（`struct PkgInstall`）

**状态**：`struct Pkg *arena`（只用于 `pkg_text_*`/`pkgo_owned_*`，不读业务字段）；`ct_LockBuffer lock`；`ct_RecBuffer report`；`ct_InstallPlanner plan`；`ct_GitFetcher git`；`int force; int check_requires; int quiet; int json; int inited`。

**不变量**：

| # | 不变量 | 违反的表现 |
| --- | --- | --- |
| I1 | 一次成功提交恰好产生 1 条 lock 行 + 1 条 `PkgRec`；成功返回时 `nlocks == nrecs` | 输出与 `ct.lock` 行数不等 |
| I2 | 入 store 成功之后才追加 lock 行与记录；任一步失败，已存在的 `ct.lock` 逐字节不变 | 失败留下半行 lock |
| I3 | 新身份先写入 `seen` 再递归依赖；重复身份直接成功返回，不 fetch、不入 store、不记行 | A→B→A 死循环或重复行 |
| I4 | `get()` 在第一次读 lock 前重置 `locklen/seen/nrecs/nlocks/check_requires`，且 `lock[0]=0` | 同进程第二次命令继承上一次的行 |
| I5 | 所有动态字符串登记在 `arena.owned`；`Installer.dispose()` 只释放自己的 `lock`/`recs`/`seen` 行，`pkgo_owned_free` 最后统一释放文本 | 泄漏或双重释放 |
| I6 | `quiet`/`json` 只改报表；`force` 只把 `requires` 失败降为告警；`refresh` 只影响缓存。四者都不改 store 字节、lock 行、digest | 同一输入输出字节随开关漂移 |
| I7 | `requires` 在入 store 之前检查；`--force` 允许继续但必须打印同一句告警 | 不兼容包先写 store 再报错 |

**协作者**：`Pkg`（文本 arena + 启动身份）、`ct_GitFetcher`、`ct_InstallPlanner`、`PkgStore`（`pkgo_dir_digest`/`pkg_store_dir`/`pkg_store_commit`）、`PkgLock`（lock 行读取/写回）、`PkgMeta`（manifest/identity/range/index）。

**接口**（方法替代自由函数；入口方法保持 argv 解析薄）：

| 方法 | 替代 | 契约 |
| --- | --- | --- |
| `int init(struct Pkg *arena, const char *prog, const char *version)` | `g_pkg` 启动赋值 | 只初始化，不读文件 |
| `int get_main(int argc, char **argv)` | `pkgo_get_main` | 解析 `--index/--force/--refresh/-q/--json` 后调 `get` |
| `int install_main(int argc, char **argv)` | `pkgo_install_main` | 解析 `--force`；保留 `pkg check` 分支 |
| `int get(const char *spec, const char *root)` | `pkgo_get` | 重置 + 合并 + 一次写 lock |
| `int install(const char *prog)` | `pkgo_install` | 零网络、零 store 写入 |
| `int migrate(const char *prog)` | `pkg_migrate` | 独立于 plan；不改 `seen` |
| `int get_spec(const char *spec, const char *base, int depth)` | `pkgo_get_spec` | 分类后转 git/目录 |
| `int get_git(const char *spec, const char *range, int depth)` | `pkgo_get_git` | 解析 publisher/name/url |
| `int get_one(const char *dir, const char *range, int depth)` | `pkgo_get_one` | 目录源；三步：验 manifest → 递归依赖 → 提交 |
| `int remember_dep(const char *spec)` | `pkgo_remember_dep` | 幂等追加 `dep =` |
| `int commit_dir(...)` / `int commit_git(...)` | 两段复制代码 | digest → expect_sha → store commit → `lock_append` → `report_append` |
| `int lock_append(...)` / `int report_append(...)` | 两段内联 | 唯一写 lock/rec 的地方；I1/I2 只在这里守 |

`commit_dir`/`commit_git` 是 O1 的**新增内部方法**，用来消掉两段 60 行近似重复：10 个自由函数全部改为方法，另加 2 个私有方法，净 +2 个顶层函数；若撞 `MAX_FUNCS` 预算，合并成一个 `commit(int kind)`，净 +1。

### 2.2 `ct_GitFetcher`

**状态**：`struct Pkg *arena`；`char *home`；`char *cache_root`；`char *err_path; int err_cap`；`int refresh`；`int available`（git 可用性缓存，首次探测后固定）。**协作者**：`PkgText`（arena/文本）、`PkgGit`（`pkgo_git_run`/`pkgo_sh_quote`/`pkgo_git_pick_tag`）、`PkgMeta`（manifest/identity）；不依赖 `PkgStore`/`PkgLock`。

**不变量**：

| # | 不变量 | 违反的表现 |
| --- | --- | --- |
| G1 | URL 先过 `pkg_url_validate`、再 `pkgo_scrub`，之后才允许拼进任何命令；每个 shell 词过 `pkgo_sh_quote` | 选项注入 / 凭据进 argv |
| G2 | 缓存键是 `$HOME/.cache/ct-pkg/<publisher>/<name>`；同名的不同 publisher 不共用 | 缓存串包 |
| G3 | 已存在的 `.git` 必须 `origin == url`；不等是硬错并给 `rm -rf`/`--refresh` 建议 | 静默复用错源 |
| G4 | `err_path` 在每次 git 调用前任一失败路径都可读；读取后立即 `remove`；成功路径也 `remove` | 凭据留在缓存目录 |
| G5 | checkout/reset 之后 `rev-parse --verify HEAD` 必须给出非空 commit | 空 commit 写进 lock |
| G6 | `refresh` 先删整个 cache 目录再 clone；`fresh` 一旦置位不得回到复用分支 | 半克隆被当有效缓存 |
| G7 | digest 必须等于索引 `expect_sha`（契约 I7）；不等在入 store 前失败 | 装到被篡改的树 |
| G8 | `depth > MAX_PKG_DEPTH` 在联网前失败，且报出包名 | 深链打爆栈 |
| G9 | manifest 的 `name` 必须等于请求名；identity 在依赖递归之前检查；`ct/<name>` 必须是 `publisher=ct` | 错身份入 store |

**接口**：

| 方法 | 替代 | 输出 |
| --- | --- | --- |
| `int fetch(struct ct_Fetched *out, const char *url, const char *name, const char *publisher, const char *range, const char *pin_tag, const char *expect_sha, int depth)` | `pkgo_fetch_git` 的前半 | 缓存目录、tag、commit、manifest 名/版/依赖、publisher、nsroot、digest |
| `int ensure_cache(const char *publisher, const char *name, struct ct_Cache *out)` | 396 行内的路径段 | `cache`/`gitdir`/`out`/`err` 路径 |
| `int sync(int fresh, const char *cache, const char *url, const char *diag)` | clone/fetch/origin/refresh | 0 / -1 |
| `int pick_tag(const char *cache, const char *range, const char *name, char *tag, int cap)` | `pkgo_git_pick_tag` 包装 | tag 或 `-2` |
| `int checkout(const char *cache, const char *tag)` | checkout/reset | 0 / -1 |
| `int resolve_commit(const char *cache, char *out, int cap)` | rev-parse | 非空 commit |

`fetch` 只做到 `ct_Fetched`，不写 store、不写 lock；`Installer.commit_git` 负责 G7 之后的提交与记账。这样 `fetch` 的每一步预计 ≤120 行（`sync` 最大），396 行被拆成 6 个方法；行数是设计目标，不是验收值。

### 2.3 `ct_InstallPlanner`

**状态**：`struct Pkg *arena`；`Vec<char *> seen`（完整身份 `<publisher>/<name>`）；`char *index; int have_index`；`int depth_max`。**协作者**：`PkgMeta`（`pkg_index_lookup`，改显式路径）与 `pkgo_split_spec`/`pkgo_is_git_ref`/`pkgo_range_match`；不依赖 `PkgStore`/`PkgGit`（分类不取回）。

**不变量**：

| # | 不变量 | 违反的表现 |
| --- | --- | --- |
| P1 | spec 形态只由前缀决定一次：`file://`/绝对路径/相对路径 → 目录；`://` → URL；`publisher/name` → 索引；裸名 → 官方回落 | 同一 spec 两次分类不同 |
| P2 | 身份先 `seen` 后递归；重复返回 1（已见），不产生副作用；环在已见节点终止 | 死循环 / 重复安装 |
| P3 | `depth` 每条依赖边 +1；`> depth_max` 硬错，且在 fetch 前 | 深链先联网后报错 |
| P4 | 后序：依赖先提交，依赖者后记行；lock 行顺序 = 提交顺序 | 父行先于子行 |
| P5 | 每个 manifest 版本在入 store 前按 range 校验；不匹配不改该包的 store/lock | 先装后报错 |
| P6 | 索引路径显式：`--index` > `CT_INDEX`；不再从 `g_pkg` 读；`pkg_index_lookup` 改为接收路径参数 | 同进程上一条命令的索引泄漏到下一条 |
| P7 | `migrate` 不走 planner；它有自己的行循环，也不碰 `seen` | `ct migrate` 受 `get` 残留影响 |

**接口**：

| 方法 | 替代 | 说明 |
| --- | --- | --- |
| `int classify(const char *spec)` | `get_spec` 里的 if 链 | 返回 `DIR`/`GIT`/`INDEX`/`URL` |
| `int split(const char *spec, char **path, char **range)` | `pkgo_split_spec` 包装 | 纯解析 |
| `int resolve(const char *spec, const char *base, struct ct_Resolved *out)` | `get_spec` 的索引/路径段 | 只读索引/路径，不 fetch |
| `int seen_add(const char *publisher, const char *name)` | 两处 `seen` 循环 | 1 已见 / 0 新增 |
| `int depth_ok(int depth)` | 两处 `depth > MAX` | 0/1 |
| `int range_ok(const char *range, const char *version)` | `pkgo_range_match` 包装 | 纯 |

## 3 协作图与依赖方向

```text
ct_pkg_get / ct_pkg_install / ct_pkg_migrate   (C ABI, Pkg.h.ct, 不变)
        │  构造 + init
        ▼
struct PkgInstall  (Installer)
   ├── ct_InstallPlanner ── PkgMeta (manifest/identity/range/index)
   ├── ct_GitFetcher ────── PkgGit (run/quote/scrub) ── PkgText (arena)
   ├── PkgStore (digest/commit)
   └── PkgLock (lock rows) ── PkgText (arena)
```

依赖方向仍是 `PkgText ← PkgMeta ← PkgStore ← PkgLock/PkgGit ← PkgInstall ← Pkg`，**不新增单元、不新增 import 边**；`ct_GitFetcher`/`ct_InstallPlanner` 是 `PkgInstall.h.ct` 内的附属记录。

## 4 为什么不是文件切分

1. **发射器规则不允许“一个类型的 impl 分文件”**。`Pkg.h.ct:12-20` 写明：每个 impl 的 vtable 是 `static`，实例的 vptr 初始化只能命名本单元可见的 vtable，所以一个 `struct` 的 `impl` 不能跨单元。按文件切 `PkgInstall` 而不新增类型，等于把 10 个 `pkgo_*(struct Pkg *self, ...)` 挪到多个文件——函数签名、共享状态、跨函数不变量全部不变，只是 import 边变多。
2. **`SH-126 B1` 已经做过一次文件切分**。`Pkg` 被切成 `PkgText`/`PkgMeta`/`PkgStore`/`PkgLock`/`PkgGit`/`PkgInstall`/`PkgIndex` 七个单元，`PkgInstall` 仍是 1,620 行、10 个自由函数、最大函数 396 行（O0-a R1/R3/补充）。文件切分解决了“一个文件太大”，没有解决“对象没有状态”。
3. **这些文件本来一起改**。`docs/planning/ref1-w6-pkg-cochange.md` 记录 `PkgInstall`/`PkgLock`/`PkgText`/`PkgIndex` 的 co-change 比值 1.00；切开会把一次改动变成跨 4 个单元的调用链，正是 B4 要避免的环风险。
4. **不变量是跨函数的**。I1（lock 行 ↔ 记录）、I2（先提交后记账）、I3（seen 先于递归）、I7（`requires` 先于 store）都跨越 `get`/`get_spec`/`get_one`/`fetch_git`/`get_git` 五个函数；按文件切分后没有任何一个单元能单独证明它们。按对象切分则把 I1/I2 收进 `lock_append`/`report_append`，把 I3 收进 `Planner.seen_add`。
5. **状态仍在原处**。O0-a 的 112 处 `g_*`（109 名）、72 个可变态单例说明“搬函数不搬状态”只会让更多单元读同一份状态；`pkg_index_lookup` 就是一个例子：它在 `PkgMeta.h.ct:467` 直接读 `g_pkg.index`。切文件不会让这行消失，只有把索引路径变成 `Planner` 的显式字段才会。
6. **数字也对不上“按文件切”**。1,620 行低于 2,000 行告警线；真正超限的是 396 行的 `pkgo_fetch_git`（SH-137 硬上限 300）和 10 个自由函数。把 1,620 行切成 3 个 540 行的文件，函数体仍是 396 行，自由函数仍是 10 个，`free_fn_check` 的违规数不变。对象化的目标是让 396 行变成 6 个 ≤120 行的步骤方法、让 10 个自由函数变成 0 个。

反事实：若按 3 个文件切分，`free_fn_check` 仍报 10 个自由函数，I1–I7 仍跨单元，import 边 +2；按本设计，`PkgInstall` 的自由函数为 0，I1/I2/I3 落在单一方法内，import 边不变。

## 5 迁移步骤（每步一个提交，可单独回滚）

| 步 | 交付 | 验收 | 回滚 |
| --- | --- | --- | --- |
| M0 | **红**：`test/ref3/check_install_object.py`（结构断言：`PkgInstall` 无 `int unused`、单元内无 `pkgo_*(struct Pkg *self`、`fetch` 每步 ≤120 行）+ 6 个行为 characterization（目录源/git 源/去重/深链/失败 lock 不变/三种报表） | 在 O1 开工基线（O0-c 签字后的 HEAD）上红；贴原始输出 | 删测试文件 |
| M1 | 在 `PkgText` 增加 `ct_LockBuffer`/`ct_RecBuffer`；`Pkg` 暂时内嵌；`PkgLock` 的 `pkgo_lock_reserve`/`pkgo_recs_ensure` 改收记录指针 | `bash test/pkg/run.sh` + `bash selfhost/check-ast.sh` | revert 该提交 |
| M2 | 提取 `ct_GitFetcher`：`pkgo_fetch_git` 的 396 行拆成 `ensure_cache`/`sync`/`pick_tag`/`checkout`/`resolve_commit`/`fetch`；`refresh`/`giterr` 移入对象 | 结构测试 M2 段转绿；pkg 套件 + goldens 逐字节 | revert |
| M3 | 提取 `ct_InstallPlanner`：`seen`/`depth`/`classify`/`resolve`/`range_ok`；`pkg_index_lookup` 改显式索引路径 | M3 段转绿；`ct get` 的索引优先级用例 | revert |
| M4 | `PkgInstall` 成为 `Installer`：lock/recs/modes 移入；10 个自由函数改方法（3 个入口转方法）；`commit_dir`/`commit_git` 去重；`ct_pkg_*` 构造对象 | M0 结构测试全绿；pkg 套件 + `selfhost/check-all.sh` 全绿 | revert |
| M5 | 清理：删除 `Pkg` 的 17 个已搬字段与 `PkgInstall { int unused; }`；`free_fn_check` 对 `pkg/` 开 ratchet（只降不升） | `git diff` 只含 `pkg/`；`tools/check.sh g1`（含 `g1-free`）绿 | revert |

**验收命令（M4 收口）**：

```console
bash test/pkg/run.sh
bash selfhost/check-ast.sh
bash selfhost/check-warnings.sh
bash selfhost/check-goldens-ast.sh <ct-ast>
bash selfhost/check-seed.sh
python3 test/docs/check-docs.py
python3 test/ref3/check_install_object.py
```

`ct_pkg_get`/`ct_pkg_install`/`ct_pkg_update`/`ct_pkg_verify`/`ct_pkg_migrate`/`ct_index_verify`/`ct_index_refresh` 的签名不变（`Pkg.h.ct:1154-1291`）；stdout/stderr 逐字节、退出码、`ct.lock` 七字段、store 布局、digest 不变。`--force`/`--refresh`/`--json`/`-q` 的输出用例进 M0 characterization。

## 6 `free_fn_check` 规格

### 6.1 范围与定义

- 扫描 `selfhost/ct-ast/**/*.h.ct` 与 `selfhost/ct-ast/main.ct`。
- **自由函数** = 顶层 `brace` 上的函数且不在 `impl` 内（与 `tools/p85_inventory.py:find_functions` 的 `kind=="free"` 同口径）。
- `impl` 内的方法与 `static` 方法不在范围；`test/**` 不计入生产面。

### 6.2 标记语法

标签必须紧贴声明的前一行（或在声明行尾），格式：

```ct
/* ct-free: ffi -- 只把 argv 转成一次 Installer.get 调用 */
pub int ct_pkg_get(int argc, char **argv, const char *prog, const char *version);
```

- 类别只能是 `pure`/`factory`/`ffi`/`entry`/`test` 之一；
- `--` 后理由非空、≥8 字符、不得含 `TBD`/`<...>` 占位；
- 一个函数最多一个标签；标签在方法上出现即违规（方法不需要例外）。

### 6.3 例外表

| 类别 | 允许的自由函数 | 机检约束 | 人检（REV） |
| --- | --- | --- | --- |
| `pure` | 只依赖参数、无 I/O、无全局/对象状态、确定性 | 函数体不出现 `g_`、`self->`、`fopen`、`system`、`pkg_text_*`；≤30 行 | 同输入同输出；不读环境变量 |
| `factory` | 构造/销毁一个对象或记录（`*_new`/`*_free`/`*_init`） | 只初始化/释放一个对象；≤60 行；不含业务分支 | 所有权归调用方；失败路径释放完整 |
| `ffi` | C ABI 导出：参数只跨原语/指针，函数体只做转换 + 一次对象调用 | ≤20 行；恰好 1 次对象方法调用；不出现循环 | 签名与 `pub` 头一致；不做业务判断 |
| `entry` | 进程/命令入口：`main`、`*_main`；argv → 对象 | ≤80 行；只解析 argv、调对象；不直接 fopen/system | 选项集合与 help 文本一致 |
| `test` | 只存在于 `test/**` 或测试专用单元 | 不进生产二进制；文件名在 `test/` 下 | 不伪造生产路径 |

判定分工：标签是否存在、类别合法、放置正确、函数体是否超行数、是否引用 `g_`/`self->` 是**机检**；“这个纯函数真的纯吗”“这个 ffi 真的只做转换吗”是**人检**，写进评审报告的未覆盖声明，不声称自动检测。

与 SH-137 现行表的关系：SH-137 只允许 `ffi`/`entry`/回调/测试，`pure`/`factory` 现被要求改为方法；本规格把两者提为**受控例外**（标签 + 人检），属 O0-c Q3 的待签变更，未签前仍按 SH-137 旧表执行。

### 6.4 基线与棘轮

- 首次落地时用 O0-a 的 2,530 个自由函数生成 `selfhost/ct-free-baseline.tsv`：`path<TAB>count`（125 行），文件头写 `# baseline: <sha>` 与生成命令。
- `tools/gates/free_fn_check.py` 三种模式：
  - 默认（gate）：逐单元 `current_count <= baseline_count`；**新增**（计数上升或新增文件）的自由函数必须有合法标签，否则红；
  - `--ratchet`：按 `git diff <baseline-sha>..HEAD` 只检查**新增**的自由函数；存量按计数棘轮；
  - `--write-baseline`：只允许写更小的计数（删除/对象化后的下降），写大即失败并提示“例外走 `ct-free` 标签”。
- 已知限制：同数替换（删一个、加一个未标记的）在计数口径下抓不到；O0-c 决定是否在 v2 升级为“名字集合”基线（2,530 行 TSV）。本规格不把 v1 说成完整覆盖。

### 6.5 输出与退出码

```console
$ python3 tools/gates/free_fn_check.py
selfhost/ct-ast/pkg/PkgInstall.type.ct:47: free function 'pkgo_fetch_git'; add `ct-free: <category> -- <reason>` or make it a method
free_fn_check: FAIL (1 violation, 2530 legacy free functions)
$ echo $?
1
```

- 0 = 通过；1 = 有违规；2 = 用法/扫描错误（文件不可读、基线缺失）；每条违规一行，结尾汇总违规数与存量数。
- 机检只读，不修改文件；`--write-baseline` 是唯一写模式。

### 6.6 挂靠与自测

- 不新增门禁编号：挂在 `tools/check.sh` 的 `g1` 下作为 `g1-free`（设计/接口纪律）；O0-c 若认为应按提交判，可改挂 `g8`，实现不变。
- 负例至少 3 条，进 `tools/gates/free_fn_check.py --selftest`：

| # | 构造 | 期望 |
| --- | --- | --- |
| 1 | 新增未标记自由函数 | 红，报 `add ct-free` |
| 2 | 标签类别写成 `helper` | 红，报非法类别 |
| 3 | 标签理由为空或含 `<...>` | 红，报理由不完整 |
| 4 | 单元计数高于基线 | 红，报 `baseline +1` |
| 5 | 标记在 `impl` 方法上 | 红，报“方法不需要例外” |

正例：`ct_pkg_get` 标 `ffi`、`main` 标 `entry`、`pkg_url_validate` 若保留自由函数标 `pure`（仅示例，实际归类由 O0-c 定）。

### 6.7 非目标

- 不判断“这个函数该不该是方法”的语义，只判断例外是否登记；不替代 600 行规则（两者互补），也不回溯改写存量 2,530 个函数；O1 只让 `PkgInstall` 的 10 个归零。

## 7 O0-c 待决

| # | 问题 | 选项 |
| --- | --- | --- |
| Q1 | O1 范围是 M0–M4 一次收口，还是先 M0–M2（`GitFetcher`）？ | 推荐 M0–M2 先评审模式，M3–M5 同 O1 后续提交 |
| Q2 | 600 行 8 条：全部入门禁，还是只把 #1–#4 列强信号、#8 转函数体规则？ | 见 [O0-a §2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) |
| Q3 | `free_fn_check` v1 计数棘轮是否够，还是直接上名字集合基线？ | v1 先落地，v2 名字集合 |
| Q4 | `ct_*` 附属记录命名是否接受，还是改文件名/主类型？ | 推荐接受：不新增单元、不新增边 |
| Q5 | M1 是否与 M2 合并（跨 `PkgText`/`PkgLock` 的机械改动一次做完）？ | 推荐合并，减少中间态 |

**以上五项未签之前，O1 不开工。**

## 8 不做什么

- 不在本设计里改代码、版本、tag；不冻结 600 行例外表与 O1 范围；不按行数切 `PkgInstall`，不新增 `g_*`、单元或 import 边。
