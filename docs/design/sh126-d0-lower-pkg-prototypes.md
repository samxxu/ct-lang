# SH-126 D0 · Lower 数据模型与 Pkg 去 trait 的 `/tmp` 等价原型

| 项 | 值 |
| --- | --- |
| 基线 | `1750f814`（v1.2.5 架构批；Q-7 / SH-127 / SH-128 已合入；`CTC_VERSION` 仍 1.2.4） |
| 对象 | `backend/lir/Lower.h.ct`（6,947 行）的数据模型；`tool/pkg/Pkg.h.ct`（5,682 行）的命名空间 trait |
| 依据 | [OO / 设计模式分析](2026-11-30-selfhost-oo-refactor-analysis.md) §3–§5；[狗粮分析](2026-11-30-selfhost-dogfooding-analysis.md) §6.2（S10/S11）；[SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) |
| 原型 | `/tmp/sh126-d0/`（一次性，不入库）：Lower 旧/新对拍、真实 Pkg 树的去 trait 变换、`FsOps`/`VcsOps` 策略表 |
| 性质 | 设计 + 实测，不改仓内源码；B0 另片实施，B1 本窗口只交设计 |

## 0 结论

1. **Lower 换数据模型是行为差异，不只是搬家**：同一操作序列在容量内决策序列逐字相同；
   差异只有两处，且都是现有缺陷——到固定上限后静默拒绝（`Lower.h.ct:989/1017/1027/1214/2875`），
   以及两个逻辑会话共享 `static struct Lower g_lower`（`Lower.h.ct:359`）互相污染。
2. **Pkg 去 trait 在真实树上可行且行为保持**：45 个方法、251 处调用点机械改写后，
   编译通过，`test/pkg/run.sh` **165 passed / 0 failed**；生成 `Pkg.c` 6,323 → 6,176 行（−147），
   vtable/vptr 引用 246 → 0，`struct Pkg` 少一个 8 字节 vptr。
3. **B0 可机械执行**：把 TIR/LIR 的 `pub struct` 声明搬进 `*Types.h.ct`，函数体多重集不变
   （基线 1,884 个函数体，搬移后逐哈希相同）；`#define` kind 枚举**不能**跨单元，留在行为单元。
4. **B1 不是一个 12 小时片**：101 个函数、45 方法、5 个组件、两张策略表，外加两段提交
   （搬移 + S10）。按 SH-126 的“不半搬”规则，本窗口交设计 + 去 trait 原型，不落半截代码。

## 1 Lower 数据模型原型（S2 形态）

现状（`backend/lir/Lower.h.ct:293–359`）：`struct Lower` 约 50 个标量 +
8 组定长并行数组（`h_map_te/h_map_tmp[256]`、`h_into_*[64]`、`h_temp..h_blk[64]`、
`sb_*[64]`、`p_*[64]`、`cv_*[64]`）+ `static struct Lower g_lower`。

原型把同一组操作写成两份可编译程序（`/tmp/sh126-d0/lower/old.ct` 与 `new.ct`）：

- 旧：`const char *h_map_te[4]` 等固定数组 + `g_lower` 单例；
- 新：`struct HoistSlot` / `struct OwnLocal` / `struct ClosureBinding` 值行 +
  `Vec<…>` + 显式 `struct LowerSession *`。

```console
$ cc -std=c99 -I old_dir old_dir/old.c -o old.bin && ./old.bin > old.out
$ cc -std=c99 -I new_dir new_dir/Vec.c new_dir/new.c -o new.bin && ./new.bin > new.out
$ diff old.out new.out
2,3c2,3
< phase=at-cap 0 1 2 3 -1 n=4 find(e4)=-1
< phase=sessions run1_add=1 run2_add=1 run1_finds_run2=1
---
> phase=at-cap 0 1 2 3 4 n=5 find(e4)=4
> phase=sessions run1_add=0 run1_finds_run2=-1 run2_finds_run2=0
```

**判读**：

| 段 | 旧 | 新 | 结论 |
| --- | --- | --- | --- |
| 容量内 `hoist_put` / `find` | `0 1 2` / `1` | `0 1 2` / `1` | 决策序列逐字相同 |
| 到上限 | 第 5 条返回 `-1`，`n=4` | 第 5 条返回 `4`，`n=5` | 旧形态静默拒绝（S2 缺陷），新形态增长 |
| 两个会话 | `run1` 能看到 `run2` 的局部 | 互不可见 | 旧单例跨会话污染，新会话隔离 |

