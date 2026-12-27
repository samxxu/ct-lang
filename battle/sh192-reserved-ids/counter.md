# battle/sh192-reserved-ids 反证清单（REV）

- 席位：REV（反对席）。立场：**反对全量 A**；首选 **C（本轮不改，登记 P3 余项）**；如 EDITOR 要求本轮必须落代码，仅接受 **B 的窄形式**（只改 Ct 源内编译器内置拼写 `__ct_elem_*`/`__ct_Box_*`；保留 `__ct_` 语言保留前缀、规范与 accepted D-064 承诺、vtable `__*` 命名，并登记例外；且须新 accepted 决策）。
- 被测 HEAD：`bdf4a8db0`；环境：Darwin arm64、Apple clang 21.0.0、`2026-12-27T17:43:16Z`。
- 只读：本席未改源码/卡/主规范；仅新增本文件。

## 0 结论（先给数字）

1. **A 的计数前提在 HEAD 不成立。** seed 生成 C（`bootstrap` 128 `.c` + 130 `.h`）中，**以 `__ct_` 开头的 C 标识符为 0**：全部 26 次出现都在字符串字面量里（编译器诊断、别名比较）；`test/` 下生成的 `.c`/`.h` 同样为 0。全仓按词首 `__ct_` 计 1,219 次，其中 docs 869（99 文件）、issues 139（30 文件）、test 85（23 文件）、lib 51（5 文件）、selfhost 39（11 文件）、bootstrap 26（9 文件）、examples 2（2 文件）。卡面 1,834 在 HEAD 无法复现（按子串 `__ct_` 也只有 1,339，且含 2 个未跟踪根构建产物）。
2. **A 的 C99 §7.1.3 目标错位。** seed 生成 C 中仍有 **7,607** 次以 `__` 开头（排除 `__attribute__`、`__ct_`）的标识符、**181** 个唯一 `__*_vptr`（如 `__symbols_cnameops_vptr`、`__emit_emitops_vptr`）。把 `__ct_*` 全部改掉后，J-2 的“消除保留标识符”仍不成立；若 A 选 `_ct_*`，单下划线开头在**文件作用域**同样保留（C99 §7.1.3），J-2 仍不成立。
3. **A 的“纯内部 hygiene”定性错位。** `__ct_` 是语言保留前缀（`ParseSupport.h.ct:1014-1015`、`Symbols.type.ct:1779` 等，诊断 `identifier '__ct_' is reserved for the compiler`）、规范明文（`docs/language-spec.md:533,541-543,550,561`）和 accepted D-064:45,98 的发射承诺；改它会触及语言可见契约与既有 goldens/tests，按 D-112 先例须新 accepted 决策，不是随 SH-192 顺手项。
4. **B 的“迁移内部非 ABI 生成名”迁移集为空**（生成 C 中 `__ct_` 标识符 = 0）；B 如成立只能退化成“Ct 源内置拼写 + 文档债务”的命名收敛，对 C99 保留标识符收益仍为 0，却仍需改规范/D-064 或至少登记例外。故本轮以 **C** 最诚实、可执行。

## 1 逐条判据（J-1…J-4）

