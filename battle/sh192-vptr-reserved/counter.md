# battle/sh192-vptr-reserved 反对席（REV）— 反对 A（全量改名），主张 B（保留并登记）

- 席位：REV（反对席）。HEAD：`ac60af198`。
- 立场：**反对/限制 A**（本轮全量改名 `__*_vptr`）；**主张 B**（保留当前 vptr 名，按当前
  GCC/Clang 平台与 P3 登记，不投入大规模改名）。**C 不采**：新旧命名并存或只改部分路径只会
  增加核对面，且 D-113 已不采 C。
- 范围限定：本席只判 `__*_vptr` 命名族（181/7,495）。不重开 `__ct_*`（D-113 已判 C′）、
  不重开 attribute/非 GNU（D-114 已判 B/范围外）、不碰 VLA 与 CT_ROR。
- 只写本文件；未改源码/卡/主规范/其他文件。
- 时序说明：截至本席写作，`seats/claim.md` 只有 5 行席位头（`wc -l` 实测），主张正文未落；
  因此 E5 引用立案书 `question.md:19` 的 A 原文与 `SH-192:17` 的残留陈述作为对方最强论点。

## 对 J-1…J-4 的结论速览

| 判据 | 本席结论 | 依据 |
| --- | --- | --- |
| J-1 | 成立：181 个名字 / 7,495 次可复现；全部为生成 C 的结构体成员，`.abi.h` 导出面 0 命中 | E1、E2 |
| J-2 | 改名机械可行，但非单点：5 个 emitter 文件 / 12 个格式串；且需改 accepted D-055 文字与重开 D-113 | E2、E4 |
| J-3 | **A 收益不完整、成本显著；B 残余已如实登记**：A 后仍有 attribute/`_ct_*`/`__ct_` 字面量 | E4、E3 |
| J-4 | B 不需新 accepted D；D-113/D-114 已覆盖；不占 01-19～01-23；vptr 与 attribute/VLA 分离 | E2、下文“重开条件” |

## E1 — 命令与原始输出

均在仓库根 `ct-lang`、HEAD `ac60af198` 执行，只读。原始输出如下（不删改）。

```console
$ git rev-parse --short HEAD
ac60af198
$ grep -rhoE '__[A-Za-z0-9_]+_vptr' bootstrap --include='*.c' --include='*.h' | sort -u | wc -l
181
$ grep -rhoE '__[A-Za-z0-9_]+_vptr' bootstrap --include='*.c' --include='*.h' | wc -l
7495
```

分布（同一命令加 `| sort | uniq -c | sort -rn | head -15` 的前 4 行）：

```console
    729 __symbols_structops_vptr
    354 __emit_emitexprops_vptr
    336 __emit_emitops_vptr
    333 __symbols_scopecoreops_vptr
```

`.abi.h` 导出面与 emitter 改动面：

```console
$ git ls-files '*.abi.h' | wc -l
1
$ git ls-files '*.abi.h' | xargs grep -l 'vptr' | wc -l
0
$ grep -rn '__%s_vptr' selfhost/ | sed 's/:.*//' | sort | uniq -c
      2 selfhost/ct-ast/emit/DeclWriter.type.ct
      4 selfhost/ct-ast/emit/EmitWriters.h.ct
      2 selfhost/ct-ast/emit/Init.type.ct
      2 selfhost/ct-ast/emit/LirPrint.type.ct
      2 selfhost/ct-ast/lir/LowerTypes.type.ct
$ grep -rn '__%s_vptr' selfhost/ | wc -l
12
```

A 的影响面（seed / tests / 残余）：

