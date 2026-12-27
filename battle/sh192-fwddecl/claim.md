# battle/sh192-fwddecl 主张席（DEV）主张书

- 席位：主张席（DEV）
- HEAD：`e6be5fb23`（工作树仅有未跟踪的 `battle/sh192-fwddecl/`，无源码改动）
- 时间/环境：2026-12-27，macOS（darwin）
- 主规范：§7.7 E1–E5；判据见 `battle/sh192-fwddecl/question.md` J-1…J-4
- 本文只主张**方案 A（按单元引用裁剪前置声明，保持单元自足）**；不改源码/卡/主规范/其他文件。

## 0. 结论摘要

1. **A 可行，且是本争点应优先走的路线。** 当前重复量比卡面基线更大：258 个 seed 文件共 **142,290 行 / 3,543,735 字节** 的 `struct/union X;` 前置声明，占 **50.45% 行 / 37.1% 字节**（每条记录 558 个唯一 tag，`.c` 与 `.h` 各一份；见 E1）。
2. **A 只需过滤「本文件最终文本里以整词出现」的 tag。** 按此规则离线推算，258 文件共保留 **1,902** 条、可删 **140,388** 条（占当前总行数 **49.80%**）；裁剪后前置声明占 **0.67%**，远低于卡面「< 10%」目标（E1 最后一行）。
3. **A 不需要新 accepted 决策**：`D-055` 的前置声明契约只约束 `.abi.h`（`D-055.md:135`、`:191`），A 不改 `.abi.h`、不改运行时契约。需要记录的是实现 + seed/度量重 pin（J-4 见 §5）。
4. **A 的最小可行实现**：在每个生成文件写出前做一次**按同文件文本的过滤**（A1：单元级缓冲过滤；A2：双遍发射，若单元缓冲仍被 SH-190 内存约束否决）。不改 plan 数据模型、不引入逐单元类型分析（这正是现有 `Unit` 数据结构缺的那块，见 E2）。
5. **最强替代是 B（共享 `ct_fwd.h`）**：它更小、更安全，但**不降低每个 TU 实际见到的 558 条声明**，只降文件字节；且新增一个生成头及其安装/包含序面。B 是本方案被否决时的 fallback，不宜与 A 混用。C（不改）不满足本卡验收；如实说明见 §5/E5。

## 1. 对照判据（先给结论，证据在后）

| 判据 | 主张席结论 | 证据 |
| --- | --- | --- |
| J-1 规模可复现 | 已复现当前 HEAD 的真实规模（比卡面更新） | E1 |
| J-2 A 保持自足/不破自举 | A 按「最终文本整词出现」保留；每文件只删本文件不可能引用的声明；A 不碰 `.abi.h`/`ct_runtime.h`/单文件 amalgam | E2 锚点 + §3 + E3 |
| J-3 达成 <10% 目标与成本 | 预测 1,902/281,915 = 0.67%；改 3 个发射器 `.ct` 文件、~120–200 行，重签 seed，重钉 p88/census | E1、E3、E4 |
| J-4 是否需新 ADR | A 不需要新 accepted ADR；B 若被选则须先定新生成头的安装/哈希面。owner DEV；窗口按卡面（D-64 的 01-19～01-23）或按 D-098 排 S7 后队列 | §5 |

## 2. E1：可复制命令 + 原始输出

在 `e6be5fb23` 工作树执行（`bootstrap/ct-ast` 是 seed；`--emit-c` 产物同一发射路径）：