**目标签名**（与 OO 分析 §5.1 一致）：

```ct
struct HoistSlot { int te; int tmp; }
struct OwnLocal { const char *name; int block; int kind; const char *prefix;
                  int own; int notail; int param; }
struct ClosureBinding { int ci; const char *name; }
struct LowerSession {
    struct TModule *m;
    struct LModule *l;
    Vec<struct HoistSlot> hoist;
    Vec<struct OwnLocal> own;
    Vec<struct ClosureBinding> closure;
    int unit, file, func, mode, forced, hard;
}
```

**成本**：旧形态 8 组数组常驻约 8.4 KB（`256*2*4 + 64*3*4 + 64*6*4 + 64*8*8 +
64*6*4 + 64*3*4 + 64*2*4`，按 LP64 近似）；新形态每会话按实际行数增长，
`Vec` 头 16 B + 行（`OwnLocal` 40 B），空会话只付三个头。代价是每会话 3 次分配，
换来的是去掉上限拒绝与单例污染，并让两个 Lower 会话可并存（D5）。

**迁移步骤**（B4 用，本窗口不动 `Lower`）：① 并行数组 → `Vec<…>`（不拆文件）；
② `g_lower` → 显式 `LowerSession *`；③ 抽 `CleanupPlanner`；④ 按 Expr/Stmt/Types 搬函数。
每步附同一输入的对拍。

## 2 Pkg 去 trait 原型（真实树，S1 形态）

做法：把 `selfhost/ct-ast` 整树复制到 `/tmp/sh126-d0/pkg/tree`，只改 `Pkg.h.ct`：

1. 删 `trait PkgOps { … }`；`struct Pkg { … } use PkgOps;` → `};`；
2. 45 个 impl 方法改写为 `pub <ret> pkgo_<name>(struct Pkg *self, …)`，在 `struct Pkg` 后生成原型；
3. 调用点 `self->m(` → `pkgo_m(self, `、`g_pkg.m(` → `pkgo_m(&g_pkg, `（无参形态单独处理）。

实测：

```console
$ ct-baseline build --c-boundary=allow --emit-c -I tree tree/main.ct -o out
$ echo $?
0
$ wc -l base/Pkg.c out/Pkg.c
    6323 base/Pkg.c
    6176 out/Pkg.c
$ grep -c 'vptr\|vtbl\|vtable' base/Pkg.c out/Pkg.c
base/Pkg.c:246
out/Pkg.c:0
```

| 指标 | 旧（trait） | 新（自由函数） |
| --- | ---: | ---: |
| 生成 `Pkg.c` 行数 | 6,323 | 6,176（−147） |
| vtable / vptr 引用 | 246 | 0 |
| `struct Pkg` 布局 | 含 `__tool_pkg_pkgops_vptr`（+8 B） | 无 vptr |
| 方法调用 | 间接（经 vtable） | 直接调用 |
| 方法数 / 调用点 | 45 | 45 方法、251 处调用点（179 `self->` + 72 `g_pkg.`） |
| 包管理回归 | — | `test/pkg/run.sh` **165 passed, 0 failed** |

**判读**：`PkgOps` 没有接口值调用（`ct_pkg_*` 是唯一跨单元入口），去 trait 只改变
调用形态，不改变 `ct get`/`install`/`verify`/`update`/`migrate` 的任何输出；包测试全绿
证明原型行为保持。真实施时按设计改用 `pkg_*` 命名并同步 `PkgIndex` 边界。

## 3 策略表原型（S5 形态，B1 的 Windows 前置）

`/tmp/sh126-d0/pkg/strat/strat.ct` 用当前 seed 编译并运行：

```console
$ ./strat.bin
/home/me/.ct | C:\Users\me\.ct | git(1) | none(0)
```

`struct FsOps { const char *(*sep)(void); int (*join)(…); }` 与
`struct VcsOps { const char *(*name)(void); int (*avail)(void); }` 可用；调用必须是
`(*fs->join)(…)`。消费者 `cache_path` 不含任何平台分支。B1 用这两张表落 Windows
路径/进程差异，不继续在 5,682 行里加 `#ifdef`。