```console
$ ls bootstrap/ct-ast/*.c | wc -l
128
$ ls bootstrap/ct-ast/*.h | wc -l
130
$ grep -rlE '__[A-Za-z0-9_]+_vptr' bootstrap --include='*.c' --include='*.h' | wc -l
96
$ grep -rlE '__[A-Za-z0-9_]+_vptr' test --include='*.c' --include='*.h' | wc -l
93
$ grep -rlE '__[A-Za-z0-9_]+_vptr' test --include='*.expected.c' --include='*.expected.h' | wc -l
65
$ grep -rho '__attribute__' bootstrap/ct-ast --include='*.c' | wc -l
1150
$ grep -rho '__attribute__' bootstrap/ct-ast --include='*.h' | wc -l
7
$ grep -rhoE '(^|[^A-Za-z0-9_])__ct_[A-Za-z0-9_]*' bootstrap --include='*.c' --include='*.h' | wc -l
26
```

> 口径说明：本席的 `__attribute__` 词次 1,150（.c）/7（.h）是 `bootstrap/ct-ast` 全部 seed
> 文件口径，与卡面「924」或「1,129 次」口径不同；本席不改卡面，只用它证明 **B 的残余不为零**。
> `__ct_` 26 个词首命中与 D-113 一致（全在字符串字面量）。

## E2 — file:line 锚点

**【支持 B：名字是内部成员，不进 ABI】**

- `selfhost/ct-ast/emit/DeclWriter.type.ct:631`：
  `fprintf(..., "const struct %s_vtbl *__%s_vptr;\n", use, low);`
  同一发射在 `DeclWriter.type.ct:1972`。
- `selfhost/ct-ast/emit/EmitWriters.h.ct:5709` / `:5718` / `:5727` / `:5736`：
  `fprintf(..., ")->__%s_vptr, __FILE__, %d, \"", ...)`、`"->__%s_vptr->%s("`、`").__%s_vptr, ..."`、
  `".__%s_vptr->%s(&"`；成员名只有这两个发射点族，访问方式为 `->`/`.`。
- `docs/decisions/D-055.md:200`：`.abi.h` 不得出现 `_vtbl`、`_iface`、`__vptr`、`Step_vtbl`
  等内部 vtable 符号；`:94` 与 `:357` 同向。
- `selfhost/ct-ast/emit/EmitHeader.type.ct:1665`：ABI 头写入器注释重述「No `vtbl`/`iface`/`__vptr`
  spelling is written anywhere here (D-055 D9)」。
- `test/ast/abi_adapter.sh:66`：`grep -Eq '_vtbl|_iface|__vptr'` 断言 ABI 头/面不得出现这些名。
  E1 实测：唯一被跟踪的 `.abi.h` 中 0 命中。

**【支持 B：D-113 已登记同一残余，且把合并改名列为重开条件】**

- `docs/decisions/D-113.md:17`：「真正残留的 C99 保留名是 `__*_vptr` 成员名（181 个，7,495 次）
  与 `__attribute__` 等」。
- `docs/decisions/D-113.md:22`：「本轮零代码、零 seed 变更；不占 01-19～01-23 窗口。」
- `docs/decisions/D-113.md:28`：「若与 `__*_vptr` 同批改则范围重开。」
- `issues/selfhost/sh192-codegen-hygiene-backlog.md:6`：严重度 **P3（不急）**；`:17` 记录同一残留与
  C′ 结论；`:235`/`:239` 再次登记「真正残留」且「不能宣称保留标识符合规完成」。
- `docs/decisions/D-114.md:12-14`：非 GNU 编译器支持 out-of-scope/P3；即便宏化 `unused` 也不
  能宣称非 GNU 严格编译路径；`D-114.md:32-33` 给出重开条件（用户/REQ 纳入、CI 加非 GNU job 等）。
- 源码侧没有对具体 vptr 成员名的硬编码引用：`grep -rn -e '->__[A-Za-z0-9_]*vptr' -e
  '\.__[A-Za-z0-9_]*vptr' selfhost/ --include='*.ct'` 命中 8 处，全部是注释
  （如 `Init.type.ct:163`、`EmitWriters.h.ct:2780`、`Parser.h.ct:5361`），无一处是可执行引用。