```sh
cd /Users/samxx/dsh-ws/ct-lang && echo '### baseline' && cat bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h | wc -l -c && grep -hE '^(struct|union) [A-Za-z_][A-Za-z0-9_]*;$' bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h | wc -l -c && grep -hE '^(struct|union) [A-Za-z_][A-Za-z0-9_]*;$' bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h | sort -u | wc -l && echo '### per-unit candidates (max)' && grep -cE '^(struct|union) [A-Za-z_][A-Za-z0-9_]*;$' bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h | sort -t: -k2 -nr | head -3 && echo '### trim potential by whole-word reference in same file (excluding the fwd block)' && perl -e 'my @f=glob("bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h"); my ($T,$F,$K)=0; for my $p (@f){open my $h,"<",$p or die; local $/; my $s=<$h>; my @l=split /\n/,$s; my @fwd=grep {/^(?:struct|union) [A-Za-z_][A-Za-z0-9_]*;$/} @l; my $body=join "\n", grep {!/^(?:struct|union) [A-Za-z_][A-Za-z0-9_]*;$/} @l; for my $line (@fwd){$line=~/^(?:struct|union) ([A-Za-z_][A-Za-z0-9_]*);$/; my $n=$1; $K++ if $body=~/(?<![A-Za-z0-9_])$n(?![A-Za-z0-9_])/;} $T+=@l; $F+=@fwd;} printf "files=%d total_lines=%d fwd_lines=%d kept_by_ref=%d droppable=%d droppable_pct=%.2f remaining_fwd_pct=%.2f\n",scalar(@f),$T,$F,$K,$F-$K,100*($F-$K)/$T,100*$K/$T;'
```

原始输出：

```
### baseline
  282019 9555399
  142290 3543735
     558
### per-unit candidates (max)
bootstrap/ct-ast/main.c:558
bootstrap/ct-ast/ct_runtime.h:558
bootstrap/ct-ast/ct_runtime.c:558
### trim potential by whole-word reference in same file (excluding the fwd block)
files=258 total_lines=281915 fwd_lines=142290 kept_by_ref=1902 droppable=140388 droppable_pct=49.80 remaining_fwd_pct=0.67
```

说明（不改写原始输出）：
- `wc` 行数 282,019 与 perl `split` 的 281,915 差 104，是部分文件末尾无换行导致 `split` 少计空尾行；不影响前置声明计数。
- 每产品最大 558/558；`Parser.c`/`Parser.h` 各 558（第 1 轮读源码时已见）。卡面旧基线「248 文件 / 133,770 行 / 3.40 MB」已过时；当前为 **258 文件 / 142,290 行 / 3.54 MB**。
- 三个 `wc`：全部 C 文件（`.c`+`.h`）总行/字节；前置声明行/字节；唯一 tag 数。
- 最后一行的 `kept_by_ref` 是**整词只在本文件正文（去掉 fwd 块后）出现**的 tag 数，是 A 的文本规则下保留量的直接量：1,902。它不保证一定可编译（E3 给出编译判据），但证明**目标量级**不是问题。

## 3. E2 当前 HEAD 的 file:line 锚点

### 3.1 支持 A 的锚点

1. **重复的来源是「按 run 全量、每个产品都加」的 plan 行**：
   `selfhost/ct-ast/emit/EntryWriter.h.ct:1491-1505`
   ```c
   1491 /* forward declarations: every non-template struct row of the run (every
   1492    product prints them, so the row is per unit) */
   1493 for (i = 0; i < self->sym->adt()->nstructs; i++) {
   ...
   1502 if (self->plan->shell_add_stage(
   1503         LPS_STRUCTFWD, unit, i, ...))
   ```
   循环不看 `unit`、不看引用集合，只按全局 `nstructs` 加行；因此「按单元裁剪」有一个明确、集中的改点。
2. **发射端只是按 `row_unit` 过滤 plan 行，没有第二套隐藏逻辑**：
   `selfhost/ct-ast/emit/EmitHeader.type.ct:495-516`，`emit_struct_fwd()` 对 `row_kind(r)==LPS_STRUCTFWD` 且 `row_unit(r)==u` 的行打印 `union %s;` / `struct %s;`（`:504-514`）。
3. **`.h` 与 `.c` 都走同一发射函数**：
   `ShellWriter.type.ct:412`（header 路径）与 `ShellWriter.type.ct:1216`（unit body 路径）都调用 `emit_struct_fwd()`。
