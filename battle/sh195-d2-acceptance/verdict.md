判决：A（严格归零）——主张席方案 B（现形）不成立（§7.9 `rejected`）：D2 验收维持「`realloc` 直调归零」，56 处不算达标；SH-195 当前窗（12-23～01-16）不关闭，D2 子项记「未完成」；先修账与 pin，再按现行语言/门禁规则实测并清 4 簇 22 处，只有实测确认不可落点后才立 LANG/治理债、另开 battle 与排窗。

- 标的：`battle/sh195-d2-acceptance/question.md` 的 A/B/C 三案；主张席 B（接受边界）及其 `claim.md` 自认的「B 现形不成立、须 B′ 修正」。
- 判据：J-1…J-6；证据：`verify.json`（E-1…E-15，E-16 显式 skip）、`claim.md`、`counter.md`。
- 适用规则：主规范 §7.9（逐判据二元判定；判据未满足或任一失效条件被证实 → 主张不成立）；§7.10（不选 C 时须给出明确出口，本裁直接以 A 为出口）。
- 生效范围：见第三节；范围外不得引用本判决。

## 一、逐条判定（J-1…J-6）

| 判据 | 判定 | 结论 |
| --- | --- | --- |
| J-1 56、12/10 切片、pin 57/56、4 簇事实准确 | 不成立 | 56/30 文件、4 簇 6+6+5+5=22、余 34 属实；但收口记录「已落地 12 个切片」与表内 10 行、历史 10 个提交冲突（⑨/⑪/⑬ 未落），且 pin 合计 57 对实测 56，账目不实。 |
| J-2 三处阻挡是否真正不可绕 | 不成立 | 三项规则/门禁真实，但「均不可绕」未被证明且被反证削弱：同单元 companion 有余量（`StmtMatchNs=4`、`MatchArmNs=7`、`ExprNs=10`、`MapBuildNs=4`）、私有/静态方法已有先例、`PkgLockNs` 可在现有 12 个方法体内收敛、H7 只拦新增自由函数的 `ct-free: pure/factory`。证否的只是三个特定设计，不是「不存在落点」。 |
| J-3 口径改写是否有既有 battle/REQ/REV 授权 | 不成立 | 两场既有 battle 未裁三处阻挡；三条 LANG/治理债无卡；卡顶 `:25` 与 `master-schedule:133` 仍写「归零」；收口记录单方面改写，无授权。 |
| J-4 A 的代价/可行性 vs B 的验收下限风险 | 不成立（就 B 的可行性而言） | A 的账单已量化；22 处有结构落点但未编译实测。B 以未证「不可绕」豁免 22 处可增长行/文本表、并留 1 单位 pin 松弛，下限不可接受；不能用「收益边界」替代验收。 |
| J-5 D3/D4 现状是否影响 D2 裁定 | 成立（限定为「不影响 D2 事实判定」） | `--print-main` 修复后 32/32 聚合绿、16 域 switch/snprintf=0；但 D3 命名逐字节无专测、D4「判定核心 match 化」口径未清（`synthetic_match_cast=63`、match 合计 75）。不影响 D2 的 56 事实，但 SH-195 整卡不可关。 |
| J-6 B/C 的 owner/触发/债卡/schedule 更新可执行；A 的必需阻挡与后续 | 不成立（对 B） | B 缺 REQ/REV 授权、缺三张债卡、边界未枚举、无 owner/触发；B′ 前置于 C。A 的修账、pin 收紧、方法 helper 实测与立债/排窗路径可执行（见第四节）。 |

## 二、理由

