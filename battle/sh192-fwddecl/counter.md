# battle/sh192-fwddecl 反对席（REV）反证清单

- 立场：**反对 A；在 B 与 C 之间主张 B（集中 `ct_fwd.h`）**，C 只在 01-19～23 窗口/owner 不落实时作退守。按 §7.9 反对席只承担证伪；B/C 的取舍是本 battle 发起方明确要求本席给出的比较。
- 一句话：A 的收益（少解析声明）是真的，但**当前发射器没有“引用索引”可供裁剪**：前置声明在正文之前直接写进输出流，计划层是“每个产物打印全部 struct”的既有不变量；把 P3 卫生项押在一次新增引用分析上，风险和改动面都高于把 558 行集中到一个共享头。B 用最小发射面达到卡片验收（<10%），且不改变“每个单元都能看到全部类型”的可见性不变量；C 则是零改动的退守。
- 边界：只写本文件；未改源码/卡/主规范/其他文件。本席按 T1 隔离未读取 `claim.md`；E5 的“对方原文”取自 `question.md` 的方案 A 段与 SH-192 卡。

## 路线比较与主张（B vs C，附 A）

| 维度 | A 按单元引用裁剪 | B 共享 `ct_fwd.h` | C 不实施/登记 |
| --- | --- | --- | --- |
| 达到卡面验收（前置声明 <10% 总行数） | 是（理论上 1,835/142,290 引用） | 是（558 行集中于一个头） | 否（维持 50.4%） |
| 每 TU 仍解析的声明量 | 降到实际引用 | **不降**（仍解析 558） | 不变 |
| 发射器改动面 | 需要引用收集/缓冲或新计划字段，并改多处 emit | 改“发声明”为“发一次声明 + include 行”，局部 | 0 |
| 不变量风险 | 改变“每产物打印全部 struct”（`selfhost/ct-ast/emit/EntryWriter.h.ct:1491`） | 保持该可见性不变量 | 无 |
| 回归爆炸半径 | 255 个生成单元都可能因漏引用而编译失败 | 单个新头 + include 路径；失败面集中 | 无 |
| 窗口/流程 | 需新的参考分析红夹具与审计 | 可随 01-19～23 SH-209 窗落（`docs/planning/master-schedule.md:135`） | 保持 open、留给后续窗口 |

我主张 **B**：本项已由 D-64/D-24 排进 01-19～23 窗口，用户又以 `battle:` 显式触发，C 等于把已经排期的事项再无限期推后；B 以最小改动达到卡片唯一量化验收，并保住“每产物可见全部类型”的既有设计。A 的额外收益只在“少让编译器解析”，但既无构建时间目标、也无引用分析的红/绿夹具，不足以承担改动风险。若 EDITOR 判定该窗口/owner 不成立，则退守 **C**，而不是 A。

## E1 — 命令与原始输出

在 `/Users/samxx/dsh-ws/ct-lang`、HEAD `e6be5fb23` 上运行：

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ git log --oneline -1
e6be5fb23 docs(sh209): 记录 DG-11 第七切片——Stmt.parse_type_class_decl 复用 TextNs::release
$ find bootstrap -name '*.c' | wc -l
     128
$ find bootstrap -name '*.h' | wc -l
     130
$ grep -rhE '^struct [A-Za-z_][A-Za-z0-9_]*;$' bootstrap --include='*.c' --include='*.h' | wc -l
  142290
$ grep -rhE '^struct [A-Za-z_][A-Za-z0-9_]*;$' bootstrap --include='*.c' --include='*.h' | wc -c
 3543735
$ cat $(find bootstrap -name '*.c' -o -name '*.h') | wc -l
  282019
$ grep -rhoE '^struct [A-Za-z_][A-Za-z0-9_]*;$' bootstrap --include='*.c' --include='*.h' | sort -u | wc -l
    558
$ for f in $(find bootstrap -name '*.c' -o -name '*.h'); do grep -cE '^struct [A-Za-z_][A-Za-z0-9_]*;$' "$f"; done | sort | uniq -c
      3 0
    255 558