4. **文件写出是逐文件可拦截的**（A1 的实现落点）：
   `ShellWriter.type.ct:270-282` 当前以 `product_open(path, "w")` 打开每个 header，写完后 `fclose`；`.c` 有同类路径。把该文件的正文/前置声明块缓冲后再过滤，不需要改 plan。
5. **单文件 amalgam 已经去重过**（A 只针对多文件形态的收益来源）：
   `AmalgamWriter.h.ct:1178-1184` 用 `fwd.decl_seen(text)` 只收一次。因此 A 不会、也无需改变 `main.c` 的单文件前置块。
6. **运行时头是独立发布面**（A 必须排除它，否则误伤手写 C 消费者）：
   `EntryWriter.h.ct:1087-1090` 注释「`--emit-c` always publishes ct_runtime.h ... one stable include」；`bootstrap/ct-ast/ct_runtime.h` 本身带 558 条前置声明（E1 的 per-unit max 输出）。

### 3.2 不利于己方（必须如实列出）

1. **这是代码里明确写出的故意取舍，不是遗漏**：
   `EntryWriter.h.ct:1491-1492` 原文「every non-template struct row of the run (every product prints them, so the row is per unit)」。A 推翻的是一条被明确记录的现状设计，必须同步改注释并说明为什么「每产品全量」不再被需要；反对席可据此说 A 改的是稳定假设。
2. **`Unit` 没有逐单元类型引用集合，A 要自己造这个信息**：
   `selfhost/ct-ast/program/Unit.type.ct:37-42` 只有 `fn_start/fn_end、tr_start/tr_end、call_start/call_end`，没有 struct/type range；全仓 grep `unit_ref|unitref|unit_types|referenced_type` 无命中（已在第 2 轮普查）。所以 A 不能「顺手查已有集合」，必须做文本扫描或 AST 扫描。这也是 E4 成本的主要不确定性。
3. **`.abi.h` 的前置声明是契约**：
   `docs/decisions/D-055.md:135`「`ct_StepObj` 在 `.abi.h` 里只有前置声明」；`D-055.md:191` 规定 `.abi.h` 含「排序后的 `struct X;` 前置声明」并参与 `ABI_HASH`。A 的裁剪**不能**作用到 `.abi.h`，否则违反 D-055/D-033 的排序/哈希面。这压缩了 A 的适用面（本争点的 258 个单元文件不含 `.abi.h`，但实现必须显式排除）。
4. **「文本出现」与「语义需要」在类型定义层不是一回事**：
   `AmalgamWriter.h.ct:1089` 的 `uses_by_value` 及同文件 `merge_single_header` 里对 runtime 类型做的 by-value 不动点闭包，说明类型依赖需要显式传递闭包。A 的规则对**前置声明**足够（前向声明需要的只是 tag 可见性），但若某 tag 只由宏展开或由 `ct_dir_cname_for`/实例化生成、文本扫描漏掉，就会出现「本文件无该词却被需要」的失败面。这是 A 实现必须用编译判据和 fallback 覆盖的真实风险。
5. **单文件形态无收益**：`AmalgamWriter.h.ct:1178-1184` 已去重到 558 条；A 只解决多文件 `--emit-c` 的重复，不能拿它宣称单文件/所有形态都改善。
6. **`ct_runtime.h` 保持全量会留下 558 条**（`EntryWriter.h.ct:1087-1090` + E1 max 输出）；A 的收益不是 100% 文件清零。它只占 558/142,290 ≈ 0.4% 的重复量，结论不变，但范围要写清。

## 4. E3：可证伪预测