1. **B 的现形在程序与事实上均不成立。**
   - **12/10 不实**：`issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:1084` 写「已落地 12 个切片」，同表仅 10 行、git 仅 10 个对应提交；⑨/⑪/⑬ 未落地。以不实记账作为收口依据不可用（J-1）。
   - **pin 57/56，未真正钉住 56**：`tools/gates/libc-ratchet-baseline.tsv:74` `StmtSwitch` `realloc=2` 对实测 1；pin 合计 57、实测 56。「SH-194 棘轮继续钉住剩余 56」不成立，`StmtSwitch` 仍可回涨 1 处而保持绿（J-1）。
   - **4 簇 22 处仍是可增长的行/文本表**：`StmtMatch` 6（`:196/:322/:374/:1075/:1079/:1083`）、`Expr.h.ct` 6、`MapBuild.h.ct` 5、`PkgLock.type.ct` 5。这些不是收口记录 `:1111` 所称的「非容器化对象」；即便按 B 自己改写的「大表容器化 + 边界」口径，这 22 处也不达标，更不是「已容器化」。
   - **「三处阻挡均不可绕」未证**：`.type.ct` 禁自由函数、companion 12 方法帽、H7 三项都真实，但收口记录只证明三个特定设计会撞墙。规范允许单元内私有 helper/私有方法；示例切片⑩在 `.type.ct` 内以 `static` 方法落 helper、切片⑫以 companion 方法落 helper；`StmtMatchNs`/`MatchArmNs`/`ExprNs`/`MapBuildNs` 有余量；`PkgLock` 的 5 处都在现有 12 个方法体内，可在不改方法数下改造成通用 grower；H7 对方法 helper 不触发。两场既有 battle（`symrows-private-helper`、`d2-charstr-ratchet`）均未裁三处阻挡；`symrows` 的 J-1 反而记录「私有静态 helper + 私有行记录」「可行」（J-2、J-3）。
   - **三条债卡缺失**：`issues/lang` 无「companion 方法可单元私有」「`.type.ct` 单元私有 helper」「H7 允许有理由新增 `ct-free`」对应卡；B 的「三条债另立卡」是待办而非既成事实（J-3、J-6）。
   - **授权缺失**：卡顶 `:25`、`master-schedule:133` 仍写 D2「`realloc` 直调归零」；`docs/decisions` 与两场 battle 均无改写口径的授权（E-11、E-15）。
   因此 J-1、J-2、J-3、J-6 未满足，反对席的失效条件①（pin≠实测）、②（12≠10）、③（22 处仍是可增长表）、④（companion 有余量）、⑤（切片⑩/⑫ 是先例）、⑥（H7 只挡自由函数）、⑧（债无卡）、⑨（无授权）均被证据证实；按 §7.9 判定主张 **rejected**。

2. **不选 B，也不选 B′ 作为本轮判决。** `claim.md` 自己承认 B 现形不成立，B′ 的五项前置（REQ/REV 授权、12→10 与 57→56 更正、56 处具名清单、三张债卡、可绕性 battle）在 HEAD 均未完成。以 B′ 收口等于先制造既成事实再补授权，与 §7.9 的证据门槛相悖。B′ 只能作为未来 REQ/REV 追签后的路径，不能作为本轮生效判决。

3. **不选 C。** C 的证据清单中，12/10、pin 57/56、4 簇 22 处性质、两场 battle 覆盖范围、三债卡缺失、口径无授权均已由 `verify.json`（E-1…E-15）复现；唯一未定的是「22 处能否在不改语言/H7 下落地」，这属于 A 的执行验证，不需要以悬置验收来等待。若选 C，当前窗的验收文本仍是「归零」却无推进动作，最可能滑向 B 的既成事实；且 §7.9 下 B 已被证伪，A 才是被证伪后维持的原验收。故取 A。

4. **A 不否认已落地的进展。** D2 由 95 降至 56（−41）、3 个 D2 夹具绿、`libc-ratchet` 绿、seed/门禁记录均应保留。A 反对的是把 56 写成达标或把未证「不可绕」当作改写验收的既成依据，不是否定工作质量。

## 三、实施边界（生效范围）

- **只裁**：SH-195 的 D2 验收口径及本案主张 B（现形）是否成立。结论：B 不成立；D2 仍须「`realloc` 直调归零」；56 处不达标；SH-195 当前窗不关闭、D2 子项保持 `open`/未完成。
- **不裁**：D3 命名输出逐字节、D4「判定核心 match 化」的真实 ADT 口径（本判决不构成 SH-195 整卡关闭依据）；4 簇 22 处及余 34 处的具体容器化设计；`symrows-private-helper` / `d2-charstr-ratchet` 既有裁决的效力（仅确认它们不覆盖三处阻挡）；`H7`、D-067 B1 方法帽、LANG-73 规则本身是否应改。
- **不授权**：把卡顶 `:25` 或 `master-schedule:133` 的验收改写为「大表容器化 + 边界」；以「收益边界」「成本—收益」豁免 4 簇 22 处可增长表；关闭 SH-195 整卡；以本判决替代 REQ/REV 对口径的追签或新增 battle 裁决。
- **文本状态**：本判决不修改源码、卡、排期、规范；卡顶与 schedule 仍为「归零」，与判决一致，无需回写。若要在 A 下收窄「大表」范围（如 `Sh.h.ct` 3 处变参格式化器、单次 `realloc` 文本块是否属射程），须由 REQ/REV 明文裁定并逐条枚举后，方可同步两处文本；在此之前 56 仍计为未达标。
- **禁止触碰不变**：`selfhost/**`、`lib/**`、`bootstrap/**`、`test/**`（本轮判决只写 `battle/sh195-d2-acceptance/{verdict.md,verdict.matrix.md}`）。
- **适用批次**：HEAD `eb9239f56`；SH-195 当前窗 12-23～01-16；PIN 文件 `tools/gates/libc-ratchet-baseline.tsv` 现状（57 对 56）。