```

原始计量的直接推论：当前 seed 是 **255 个非 shim 单元，每个都恰好带 558 条 `struct X;`**（558×255=142,290），前置声明占生成树总行数 **142,290/282,019 = 50.4%**、字节 3,543,735；558 又是全树 unique 数，说明不是“按单元裁剪”，而是**每个单元复制全量**。

再计量“这些声明里有多少在本文件正文真的被引用”：

```console
$ python3 - <<'PY'
import glob,re,os
files=sorted(glob.glob('bootstrap/**/*.c',recursive=True)+glob.glob('bootstrap/**/*.h',recursive=True))
fwd=re.compile(r'^(struct|union) ([A-Za-z_]\w*);$')
usedcounts=[]
allnames=set()
for f in files:
    lines=open(f,encoding='utf-8',errors='replace').read().splitlines()
    names=set()
    body=[]
    for ln in lines:
        m=fwd.match(ln)
        if m: names.add(m.group(2))
        else: body.append(ln)
    allnames|=names
    text='\n'.join(body)
    used={n for n in names if re.search(r'\b(?:struct|union)\s+'+re.escape(n)+r'\b',text)}
    usedcounts.append((len(used),len(names),f))
print("files",len(files),"union fwd names",len(allnames))
print("max used",max(usedcounts))
print("min used",min(usedcounts))
import statistics
print("median used",statistics.median(u for u,_,_ in usedcounts))
for x in sorted(usedcounts)[-5:]: print("top",x)
for x in sorted(usedcounts)[:5]: print("bot",x)
print("total fwd lines",sum(n for _,n,_ in usedcounts))
print("total used lines",sum(u for u,_,_ in usedcounts))
PY
files 258 union fwd names 558
max used (47, 558, 'bootstrap/ct-ast/Symbols.h')
min used (0, 0, 'bootstrap/ct-ast/Module.shim.h')
median used 4.0
top (33, 558, 'bootstrap/ct-ast/Parser.c')
top (44, 558, 'bootstrap/ct-ast/EmitWriters.c')
top (44, 558, 'bootstrap/ct-ast/Symbols.c')
top (47, 558, 'bootstrap/ct-ast/Symbols.h')
bot (0, 0, 'bootstrap/ct-ast/Module.shim.h')
bot (0, 0, 'bootstrap/ct-ast/ModuleBoundary.shim.h')
bot (0, 0, 'bootstrap/ct-ast/Pkg.shim.h')
bot (0, 558, 'bootstrap/ct-ast/CallSite.c')
bot (0, 558, 'bootstrap/ct-ast/Driver.h')
total fwd lines 142290
total used lines 1835
```

**不利于己方（必须计入）**：全树只有 1,835/142,290（1.3%）的“文件×声明”在正文出现，单文件最多 47 条（`Symbols.h`），大量单元为 0。这说明 A 一旦做对，删除 98.7% 的声明是可能的；B 的 `ct_fwd.h` 不会减少每个 TU 实际解析的 558 条声明。这个反证我认可，但它证明的是“引用集很小”，**不等于“发射器已有可信的引用集”**（见 E2/E5）。

## E2 — 锚点

**支持己方**

- **P3 / open / 未来窗口**：`issues/selfhost/sh192-codegen-hygiene-backlog.md:6`（严重度 **P3（不急）**）、`:7`（状态 **open**）、`:9`（窗口 **01-19～01-23**，与 SH-209 同窗随批清）。
- **“每产物打印全部 struct”是计划层的既有设计，不是可随手过滤的冗余**：`selfhost/ct-ast/emit/EntryWriter.h.ct:1491`（注释原文 “forward declarations: every non-template struct row of the run (every product prints them, so the row is per unit)”）、`:1503`（`LPS_STRUCTFWD, unit, i` 的入队）。
- **前置声明在正文之前直接写输出流**：`selfhost/ct-ast/emit/ShellWriter.type.ct:1216`（header 体开头调用 `emit_struct_fwd`）、`:412`（另一处调用）；`selfhost/ct-ast/emit/EmitHeader.type.ct:495`（`emit_struct_fwd` 定义）、`:504`（只按 `LPS_STRUCTFWD` 行过滤）、`:513`（`struct %s;` 写出）。A 要“按引用”裁剪，必须在正文之前就知道引用集，或改发射顺序。
- **D-098 的排期纪律**：`docs/decisions/D-098.md:15`（pass-3 新发现一律等 OO S4–S7 完成后再排）、`:27`（P3 三项并入 SH-192）。当前由 D-64 提前到 01-19～23 窗，仍应作为随批清事项，由窗口统一处理。
- **已排窗口与 SH-209 同批**：`docs/planning/master-schedule.md:135`（01-19～01-23 的 SH-209 行末 “+ SH-192 生成 C hygiene backlog 随批清（D-24）”）。
- **B 不得动公共 ABI 头**：`docs/decisions/D-055.md:188`（D9 `.abi.h` 顺序/hash/版本）、`:191`（`.abi.h` 自带“排序后的 `struct X;` 前置声明”）、`:193`（前置声明按名字升序）。B 必须把共享头限制在内部单元 `.h/.c`，`.abi.h` 继续自足、原样输出。
- **seed/p88 的既有机械同步面**：`docs/history/p88_metrics.md:1759`（发射 C 当前 pin **199,948**）；卡片已有 seed 重签与 p88/census 同步的成熟流程（`issues/selfhost/sh192-codegen-hygiene-backlog.md` 的 CT_ROR / 重复 attribute 处置记录）。
- **§7.10 的 C 出口是“方案 C 或 open-question”，不是默默放弃**：`docs/spec/ai-coding-workflow.md:977`、`:981`（产出 C 方案）、`:982`（登记 open-question，写 owner、截止条件、默认裁决规则）。若改判 C，必须按这条登记 owner 与重开条件，不能只写“以后再说”。

**不利于己方**

- **卡面把 A 列为修复方向且验收目标 A 更容易达成**：`issues/selfhost/sh192-codegen-hygiene-backlog.md:32`（“前置声明按单元引用裁剪，或集中共享 `ct_fwd.h`”）、`:37`（“前置声明 < 10% 总行数为目标”）。A 是卡面明文方向，且 E1 的 1,835 条引用说明收益很大；本席反对 A 不能靠“没有授权”，只能靠成本/风险。
- **B 不解决卡面写的第一症状“拖慢 install 构建”**：`issues/selfhost/sh192-codegen-hygiene-backlog.md:16`（“拖慢 install 构建、撑大仓体”）。B 只缩仓体/磁盘文本，每个 TU 仍解析 558 条声明；若把构建慢当主因，A 才是对症，这是 B 最强的反面证据。
- **B 的统一性受 D-055 限制**：`docs/decisions/D-055.md:191` 要求公共 `.abi.h` 自带排序前置声明，因此 B 不能把 `.abi.h` 也改成 include 共享头；同一工程会并存两种前置声明形态。

## E3 — 可证伪预测

1. **对 B（我主张的路线）**：若 B 落地，运行
   `for f in $(find bootstrap -name '*.c' -o -name '*.h'); do grep -cE '^struct [A-Za-z_][A-Za-z0-9_]*;$' "$f"; done | sort | uniq -c`
   应只剩“255 个单元为 0、1 个 `ct_fwd.h` 为 558、3 个 shim 为 0”；前置声明占比应从 50.4% 降到 <1%（按 140,542 行估算约 0.4%）。同时 `bash selfhost/check-seed.sh` 与 `bash test/ast/p88_metrics.sh` 在**只更新 seed 清单/行数 pin** 后绿，任何 golden、诊断、ABI 头逐字节测试都不应需要改。若这些语义测试必须改，或 `ct_fwd.h` 没有被所有 255 个单元包含，则“B 低风险、只动发射面”的预测被证伪。
2. **对 A（我反对的路线）**：若 A 的补丁只改 `emit_struct_fwd`、而仍由 `selfhost/ct-ast/emit/ShellWriter.type.ct:1216` 在正文之前调用，则它不可能得到“正文真实引用集”，只能退化成保留全量或按 include 猜测。查看 A 的 diff：若没有新增引用数据来源（计划字段/缓冲/后置发射），其“按单元引用裁剪”的声明即为假，应判不成立；若它确实能给出完整引用集，则本席的“需要新增引用分析”判断被证伪。
3. **对 C（退守路线）**：若判 C，`git diff` 的源码路径应为 0 行，下一窗口的同一命令仍应打印 255×558/50.4% 的基线。若 C 判决后源码仍被改动，C 的“不实施”不成立。

## E4 — 代价量化

- **A**：至少触及 `selfhost/ct-ast/emit/EntryWriter.h.ct`（1491/1503 的入队规则）、`selfhost/ct-ast/emit/EmitHeader.type.ct`（495–518 的发射）、`selfhost/ct-ast/emit/ShellWriter.type.ct`（412/1216 的调用时序）三处；若走缓冲/后置发射还要改输出路径。需新增引用收集器/计划字段与红/绿夹具；**255 个生成单元全部变化**，seed 重签 + MANIFEST、`check-seed` 清单、p88 pin（当前 199,948）与 census 同步，跑 `g1/g7/check-seed/p88_metrics/check-all 19 gates`。回退：revert 该提交 → 重新 `selfhost/gen-seed.sh` 两段自举重签 → 恢复 p88/清单 pin。风险：漏一个引用，255 个单元中对应单元 C 编译失败；该失败只会在 seed 构建/CI 暴露。
- **B**：改 `EntryWriter.h.ct` 的“逐单元发声明”为共享头（或发一次）、`EmitHeader.type.ct` 增/复用发 `ct_fwd.h` 的入口、`ShellWriter.type.ct` 发 `#include "ct_fwd.h"`；新增 1 个生成头（558 行），255 个单元各改为 1 行 include。预计生成树总行数 282,019 → **140,542**（-142,290+558+255），前置声明占比 **50.4% → 0.4%**，满足卡面目标。同样要重签 seed/MANIFEST、同步 `check-seed` 头文件数（130→131）与 p88 pin，跑同样门禁；需确认 `--emit-c`/install 清单会带上 `ct_fwd.h`。回退：revert 提交 + 重签 seed + 恢复清单/p88。风险面集中在“生成头存在/被包含”，不涉及引用完整性推理。
- **C**：源码 0 文件、0 行；只按 §7.10 登记 owner/重开条件；回退成本 0。代价是 142,290 行重复声明继续留在 seed 里，D-64 已排的 01-19～23 窗口空转，且 `ct_fwd.h` 方案需要下一次再论证。
- 三者共同的外部成本：seed 两轮逐字节、p88 pin、生成树行数、CI 19 硬门禁都会受影响；所以无论 A/B，**都不是“只改发射器”**的零成本改动，这也是不能把 A 当顺手项的理由。

