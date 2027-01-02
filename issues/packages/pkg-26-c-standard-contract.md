# PKG-26 · 包内 C11 代码无法声明或传播 C 标准（P-001）

| 项 | 值 |
| --- | --- |
| 模块 | packages / build（构建参数与包清单契约） |
| 定性 | **需求缺口 + 检测缺口**（不是单个包的实现错误） |
| 严重度 | Medium |
| 锚点 | `3ea2d5e85`（本仓源码，`ct v1.3.1`）；提出方在 `ct v1.3.0` / macOS arm64 实测 |
| 文件 | [Module.h.ct](../../selfhost/ct-ast/build/Module.h.ct)（C 标准选择）、[Driver.h.ct](../../selfhost/ct-ast/tool/driver/Driver.h.ct#L665-L677)（`--std`）、[PkgMeta.h.ct](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L120-L129)（清单键）、[PkgInstall.h.ct](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L1114-L1118)（`ct install` 输出） |
| 状态 | **verified** |
| 提案 | P-001（2026-12-05，std 项目会话；外部交接材料，不回写本仓） |
| 窗口 | A（检测）可进 patch；B（包侧 guard）即时；C（清单键 + 传播）需等 build 消费包元数据与锁字段定案，待所有者排期 |

## 现象

包内 C 代码（`.m.ct` / `.shim.h`）可以使用 C11 的 `_Atomic`。当前默认 `-std=c99`；包清单没有可生效的 C 标准键；`ct build` 也不会因为包内 C11 代码自动升标准。提出方的复现：在 std 包内构建 `tests/atomic`，生成的 `cc` 行仍是 `-std=c99`，`clang -std=c99 -pedantic-errors` 在 `AtomicFlag.shim.h:15` 的 `_Atomic(int)` 处硬失败；手动 `--std=c11` 可通过。

本仓**未复跑**该夹具（std 包与 `tests/atomic` 不在本仓）；复现证据见 P-001 §2。本仓已确认的是三处代码路径（见下）。

提出方 2026-12-05 补充（P-001 §8.1）：C11 不止在 shim，公开结构体字段也是 `atomic int` → `_Atomic(int)`（`std/atomic/AtomicInt.h.ct`、`AtomicFlag.h.ct`）。因此**只给 shim 加 `#if` guard 不能让 C99 通过**；包侧 guard 只能是明确 `#error` 的诊断止血，不能静默降级。

## 根因

1. **自动升 C11 的检测只覆盖 Ct 原子单元。** [Module.h.ct:5016-5021](../../selfhost/ct-ast/build/Module.h.ct) 只在 `self->sym->atomic_used` 为真且用户未显式选标准时把 `-std=c99` 抬到 `-std=c11`；而 `atomic_used` 只由 parser 接受 `ct_atomic_*` 调用时置位（[Emitter.h.ct:541](../../selfhost/ct-ast/backend/emit/Emitter.h.ct#L541)）。包内 `.shim.h` 里的 `_Atomic` 不会触发它。规格对“存在原子单元时用 c11”的承诺（[language-spec.md §4.59](../../docs/language-spec.md#459-atomic-原子修饰符与-ct_atomic_phase-41仅-ct-ast)）在这个场景没有兑现。
2. **`ct build` 不消费包元数据。** `pkg_read_meta` 只被 `PkgInstall` 调用（[PkgInstall.h.ct:356](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L356) / `:592` / `:1006`），`ct build` 只读 `self->opts.std_flag`。因此即使清单新增标准键，`ct build` 也不会看见；`cflags` 同理。PKG-7 修的是 `ct build` 读 lock 的 `-I`，不包含 cflags/标准。
3. **清单没有 C 标准键。** 已知键集合只有 `cflags` / `ldflags` / `requires` 等（[PkgMeta.h.ct:685-697](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L685-L697)）；写入 `c-std` 今天会得到 `has unknown key` 警告（PKG-3 已修，不是静默），但不改变任何命令。

## 期望行为

| # | 判据 | 说明 |
| --- | --- | --- |
| A1 | 默认构建含 `_Atomic` 的 shim 时，`ct build` 输出 `-std=c11`（或等价选择） | 不要求消费方手工追加 |
| A2 | 显式 `--std=c99` 与包内 C11 需求冲突时给出诊断，不静默 | 诊断码/文案待定 |
| A3 | `ct install` 打印的消费方命令包含包声明的标准 | 与 `cflags` 一起去重 |
| A4 | 包内 `ct build`（读 lock 的场景）同样生效 | 需要 build 消费包元数据，不只是 install 打印 |
| A5 | 传递冲突有确定结果：A 要 c11、B 要 gnu99 时选 `gnu11` 或报错并列出包名；若 B 要求“恰好 C99”（`__STDC_VERSION__` 精确检查），全局单标准无法同时满足，必须给出确定性诊断或 per-TU 方案 | 需要“最大标准”规则或硬冲突；见 P-001 §8.3 |
| A6 | 非 C11 包的命令、生成物与标准不变；锁可复现解析结果 | 锁字段与迁移方案待定 |

## 方案比选

| 方案 | 做法 | 成本 | 满足 A1 | 评价 |
| --- | --- | --- | --- | --- |
| A. 扩展自动检测 | 扫描生成 `.c` / `.shim.h` 的 C11 构造（`_Atomic`、`_Alignas`、`_Static_assert`、`_Generic` 等），默认 c99 时自动升 c11 | 小（patch） | 是 | **推荐先做**；符合现有规格承诺；缺点是无法表达“需要 C11 语义但没有 C11 构造”的包 |
| B. 包侧 `#error` guard | std 的公开头/shim 在 `__STDC_VERSION__ < 201112L` 时直接 `#error` 要求 C11 | 最小（包内） | 不能（只把错误提前） | 接受为诊断止血；不接受静默降级（会改 ABI/语义）；不能替代 A1 |
| C. 清单 `c-std` + 传播 | 枚举键 + `ct install` 打印 + 锁字段 | 中（minor） | 不能单独满足 | 需 build 消费包元数据；还要定义冲突、优先级、锁 schema |
| D. `cflags` 传播 | 复用现有 `cflags`，让 build 消费 | 大 | 能 | 通用但把安全问题与排序问题一起放大 |
| E. 仅文档 + 诊断 | 要求包声明，工具校验但不出现在命令 | 小 | 不能 | 只作过渡 |

**推荐顺序**：A（patch）→ B（std 短期 guard）→ C（minor，带冲突与锁字段）→ D 另议。C 的关键不是键名，而是“`ct build` 如何消费已解析的包构建元数据”；这条不先定，`c-std` 会变成写进去也不生效的新键。

## 待定问题

- 键名与取值：`c-std`（提案建议 c99/c11/gnu11/c17）还是 `c-standard`；当前 `--std` 只接受 c99/gnu99/c11，纳入 gnu11/c17 需扩解析与编译器探测。
- 合并模型：一个全局 `-std` 取最高标准，还是 per-TU 标准 + 头文件需求沿 import/`-I` 边传播。本仓 `--lib` 已有按单元 `-c` 的路径；普通二进制实测是单条命令，两条路径需统一。
- 公开头耦合：`std::atomic` 的公开结构体字段是 `_Atomic(int)`，任何 include 它的单元都必须按 C11 编译；这比“包级标准”更强，需在依赖图上传播。
- 优先级：显式 `--std` 与包声明冲突时谁赢；是否允许“包要求高于用户选择”时硬错。
- 传递：`c11` + `gnu99` 的合成规则；锁是否记录“解析后的标准”还是“各包声明”。
- 安全：`c-std` 用枚举而不是自由字符串；`cflags` 已有 shell 元字符拒绝逻辑，需复用。
- ABI：`--lib` 导出头若含 `_Atomic`，消费方的标准要求属于头文件契约，需与 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) / LANG-51 一起看。

## 交叉引用

- 提案 P-001（2026-12-05，std 项目会话；原文不在本仓）
- [PKG-3](pkg-3-unknown-keys-silently-ignored.md)：未知键警告已修；不解决“键存在但不生效”
- [PKG-7](pkg-7-build-does-not-read-lock.md)：`ct build` 读 lock 的 `-I` 已修；不含 cflags/标准
- [language-spec.md §4.59](../../docs/language-spec.md#459-atomic-原子修饰符与-ct_atomic_phase-41仅-ct-ast)：Ct 原子单元的 C11 要求
- `issues/packages/pkg-25-lock-keep-leaf-name.md`：锁字段变更的邻近工作

## 处置

- 2026-12-05：受理为缺陷报告 + 设计输入；不直接采纳 `c-std` 键名。先修检测（A），再随包构建元数据契约做 C。
- 2026-12-06（DEV）：**方案 A（检测）A1/A2/A6 已交付**，B/C/D 未做。
  - 红证：`baseline: 50c9fc7b4`；`git archive 50c9fc7b4` 构建的 ct-ast 跑新夹具
    `test/pkg/pkg26_cstd.sh` 得 8/23 断言红（5 条默认行 `-std=c99`、2 条显式
    c99/gnu99 静默接受、1 条执行行 `-std=c99`），退出码 1。测试提交 `6dd19c99b`。
  - 实现 `e7602bbd0`：`build/ModuleBoundary.h.ct` 的扫描器跳过注释/字符串后识别
    `_Atomic` / `_Alignas` / `_Static_assert` / `_Generic` / `_Alignof` /
    `_Noreturn` / `_Thread_local`；`build/Module.h.ct` 在 `cc` 行定型前扫描生成的
    `.c`、包 `.shim.c`、`.shim.h`、生成的公开头与 `--emit-c=multi` 的
    `ct_runtime.h`。未显式 `--std` 时把默认 `-std=c99` 抬为 `-std=c11`；显式
    `--std=c99` / `--std=gnu99` 冲突时退出 1 并具名诊断，不打印 cc 行。
    `RunOptions.std_explicit` 区分“默认 c99”与“用户选了 c99”。
  - A6：无 C11 构造的包不命中，命令保持 `-std=c99`、生成物不变；锁字段未改
    （A6 的锁解析部分不在本片）。
  - 边界：`--lib`/ABI 路径未改，B/C/D 不做；版本仍 1.3.1（用户本轮指令）。
  - 门禁：`check-all` 10 道硬门禁全绿（含 pkg 166、check-ast 1843、seed 两轮、
    goldens、security 10 PASS）；`check-sanitizers` 711 checks 无报告；p88 发射 C
    pin 142826 → 143108。绿证 `pkg26-cstd: OK (24 assertion(s))`。
  - 待 VERIFY 复核后方可写 `verified`；本条 `status` 保持 `open`（5.4 分权）。

## 处置（2026-12-06）

- 方案 A 落地：默认构建扫描产品 C 中的 C11 构造（`_Atomic`/`_Alignas`/`_Static_assert`/`_Generic`/`_Alignof`/`_Noreturn`/`_Thread_local`），命中且未显式 `--std` 时抬到 `-std=c11`；显式 `c99/gnu99` 冲突给固定诊断并退出 1。
- 覆盖生成 `.c`、包 `.shim.c`/`.shim.h`、公开头、`--emit-c=multi` 的 `ct_runtime.h`；非 C11 包命令/生成物不变。
- 红证 `6dd19c99b`（8/23 失败，默认 `-std=c99`），绿证 `test/pkg/pkg26_cstd.sh` 24/24；`check-all` 10 门绿。
- 边界：B/C/D 未做（包侧 guard / `c-std` 清单键 / `cflags` 传播）；不跟随 shim 的第三方 include。
- 发布：`1.3.2`（patch）。
