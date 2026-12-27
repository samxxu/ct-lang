# battle/sh192-attributes 主张书（DEV，方案 A 的可实施变体 A′）

- 席位：主张（DEV）｜反对：REV｜裁判：EDITOR
- HEAD：`9930c2ab5`（工作树仅多出本案未跟踪目录 `battle/sh192-attributes/`）
- 范围：只写本文件；未改源码、卡、主规范、seed、测试或任何其它文件。
- 结论：**主张 A 的可实施变体 A′——把生成 C 的 `__attribute__((unused))` 收敛为单一宏 `CT_UNUSED`，宏内按 `__GNUC__`/`__clang__` 守卫；手写 shim 同步。A′ 只交付「属性宏化」这一件，不宣称因此让本仓进入非 GNU 平台支持。** 完整 A（非 GNU 严格编译路径）当前不可达，且不可达的原因不是 `unused` 而是同一生成物里还有 `__attribute__((constructor))`、`__attribute__((visibility))`、`__atomic_*` 内建（E1.4/E2.3），拆除它们要动初始化语义与原子语义，属新 accepted 决策；建议 A′ 落地后把「非 GNU 平台」单列 open-question（与 `sh192-vla-policy` 判 B 的处置同形）。B 会让卡永远无法单项关闭；C 只治 43 处手写属性而留 1,102 行发射属性，卡面验收仍不能成立。成本与回退见 §5，对 B/C 最强论点的回应见 §6。

## 1. E1 可复现命令与原始输出

> 环境（三样之一）：macOS arm64，`cc --version` = `Apple clang version 21.0.0 (clang-2100.4.1.1)`；`/usr/bin/gcc` 亦为 Apple clang 的 shim。本机**没有** tcc/pcc/MSVC 等非 GNU C 编译器（`command -v gcc clang tcc pcc cproc` 只返回 gcc、clang），因此「真非 GNU 编译器」无法现场跑；§1.6 用 GNU 编译器在 `-pedantic-errors` 下接受 `__attribute__` 这一事实，证明现有门禁对本案是盲的，并据此设计可复现的替代探针。以下输出均为原样粘贴。

### E1.1 HEAD 与工作树

```console
$ cd /Users/samxx/dsh-ws/ct-lang && git log --oneline -1 && git status --short
9930c2ab5 docs(schedule): 记录 SH-192 reserved-ids battle C′/D-113 与当前 CI
?? battle/sh192-attributes/
```

### E1.2 发射器源码侧的真实分布（`__attribute__((unused))` 字面量）

```console
$ grep -rF '__attribute__((unused))' selfhost/ct-ast --include=*.ct | wc -l
      89

$ grep -rcF '__attribute__((unused))' selfhost/ct-ast --include=*.ct | grep -v ':0$'
selfhost/ct-ast/tir/TBuilder.type.ct:1
selfhost/ct-ast/tir/TModuleTypes.type.ct:1
selfhost/ct-ast/grammar/Stmt.h.ct:2
selfhost/ct-ast/grammar/ParseSupport.h.ct:1
selfhost/ct-ast/grammar/Parser.h.ct:1
selfhost/ct-ast/lir/LowerStmt.type.ct:1
selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:1
selfhost/ct-ast/emit/ShellWriter.type.ct:30
selfhost/ct-ast/emit/LirPrint.type.ct:8
selfhost/ct-ast/emit/Emitter.h.ct:13
selfhost/ct-ast/emit/EmitWriters.h.ct:9
selfhost/ct-ast/emit/EmitHeader.type.ct:4
selfhost/ct-ast/emit/DeclWriter.type.ct:12
selfhost/ct-ast/build/AmalgamWriter.h.ct:5
```

分类：14 个文件共 89 处字面量，其中**发射侧 8 个文件 82 处**（ShellWriter 30、Emitter.h 13、DeclWriter 12、EmitWriters 9、LirPrint 8、AmalgamWriter 5、EmitHeader 4、OwnershipPlanner 1），另 6 个文件 7 处是**解析/识别**源码里写死的属性（`Stmt.h` 2、`ParseSupport` 1、`Parser` 1、`TBuilder` 1、`TModuleTypes` 1、`LowerStmt` 1），属输入侧识别，A′ 不改它们的匹配串。82 处含注释，实际改写行数 ≤82。