## E5 — 对最强论点的 steelman 回应

对方最强论点（quote，`battle/sh192-fwddecl/question.md:17`）：

> “方案 A（按单元引用裁剪）：发射器按每个单元的 include/引用裁剪它真正需要的前置声明，保持每个生成文件自足。”

以及卡面的症状（`issues/selfhost/sh192-codegen-hygiene-backlog.md:16`）：

> “`struct Foo;` 前置声明（每单元 ~550 行重复）；拖慢 install 构建、撑大仓体；”

steelman：A 是唯一同时缩“仓体”和“编译解析量”的路线；E1 显示只有 1,835/142,290（1.3%）的声明真的被引用，按引用裁剪可删 98.7%；B 只是把 558 行搬进共享头，每个 TU 仍解析全部声明，C 什么都不做。且 A 保持“每个生成文件自足”，B 需要额外文件。

回应（三条，针对原话的关键词）：

1. **“按引用裁剪”缺乏可用的引用材料**。前置声明在 `selfhost/ct-ast/emit/ShellWriter.type.ct:1216` 的头部开头就被 `emit_struct_fwd` 写出，`selfhost/ct-ast/emit/EmitHeader.type.ct:495–518` 只看计划里 `LPS_STRUCTFWD` 行，而 `selfhost/ct-ast/emit/EntryWriter.h.ct:1491` 明确把这些行按“每个产物都打印”塞进每个单元。**当前没有任何位置持有“本单元正文引用了哪些 struct”的数据**。要满足 A 的“按引用”，先得新增引用收集/缓冲/后置发射；这不是发射器里加一句 `if`。1,835 是**对已生成文本的离线测量**，不是发射器可查询的索引。
2. **“保持每个生成文件自足”在现状下已是“树级自足”**。生成 `.c` 开头确有 `#include "SymbolsTypeText.h"` 等兄弟头（见 E1 的 `bootstrap/ct-ast/ExprTypes.c` 头部），单元本来就依赖输出目录里的其他头；B 多一个同目录的 `ct_fwd.h` 并不改变这一性质。真正必须**单文件自足**的是公共 `.abi.h`（`docs/decisions/D-055.md:191`），B 明确不动它。用“A 更自足”来压 B，夸大了差别。
3. **A 的额外收益（编译时间）没有被验收指标或测量支撑**。卡面验收是“前置声明 < 10% 总行数”（`issues/selfhost/sh192-codegen-hygiene-backlog.md:37`），B 已经达到；若主因确实是“拖慢 install 构建”，正确做法是先给出可测的构建时间基线与 A 的引用完整性红/绿夹具，再把 A 作为独立事项，而不是以 P3 卫生名义同时改计划层不变量。P3、open、留到 01-19~23 窗口的现状（`issues/selfhost/sh192-codegen-hygiene-backlog.md:6`、`:7`、`:9`）支持“先在窗口做低风险 B；A 另行证明”。

