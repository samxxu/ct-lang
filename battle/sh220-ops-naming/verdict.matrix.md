# battle/sh220-ops-naming 判决矩阵（EDITOR 填）

> 按 `tools/battle.sh verdict` 的模板格式填写。裁判只对「判据 × 证据」做二元判定（§7.9）；判定只取「成立/不成立/无法判定」。J-1…J-6 行与 `question.md` 对齐；本窗口唯一判决为 **B（修正版）**，修正条件见 `verdict.md` §4。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定 | 判定说明 |
| --- | --- | --- | --- | --- | --- |
| J-1 | 当前 `Ops` trait 数量/实现分布与 D-37 折叠范围核实 | `grep` 统计 `pub trait`/`.*Ops$`；`impl X for` 计数；`FieldRowOps` 2 impl；D-37 行文 | E2,E3,E4,E11,E15 | 成立 | `selfhost/ct-ast` 实测：181 个 trait 声明（180 pub + 1 私有 `DriverOps`）；Ops 160 = 159 pub + 私有 1；Ops 中 159 单实现 + `FieldRowOps` 2 实现；`selfhost/ct-ast` 中 180 单实现、1 多实现（E2/E3/E11/E15）。D-37 现行折叠口径为 180 个单实现（D-38），159 个 Ops 单实现是折叠删除对象，存活者仅 `FieldRowOps`。题面“pub trait 181”把总声明数写成 pub 数；证据席 E2 的 189 unique 含 8 条注释行（arm/block/has/method/name/qualifier/vptr/vtable），非声明数（见 `verdict.md` §2）。 |
| J-2 | 若 A：成本（文件/行/seed/测试）与是否与 D-37/D-39 冲突 | 改名点与生成 C 符号量；seed 重签；D-37 折叠将再删这些 trait | E2,E5,E11,E13,E16 | 成立 | A 需全量改 160 名：源约 536 处/40 文件、`test/` 144 处/15 文件、seed 约 4,196～4,703 处/68 文件（两席口径不同，见 `verdict.md` §2 第 6 项）；trait 名已入 C 符号（`MethodSigOps` 在 `Symbols.c` 11 次，E16）。159/160 会被折叠删除，A 先改后删，与 D-39“单实现=固有 impl、第二实现才晋升 trait”时序冲突；ARCH 名单未出（E11）。 |
| J-3 | 若 B/C：现存保护（13j `trait∩type` 门禁、D-105 白名单）是否保留、还缺什么（Ops 后缀检查/存活多实现 trait 的命名） | 13j 实跑；卡面验收/窗口/触发 diff | E7,E8,E9,E10,E11,E15 | 成立 | 13j 实跑 `trait-name: OK`、D-105 4 对白名单与 6 个 selftest 夹具通过、check-all 13j 已接线（E7/E8/E9）；但 13j 无 Ops 规则，160 个 Ops 仍绿（E7/E10/E15），卡面“Ops=0”在折叠前不可达（E11）。故 B 原文“只保留 13j”不足；本判决要求本审计窗补逐名 Ops 冻结（160 基线、只降不升）并改写验收，补足后 J-3 成立。 |
| J-4 | 若 B/C：D-37 折叠后存活多实现 trait 的命名路径与 owner；是否需要新增/保留夹具或门禁 | D-39/D-41 行文；`FieldRowOps` 状态；未来触发器 | E3,E5,E10,E11,E14,E17 | 成立 | `FieldRowOps` 2 impl、不在 159 个单实现折叠集；D-106:72 把其 D-37 改名归 SH-220。B 原文“折叠后再对存活多实现 trait 出角色名”须改为：(i) 触发集限定“存活且带 `Ops` 后缀”，否则 D-41 将晋升的 `DiagnosticSink`/`PkgFetcher` 等非 Ops 真多实现会被误纳入；(ii) ARCH 在 01-27～02-06 设计窗定名、随 D-37 折叠同批改名，不排在折叠后；(iii) SH-220 保留义务 owner，ARCH/REQ 对齐窗口，超期走 fallback（§4.4）。夹具：FieldRowOps 的双实现即可作样本；需在 13j selftest 补 Ops 冻结负例。 |
| J-5 | SH-220 的状态与窗口冲突如何处理（卡窗/审计窗/SH-209/D-37 窗） | 卡面 `window` 与 master-schedule 行 diff；关闭/等待路径 | E5,E11,E12,E17 | 成立 | 卡窗“03-06 后独立开批；或仅段 0（02-09～13）”（E11）与 master-schedule 12-23～01-16“SH-218/219/220 trait 三连”（E12）冲突；段 0 已由 D-38 提前交付；SH-209 卡窗仍 04-27～05-08（E17），与 D-64 的 01-19～23 不一致；D-64 把 SH-209 提前到 01-19～23 又早于 D-37 设计窗 01-27～02-06。B 须同步改卡、master-schedule、D-37/SH-209 窗口与 owner，并把本审计窗交付限定为 13j+Ops 冻结+卡面；仅改 SH-220 卡不闭合。 |
| J-6 | 三个方案与 USER 2026-12-17 命名原则（`Ops` 禁用、角色名）一致 | battle `trait-naming-oo` 判词；D-59/trait 命名规范 §5 | E5,E6,E11,E13,E14 | 成立 | 原则依据是规范 §1（`:230`）/§5（`:2276-2280`）与 D-37 ⑤；题面所称“D-59”在仓内分别是 SH-225 字符串 API 与 import alias，不是 trait 命名条款（E5/E6）。B 修正后：终态 Ops=0、单实现不立 trait、只对存活多实现出角色名，符合 D-39；A 先改名后删除违背时序且名单未定；C 终态正确但把唯一存活义务移走，且不补 Ops 门禁则新 Ops 仍可进入。 |

## 判定汇总

- J-1 成立（口径修正后）；J-2 成立（A 的成本与冲突被证实）。
- J-3、J-4、J-5、J-6 在**按 `verdict.md` §4 修正后**成立；B 原文的“只保留 13j / 折叠后命名 / 只改 SH-220 卡”对应判据不成立。
- **唯一判决：B（修正版）**。A 不作本窗处置；C 不作本窗处置。实施边界、触发、owner 与生效范围见 `verdict.md` §4–§6。

## 附加检查

- H-1/H-2、E1–E5、轮次：由 `python3 tools/check-battle.py sh220-ops-naming` 机械检查（本席只填判决矩阵）。
- 判决写入 `verdict.md`；ADR 写入 `docs/decisions/D-<n>.md`；本窗口不触发 open-question，B 的触发与 fallback 已写入 `verdict.md` §4。
