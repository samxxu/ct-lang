# battle/sh192-attributes — 反对席反证清单（REV）

- HEAD：`9930c2ab5`；工作树除本席 `battle/sh192-attributes/` 外干净。
- 席位：REV（反对席），只承担证伪；不替 DEV 写实现。
- 立场：**反对 A；主张 B**（保持 `__attribute__((unused))`，在 SH-192 按当前 GCC/Clang `cc` 平台登记为 out-of-scope / P3 余项）。C 是可用的小切片，但**不能替代 B**：C 不减少生成 C 中的 1,129 处 attribute，不能独立满足卡面的非 GNU 验收。
- 预算使用：24 次工具调用（含本文件的 1 次写入）；无源码、卡片、主规范、测试改动。

## 0. 陈述

**A（对方）**：见 `question.md`「方案 A」——引入 `CT_UNUSED`（或等价）宏，按 `__GNUC__`/`__clang__` 守卫，替换发射器输出、shim/source 与 seed；回归全部生成物/goldens/ABI。

**B（本席主张）**：保留原始 `__attribute__((unused))`，按当前支持的 GCC/Clang `cc` 平台（requirements-pool 所述 Linux / macOS `cc`；CI 的 `ubuntu-gcc`、`ubuntu-clang-smoke`、`macos-clang`）把「非 GNU 编译器支持」登记为 out-of-scope / P3 余项。登记必须写明 owner、重开条件，并修正 `README.md:340` 与 `test/ast/sh131_portability.sh:9` 中宽于事实的「C99 编译器 / no GNU extension」措辞；不得把 attribute 项从 SH-192 删除或宣称关闭。

**C（备选）**：仅给 `lib/core` 等 shim/手写 C 加守卫。它处置 43 处 shim attribute，但生成 C 仍有 1,129 处；不改变本席结论。

## E1 — 可复制命令 + 原始输出

```sh
cd /Users/samxx/dsh-ws/ct-lang
echo "HEAD $(git rev-parse --short HEAD)"
uname -srm
cc --version | head -n 2
echo "== seed attr occurrences / lines / files =="
grep -rho '__attribute__((unused))' bootstrap/ct-ast --include='*.c' --include='*.h' | wc -l
grep -rh '__attribute__((unused))' bootstrap/ct-ast --include='*.c' --include='*.h' | wc -l
grep -rl '__attribute__((unused))' bootstrap/ct-ast --include='*.c' --include='*.h' | wc -l
echo "== emitter source occurrences / files =="
grep -rho '__attribute__((unused))' selfhost --include='*.ct' | wc -l
grep -rl '__attribute__((unused))' selfhost --include='*.ct' | wc -l
echo "== GNUC guards in emitter source =="
grep -rn '__GNUC__\|__clang__' selfhost --include='*.ct' | wc -l
echo "== literals in tests / goldens =="
grep -rl '__attribute__((unused))' test | wc -l
grep -rl '__attribute__((unused))' test/goldens | wc -l
grep -ro '__attribute__((unused))' test | wc -l
echo "== lib/core occurrences =="
grep -ro '__attribute__((unused))' lib/core | wc -l
echo "== other GNU attrs in seed =="
grep -rho '__attribute__((constructor))' bootstrap/ct-ast | wc -l
grep -rho '__attribute__((visibility' bootstrap/ct-ast | wc -l
echo "== non-GNU compilers present =="
command -v tcc || echo tcc:MISSING
command -v cl || echo cl:MISSING
echo "== strict compile of generated seed =="
cc -std=c99 -pedantic-errors -fsyntax-only -I bootstrap/ct-ast bootstrap/ct-ast/SourceScan.c
echo "cc_rc=$?"
echo "== p192 adjacent-double / non-adjacent double =="
grep -rhoF '__attribute__((unused)) __attribute__((unused))' bootstrap/ct-ast --include='*.c' --include='*.h' | wc -l
grep -rhoF 'static __attribute__((unused)) void __attribute__((unused))' bootstrap/ct-ast --include='*.c' --include='*.h' | wc -l
echo "== platform requirement =="
sed -n '731p' docs/planning/requirements-pool.md
echo "== README =="
sed -n '340p' README.md
echo "== CI jobs =="
grep -n '^  ubuntu-gcc:\|^  macos-clang:\|^  ubuntu-clang-smoke:' .github/workflows/ci.yml
echo "== card anchors =="
grep -n '非标准 attribute\|非 GNU 编译器不识别\|非 GNU 严格编译路径可编译' issues/selfhost/sh192-codegen-hygiene-backlog.md
echo "== sh131 anchors =="
grep -n 'no C11/GNU extension\|cc -std=c99' test/ast/sh131_portability.sh | head -n 4
echo "== emitter anchors =="
grep -n '__attribute__((constructor))\|__attribute__((visibility' selfhost/ct-ast/emit/DeclWriter.type.ct
grep -n '__attribute__((unused))' selfhost/ct-ast/emit/ShellWriter.type.ct | head -n 3
grep -n 'static __attribute__((unused)) ' selfhost/ct-ast/build/AmalgamWriter.h.ct
grep -n 'void __attribute__((unused))' bootstrap/ct-ast/Lexer.c
```