## 4 B0 设计：TModule / LModule 纯声明搬移

**新单元**：

| 单元 | 内容 | 不搬什么 |
| --- | --- | --- |
| `backend/tir/TModuleTypes.type.ct` | `ct_tspan` … `ct_tmark`、`TModule`（19 个 `pub struct`） | `TK_*`/`VC_*`/`OA_*`/`RT_*`/`TD_*`/`TU_*`/`TY_*`/`SC_*`/`CL_*`/`TS_*`/`TR_*` 宏；`g_tir`；全部 `tmod_*` 函数 |
| `backend/lir/LModuleTypes.type.ct` | `ct_lspan` … `LModule`、`LMapRow`、`LSpellRow`、`LModulePlan`（15 个 `pub struct`） | 全部 kind 宏；私有 `ct_lshellrow`；`g_lir`/`g_plan`；全部 `lmod_*` 函数 |

**为什么 kind 枚举不搬**：`#define` 不跨单元，生成头只带类型不带宏。证据：
`bootstrap/ct-ast/TModule.h` 中没有 `TK_LITERAL`（宏只出现在 `TModule.c`）。
每个消费者已各自镜像它用到的 kind 宏（`TBuilder`、`Verifier`、`Lower`），搬走反而
无法编译。私有 `ct_lshellrow` 同理不能搬（非 `pub` 不进生成头）。

**单元命名**：`.h.ct` 必须有一个与文件同名的 main type（`selfhost/unit-name-lint.sh`）。
两个 Types 单元各带一个零实例标记行 `pub struct TModuleTypes { int unused; }` /
`LModuleTypes`，与既有的 `ExprTypes`（`frontend/parse/ExprTypes.h.ct:118`）同形。

**消费者改写**：8 个单元 + 两个宿主，把
`import backend::tir::TModule::ct_tunit as ct_tunit;` 改为 `…TModuleTypes::…`，
`import backend::lir::LModule::LModulePlan as LModulePlan;` 改为 `…LModuleTypes::…`；
`import backend::tir::TModule;` / `import backend::lir::LModule;`（函数入口）保留。

**J1 判据**：函数体多重集不变（`tools/p85_inventory.py` 的 `sha` 全集，基线 1,884 个）；
`ct build --emit-c` 对用户语料逐字节不变；seed 两轮逐字节。机械棘轮
`tools/unit_layout_check.py --check`：每个模型类型恰好一处定义且在 Types 单元；
宿主不得定义/自引用；消费者不得从行为单元导入类型。

**风险**：新单元多两个 `.c`/`.h`，p88 `emitted_after` 会按编译器自身源码行数变化，
同批回填；`MAX_UNITS` 现 64（实际单元数已超，按需增长），不影响本片。

## 5 B1 设计：Pkg 去 trait + 5 组件 + 策略

**组件与职责**（函数数按 `p85_inventory` 的 101 个函数粗分）：

| 组件 | 职责 | 代表函数 | 依赖 |
| --- | --- | --- | --- |
| `PkgText` | 文本/owned 池（现在的 `text_*`、`owned_*`、`row`） | `text_grow`、`text_dup`、`owned_free` | 无 |
| `PkgMeta` | `ct.pkg`、版本、range、identity 纯逻辑 | `read_manifest`、`version_*`、`range_match`、`pkg_read_identity` | `PkgText` |
| `PkgStore` | 目录、复制、摘要、store 写入 | `pkg_store_*`、`copy_file/tree`、`dir_digest`、`sha_*`、`ensure_dir` | `PkgText`、`PkgMeta` |
| `PkgLock` | lock 文本/行、seen/recs、verify/update | `lock_reserve`、`pkg_verify_lock`、`pkg_lock_keep`、`pkg_update_v2`、`ct_pkg_lock_roots` | `PkgText`、`PkgStore` |
| `PkgGit` | `VcsOps` 策略、fetch/pick/run | `git_*`、`fetch_git`、`get_git`、`sh_quote*` | `PkgText`、`PkgStore` |
| `PkgInstall` | resolve → fetch → verify → place | `get_spec/get_one/get/install/get_main/install_main`、`remember_dep` | 上述全部 |
| `Pkg`（facade） | argv 解析、`ct_pkg_*` 入口、组合根 | `ct_pkg_get`、`ct_pkg_install`、`pkg_index_refresh` | `PkgInstall` |