如果 EDITOR 最终认为 B 仍然会在 01-19~23 窗口造成 seed/p88/gate 抖动、且 owner 未落实，则应按 `docs/spec/ai-coding-workflow.md:982` 登记 C 的 owner/截止条件，而不是在证据不足时接受 A。

## A 的失效条件（逐条）

以下任一条成立，A 的主张即不成立/失效：

1. **A 需要但拿不出引用集**：`emit_struct_fwd` 在正文前发射（`selfhost/ct-ast/emit/ShellWriter.type.ct:1216`），计划按“每产物打印全部 struct”入队（`selfhost/ct-ast/emit/EntryWriter.h.ct:1491/1503`）；若 A 不新增引用数据/缓冲/后置发射，就无法真的“按引用裁剪”，应失效。
2. **A 退化为“按 include 裁剪”**：E1 显示单文件最多只引用 47 条（`Symbols.h`），大量单元为 0；按 include 猜会同时漏声明和多声明，尤其 `.h` 与 `.c` 各有自己的依赖面，应失效。
3. **引用收集漏掉隐式发射点**：结构体 tag 可能经 vtable/drop/handback/ABI 或 C shim 宏路径出现在生成 C；漏掉任一处就会让 255 个单元中的某些 C 编译失败。若 A 没有给出覆盖所有 emit 点的红/绿夹具，其“安全裁剪”前提失效。
4. **验收只要求行数**：卡面唯一量化验收是 `<10%` 总行数（`issues/selfhost/sh192-codegen-hygiene-backlog.md:37`），B 以 0.4% 达成且不改计划不变量；A 若不能额外证明构建时间收益，其更高风险不划算，应失效。
5. **改变既有不变量却无决策**：A 实际改变“每个产物打印全部 struct、每单元可见全部类型”的设计（`selfhost/ct-ast/emit/EntryWriter.h.ct:1491`）。若没有 EDITOR/ARCH 对该不变量变化的明确裁定，A 不能以卫生切片名义落地。
6. **同窗口的门禁同步未落实**：seed 两轮、MANIFEST、`check-seed` 头文件数、p88 pin（当前 199,948）与 `check-all` 19 门禁若不在同一窗口更新，A 不可能绿；在此前提下 A 的“可优先实施”失效。
7. **窗口/owner 不可用**：`docs/planning/master-schedule.md:135` 的 01-19～23 是 SH-209 与 SH-192 同窗；若该窗口不能同时容纳两项，则应退守 C（按 §7.10 登记 owner 与重开条件），A 的排期前提失效。
