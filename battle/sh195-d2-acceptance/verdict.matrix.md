# battle/sh195-d2-acceptance 判决矩阵（EDITOR 逐条填）

> 判决见 `verdict.md`；本文件只对「判据 × 证据」做二元判定（§7.9）。模板生成命令因证据席 `verify.json` E-16 缺 `exit` 被 `check` 拒绝而中止，本矩阵按 `question.md` 的 J-1…J-6 手工对齐填写。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定（成立/不成立/无法判定） |
| --- | --- | --- | --- | --- |
| J-1 | 56、12/10 切片、pin 57/56、4 簇事实准确 | `grep`/`tools/check.sh libc-ratchet`/卡面表/`battle probe` | E-1、E-3、E-4、E-10、E-14 | 不成立：56/30、4 簇 22、余 34 属实；但「已落地 12 个切片」实为 10（⑨/⑪/⑬ 未落），pin 合计 57 对实测 56 |
| J-2 | 三处阻挡是否真正不可绕（语言规则/门禁/方法余量/H7） | Parser/spec/type_cap/H7 证据；同单元 companion 方法与可绕方案实测 | E-5、E-6、E-7、E-8、E-14 | 不成立：规则/门禁真实，但「均不可绕」未证；`StmtMatchNs=4`、`MatchArmNs=7`、`ExprNs=10`、`MapBuildNs=4` 有余量，切片⑩/⑫ 为方法 helper 先例，H7 只拦自由函数 |
| J-3 | D2 收口记录的口径改写是否有既有 battle/REQ/REV 授权 | 两场 battle verdict 覆盖范围；三条债卡是否存在；卡顶/schedule 原文 | E-8、E-9、E-11、E-15 | 不成立：两场 battle 未裁三处阻挡；三债卡不存在；卡顶 `:25` 与排期 `:133` 仍写「归零」；无 REQ/REV 裁定 |
| J-4 | A 的代价/可行性（解决三处阻挡与排窗）vs B 的验收下限风险 | 阻断点源码/测试/语言改动量；D2 目标与 precedent | E-4、E-5、E-6、E-7、E-11 | 不成立（就 B 的可行性）：A 的代价可量化且 22 处有结构落点（未编译实测）；B 以未证「不可绕」豁免 22 处可增长表并留 1 单位 pin 松弛，下限不可接受 |
| J-5 | D3/D4 证据现状（含 `--print-main` 修复）是否影响 D2 裁定 | 聚合 `sh195_metrics_consumers.sh` 32/32；D4 语义/口径记录 | E-12、E-13 | 成立（限定为不影响 D2 事实判定）：32/32 聚合与 16 域 switch/snprintf=0 已复现；但 D3 逐字节无专测、D4 真实 ADT 口径未清（0 payload enum/arm、63/75 synthetic cast），SH-195 整卡不可关 |
| J-6 | 若 B/C：owner、触发、债卡、schedule/卡面更新可执行；若 A：必需阻挡与后续 | 文本/diff/owner 清单 | E-9、E-11、E-15、E-16 | 不成立（对 B）：缺授权、缺三张债卡、边界未枚举、无 owner/触发；A 的修账、pin 收紧、22 处实测与立债/排窗路径可执行（见 `verdict.md` 第四节） |

## 附加检查

- 整体判决：**A（严格归零）**；主张 B（现形）按 §7.9 判 `rejected`；不选 C（证据已足，且以悬置会滑向 B 的既成事实）。
- H-1/H-2：`proposer=DEV`、`opposition=ARCH`、`judge=EDITOR`，满足。
- E1–E5：两席均具备；轮次 1/3，未超轮。
- `bash tools/battle.sh check sh195-d2-acceptance`：**FAIL**（1 error, 4 warnings）——`verify.json: evidence E-16 missing 'exit'`；warn 为 `counter.md` E2 无「不利于己方」锚点标记、`PkgLock.type.ct`/`AmalgamWriter.h.ct`/`issues/selfhost/sh195-...md` 锚点路径未解析。判决产物按约束不修改 `verify.json` 或 `counter.md`；需证据席/反对席修正后再通过。
- `bash tools/battle.sh verdict sh195-d2-acceptance`：因上述 `check` 失败而未生成模板（本矩阵手工补全）。
- 未运行 `bash selfhost/check-all.sh`（证据席 E-16 显式 skip；本判决不声称全门禁绿）。
- 未修改源码/卡/规范/`verify.json`；未 commit/push。