原始输出：

```text
HEAD 9930c2ab5
Darwin 27.2.0 arm64
Apple clang version 21.0.0 (clang-2100.4.1.1)
Target: arm64-apple-darwin27.2.0
== seed attr occurrences / lines / files ==
    1129
    1102
      62
== emitter source occurrences / files ==
      89
      14
== GNUC guards in emitter source ==
       0
== literals in tests / goldens ==
      55
      39
     437
== lib/core occurrences ==
      43
== other GNU attrs in seed ==
       1
       7
== non-GNU compilers present ==
tcc:MISSING
cl:MISSING
== strict compile of generated seed ==
cc_rc=0
== p192 adjacent-double / non-adjacent double ==
       0
       2
== platform requirement ==
- 不做 C23 / MSVC 的标准映射；本仓平台仍为 Linux / macOS 的 `cc`。
== README ==
- **当前版本**：v1.9.0。平台：Linux 与 macOS 可从源码构建（C99 编译器；`atomic` 需要 C11；
== CI jobs ==
32:  ubuntu-gcc:
183:  macos-clang:
241:  ubuntu-clang-smoke:
== card anchors ==
18:- **非标准 attribute**：824 行 `__attribute__((unused))`（例 `main.c:565`）；
19:  非 GNU 编译器不识别，宜包 `#ifdef __GNUC__` 宏；
37:- 非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿。
== sh131 anchors ==
9:#      `cc -std=c99 -pedantic-errors -c` (no C11/GNU extension);
59:    if ! cc -std=c99 -pedantic-errors -c "$out" -o "$work/$slug.o" >"$work/$slug.cc" 2>&1; then
78:    if cc -std=c99 -pedantic-errors "$emit/greeter.c" -o "$work/greeter" >"$work/greeter.cc" 2>&1; then
104:    if cc -std=c99 -pedantic-errors -g "$emit/greeter.c" -o "$work/greeter-g" >"$work/greeter-g.cc" 2>&1; then
== emitter anchors ==
1072:            fputs("static void _ct_init(void) __attribute__((constructor));\n", self->ctx->host->env.out);
1397:                    fputs("__attribute__((visibility(\"default\"))) ", self->ctx->host->env.out);
1746:            fputs("__attribute__((visibility(\"hidden\"))) ", self->ctx->host->env.out);
328:            fputs("static void *__attribute__((unused)) _ct_vt_guard(void *vt, const char *file, int line, const char *method) {\n"
367:    "static inline __attribute__((unused)) int _ct_atomic_load_int(_Atomic(int) *p) {\n"
370:    "static inline __attribute__((unused)) void _ct_atomic_store_int(_Atomic(int) *p, int v) {\n"
2459:                        const char *attr = "static __attribute__((unused)) ";
278:static __attribute__((unused)) void __attribute__((unused)) Vec_lex__TokView__elem_retain(struct lex_TokView *e) {
282:static __attribute__((unused)) void __attribute__((unused)) Vec_lex__TokView__elem_release(struct lex_TokView *e) {
```

环境：Darwin 27.2.0 arm64，Apple clang 21.0.0；`gcc` 在本机是 Apple clang 提供者，故本机没有可用的非 GNU 编译器；`tcc`、`cl` 均缺失。

## E2 — 当前 HEAD 的 `file:line` 锚点

### 支持本席 B 的锚点

| 锚点 | 内容 | 对 B 的作用 |
| --- | --- | --- |
| `docs/planning/requirements-pool.md:731` | `不做 C23 / MSVC 的标准映射；本仓平台仍为 Linux / macOS 的 \`cc\`。` | 唯一明确写出平台范围的需求池条目；`cc` + Linux/macOS 不等于「任意 C99 编译器」。 |
| `.github/workflows/ci.yml:32` | `ubuntu-gcc:` | 主 CI 编译器是 GCC。 |
| `.github/workflows/ci.yml:183` | `macos-clang:` | 主 CI 编译器是 Apple clang。 |
| `.github/workflows/ci.yml:241` | `ubuntu-clang-smoke:` | 第三平台/编译器仍是 clang。三者均无 MSVC/tcc/其他非 GNU 编译器。 |
| `selfhost/ct-ast/emit/DeclWriter.type.ct:1072` | 发射 `_ct_init ... __attribute__((constructor))` | 非 GNU attribute 不止 `unused`；A 只做 `CT_UNUSED` 不够。 |
| `selfhost/ct-ast/emit/DeclWriter.type.ct:1397` | 发射 `__attribute__((visibility("default")))` | 同上；"attribute 宏化"若只覆盖 `unused`，非 GNU 编译仍被挡。 |
| `selfhost/ct-ast/build/AmalgamWriter.h.ct:2459` | trim 前缀 `"static __attribute__((unused)) "` | A 不能只改字符串常数：trim 逻辑、判重逻辑、测试前缀断言必须同步。 |

### 不利于本席 B 的锚点（必须承认）

| 锚点 | 内容 | 对本席的杀伤 |
| --- | --- | --- |
| `README.md:340` | `平台：Linux 与 macOS 可从源码构建（C99 编译器；\`atomic\` 需要 C11；` | 对外承诺写的是「C99 编译器」，未限定 GCC/Clang；非 GNU 的 C99 编译器也算字面范围内的需求方。B 必须先把它收窄，或登记为已知限制。 |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:18` | `非标准 attribute：824 行 ...（例 main.c:565）；` | 卡面事实成立；当前 seed 已增长到 1,129 处（62 文件），问题未被消除。 |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:19` | `非 GNU 编译器不识别，宜包 \`#ifdef __GNUC__\` 宏；` | 卡片自己的修复方向就是 A；B 是偏离卡片方向的登记。 |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:37` | `非 GNU 严格编译路径可编译；seed 两轮逐字节；check-all 绿。` | 验收明文要求非 GNU 编译；B 不能声称满足该验收，只能登记未满足并改卡/出 D。 |
| `test/ast/sh131_portability.sh:9` | `cc -std=c99 -pedantic-errors -c (no C11/GNU extension);` | 现有可移植性门禁的**自述**含有「no GNU extension」；生成 C 实际含 GNU attribute，而该门禁仍通过。B 若不修正此措辞，等于保留一个自相矛盾的「已通过」声明。 |
| `issues/selfhost/sh189-c99-conformance-emit.md:1` | 标题含 `ISO C99 严格符合性 ...`；严重度写 `严格 C99/MSVC 兼容` | SH-189 把 MSVC 写在目标里，尽管 requirements-pool 说平台是 Linux/macOS `cc`；这组口径若被 USER 认作契约，B 失效。 |

## E3 — 可证伪预测

1. **若 B 成立，当前硬门禁不会调用非 GNU 编译器。** 运行
   `grep -rnE 'CC=|runs-on:|cc -std|clang|gcc' .github/workflows/ci.yml selfhost/check-all.sh | grep -viE 'gcc|clang|cc'` 应为空；把任一门禁或 CI job 改成 `CC=tcc`、`CC=cl` 后该预测立即失效。**一次性验证**：在 CI 或 check-all 中新增一个 `CC=<非 GNU C99 编译器>` 的 job，观察它是否在含 attribute 的生成 C 上失败。
2. **若 A 只按题述范围（仅 `CT_UNUSED`）实施，验收仍不可达。** 实施后在生成 C 上运行
   `grep -rhoE '__attribute__\(\((constructor|visibility[^)]*)\)\)' <生成树>`，应仍得到 `1`（constructor）+ `7`（visibility）量级；同时 `grep -rho '__attribute__((unused))' <生成树>` 应从 1,129 降到 0。若实测两者都归零，则本席第 A-2 条失效条件被证伪。
3. **若 B 成立，当前 `cc -std=c99 -pedantic-errors` 对旧 seed 应保持绿（本席已复现 `cc_rc=0`），但同一命令在任一非 GNU C99 编译器上应失败于 attribute 行。** 安装任一非 GNU C99 编译器（本机无，故未运行）后运行
   `cc -std=c99 -pedantic-errors -fsyntax-only -I bootstrap/ct-ast bootstrap/ct-ast/SourceScan.c`（换该编译器）应报 `SourceScan.c` 的 `__attribute__` 语法错误。若它不失败，则「非 GNU 必需 A」的前提被证伪，B 更强。

## E4 — 代价量化

### 若采 A（对照实测）

- **代码/生成物规模**：发射器源码 `89` 处字面量、跨 `14` 个 `.ct` 文件；冻结 seed `bootstrap/ct-ast` 中 `1,129` 处、`62` 个文件（`128 .c + 130 .h` 中的 62 个）；`lib/core` shim `43` 处；另有 trim/判重逻辑（`AmalgamWriter.h.ct:2459`）和至少 `constructor`×1、`visibility`×7 的相邻属性族。
- **测试/黄金**：`test/` 下 `55` 个文件、`437` 处字面量引用，其中 `test/goldens` `39` 个文件。具体硬断言至少包括 `test/ast/p192_no_dup_attr.sh:34`（相邻双属性计数）、`:48`（要求 `^static __attribute__((unused)) ` 行数 ≥255）、`test/ast/l29b5_match_expr.sh:71`、`test/ast/l56_match_ownership.sh:69`、`test/ast/p48_drop.sh:103`、`test/ast/p64_const_vtable.sh:51`、`test/ast/sh132_cleanup.sh:15`、`test/ref4/s2_probe.sh:185,194`、`test/ast/sh160_scanner_blind_spots.sh:15`。A 必然改写这些断言/黄金，否则 `check-all`/goldens 红。
- **门禁影响**：`check-all`（卡面口径 19 hard gates）、`check-seed`（两轮逐字节）、`check-goldens-ast`、`check-warnings`、`check-ast`、`p192_no_dup_attr`、`p192_fwddecl`（128/128 `.c` + 130/130 `.h` 自足）及 p88/census。宏定义放哪里是前置决策：放公共头会改变 `--emit-c` 产物集/自足口径；逐文件发射则要在 `258` 个生成文件头部加入守卫定义，现有源码中 `__GNUC__`/`__clang__` 守卫为 `0`。
- **回退步骤**：(1) revert 14 个发射器文件的 attribute 字符串/trim 改动；(2) 用旧 seed 两段自举重签 `bootstrap/ct-ast` 与 `bootstrap/MANIFEST.sha256`；(3) revert 55 个 test/golden 断言与 p88/census；(4) 重跑 `check-seed` 两轮与 `check-all`。A 的回退本身要重复一遍上述 170+ 文件的联动，不能按单文件回退。

### 若采 B

- **代码/生成物**：0 行源码、0 seed、0 golden/test 改写；只需 1 条 SH-192 登记（owner/window/重开条件）+ 建议的 2 行文档收窄（`README.md:340` 的「C99 编译器」补「GCC/Clang `cc`」限定；`test/ast/sh131_portability.sh:9` 的「no GNU extension」改为如实描述），并可能需要 EDITOR/USER 一次 accepted 决定来收窄卡片验收项。
- **门禁影响**：无二进制门禁变化；`check-all` 不变；文档门禁只受 2 行措辞影响。
- **回退**：删除登记/文档收窄即可，0 二进制面；重开时按 D-<n> 走完整 portability ADR（而非只做 `CT_UNUSED`）。

**量化对比**：A 触及至少 `14` 发射器文件 + `55` test 文件（含 `39` goldens）+ `62` seed 文件 + `43` shim 字面量，并需一次两段自举；B 为 `0` 代码、`0` seed、`1` 卡 + `2` 行文档收窄。A 当前可验证收益为**零**（没有非 GNU 编译器在范围内，见 E1 `tcc:MISSING`、`cl:MISSING` 和 CI 三 job）。

## E5 — 对对方最强论点的 steelman 回应

**对方/卡片原文（quote）**：

> 方案 A：引入 `CT_UNUSED`（或等价）宏，按 `__GNUC__`/`__clang__` 守卫，替换发射器输出、shim/source 与 seed；回归全部生成物/goldens/ABI。
> ——`question.md`

> **非标准 attribute**：824 行 `__attribute__((unused))`（例 `main.c:565`）；非 GNU 编译器不识别，宜包 `#ifdef __GNUC__` 宏；
> ——`issues/selfhost/sh192-codegen-hygiene-backlog.md:18-19`

> 验收：……非 GNU 严格编译路径可编译；seed 两轮逐字节；`check-all` 绿。
> ——`issues/selfhost/sh192-codegen-hygiene-backlog.md:37`

**steelman（最强形态）**：`__attribute__((unused))` 确实是 GNU 扩展，非 GNU 编译器（如 MSVC）在语法上直接拒绝；项目对外只说「C99 编译器」（`README.md:340`），且自己的 SH-131 门禁还写着「no C11/GNU extension」。所以 A 不是微优化，而是修复一个明确的、已登记的兼容性债务；拒绝它等于让一个已知的 C99-only 用户路径继续坏掉。

**回应**：

1. 事实层面完全承认：属性非标准，非 GNU 编译器会拒绝。本席不否认这一点，也不主张把 SH-192 关闭。
2. 但 A 的**验收收益在当前平台不可观测**：E1 实测本机 `tcc:MISSING`、`cl:MISSING`，CI 三个 job 为 GCC/Clang，requirements-pool 写明平台是 Linux/macOS `cc`；实施 A 后 `check-all` 绿、goldens 更新，并不能证明非 GNU 可编译。A 的实际交付物是一个「无编译器验证的兼容性承诺」。
3. A **只做 `CT_UNUSED` 仍达不到验收**：生成 C 还发射 `__attribute__((constructor))`（`DeclWriter.type.ct:1072`）与 `__attribute__((visibility(...)))`（同文件 `:1397`/`:1746`），并且生成的 atomic 辅助使用 `__atomic_*` builtins；SH-192 的 VLA 决策（battle `sh192-vla-policy` 判 B）还明确保留了 VLA。宏化 `unused` 不能单独让「非 GNU 严格编译路径」转绿，只会把同一个平台问题重新登记在另一个符号上。
4. 代价落在文本契约上：437 处 test 字面量、39 个 golden、两轮 seed 自举和 55 个 test 文件硬断言；A 之后 `__attribute__((unused))` 的字面文本必然消失，等于同时改变生成文本契约与金标准。与之相比，B 不改变任何生成物，只改变范围声明。
5. 因此结论是**范围控制**而不是否认真实问题：当前平台下把「非 GNU 编译器」登记为 out-of-scope/P3，保留 card open，并给出重开条件；将来平台范围扩大到非 GNU 时，按新的 accepted 决策做完整的 portability 工程（attributes + VLA + builtins），而不是现在做只覆盖 `unused` 的 A。

## A 方案的失效条件（逐条）

- **A-1（前提失效：无验收面）**：当前支持平台是 GCC/Clang `cc`（requirements-pool:731；CI 三 job），当前仓库内没有非 GNU 编译器（`tcc:MISSING`、`cl:MISSING`）。若「必须支持非 GNU」未被 USER/REQ 纳入平台范围，A 的收益没有可执行的验收面；若该前提被纳入，则应先改平台范围/CI，再谈 A。
- **A-2（目标失效：范围不足）**：题述 A 仅新建 `CT_UNUSED` 并替换 `unused`。若生成 C 仍含 `__attribute__((constructor))`（seed 1 处）和 `__attribute__((visibility...))`（seed 7 处）、`__atomic_*`/C11 依赖与 VLA 残余，则「非 GNU 严格编译路径可编译」验收不成立；A 必须扩为完整 portability 层，不再是题述 A。
- **A-3（验证失效：门禁看不见）**：若 A 落地后只以现有门禁验证，则 `check-all` 的 GCC/Clang 绿不能证明非 GNU 兼容；现有 `sh131` 甚至自述「no GNU extension」而当前 seed 含 1,129 处 GNU attribute 且 `cc_rc=0`。不新增非 GNU 编译器门禁，A 的验收证据不足。
- **A-4（文本契约失效：机械替换不成立）**：A 不能只做全局查找替换——`AmalgamWriter.h.ct:2459` 是 trim 前缀逻辑，`ShellWriter.type.ct:328/367/370` 是字符串内拼装，`p192_no_dup_attr.sh:48` 要求行首字面量，55 个 test 文件/39 个 golden 依赖旧文本；任一处漏改即红，不能声称「只改发射器输出」。
- **A-5（自包含/产物集失效）**：A 必须为宏选定义位置。放公共头会改变 `--emit-c` 的产物集或自包含口径（当前 `130` 个生成头需自足）；逐文件发射则给 `258` 个生成文件增加宏定义/守卫块，现有源码无 `__GNUC__` 守卫。若不能同时满足两者，A 与现有生成单元契约冲突。
- **A-6（判重门禁盲区）**：当前 `p192_no_dup_attr` 只检查相邻双 `__attribute__((unused)) __attribute__((unused))`（seed 计数 0），但 seed 仍存在 `static __attribute__((unused)) void __attribute__((unused))` 2 处（`bootstrap/ct-ast/Lexer.c:278,282`）。以该门禁作为 A 的「全部属性已覆盖」证据会漏项；A 的覆盖清单必须独立于现有门禁重建。
- **A-7（成本失效：收益/代价倒挂）**：A 至少牵动 14 个发射器文件、55 个 test 文件（含 39 goldens）、62 个 seed 文件与两段自举；B 为 0 代码/0 seed 的登记。若没有非 GNU 平台上的实际用户/需求，投入与可验证收益不成比例。

## B 主张的失效/重开条件（供判决与后续登记）

- 用户/REQ 把非 GNU 编译器（MSVC、tcc、其他 C99 实现）明确列入支持平台，或 CI 新增非 GNU 编译器 job / 门禁。
- `README.md:340` 的「C99 编译器」被 USER 解释为对任意 C99 实现的承诺，且出现真实非 GNU 构建失败报告。
- SH-189 的「严格 C99/MSVC 兼容」被升级为强制验收并进入硬门禁。
- 任一现有或新增硬门禁在非 GNU 编译器上对当前生成 C 失败。
- 出现必须交付的 `--emit-c` 上游消费者明确要求无 GNU 扩展。

上述任一条成立，B 即失效；应重开本项并改走完整 portability ADR（不是仅 `CT_UNUSED` 的 A）。

## 对逐条判据（J-1…J-4）的供给

- **J-1**：已给出 HEAD、seed 与源码计数及位置（E1/E2）：seed 1,129 处/62 文件，发射器 89 处/14 `.ct`，`lib/core` 43 处；区分了发射字符串、trim 逻辑、手写 shim 与测试字面量。旧卡「824 行」与当前 seed 数量不同，应更新卡面计量或注明口径（行 vs 次）。
- **J-2**：证据是**混合**的：requirements-pool:731 与 CI 三 job 支持 B；README:340 与 sh131:9 支持「更宽的 C99 承诺」，是 B 必须修正的文档/门禁措辞。不能只引一侧。
- **J-3**：A 的产物自包含/宏定义位置/ABI 影响见 A-4、A-5；成本见 E4；B 的登记成本见 E4 后半。
- **J-4**：B 不需要新门禁即可登记，但需要一次 EDITOR/USER 范围确认来改卡面验收并收窄 2 行措辞；若要求非 GNU 编译门禁，则须新增编译器与 CI job（超出本项 B 窗口）。owner 应为 SH-192 owner（DEV），窗口沿用卡片 D-64 的 01-19～01-23 或按 EDITOR 裁定另排。