**【不利于 B（承认）】**

- `battle/sh192-vptr-reserved/question.md:16`：`__*_vptr` 在 C99 §7.1.3 下属于 `__` 保留名。
- `issues/selfhost/sh192-codegen-hygiene-backlog.md:17`：「本轮如实登记、未消除，不能宣称
  SH-192 合规完成。」——B 是**承债**方案，不是合规方案，本席不辩护这一点。
- `SH-192:9`：01-19～01-23 窗口已排期（D-64 提前），即执行窗口客观存在；本席只主张该窗口
  先给已判 A 的前置声明切片等，vptr 族不占窗（`D-113.md:22`）。

**【A 的契约成本锚点】**

- `D-055.md:200` 与 `docs/decisions/D-113.md:17` 的正文都以字面 `__vptr` 记账；若 A 改名，
  这些 accepted 决策文字会失真。`D-113.md:18-21` 明确：命名漂移需 REQ 起草新的 accepted D
  并由 EDITOR+USER 签收，不得直接改 accepted 决策或 spec。本 battle 的 `docs/**` 又是禁区
  （`question.md:47`）。

## E3 — 可证伪预测

1. **B 的事实前提（可一次性验证）**：在 HEAD `ac60af198` 且未实施改名时，
   `grep -rhoE '__[A-Za-z0-9_]+_vptr' bootstrap --include='*.c' --include='*.h' | sort -u | wc -l`
   恒为 181、总数恒为 7,495；`git ls-files '*.abi.h' | xargs grep -l vptr | wc -l` 恒为 0。
   **证伪条件**：找到任一未改名 HEAD 上这两个数不同，或某个 `.abi.h` 出现 vptr。
2. **A 实施时的必然足迹**：若 A 落地，则 `git diff --stat ac60af198..<A-commit> -- bootstrap/`
   至少涉及 96 个含 vptr 的 seed 文件（共 128 `.c` + 130 `.h` 中至少 96 个变化），
   `test/` 下至少 65 个 golden expected 文件变化；且 `bash selfhost/check-seed.sh` 只有在
   用旧编译器两段重签 seed 后才可能通过。
   **证伪条件**：A 落地而 seed/测试零差异，或受影响文件数低于上述下界。
3. **A 不能单独关闭 SH-192**：若 A 实施，`grep -rho '__attribute__' bootstrap/ct-ast --include='*.c'
   | wc -l` 仍 >0（当前 1,150），文件作用域 `_ct_*` 仍有 7 个、`__ct_` 词首仍有 26 个；
   因此 SH-192 仍保持 open。**证伪条件**：A 同时把这些残余清零且不另开范围 D。
4. **B 的零回归预测**：B 为 0 代码/0 seed 变更，`git diff` 在 `selfhost/`、`bootstrap/`、`test/`
   应为空；证据席重跑 `bash selfhost/check-seed.sh`、`bash tools/check.sh g7`、
   `bash test/ast/p88_metrics.sh` 应与 HEAD 同结果。**证伪条件**：B 的落盘引入任何上述路径的 diff。

## E4 — 代价量化