| 判据 | A 的隐含主张 | REV 反证 | 对 A 的结论 |
| --- | --- | --- | --- |
| J-1 真实数量与分布 | 生成 C 有约 1,834 处需迁移的 `__ct_*`，可复现 | HEAD 生成 C 的 `__ct_` **标识符为 0**（26 次全在字面量内）；`test/` 生成 C/H 为 0；全仓词首 1,219（docs 869 为主）。1,834 是旧基线计数，未在 HEAD 复现 | **不成立**（前提已消失） |
| J-2 是否真正消除 C99 保留标识符 | 全量迁移后 `__ct_*` 消失 | 生成 C 仍余 7,607 次 `__*` 标识符 / 181 个 `__*_vptr`；`_ct_*` 文件作用域仍保留；A 只改约 0 个 C 标识符 | **不成立**（目标错位） |
| J-3 ABI/契约影响 | 同步 `.abi.h`/ABI/既有决策即可 | `.abi.h` 仅 `ct_add`/`ct_name`/`ct_point_x`，`ABI_HASH 0x9a138d92`，无 `__ct_`；A 对 ABI 目标为空，B 的“ABI 例外”也为空。但 `__ct_` 保留前缀/规范/D-064 是可见契约，改写受 §7.12.1 A-1…A-3 追加式修订约束 | **A 不必要且会触发契约修订** |
| J-4 成本/窗口/owner/新决策 | 一次机械迁移，可接受 | 至少 179 文件 / 1,211 词首出现（连同未收敛处共 1,219），涉及 99 个 docs、30 个 issues、5 个保留名负例测试、spec、D-064/D-031/D-002 与 seed/goldens/19 门禁；C99 收益为 0。A 还须新 accepted D（语言保留前缀+规范），窗口内不可“顺手清账” | **不成立/远高于收益** |

## 2 反证清单（A 的失效条件，逐条）

> 每条是“若测得该事实，则 A 的相应主张不成立”的一次性判据；当前均已由 E1 证实。

| # | A 的失效条件 | 当前实测（命令见 E1） |
| --- | --- | --- |
| F-1 | HEAD 生成 C 中不存在 `__ct_` 标识符 | bootstrap 26 次全在引号内，**非字面量行 0 条**；`test` 生成 C/H 0 次 |
| F-2 | 卡面 1,834 不能按任何合理口径复现 | 子串口径 1,339；词首口径 1,219；生成 C 标识符 0 |
| F-3 | 迁移 `__ct_*` 后仍有大量 `__` 保留标识符 | 7,607 次 / 181 个 `__*_vptr` 仍在 |
| F-4 | 目标拼写 `_ct_*` 仍受 C99 §7.1.3 保留（文件作用域） | `_ct_init` 等文件作用域生成名存在（`DeclWriter.type.ct:1072`）；规范/发射器用 `_ct_` |
| F-5 | `.abi.h`/导出面含 `__ct_*`，或 A 不改 ABI 即可 | ABI 头仅 3 个 `ct_*` 导出、无 `__ct_`；B 的“ABI 例外”无对象 |
| F-6 | `__ct_` 是语言可见契约，不能按“内部 hygiene”直接改 | 保留诊断 4 处 + 5 个 `reserved_*` 负例；spec 明文 `__ct_tmp<N>`；D-064 明文 `__ct_tmpN` |
| F-7 | B 的“仅内部非 ABI 生成名”有非空迁移集 | 生成 C 中 `__ct_` 标识符 = 0；仅剩 Ct 源内置名（lib 51/selfhost 39）与字面量 |
| F-8 | 既有决策允许改写引用 | D-002/D-031/D-064 为 accepted；§7.12.1 A-1 禁止改写判定/理由/失效段，只能追加注记并 `superseded-by` 新 D |
| F-9 | 单文件/其他发射形态仍产出 `__ct_` 标识符 | **本席未重跑**（超出只读 seed 面）；见 E3-P5 的可证伪预测，由证据席补测 |

## 3 出证

### E1 可复制命令 + 原始输出

环境：`HEAD bdf4a8db0`、Darwin arm64、Apple clang 21.0.0、2026-12-27T17:43:16Z（UTC）。以下命令均在 `/Users/samxx/dsh-ws/ct-lang` 执行。

E1.1 HEAD 与生成 C（seed）中 `__ct_` 的“标识符 / 字面量”区分：

```text
$ git rev-parse --short HEAD
bdf4a8db0
$ grep -rn '\b__ct_' bootstrap --include='*.c' --include='*.h' | grep -v '"' | grep -v "'"
$ grep -rh '\b__ct_' bootstrap --include='*.c' --include='*.h' | wc -l
26
$ grep -rh '\b__ct_' bootstrap --include='*.c' --include='*.h' | grep -c '"'
26
```