## 四、后续（owner / 触发 / 动作 / 验收）

1. **先修账与 pin（DEV；触发：下一次 SH-195 收口记录更新前）**
   - `tools/gates/libc-ratchet-baseline.tsv:74` `StmtSwitch` `realloc` 2→1；使 pin 合计=56、逐单元无余量；`bash tools/check.sh libc-ratchet` 仍绿且 `realloc=56`。
   - 收口记录 `:1084` 「已落地 12 个切片」→「10 个已落地；⑨/⑪/⑬ 受阻未落地」；受阻簇与 22 处单列，不再归入「非容器化对象」。
   - 本项仅修账/收紧棘轮，不改验收口径、不改卡顶与排期。
2. **实测 22 处可绕性（DEV + VERIFY；触发：本窗下一批切片；每簇 1 切片，先不改语言/治理规则）**
   - `StmtMatch` 6：helper 落 `StmtMatchNs`（4→5）或 `MatchArmNs`（7→8）。
   - `Expr.h.ct` 6：落 `ExprNs`（10→11）或既有私有静态方法路径。
   - `MapBuild.h.ct` 5：落 `MapBuildNs`（4→5）。
   - `PkgLock.type.ct` 5：在 `PkgLockNs` 现有 12 个方法内改通用 grower（方法数保持 12；`void *` 形参按 `battle/d2-charstr-ratchet` 让路规则登记，`char *` 不涨）。
   - 每个切片须带红/绿夹具、`type_cap_report --check`、`source_audit`/H7、`libc-ratchet`、seed 两轮逐字节、`check-all`；证据写入 `verify.json` 或新 battle 的 E1。
   - 若实测绿：继续按 A 清 22 处，再按批复核余 34 处（先由 REQ/REV 判是否属「大表」射程，不属则走显式范围收窄授权，不得沉默豁免）。
   - 若实测红（编译器/type-cap/H7 真实阻断）：才立三张 LANG/治理债卡（owner：LANG/DEV；触发：LANG-62 窗 01-27～02-06 出设计、02-09 起实施窗；治理债 owner：REV/ARCH，触发：SH-209 01-19～01-23 或最近 REV 决策窗），并在 `issues/lang` 落卡；同时新开 `battle/sh195-d2-residual` 裁三处阻挡与验收口径；SH-195 保持 open，D2 记未完成，排窗经 REQ/REV 决定。
3. **口径追签（REQ/REV；触发：任何欲把验收改为「大表容器化 + 边界」的提案）**：须新 battle（因一题一战限制）或 REQ/REV 明确裁定，并同步卡顶 `:25`、`master-schedule:133`；边界必须逐条枚举 56 处及其分类，否则不可判定、不可复核。两场既有 battle 不得再被引用为授权。
4. **SH-195 整卡（DEV/REQ/VERIFY；与本判决并行、不互相替代）**：D3 需命名输出逐字节专测；D4 需澄清真实 ADT match 口径（当前 0 payload enum/arm、63/75 synthetic cast）；D3/D4 未签收前整卡保持 open。本判决不构成关闭依据。
5. **证据席文件（VERIFY；触发：立即）**：`verify.json` 的 E-16 `exit` 为 `null`，导致 `bash tools/battle.sh check sh195-d2-acceptance` 报 `FAIL verify.json: evidence E-16 missing 'exit'`。本席按禁止触碰约束未改 `verify.json`；请证据席把该字段记为实际退出码（或在保持 `skip`/`reproduced:false` 语义下给出有效 `exit`），否则该 battle 无法通过结构校验。另有 4 条锚点类 warn（`counter.md` 的 E2 锚点标记、相对路径锚点）建议一并修正。
6. **本判决的重开条件**：① 新 battle 或实测证明 4 簇 22 处可在不改语言/H7 下清零，则 A 的代价结论重估，但不得据此自动改写验收；② REQ/REV 明文裁定收窄/下调 D2 验收并同步卡与排期；③ 若 12/10、pin 57/56 在修账后再次恶化，J-1 证据须重取；④ D3/D4 口径与证据变化不影响本判决对 D2 的结论，但影响 SH-195 整卡状态。

---

- 本席（EDITOR）只写本文件与 `verdict.matrix.md`；未修改源码/卡/规范/`verify.json`，未 commit/push。
- 检查结果：见 `verdict.matrix.md` 末尾「附加检查」；本轮 `battle.sh check` 因 E-16 缺 `exit` 未通过（失败项属证据席文件，不属判决），`battle.sh verdict` 模板生成亦因此中止，矩阵由本席按 `question.md` 的 J-1…J-6 手工对齐填写。