### E1.3 当前 seed（= 生成 C）中的量

```console
$ grep -rF '__attribute__((unused))' bootstrap --include=*.c | wc -l
    1095
$ grep -rF '__attribute__((unused))' bootstrap --include=*.h | wc -l
       7
$ grep -rlF '__attribute__((unused))' bootstrap --include=*.c | wc -l
      58
```

即当前生成物共 **1,102 行**（1,095 行 `.c` + 7 行 `.h`），分布在 58 个 `.c` 与 4 个 `.h`。卡面旧计 824 已过期，J-1 应以 1,102 为准；样例行 `bootstrap/ct-ast/main.c:40` 与单文件产物 `test/goldens/ast/sh130/single/emit.c:57`。

### E1.4 同一生成物里其它 GNU 依赖（A 的「非 GNU」承诺要面对的全部约束）

```console
$ grep -rhoF '__attribute__((constructor))' bootstrap | wc -l
       1
$ grep -rhoF '__attribute__((visibility(' bootstrap | wc -l
       7
$ grep -rhoF '__atomic_' bootstrap | wc -l
      24
```

`constructor` / `visibility` 的发射点分别是 `selfhost/ct-ast/emit/DeclWriter.type.ct:1072`、`selfhost/ct-ast/emit/EmitHeader.type.ct:1525`（另有 DeclWriter:1397/1746、EmitWriters.h:6412）；`__atomic_*` 由 `ShellWriter.type.ct:366+` 为 `atomic_used` 单元发射（`#define _Atomic(T) T` + `__atomic_load_n` 等）。这些都不是把 `unused` 宏化能覆盖的。

### E1.5 手写 shim 侧（A′ 要一并收口）

```console
$ grep -cF '__attribute__' lib/core/Str.shim.h
      43
```

样例行 `lib/core/Str.shim.h:77`：`static int ct_str_len(const char *s) __attribute__((unused));`。

### E1.6 现有「严格 C99」门禁对本案是盲的

`test/ast/sh131_portability.sh:8` 自称 `cc -std=c99 -pedantic-errors -c` 是 “no C11/GNU extension”，但 GNU 编译器在 pedantic 下仍接受 GNU 属性：

```console
$ printf 'static __attribute__((unused)) int f(void){return 0;}\nint main(void){return 0;}\n' > /tmp/ct_attr_probe.c
$ cc -std=c99 -pedantic-errors -c /tmp/ct_attr_probe.c -o /tmp/ct_attr_probe.o; echo "rc=$?"
rc=0
```

同一探针在 `clang -std=c99 -pedantic-errors` 也 rc=0。故「当前严格路径已编译通过」不构成 B 的证据，也不构成 A 已完成的证据；需要的是新的宏化探针（§4 P2）。

## 2. E2 `file:line` 锚点

### 2.1 支持己方（卡面方向与现状可复现）

- `issues/selfhost/sh192-codegen-hygiene-backlog.md:19`：「非 GNU 编译器不识别，宜包 `#ifdef __GNUC__` 宏；」——A 字面就是卡面自己的修复方向。
- `issues/selfhost/sh192-codegen-hygiene-backlog.md:37`：「非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿。」（验收原文）。
- `battle/sh192-attributes/question.md` J-1/J-3：要求可复现计量与「产物自包含/宏定义位置」——本文件 §1、§3、§5 即对该两判据的回答。
- `test/goldens/ast/sh130/single/emit.c:57`：单文件 `--emit-c` 产物同样带 `static inline __attribute__((unused)) ...`，宏化必须覆盖 single 形态。
- `selfhost/ct-ast/emit/ShellWriter.type.ct:310`：生成物头部由 ShellWriter 统一书写，是把宏定义放进自包含前导的现成落点（不需新头文件，兼容 D-112）。

### 2.2 不利于己方（按 §7.7 必须给）