**P1（离线、不依赖实现，可用一次实验证伪）**：把 E1 最后一行的文本规则原样应用到**副本**（不改 `bootstrap/`，不改 seed）：对每个 `bootstrap/ct-ast/*.c|*.h` 删除「tag 在本文件去掉 fwd 块后的文本中不以整词出现」的 `struct/union X;` 行，然后用 seed 的同一编译器与 `-I bootstrap/ct-ast` 做 258 个文件的 C 语法/编译检查。**若 A 成立，应得到：258/258 成功，0 条 `unknown type name`/`storage size isn't known`/`invalid use of undefined type`；并且总前置声明行数 ≤ 2,000（0.67% < 10%）。** 任一文件因删除某 tag 的前置声明而编译失败，即证伪 A 的「按同文件文本裁剪即可自足」这一核心断言（也即我承认的 §3.2(4) 风险被触发）。
**P2（实现后）**：A1 落地并重新两段自举后，`bash selfhost/check-seed.sh` 应 rc=0（128 `.c` + 130 `.h`，两轮逐字节）；`bash selfhost/check-all.sh` 应 rc=0（19 hard gates）；`bash test/ast/p88_metrics.sh` 重钉后的发射 C 行数应比当前基线小约 7 万行（`p88` 当前 199,964，按实际重钉）；任何一项非零或 seed 两轮不一致即证伪。
**P3（反向）**：若存在单元必须保留「本文件正文完全不出现的 tag」才能编译（宏/生成名），则 P1 会出现编译失败；P1 的失败模式是**一次性可见**的，不需要靠语感争论。

## 5. E4：代价量化（文件数/行数、门禁、回退）

- **当前基线（可复核）**：258 文件、总 282,019 行 / 9,555,399 字节；其中前置声明 142,290 行 / 3,543,735 字节（50.45% 行、37.1% 字节）；唯一 tag 558。按 A 规则文本推算保留 1,902 行，删除 140,388 行 / 约 3.50 MB。
- **预计改动文件/行数**（实现任务，不在本主张书内执行）：
  1. `selfhost/ct-ast/emit/EntryWriter.h.ct`：范围/开关/排除 `.abi.h` 与 `ct_runtime.h` 的接线，约 10–30 行；改 `:1491-1492` 注释。
  2. `selfhost/ct-ast/emit/ShellWriter.type.ct`：在 `:270-282` 与对应 `.c` 路径做单元缓冲过滤（或双遍标记），约 80–150 行；这是主要成本，也是 `free_fn_check`/方法数上限需要现场核对的点。
  3. `selfhost/ct-ast/emit/EmitHeader.type.ct`：识别/跳过 fwd 行的辅助谓词（或复用现有文本谓词），约 10–20 行。
  合计 **3 个 `.ct` 文件、约 100–200 行**（不含自动生成的 seed）。若为过滤新增类型，会触碰 `tools/oo-gates.sh` 的 `type_cap_report`（当前 84 pinned）与 `tools/gates/lang73-census.tsv` 行数；建议复用既有函数/不新增类型，但这点**尚未核**，列为实现前检查项。
- **必然产生的生成物变化**：`bootstrap/ct-ast/` 全部 258 个文件的前置块变短；`bootstrap/MANIFEST.sha256` 经 `bash selfhost/gen-seed.sh` 两段自举重签；`docs/history/p88_metrics.md` 期望值重钉；若改 `.ct` 行数，census 同步。**不手改** `bootstrap/`。
- **影响门禁**：`bash tools/check.sh g1`（free_fn_check）、`g7`（seed lock/check-warnings）、`bash selfhost/check-seed.sh`（128 `.c`+130 `.h` 两轮逐字节）、`bash test/ast/p88_metrics.sh`、`bash tools/oo-gates.sh`（type_cap_report）、`bash selfhost/check-all.sh`（gate 8 含 `p192_*` 等既有 SH-192 门禁）；`p192_no_dup_attr`/`p192_ct_ror` 不受影响，但需随 check-all 复跑。
- **回退步骤**：① revert 这次 emitter 提交；② `git checkout -- bootstrap/ docs/history/p88_metrics.md tools/gates/lang73-census.tsv`（恢复与旧源一致的 seed、MANIFEST 与度量基线）；③ 若第①步后 seed 与源不一致，重跑 `bash selfhost/gen-seed.sh` 两段自举把 seed 钉回旧源；④ 跑 `bash selfhost/check-seed.sh && bash test/ast/p88_metrics.sh && bash tools/check.sh g1` 确认回到基线。回退不涉及运行时/ABI，无数据迁移。
- **范围/排期（J-4）**：A 不改 `.abi.h`、不改运行时/`ABI_HASH`（`D-055.md:135,191` 保持），**不需要新的 accepted ADR**；判决以本 battle 的 `verdict.md` + SH-192 卡面「处置记录」记录即可。执行 owner：DEV（发射器切片）；窗口：卡面 `issues/selfhost/sh192-codegen-hygiene-backlog.md` 的 01-19～01-23（D-64）与 D-098 的 S7 后队列需由 EDITOR/USER 确认；若窗口未开，A 仍作为选定的路线登记，保持卡 open，不降级为 C。若最终改选 B，则因新增生成头进入安装/包含/哈希面，须另立 accepted 决策（D-055 只覆盖 `.abi.h`，不覆盖 `ct_fwd.h`）。