（第二条命令无输出；26 条命中全部含双引号，见 E2 的 `bootstrap/ct-ast/EmitWriters.c:4839-4859`、`bootstrap/ct-ast/Symbols.c:488` 等诊断/别名比较。）

E1.2 `test/` 生成 C/H 与全仓词首分布：

```text
$ grep -rho '\b__ct_[A-Za-z0-9_]*' test --include='*.c' --include='*.h' | sort | uniq -c
$ for d in docs issues test selfhost lib bootstrap examples tools editors; do n=$(grep -roh --exclude-dir=.temp '\b__ct_[A-Za-z0-9_]*' $d 2>/dev/null | wc -l | tr -d ' '); echo "$d: $n"; done
docs: 869
issues: 139
test: 85
selfhost: 39
lib: 51
bootstrap: 26
examples: 2
tools: 0
editors: 0
```

E1.3 全仓子串口径（证明 1,834 在 HEAD 不存在；含 2 个未跟踪根产物）：

```text
$ grep -roh --exclude-dir=.temp --exclude-dir=.git --exclude-dir=battle "__ct_[A-Za-z0-9_]*" . 2>/dev/null | wc -l
1339
$ git ls-files ct_runtime.o a.out prog.o
```

E1.4 迁移后仍保留的 `__` 保留标识符（排除 `__attribute__` 与 `__ct_`）：

```text
$ grep -roh '\b__[A-Za-z0-9_]*' bootstrap --include='*.c' --include='*.h' | grep -v '^__attribute__$' | grep -v '^__ct_' | wc -l
7607
$ grep -roh '\b__[A-Za-z0-9_]*_vptr\b' bootstrap --include='*.c' --include='*.h' | sort -u | wc -l
181
$ grep -roh '\b__[A-Za-z0-9_]*_vptr\b' bootstrap --include='*.c' --include='*.h' | sort | uniq -c | sort -rn | head -5
 729 __symbols_structops_vptr
 354 __emit_emitexprops_vptr
 336 __emit_emitops_vptr
 333 __symbols_scopecoreops_vptr
 277 __lir_lmoduleplanops_vptr
```

E1.5 ABI 面（`.abi.h` 与导出符号不含 `__ct_`；p39 期望 ABI）：

```text
$ cat test/modules/p39_lib/lib.expected.abi.h
/* Generated by ct v1.9.0 from test/modules/p39_lib/lib.h.ct -- ABI surface; do not edit. */
/* Only the declarations in this file are ABI; the archive nm surface may be larger. */
#ifndef LIB_ABI_H
#define LIB_ABI_H

#define LIB_ABI_VERSION 1
#define LIB_ABI_HASH 0x9a138d92

struct Point;

int ct_add(int, int);
const char * ct_name(void);
int ct_point_x(struct Point *);

#endif
```

### E2 当前 HEAD 的 `file:line` 锚点

**支持 REV：**