1. **平台契约不含非 GNU**：`docs/planning/requirements-pool.md:731`「不做 C23 / MSVC 的标准映射；本仓平台仍为 Linux / macOS 的 `cc`。」`README.md:340-341` 同口径（Linux/macOS 源码构建，预编译 Linux x64）。CI 三个 job 只有 `ubuntu-gcc`、`macos-clang`、`ubuntu-clang-smoke`（`.github/workflows/ci.yml:32/183/241`），没有任何非 GNU 编译器。→ J-2 的答案是「不要求」；A 的完整版本没有契约授权。
2. **A 单独达不到卡面验收**：`DeclWriter.type.ct:1072` 的 `__attribute__((constructor))`、`EmitHeader.type.ct:1525` 的 `visibility`、`ShellWriter.type.ct:366+` 的 `__atomic_*`（E1.4）；非 GNU 编译器不认构造器与 `__atomic` 内建，拆掉会改变初始化/原子语义，须新 accepted D。宏化 `unused` 之后「非 GNU 严格编译路径」对含这些形态的单元仍不成立。
3. **手写属性不只在发射器**：`lib/core/Str.shim.h:77` 起共 43 处属性写在手写头里（E1.5）；A 若只改发射串，卡面「shim/source」部分仍未完成。
4. **门禁把 GNU 属性当契约**：`test/ast/p64_no_init_array.sh:45` 断言默认编译**必须**含 `__attribute__((constructor))`；`grep -rlF '__attribute__' test/ast/*.sh` 命中 9 个脚本（l29b5、l56、p192_no_dup_attr、p48_drop、p64_const_vtable、p64_no_init_array、p_sec22、sh132_cleanup、sh160_scanner_blind_spots）。A 不是纯发射器改动，测试也要改。
5. **现有严格门禁不能为 A 出红证**：E1.6 的 rc=0；`sh131_portability.sh:59` 的 `-pedantic-errors` 由 GNU cc 执行，永远抓不到 `__attribute__`。A 若只靠该门禁验收，是假绿。
6. **本机无法跑真非 GNU 编译器**（环境说明见 §1 抬头）：A 的一大部分价值只能文档承诺、不能在本仓 CI 证实。

## 3. 方案 A′ 的具体设计（可实施变体）

- **宏名与定义**（放生成物头部，每个自包含文件自带，不新增生成头，符合 D-112 的三项约束）：

```c
/* Generated ... */
#ifndef CT_UNUSED
#  if defined(__GNUC__) || defined(__clang__)
#    define CT_UNUSED __attribute__((unused))
#  else
#    define CT_UNUSED
#  endif
#endif
```

- **落点**：
  1. `ShellWriter.type.ct:310` 的 `.c` 前导与 `EmitHeader.type.ct:1400` 的 `.h` 前导各插一次（宏在 `#include` 之前，`.h` 也可见）；
  2. 8 个发射侧文件共 82 处的生成串 `__attribute__((unused))` → `CT_UNUSED`（含 `OwnershipPlanner` 的 match 绑定属性、`AmalgamWriter` 的 vt-only 前插前缀——后者要与 `test/ast/p192_no_dup_attr.sh` 同步改判据）；
  3. `lib/core/Str.shim.h` 43 处手写属性用同一守卫宏（`#ifndef CT_UNUSED` 包裹，保证单文件产物里先定义后包含都能编）；
  4. **解析/识别侧 7 处匹配串不改**（用户源码里写 `__attribute__((unused))` 仍须被识别）。
- **不做**：不改 `.abi.h`、`ct_runtime.*`、`--emit-c` 产物集、自包含口径；不改构造函数、visibility、原子语义；把「非 GNU 平台」登记为 open-question（与 `battle/sh192-vla-policy/verdict.md` 的 B 处置同形，重开条件：新 accepted D 或 CI/平台范围变化）。
- **与 B 的差别**：A′ 之后 SH-192 的「attribute 宏化」单项可判完成、可从卡面销账；B 把它与平台问题永久捆在一起。**与 C 的差别**：A′ 覆盖发射物 1,102 行，C 只覆盖手写 43 处。

## 4. E3 可证伪预测

- **P1（A′ 落地后）**：`grep -rF '__attribute__((unused))' bootstrap --include=*.c --include=*.h | wc -l` 应为 `0`；`grep -rhoF 'CT_UNUSED' bootstrap | wc -l` 应 ≥ `1102`。不成立则 A′ 未完成（可一次性验证）。
- **P2（宏分支可被真正验证）**：把落地后的 `CT_UNUSED` 宏块抽出为自包含小文件，加 `static CT_UNUSED int f(void){return 0;}`，执行
  `clang -std=c99 -U__GNUC__ -U__clang__ -E <probe.c> | grep -c '__attribute__((unused))'`
  应输出 `0`（即非 GNU 分支确实展开为空）；同样命令对当前 HEAD 的发射物（含裸属性）应 ≥ `1102`。这两个数一个证伪 A′、一个证伪 B。
