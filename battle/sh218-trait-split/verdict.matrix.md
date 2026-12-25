# battle/sh218-trait-split 判决矩阵（EDITOR 填）

> 由 `tools/battle.sh verdict` 的模板格式填写。裁判只对「判据 × 证据」做二元判定（§7.9）；判定只取「成立/不成立/无法判定」。J-1…J-6 行与 `question.md` 对齐；唯一判决为 **B**（详见 `verdict.md`）。

| 判据 | 内容 | 通过方式 | 证据（V-id） | 判定 | 判定说明 |
| --- | --- | --- | --- | --- | --- |
| J-1 | FieldRowOps/Field 破环方案确已落并自举 | `ls selfhost/ct-ast/symbols/Field*.ct`；`grep -c "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.type.ct` = 2；`bash selfhost/check-seed.sh` 两轮逐字节 | E-01，E-02 | 成立 | 两个文件在 HEAD 存在；`FieldRowOps` 恰 2 个 impl（`Symbols.type.ct:573/979`）。verify 在 HEAD `7cac64fe8` 重跑 `check-seed`：round 1/round 2 逐字节，exit 0。counter 未重跑动态项，但不影响本席采信 E-02。 |
| J-2 | PkgStore 及其他单实现 trait 按 D-39 内联，不再需要拆分 | `grep -n "pub trait\|impl .* for" selfhost/ct-ast/pkg/PkgStore.type.ct`；全仓 `.trait.ct` 数量与 impl 计数；D-39 行文 | E-03，E-04，E-05，E-08 | 成立（限定生产口径） | PkgStore 两个 trait（:441/:603）各恰 1 个内联 impl（:464/:626）。selfhost 180 个 trait 声明中仅 `FieldRowOps` 有 2 个 impl。`git ls-files '*.trait.ct'` = 3：生产 1（FieldRow）+ 测试夹具 2（Named/ReadsBase）；claim「唯一用例」只在生产/真多实现口径成立，须按此口径引用。 |
| J-3 | 「一文件一 trait」与循环 import 硬错都仍在 | 两 trait 的 `.trait.ct` 构建应失败；最小互 import 夹具应报 `circular import` | E-06，E-07，E-10 | 成立 | 两 trait 的 `.trait.ct` 在 build 与 check 双路径均 exit 1，报 `a .trait.ct unit may declare exactly one trait`，指向第二个 trait。最小 A↔B 环 build exit 1 且报 `circular import`，无环对照 exit 0。另有 N6（`test/gates/lang73_file_types.sh:90-108`）与 `selfhost/check-ast.sh:5328-5419` 的 4 条环负例 + diamond 正例锁定。 |
| J-4 | 选 B/C 后不丢失未来多实现 trait 的破环保护 | 检查现有 `.trait.ct` 的唯一用例 FieldRow + 文档；是否需新增/保留夹具 | E-11（仅 `test/`），E-13；claim E4；本席复核 `selfhost/check-ast.sh:5328-5419` | 成立（关闭前须按 `verdict.md` §4 补专用夹具） | 纠正反对席：counter E1-6 只扫 `test`/`tools`，verify E-11 只扫 `test/*.sh`；实际 `selfhost/check-ast.sh:5328-5419` 已有 `circular_import_2/_3/_m_h/_self` 4 条负例 + `diamond_import` 正例，经 `check-all.sh:134` 与 CI 运行，「删掉环检查不会变红」不成立。但缺「`.trait.ct` 签名引用宿主 `.type.ct`」专用夹具；`Field`/`FieldRow` 是活正例，`Named`/`ReadsBase` 不是环夹具。按 §4 新增负例 + Field 式正例后才算闭合。 |
| J-5 | 旧验收口径（PkgStore 完整拆分 / 15 拆分件）如何处理，卡状态走哪条 | 卡面验收段 diff；关闭/等待的 owner、触发、复核路径 | E-08，E-09，E-04 | 成立（采 B 的处置路径） | 现状：卡 `status: open`，old 验收 :71-73 仍写 PkgStore/15 件（E-09）；claim 已承认字面未做，本判决同样不记为已完成。旧前提已被普查撤回（`docs/reviews/2026-12-17-trait-usage-survey.md:56`、`docs/planning/lang73-symbols-split.md:329`，正解 1）。按 `verdict.md` §3 改写为已落事实 + 未来触发，owner=DEV、ARCH 登记/裁定、EDITOR 复核；D-105:71 只说明 D-105 不自动关闭，本判决才关闭。 |
| J-6 | 若 A：剩余成本与是否违背 D-39/D-37 | 拆 PkgStore trait 的文件/行数、seed/测试影响、与单实现内联原则的冲突 | E-12，E-03，E-05，E-08 | 成立（A 被排除） | `PkgStore.type.ct` 890 行、4 个 selfhost 文件 import、180 个 trait；PkgStore 两个 trait 均单实现，A 直接违背 D-39「禁止为单实现立 trait」，D-37 折叠后还要再删。A 至少新建 3 个文件 + 改 1 个文件 + 重签 seed 并跑两轮 `check-seed`；若按旧 15 件全拆会波及 174/175 个单实现 trait。 |

## 判定汇总

- J-1 成立；J-2 成立（生产口径）；J-3 成立；J-4 成立（关闭前补专用夹具，见 `verdict.md` §4）；J-5 成立（B 的验收改写路径，旧字面未做不得宣称）；J-6 成立（A 被排除）。
- **判决：B**。关闭 SH-218 为「已由 LANG-73 形态 + D-39 裁定解决」；不采 A（不拆 PkgStore、不改源码/seed）与 C（不保持 open 等第二实现）。C 的实质保护吸收为 B 的关闭前置条件。

## 附加检查

- H-1/H-2、E1–E5、轮次：见 `python3 tools/check-battle.py sh218-trait-split`（0 errors；warnings 为 claim/counter 的 E2 标记与裸文件名锚点解析，非本案实体错误）。
- 判决写入 `verdict.md`；ADR 写入 `docs/decisions/D-<n>.md`；未触发 §7.10 open-question。
- 关前条件：卡面 §3 改写 + §4.1 专用夹具 + 触发/owner 落盘；未落盘前 SH-218 仍为 open，不得归档。