| 维度 | A：全量改名 | B：保留 + 登记 |
| --- | --- | --- |
| 生成代码/seed | 重签 258 个 seed 文件（128 `.c` + 130 `.h`）；其中 96 个含 vptr；≥7,495 个成员名出现点变化；`bootstrap/MANIFEST.sha256` 重签 | 0 |
| 发射器 | 5 个 `.ct` 文件、12 个 `__%s_vptr` 格式串（`DeclWriter`×2、`EmitWriters.h`×4、`Init`×2、`LirPrint`×2、`LowerTypes`×2）；4 个文件中 8 处注释若不同步会失真 | 0 |
| 测试/goldens | 93 个 `test` 下含 vptr 的 C/H 文件，其中 65 个 golden expected；另 p88/census 需核对 | 0 |
| accepted 决策/文档 | `D-055.md:94,200,357`、`D-113.md:17`、`docs/language-spec.md:3206` 文字需改；按 `D-113.md:18-21` 需新 accepted D（EDITOR+USER） | 0（已在 D-113 / SH-192 登记） |
| 门禁 | `check-seed`（两轮逐字节）、`check.sh g7`（seed lock）、`g1`、`p88_metrics`、`lang73-census`、`check-all` 19 gates、`abi_adapter` 断言全部重跑 | 0（无代码/seed 变更） |
| 回退步骤 | revert emitter 5 文件；用旧 seed 重新 `gen-seed.sh` 两段重签 258 文件；恢复 65 golden/93 test；恢复 D 文字 → 与前进同量级的回退 | 无需回退；将来重开时再按新 accepted D 切片 |
| 收益 | 181 个名字/7,495 次 vptr 保留名归零；但 `__attribute__` 1,150（.c）/7（.h）、文件作用域 `_ct_*` 7 名、`__ct_` 词首 26 处（字符串）仍在，**ABI 收益为 0**（`.abi.h` 现存 0 个 vptr） | 保留 181/7,495 残余，如实登记；**不以合规对外宣称** |
| 净判断 | 成本跨 emitter+seed+test+accepted D，收益不能关闭 SH-192 且无 ABI 收益 | 成本 0，与 D-113/D-114 一致；债务在 P3 登记 |

## E5 — 对对方最强论点的 steelman 回应

对方最强论点（引用原文）：

> `question.md:19`：「方案 A：把 `__*_vptr` 全量改名（例如 `ct_vptr_*` 或 `ct_*_vptr`），同步
> 发射器/源/seed/测试/goldens/调试符号；不改 ABI/导出面（D-055 禁止 vtable 符号进 .abi.h）。」

配合 `SH-192:17`：「真正残留是 181 个 `__*_vptr`（7,495 次）……本轮如实登记、未消除，不能宣称
SH-192 合规完成。」以及 `question.md:16` 的 C99 §7.1.3 保留名事实。

**Steelman**：这是当前单一最大的 C99 保留名族（181 名、7,495 次），C99 §7.1.3 白纸黑字；
D-113 自己承认未消除、不能宣称合规；SH-192 窗口已排到 01-19～01-23；改名表面上只是文本替换，
一次清零，比继续背债干净。这是 A 最强的形态，本席承认其**事实基础全部为真**。

**回应（不接受其推论）**：

1. **合规事实成立，但当前危害不可观测**：受支持工具链是 GCC/Clang（`D-114.md:12-14` 把非 GNU
   支持明确列为 out-of-scope/P3），这些实现本身就使用 `__` 实现命名空间；本席在 E1 中找不到
   任何 `.abi.h` 暴露或编译失败证据。真正挡住非 GNU 路径的不是 vptr，而是 1,150 次
   `__attribute__`、GNU 语句表达式、VLA 等（`D-114.md:13-14` 已记）。只清 vptr 族**换不来**
   “非 GNU 可编译”的验收，A 的理由只剩下合规标签。
2. **改名不是机械替换，而是三方重签**：即使接受 A 的目标拼写，仍需 5 个 emitter 文件/12 个
   格式串、258 个 seed 文件重签（96 个含 vptr）、93 个 test 文件/65 个 golden、两段自举；并且
   `D-055.md:200`、`D-113.md:17` 与 spec 的 `__vptr` 文字要改，按 `D-113.md:18-21` 必须走新的
   accepted D（EDITOR+USER）。本题把这些路径（`selfhost/**`、`test/**`、`docs/**`）全列为禁区
   （`question.md:47`），**A 在本 battle 内不可执行、不可验证**；它同样需要另开窗口。