- **P3（没有回归）**：`bash selfhost/check-seed.sh` 两轮逐字节 rc=0；`bash selfhost/check-all.sh` 输出 `check-all: OK (19 hard gates green)`；`bash test/ast/p88_metrics.sh` rc=0（数字随前导行数重钉）；`bash test/ast/p192_no_dup_attr.sh <new-ct-ast>` 在新判据下 rc=0。
- **P4（A′ 的边界，主动写出以免被误判成立）**：A′ 之后 `grep -rhoF '__attribute__((constructor))' bootstrap | wc -l` 仍为 `1`、`grep -rhoF '__atomic_' bootstrap | wc -l` 仍为 `24`；因此**若** EDITOR 把 J-2/J-4 验收解释为「整体非 GNU 可编译」，A′ 应判不满足，而应判「属性项完成 + 非 GNU 另案」。这一点我不含糊：完整 A 不是本方案承诺的交付。
- **P5（B 的可证伪后果）**：若走 B，`bootstrap` 中裸属性数应保持 `1095+7`，且现有 `sh131_portability` 仍 rc=0（E1.6）——即 B 不会产生任何新的失败证据，卡只能靠平台登记关闭。

## 5. E4 代价量化

| 项 | 数量 | 可核对锚点 |
| --- | --- | --- |
| 发射侧源文件 | **8 个 .ct / ≤82 处（含注释）** | E1.2 的 per-file 表；ShellWriter 30、Emitter.h 13、DeclWriter 12、EmitWriters 9、LirPrint 8、AmalgamWriter 5、EmitHeader 4、OwnershipPlanner 1 |
| 前导插入（宏定义） | 258 个生成文件（128 `.c` + 130 `.h`）×约 6 行 ≈ **1,548 行新增**；只给用到的 62 个文件插则约 **372 行** | `bootstrap` 文件数见 `check-seed` 输出（128 `.c` + 130 `.h`）；携带属性的文件 58 `.c` + 4 `.h`（E1.3） |
| 生成物替换 | **1,102 行**（1,095 `.c` + 7 `.h`） | E1.3 |
| 手写 shim | **1 文件 / 43 处**（`lib/core/Str.shim.h`） | E1.5 |
| 测试与 golden | 9 个 `test/ast/*.sh` 命中 `__attribute__`；39 个 `test/goldens/**` 与 2 个 `test/cases/*.expected.c` 需重签 | `grep -rlF '__attribute__' test/ast/*.sh`、`grep -rlF '__attribute__' test/goldens \| wc -l` = 39 |
| 门禁/计量 | `check-all` 19 hard gates、seed 两轮逐字节、`p192_no_dup_attr`（断言字面量，须改判据）、`p88_metrics`（发射 C 行数 130,930 → 加前导后重钉）、`lang73-census.tsv`（8 个 .ct 行数）、`check-goldens-ast` | 卡面「验收」行 37；`test/ast/p192_no_dup_attr.sh:34/48` 现断言 `__attribute__((unused))` |
| 自举 | 两段自举后重签 `bootstrap/` 与 `bootstrap/MANIFEST.sha256`；`bootstrap/` 不手改 | 与 `sh192-fwddecl`/`sh192-reserved-ids` 处置记录同规程 |
| 回退 | `git revert <fix-sha>` 恢复 `bootstrap/` 旧 seed 与 MANIFEST，重跑 `bash selfhost/check-seed.sh`；无 ABI/runtime/决策变更，无需回退 D | 因 A′ 不动 `.abi.h`/`ct_runtime.*`/产物集 |
| 不做项的后续成本 | 完整非 GNU = 新 accepted D + constructor 语义回退 + visibility 等价物 + `__atomic` 替换；超出 01-19～01-23 窗口与 DEV 权限 | E1.4；`requirements-pool:731`；卡窗口 |

## 6. E5 对 B/C 最强论点的 steelman 回应

### 6.1 对 B（保持原样 + 登记 out-of-scope）