依赖必须单向（`PkgText ← Meta ← Store ← Lock/Git ← Install ← Pkg`），否则
`p85_inventory.py cycles` 红。现在 `Pkg.h.ct` 的 101 个函数之间没有这种分层，
需要在搬移前先把共享状态拆成 `PkgText`。

**两段提交**：

1. **搬移**：去 trait（本文件 §2 已验证）+ `struct Pkg` 状态拆进 `PkgText`/`PkgLock`，
   函数按上表落到 6 个单元，调用点改 `pkg_*`；判据是 J1（用户语料 emitted C 逐字节、
   函数体多重集不变）+ `test/pkg/run.sh` 全绿 + seed 两轮。
2. **S10 范式换血**：`seen` 的 `char **` 平铺块 → `Vec<const char *>`；`recs` 的
   `struct PkgRec *` + cap → `Vec<struct PkgRec>`；lock 文本的 grow-retry 保留但抽成
   `PkgText` 方法；`if/else if` 同主语链改 `match`（`read_manifest` 的 key 分派、
   `git_diag` 的 cause 分类）；手工回滚点改 `errdefer` / `?`；路径拼接的 `snprintf`
   按 REQ-FMT-1（LANG-37）换 `ct_internf`/`.format()`（若该出口已可用）。
   保留 C 形态的每处写明理由（如 lock 文本是增量写出、`fork`/`exec` 边界）。
   判据：goldens 25/25 逐字节 + seed 两轮 + p88 live pin 同批回填（D-017 A1 第 2 层）。

**验收**：`check-all`、`check-ast`、`check-goldens-ast` 25/25、`check-warnings`、
`test/pkg/run.sh`、`tools/limits_sync.py --check`、`tools/layering_check.py`、
`unit-name-lint`、`check-docs`、`g1/g6/g8`、`p88_metrics`、seed 两轮。

**风险**：① 45 方法去 trait 的机械改写量大（251 调用点），但原型已证明可全绿；
② 组件拆分可能产生 import 环（需先拆 `PkgText`）；③ `Pkg.h.ct` 头注释明确说
“单 impl 不能跨单元”，去 trait 是拆分的硬前置；④ 本片不做 B2/B3/B4。

**实施回填（2026-12-03，B1 段①）**：6 组件 + facade 已按本表落盘，两处按实测
调用图修正——`fetch_git`/`get_git` 落 `PkgInstall`（`fetch_git` 递归调 `get_spec`，
放 `PkgGit` 会 Git↔Install 成环），索引行解析/`pkg_index_lookup` 落 `PkgMeta`
（只依赖 Text/PkgIndex）；`struct Pkg` 与唯一实例 `g_pkg` 落 `PkgText` 作为共享状态
基座。段② S10 第 1 片（`seen` → `Vec<char *>`）已落，其余 S10 项未开工；
状态与回滚点见 SH-126 §8。

## 6 复现

```console
# Lower 对拍
cd /tmp/sh126-d0/lower
CT_CORE_DIR=<repo>/lib/core <repo>/.temp/ct-baseline build --c-boundary=allow --emit-c \
    old.ct -o old_dir && cc -std=c99 -I old_dir old_dir/old.c -o old.bin && ./old.bin
# Pkg 去 trait
cd /tmp/sh126-d0/pkg && python3 split.py tree   # 或按 §2 的三步手工改
CT_CORE_DIR=<repo>/lib/core <repo>/.temp/ct-baseline build --c-boundary=allow --emit-c \
    -I tree tree/main.ct -o out
# 策略表
cd /tmp/sh126-d0/pkg/strat && ./strat.bin
```

`/tmp` 目录是一次性验证物（DB-4），不随仓库交付；数字以本文记录为准。

## 7 不做

- 不在本窗口动 `Lower` 源码（B4）或 `Pkg` 源码（B1 两段提交另开）；
- 不为“文件更小”拆 `EmitterCore` / `ExprCore` / `StmtCore`；
- 不把 kind 宏复制进新单元（`limits_sync` 只认 cap；kind 宏复制会漂移）；
- 不改 ABI、命名契约、诊断文本与 `CTC_VERSION`。