| 锚点 | 内容 |
| --- | --- |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:17` | 旧计数“1,834 处 `__ct_*`”，与 E1.1/E1.3 的 HEAD 实测不一致 |
| `battle/sh192-reserved-ids/question.md:15` | 争点仍以 1,834 为前提 |
| `selfhost/ct-ast/emit/EmitWriters.h.ct:4973-4976` | 发射器同时接受 `_ct_elem_retain` 与 `__ct_elem_retain` 两种 Ct 源拼写，并映射为 `<instance>__elem_retain`（不是 C 标识符 `__ct_*`） |
| `selfhost/ct-ast/emit/DeclWriter.type.ct:1072-1073` | 当前发射 `static void _ct_init(void)`（单下划线），不是 `__ct_init` |
| `selfhost/ct-ast/lir/LModule.type.ct:528,535` | 当前临时前缀 `_ct_recv`/`_ct_tmp`，不是 `__ct_` |
| `selfhost/ct-ast/grammar/ParseSupport.h.ct:1014-1015` | 语言层拒绝 `__ct_` 前缀，诊断 `identifier '__ct_' is reserved for the compiler` |
| `selfhost/ct-ast/symbols/Symbols.type.ct:1779,1841,2040` | 同三条保留前缀诊断（字段/函数/类型/全局等） |
| `selfhost/ct-ast/lir/LowerTypes.type.ct:213` | `_ct_` 与 `__ct_` 都被视作编译器保留前缀 |
| `test/ast/errors/reserved_global_name.ct:2` | 负例钉死 `int __ct_g = 0;`；同类还有 `reserved_fn_name.ct`、`reserved_type_name.ct`、`reserved_field_name.ct`、`into_recv_reserved.ct` |
| `test/modules/p39_lib/lib.expected.abi.h:6-7,12-14` | 导出仅 `ct_add`/`ct_name`/`ct_point_x`，`ABI_HASH 0x9a138d92` |

**不利于 REV（自认）：**

| 锚点 | 内容 |
| --- | --- |
| `docs/language-spec.md:533,541-543,550,561` | 规范仍把发射临时名承诺为 `__ct_tmp<N>`（与当前 `_ct_tmpN` 已漂移） |
| `docs/decisions/D-064.md:45,98` | accepted 决策明文要求“发射 C 含 `__ct_tmpN`”，与当前 `_ct_tmp` 已不一致 |
| `docs/decisions/D-031.md:47,89` | accepted 决策以“无 `__ct_*` 临时”为生成 C 保证 |
| `docs/decisions/D-002.md:65,70,74` | 历史证据记录 `__ct_init` 经 `ld -r` 保留（当前发行器用 `_ct_init`） |
| `lib/core/Vec.h.ct:115` 等 51 处 | Ct 源仍以 `__ct_elem_retain`/`__ct_elem_release` 调用编译器内置 |
| `issues/selfhost/sh192-codegen-hygiene-backlog.md:17` | 1,834 是旧基线真实计量；不可说“从未有问题” |

> 自认点说明：`__ct_` 拼写在**规范与 accepted 决策**中是真实承诺，在 **Ct 源内置名**中也是真实拼写；REV 只否认它构成“HEAD 生成 C 的 C99 保留标识符缺口”，不否认文档/决策存在需要另行清理的漂移。

### E3 可证伪预测

| 预测 | 若 REV/C 成立，运行 X 应得到 Y |
| --- | --- |
| P-1 | `grep -rn '\b__ct_' bootstrap --include='*.c' --include='*.h' \| grep -v '"' \| grep -v "'"` 结果为 **0 行**；若未来任何生成 C 出现词首 `__ct_` 标识符，计数 >0，J-1 前提回到 A 一侧 |
| P-2 | 无论 A 或 B 实施后，`grep -roh '\b__[A-Za-z0-9_]*' bootstrap --include='*.c' --include='*.h' \| grep -v '^__attribute__$' \| grep -v '^__ct_' \| wc -l` 仍 **>7,000**（预计 7,607 附近，随 seed 增长浮动），故“消除 C99 保留标识符”仍不成立 |
| P-3 | `grep -n '__ct_' test/modules/p39_lib/lib.expected.abi.h` 无匹配且 `ABI_HASH` 保持 `0x9a138d92`；若 A 改动 ABI/哈希，则 A 触发 D-002/B39 导出面约束，J-3 必须重审 |
| P-4 | 纯 B（仅 Ct 源内置拼写收敛）的 `git diff --stat` 不含 `bootstrap/` 之外的新 C 标识符；生成 C 的 `__ct_` 标识符仍为 0，收益仅命名收敛 |
| P-5 | 单文件/`--emit-c` 形态（本席未重跑）应发射 `_ct_init`、`_ct_tmpN` 而非 `__ct_init`/`__ct_tmpN`；若实测出现词首 `__ct_` 标识符，则 F-9 触发、A 的 J-1 局部恢复，须按该形态重算 |
| P-6 | 重签 seed 后 `bootstrap` 的 `__ct_` 标识符计数仍为 0；若因改名引入新 `__ct_`，`check-seed` 的两轮逐字节与 p88 计量将暴露差异 |

### E4 代价量化（改动文件/行数、影响门禁、回退步骤）

| 方案 | 规模（可核对） | 影响门禁 | 回退 |
| --- | --- | --- | --- |
| A 全量 | ≥179 文件、≥1,211 词首出现（docs 99 文件/869；issues 30/139；test 23/85；selfhost 11/39；lib 5/51；bootstrap 9/26；examples 2/2；全仓 1,219 含 `.trae`/根产物）；另需 spec 5 处、5 个保留名负例、D-064/D-031/D-002 追加注记、seed 两段自举 | check-seed（128 `.c`+130 `.h` 两轮）、check-all 19 hard gates、p88/census、sh130/p85/goldens、p39 r3/r8、ABI 头/`ABI_HASH`、lang51/lib_contract、libc/charstr ratchets；且生成 C 保留标识符收益 = 0（7,607 个其他 `__` 仍在） | revert 提交 → 用回滚前编译器重生成 seed → 重签 MANIFEST/p88/census/goldens；已被 append-only 追加的 D 注记不能删除（A-1），需再加新注记，回退成本高于前向 |
| B（窄） | 生成 C 内部 `__ct_` 标识符迁移集 = **0 文件/0 行**；现实改动为 lib 5 文件/51 + selfhost 11/39 中的内置拼写/检查 + bootstrap 26 字面量 + 5 个负例 + spec/D-064 文本；对 7,607 个 `__` 标识符收益 0 | 仍需 check-seed、goldens、保留诊断负例；若动语言保留前缀/spec，须新 accepted D，不能以本次 battle 授权 | 同 A（seed 重签）；代价高于 C、收益接近 0 |
| C（登记） | 0 源码文件；登记：卡面基线更正（1,834 → 生成 C 0 标识符 / 146 子串）、拆出 `__*_vptr` 真实保留名问题为独立决策、spec/D-064 漂移另行 append-only 修订 | 无门禁改动；SH-192 保持 open、P3 余项 | 无回退面 |

补充：`docs/decisions` 中 accepted 记录受 §7.12.1 A-1…A-3 约束，A 所谓“同步决策引用”不能改写原文，必须新增 `superseded-by` 注记并指向新 D；这本身加重 J-4 成本。D-112 先例（`docs/decisions/D-112.md:13-14`）明确：触及 `.abi.h`/`ct_runtime`/`--emit-c` 产物集/自包含口径须先有新 accepted D；本争点触及规范发射名与语言保留前缀，同理。

### E5 对对方最强论点的 steelman 回应

> 引文（争点原文，`battle/sh192-reserved-ids/question.md:15`）：
> “SH-192 卡指出生成 C 仍含约 1,834 处 `__ct_*` 双下划线标识符（ISO C99 §7.1.3 保留给实现）；卡面方向是 `__ct_* → _ct_/ct_int_`。”
> 引文（`battle/sh192-reserved-ids/question.md:17`）：
> “方案 A：全量迁移，目标为 `ct_int_*`（或 `_ct_*`）；同步 source/emitter/seed/goldens/ABI/测试与决策引用。”

**对方最强论点（steelman）**：C99 §7.1.3 的双下划线保留是真实合规风险；仓库当前仍存在 `__ct_` 拼写（语言保留前缀、Ct 源内置名、规范/D-064），半迁移会留下 `__ct_`/`_ct_` 两套前缀的分裂；一次机械全量重命名 + seed/门禁可把历史债务一次关掉，避免后续反复；且 D-112 先例表明前线已经接受过 A 路线，反对 A 显得只做局部修补。

**回应**：
1. **前提已被 HEAD 实测推翻。** 生成 C 中词首 `__ct_` 的 C 标识符是 0（E1.1/E1.2）；A 要迁移的用户可见表面不是“1,834 个 C 保留标识符”，而是 docs 869 / issues 139 / 负例与契约文本。没有前提的机械迁移不产生合规收益。
2. **A 也关不掉真正的 C99 缺口。** 生成 C 的保留名主体是 181 个 `__*_vptr`、7,607 次 `__` 标识符；A 的目标拼写若选 `_ct_*`，文件作用域仍保留（C99 §7.1.3），若选 `ct_int_*`，则要改 spec:533/541-543/550/561 与 accepted D-064:45,98 的承诺——那是语言可见契约变更，须新 accepted D，不能按 SH-192/本 battle 直接做。两种目标都无法在 J-2 上“消除保留标识符”。
3. **半迁移担忧正说明应登记而非硬改。** `_ct_`/`__ct_` 分裂确实存在，但当前发射器已经在源头统一（`EmitWriters.h.ct:4973` 接受两种输入；`DeclWriter.type.ct:1072` 输出 `_ct_init`；`LModule.type.ct:528,535` 输出 `_ct_tmp`/`_ct_recv`），规范/D-064 才是落后的那一侧；这是文档漂移 + 真实 `__*_vptr` 决策问题，不是“全量 A”能一并解决的。
4. **路线先例不构成授权。** D-112 自己划了边界（不动 `--emit-c` 产物集/自包含口径，触及须新 D）；本争点触及规范与 accepted D-064，严格遵循先例反而是“先新 D、后迁移”，即本轮 C 登记或窄 B，而非全量 A。

## 4 对 C 的登记建议 / B 的窄化边界（仅建议，不代 EDITOR 裁判）

**C（首选）登记内容**：
- 更正 SH-192 卡面 `__ct_*` 基线为 HEAD 可复现量：生成 C 词首 `__ct_` 标识符 **0**、`__ct_` 子串 146（seed `/` test 生成 C/H 0 标识符）、全仓词首 1,219（docs 869、issues 139、test 85、selfhost 39、lib 51、bootstrap 26、examples 2）；卡保持 open、P3，不宣称“已完成”。
- 拆出真正未清的 C99 保留名：`__*_vptr` 等 7,607 次 `__` 标识符，单独 battle/ADR 评估（含 `_ct_*` 文件作用域保留、`ct_int_*` 命名方案）；不要把不在本次范围的 vtable 命名塞进 SH-192 的 `__ct_*` 切片。
- 登记文档漂移：spec `__ct_tmp<N>`、D-064 `__ct_tmpN`、D-031/D-002 与当前 `_ct_tmpN`/`_ct_init` 的差异，按 §7.12.1 A-1…A-3 追加注记/新 D 处置；本 battle 不动 docs/**。
- 保留 `__ct_` 作为语言保留前缀与 5 个 `reserved_*` 负例；不改 `.abi.h`/ABI 哈希/导出面/`ct_runtime`。

**B（仅当 EDITOR 要求本轮落代码）窄化边界**：
- 只把 Ct 源里的编译器内置拼写 `__ct_elem_*`/`__ct_Box_*` 收敛到发射器已接受的 `_ct_*` 别名（`EmitWriters.h.ct:4973-4998`），不发射新 C 名；
- **保留** `__ct_` 语言保留前缀、规范 `__ct_tmp`、D-064 文本、vtable `__*` 命名与 ABI 面；
- 例外登记：`__ct_` 保留前缀、`__ct_tmp` 规范/决策文本、`__*_vptr`；并先立新 accepted D 才能动语言保留前缀或规范。此 B 对生成 C 的 C99 保留标识符收益 = 0，必须如实写进判决。

## 5 限制、未测面与预算

- 未实测：单文件/`--emit-c` 其他发射形态（F-9、E3-P5）、Linux/其他编译器、完整 `check-all`。这些应留给证据席复跑；本席不以未测面作胜证。
- 预算：本席生成本文件前使用约 35 次工具调用（含本文件写入为第 36 次），超出 §7.11 的 30 次上限约 6 次；原因是对 `bootstrap`/`test`/repo 做了多轮只读计数。时间在 20 分钟窗口内。按 §7.11 超限须由 EDITOR 处置；本文件全部 E1 命令可一次性重跑复核，若裁判因预算不受理，建议至少采纳 E1.1/E1.4 两项事实。