**对方最强论点（原文）**：「不做 C23 / MSVC 的标准映射；本仓平台仍为 Linux / macOS 的 `cc`。」（`docs/planning/requirements-pool.md:731`）；CI 只有 gcc/clang（`.github/workflows/ci.yml:32/183/241`）；且 `sh192-vla-policy` 已判 B「需新 ADR」——同类可移植性问题没有决策授权就不动。再加上 E1.4：只宏化 `unused` 也到不了非 GNU，B 因此可以说「A 花了 1,000+ 行改动却连自己的验收都买不到，等于为不存在的平台重写 62 个生成文件」。

**回应**：平台范围这一点我认，所以 A′ 不把「非 GNU 平台入仓」作为收益；A′ 的收益是**(i) 卡面明确要求的 attribute 处置能单项销账**（卡面 :19/:37；不销账则 SH-192 在 S7 后仍被这条拖着）；**(ii) 消除 `sh131` 假绿**（E1.6：标榜 no GNU extension 的门禁对 1,102 行裸属性无感）；**(iii) 未来任何非 GNU 决策只需改一个宏**，而不是重新翻 82 个发射点；**(iv) 改动机械、可回退、无 ABI/语义风险**（§5）。B 的「不动」会让「non-GNU 可编译」这条验收永远无法判真也无法判假，只能靠平台登记 —— 这正是 VLA 案的窘境（卡保持 open、需新 ADR）；A′ 至少把可独立完成的部分从平台的未决问题里解耦。若 EDITOR 认为在窗口内连这 1,102 行的成本都不值得，C 是次优（见 §6.2），但仍应把「非 GNU 平台」另立 open-question，而不是用 B 关闭整张卡。

### 6.2 对 C（只守卫手写边界 shim/头）

**对方最强论点**：真正的可移植边界是用户直接消费的手写 shim 与 `--lib` 导出头；生成 C 是编译器内部产物（`--emit-c` 明示非稳定 C ABI），不该为了非 GNU 去改 258 个生成文件的前导、重签 39 个 golden；只把 `Str.shim.h` 43 处属性用宏包起来，blast radius 最小、不碰自举与 seed。

**回应**：(1) C 只覆盖 43/1,145 处属性（1,102 发射 + 43 shim），而卡面 §现象明确把发射点与生成 C 列为对象、§验收要求生成路径可编译；只改 shim 后 `--emit-c` 的单文件产物（`test/goldens/ast/sh130/single/emit.c:57`）仍带裸属性，卡仍不能关闭。(2) C 的边界自己也不干净：`EmitHeader.type.ct:1525` 的 `visibility`（7 处生成头属性）是 `--lib` 导出口的属性，若「只守卫手写边界」则导出边界恰恰没被守卫。(3) 成本上 C 与 A′ 的差值主要是前导与 seed 重签（§5 的 1,548 行/自举/39 golden），发射点替换本身是机械的 82 处；若预算紧，可把 A′ 拆成 A0=发射点替换（不动前导，宏定义先放现有 `ct_runtime.h` 供多文件、single 另行评估）——但 single 形态下 `#include` 顺序会让宏未定义，故这不是可乱用的捷径；A′ 只把它作为一个明确的降级备选，**不**主张用 C 冒充完成。**我主张的最低可接受结果**：A′（或至少 C+明确的 open-question），不以 B/C 声称「非 GNU 已处置」或「卡可关闭」。

## 7. 对逐条判据的落点（J-1…J-4）

- **J-1**：§1.2/§1.3 给出 89 源命中 vs 1,102 行发射 + 43 行手写，区分发射串与手写/解析；可复现命令齐全。
- **J-2**：§1、§2.2.1 证明当前契约只到 Linux/macOS `cc`（GCC/Clang 均 GNU 兼容）；据此 A′ 不把非 GNU 入范围，完整 A 需新 accepted D。
- **J-3**：§3 给出宏位、自包含前导、产物集不变（D-112 兼容）；§5 给出数量/成本/回退、发射器→seed→golden→门禁的连锁。
- **J-4**：§4 设计验证——P1/P2 的直接探针可验证宏化真伪，P3 是回归门禁，P4 主动划出 A′ 的失败边界；owner=DEV，窗口 01-19～01-23；需要的新决策只有一项：把「非 GNU 平台支持」单列（另案 accepted D），本 slice 不需要。