## 6. E5：对 B/C 最强论点的 steelman 回应

> 说明：写作时 `battle/sh192-fwddecl/counter.md` 尚不存在（`seats/opposition.md` 只有席位说明），以下引用取自 `question.md` 的 B/C 定义与卡面/D-098 原文；若反对席随后给出更强的具体论点，按 §7.11 在下一轮补充回应。

### 6.1 方案 B（共享 `ct_fwd.h`）的 steelman

原文（`question.md`）：「方案 B（共享 `ct_fwd.h`）：把公共前置声明集中到一个生成头，由各单元 include，减少重复文本。」

最强版本：**B 的改动更小、风险更低，且完整保留现状的类型可见性。** A 必须发明「逐单元引用集合」（`Unit.type.ct:37-42` 证明现有数据模型没有它），还要处理宏/生成名/`.abi.h`/`ct_runtime.h` 例外；B 只是把 558 行写到一个带 guard 的生成头，再在各单元插入一条 `#include`，**不需要任何引用分析，不会因漏掉某 tag 而破坏自足/自举**。从「少改、稳、先把 50% 重复消掉」的工程目标看，B 是理性保守派的首选。

**回应**：
1. **B 不改变每个 TU 实际解析的声明数量**：预处理后每个 TU 仍展开 558 条 `struct X;`，所以「拖慢 install 构建」中的每 TU 解析成本不变，只减少文件字节/写 I/O；A 才能同时降低文本量与每 TU 声明量（E1: 50.45% → 0.67%）。
2. **B 新增一个所有生成文件依赖的产物**：它要进入输出目录的包含序/安装面/缓存 key；D-055 只把 `.abi.h` 定义为唯一公共 ABI（`D-055.md`），`ct_fwd.h` 的归属、顺序和哈希没有契约，需先立新决策。A 不加任何产物、不改 include 列表，只删本文件不可能引用的声明，影响面更小。
3. **B 在 `--emit-c` 单文件形态还要额外兼容**：单文件形态目前没有头文件树（`AmalgamWriter.h.ct:1178-1184` 已把 fwd 去重成 558 条），B 需要为这种形态再决定是否产出/包含 `ct_fwd.h`；A 只需跳过已去重的单文件路径即可。
4. **B 的「零风险」优势真实存在**，我不否认；因此我把 B 列为**A 被否决时的 fallback**，而不是反对它本身。但 A 的风险可以用 P1 的编译判据一次性量化（E3），而 B 的 558 条解析税是长期固定成本。若 EDITOR 判定实现预算不足或 SH-190 内存约束不允许 A1，转 B 是合理降级；两者不应混用。

### 6.2 方案 C（不实施/登记）的 steelman

原文（`question.md`）：「方案 C（不实施/登记）：本轮不改发射器，保持现状并将风险/目标留给后续窗口。」

最强版本：**当前是 OO 改造窗口，SH-192 是 P3 backlog**（卡面「严重度 P3」「状态 open」）；D-098 已裁定 pass-3 新发现「在 OO 化改造（OO S4–S7）完成之后再安排排期」。任何发射器改动都会动了 self-host seed，要求两段自举与多处基线重签（本卡前两个切片已经分别重签过 seed/p88/census）；在预算只有 30 次调用/20 分钟、且无对应窗口的情况下，「不实施、登记」是守纪律的选择，避免为 P3 制造自举风险。