3. **A 达不到它宣称的“清零”**：E1/E3 显示 A 后仍有 `__attribute__` 1,150（.c）、`_ct_*` 文件
   作用域 7 名、`__ct_` 词首 26 处字符串。因此「A 让 SH-192 合规」在证据上不成立；A 只是把
   SH-192 的残余从“vptr+attribute+VLA”改成“attribute+VLA”，仍不能关闭卡片（`SH-192:17`、`:235`）。
4. **B 的诚实边界**：本席不主张 vptr 名合规，只主张它是 P3 的已知登记债务；不作为“已完成”。
   若用户把 C99 严格合规升为硬验收或把非 GNU 纳入范围，B 立即失效（见下），届时按 `D-113.md:28`
   重开，并**预先定好**目标拼写与 D-055 文字修订，作为一个受控切片执行，而不是在本 battle 越界改。

## A 的失效条件（A 作为本轮选项为何不成立）

1. 本题 `docs/decisions/D-113.md` 已判 C′、零代码、不占窗（`:22`），且 `question.md:47` 把
   `selfhost/**`、`test/**`、`docs/**` 列为禁区：A 的必要改动面全部在禁区，**本轮实施即越界**。
2. A 需改 accepted `D-055.md:200`（及 `:94`、`:357`）与 `D-113.md:17` 的文字；`D-113.md:18-21`
   要求命名漂移另立 accepted D（EDITOR+USER），本 battle 不得直接修改。
3. A 的收益不能覆盖成本（E4）：vptr 归零后仍有 attribute/`_ct_*`/`__ct_`，SH-192 仍 open；
   按 J-3 的收益—成本比，A 不满足。
4. A 的 ABI/导出收益为 0：`.abi.h` 现有 0 个 vptr（E1、`D-055.md:200`、
   `test/ast/abi_adapter.sh:66`）；而严重度为 P3（`SH-192:6`）。本轮没有“高收益”的紧迫性。

## 反证清单 / B 的失效条件（任一条成立，B 该条即不成立，应改判 A 或 C）

1. **真实非 GNU/严格 C99 编译失败**：任一受支持平台或 CI 因 `__*_vptr` 作为实现保留名而
   编译/链接失败，或与系统头/库的成员名实际冲突（需给出编译器、命令、错误）。当前证据为 0 条。
2. **合规升级**：用户或 REQ 把「生成 C 零 C99 保留名」升为硬验收、或按 `D-114.md:32-33` 把
   非 GNU 平台纳入范围（CI 增非 GNU job、`--emit-c` 消费者要求无 GNU 扩展等）→ B 失效。
3. **ABI 面变化**：`.abi.h`/导出面出现 vptr 或 `_vtbl` 符号（突破 `D-055.md:200`），或用户
   明确要求把 vtable 槽纳入 ABI → 内部成员名成为契约，需 A 重建。
4. **新 accepted 命名 D 或用户命令重开**：按 `D-113.md:28`「若与 `__*_vptr` 同批改则范围重开」
   或用户明确指令 → B 的“本轮不改”前提结束，按该 D 执行 A。
5. **分布假设被证伪**：发现 `__*_vptr` 并非只作结构体成员（例如文件作用域、外部链接符号、
   或跨 translation unit 的硬编码约定）→ B 的“纯内部、非 ABI”论据失效；当前 E1/E2 显示
   导出面 0 命中、源码 8 处引用全是注释，假设成立。
6. **窗口重排**：如果 SH-192 的 01-19～01-23 窗口被所有者明确要求连带清掉 vptr 族（`SH-192:9`），
   B 的“无窗口/不占窗”前提变为“有窗口且被授权”，应改判在该窗口内做 A（仍须先补 accepted D
   与目标拼写）。

## 生效范围

只约束 battle `sh192-vptr-reserved` 的 J-1–J-4 与本轮 A/B/C 选择；不改 D-113/D-114 既有结论，
不改 `__ct_*`、attribute、VLA、CT_ROR 的范围；不声称 SH-192 合规。若未来触发上述任一条，
按 D-113 重开并另立 accepted 命名 D 与新窗口。
