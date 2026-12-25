# battle/sh219-trait-names 判决矩阵（EDITOR 填）

> 由 `tools/battle.sh verdict` 生成模板后填写。裁判只对「判据 × 证据」做判定（§7.9）；判定只取「成立/不成立/无法判定」。J-3、J-4 是 A 的对照判据，J-5 是 B 的适用判据，J-6 是 C 的对照判据；本窗口唯一判决为 **B**（详见 `verdict.md`）。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定 | 判定说明 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 4 个 trait 的“单实现/方法帽而存在”事实成立且被复核 | `grep -n "impl <Trait> for" selfhost/ct-ast/**/*.ct` 每个恰 1 处；`type_cap_report.py --json` 中宿主 `EmitOps`/`ExprOps` 等计数 | E02,E04,E06,E09,E14,E15 | 不成立 | “单实现”成立：4/4 各 1 个 impl、均无 `.trait.ct`；但“方法帽而存在”不成立：`EmitOps` 仅 5 个方法、`pub trait ExprOps` 不存在，`type_cap_report --json` 无 trait 行，无法按题面方式复核。B 不采用帽成因。 |
| J-2 | 选定的处置不改公共类型/单元名（若改须量化 churn） | `git grep -l` 逐个 4 个类型名的导入文件数；trait 名改动点 `grep` 计数 | E01,E07,E08 | 成立 | 本判决选 B：类型/单元/导入零改动。4 个类型名的 `import` 文件数为 3/7/11/9，全仓引用文件数为 46/60/73/65（`selfhost/ct-ast` 内 6/9/14/11）。A 对照会改 6 个源文件/12 行 trait 位置，但也不动类型/单元/导入。 |
| J-3 | 若 A：新名不得与既有 trait/type 冲突，且不用 `Ops`/`Core`/`Aux`/`Mgr` 后缀 | 对候选名 `grep -rn "trait <name>\|struct <name>"` 结果为空；命名判据逐条列出 | claim E1-2；counter E1；verify E13 | 成立 | 仅作 A 对照：4 个候选名 `InvariantChecker`/`BindingChecker`/`TraitInstanceParser`/`TrySuffixResolver` 在双方 E1 中均 0 命中、无禁用后缀。verify.json 因 `question.md` 未列候选名而 SKIP（limitations[0]），独立复核待实施前补做；SH-220 的 ARCH 名单未定稿，A 命名仍未终局。 |
| J-4 | 若 A：行为不变、seed 可重签并过 `check-seed`；改动清单可机械核对 | seed 重签两轮逐字节；`check-all`；4 个 trait 的声明/impl/`use` 行 diff 清单 | E01,E09,E10 | 无法判定 | A 未实施：工作树无源码改动，seed 重签/`check-seed`/`check-all` 未运行，且本 battle 禁止 `selfhost/**`/`bootstrap/**`/`test/**`。trait 名已进入生成 C（E10）；成本至少 6 源文件/12 行 + 1 测试文件/3 行 + seed（18 文件/107 行 trait 专属，或 35 文件/160 行通名）。不得预记为绿。 |
| J-5 | 若 B：例外写得可机械核对（规范有明确定义、卡面记录、不会与 LANG-73 规则冲突） | 规范 §1 文本 diff；SH-219 卡处置段；`grep` 证明 4 个 trait 均无独立 `.trait.ct` | E06,E09,E11,E12 | 成立 | 按本判决 §3.3/§3.4，可写成固定 4 对 + 三条生效条件 + 失效条件，并由条件白名单机械复核；不创建 `.trait.ct`，与 LANG-73 不冲突。当前规范 §1 无此例外、SH-219 卡仍写“跟随 D-37”，故这是待落盘的实施内容，不记为已完成。 |
| J-6 | 若 C：D-37 折叠确实覆盖这 4 个单实现 trait，且本窗口不误触其名字/文件，冲突可在折叠后消失 | `grep "impl <Trait> for"` 每名 1 处；D-37/D-39/D-64 行文；`SH-209` 窗与 `SH-219` 卡「后续」段 | E02,E06,E09,E11 | 不成立 | 覆盖前提成立：4 个均单实现且无 `.trait.ct`，impl 宿主不是同名 struct，折叠后双栖冲突可消失。但窗口/卡面不一致：SH-209 窗 01-19～23、D-37 设计窗 01-27～02-06、D-41“先晋升后折叠”、SH-219 卡 04-27～05-08 冲突；折叠还依赖 HEAD 未具备的 ctc 固有方法递归。C 作为终态成立，不能作为本窗口的处置。 |

## 判定汇总

- J-1 不成立（仅帽成因半句；单实现/内联事实成立）。
- J-2 成立；J-3 成立（A 对照）；J-4 无法判定；J-5 成立（待落盘）；J-6 不成立（C 对照）。
- **判决：B**。唯一判决、实施边界与后续见 `verdict.md`。

## 附加检查

- H-1/H-2、E1–E5、轮次：见 `python3 tools/check-battle.py sh219-trait-names`。
- 判决写入 `verdict.md`；ADR 写入 `docs/decisions/D-<n>.md`；本窗口不触发 open-question，B 的到期条件与 D-37 终态已写入 `verdict.md` §3.2/§4。

## 附注

- `question.md` 的 J-3 通过方式含未按表格转义的 `\\|`，`battle.sh verdict` 生成的该行为断裂行；本矩阵已按原意补全，未修改 `question.md`。
- `verify.json` 的 J-3 因 `question.md` 未列候选名而 SKIP；本矩阵的 J-3 证据来自 claim/counter 双方的 E1，已在说明中标记为待独立复查。