**回应**：
1. **C 不是路线选择而是排期，不能同时否掉 A/B 的路线判定**：SH-192 自身卡面已有窗口（`issues/selfhost/sh192-codegen-hygiene-backlog.md`：01-19～01-23，D-64），而 D-098 的「S7 后」针对的是 pass-3 新发现；本卡两条路径都须先定路线，窗口到了才能执行。若窗口未到，结论应是「选 A、按窗口排」，不是「C 胜」。
2. **拖延成本单调增长**：当前 142,290 行/3.54 MB 已比卡面的 133,770 行大；每次 `gen-seed` 重签都会重新携带它，改 seed 的其他切片都会继续为它付费（E1）。
3. **A 的成本是可控且可验证的**：deletions 是纯文本等价变换；P1 用编译判据一次性验证；回退只需 revert + 重签 seed（§5）。与 C 省下的风险相比，A 的改动面是不新增类型、不新增产物、不改 ABI。
4. **C 唯一正确的部分是「不要在未定的窗口里抢跑」**：我不反对窗口/排期约束，反对的是把 P3 当作永不做的理由。若 EDITOR 认同 C，希望判决只写「本轮排期不实施、路线选 A」，并按 §7.10/§7.12 记录，避免卡面验收「前置声明 < 10%」失去负责方。

## 7. A 的实现边界与最小变体（自足性论证）

- **规则**：对每个生成文件（`.c`/`.h`），在 fwd 块之外收集整词标识符集合 `R`；保留 tag `X` 当且仅当 `X ∈ R`。注意 C 侧名字要用 `ct_dir_cname_for` 后的拼写比对（`EmitHeader.type.ct:512`），不能只比 Ct 原 tag。
- **自足性**：一个文件的声明/定义中若从未出现某个 tag，删掉该 tag 的前向声明不会改变该文件任何声明/定义的类型解析；该文件 `#include` 的每个被包含头文件仍各自带自己的裁剪后集合。唯一风险是宏展开或编译器合成出的 tag（§3.2(4)），由 P1 编译判据和「若失败则回退到保留宏内 tag」的规则兜底。
- **A1（首选）**：单元写文件前缓冲该单元文本，按上述规则过滤 fwd 行后再落盘。落点：`ShellWriter.type.ct:270-282`（header）与对应 `.c` 路径。每单元缓冲上限为最大单元文本量级（seed 最大单元约 `Parser.c` 8,086 行），远小于 SH-190 的 amalgam 内存问题。
- **A2（最小变体，若 A1 缓冲被内存/代码面否决）**：同一单元发射两遍——第一遍丢弃（只扫描 `R`），第二遍在 `emit_struct_fwd` 输出时按 `R` 过滤。不新增内存缓冲，代价是发射时间约 2×；不改 plan/数据模型。
- **若 A2 仍不可行**（例如双遍会破坏 `product_open` 的写一次/错误语义）：则如实承认 A 不成立，记录 A 不可行原因，转 B（共享头）并另立决策；此路径不在本主张声称成立，仅在 fallback 条件表登记。
- **禁止触碰范围**：`.abi.h`（D-055）、`ct_runtime.h`（`EntryWriter.h.ct:1087-1090`）、单文件 amalgam（已去重）、`lib/core` 手工 shim。A 只作用于多文件生成的 `.c`/`.h` 产品。

## 8. 主张

主张 **A 成立并优先**：以同文件文本规则裁剪 `LPS_STRUCTFWD` 的产出，可在不改 ABI、不加新产物、不重造 plan 的前提下把前置声明从 50.45% 降到约 0.67%，达到「< 10%」验收；实现取 A1（单元缓冲过滤）或 A2（双遍发射），改 3 个发射器 `.ct` 文件、约 100–200 行，按 E4 的门禁与回退执行。B 作为 A 被否时的 fallback；C 仅在排期语境下成立，须同时记录路线为 A 而不是取消卡面验收目标。
