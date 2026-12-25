# battle/sh218-trait-split 主张书（DEV，方案 B）

- head：`7cac64fe8`（本席开工前 `git rev-parse HEAD` = `7cac64fe8`）
- 主张：**采 B**——关闭 SH-218 为「已由 LANG-73 形态解决」。已落事实是
  `FieldRowOps`/`Field` 破环（`Field.type.ct` + `FieldRow.trait.ct`，2 个 impl，两轮
  `check-seed` 逐字节）；单实现 trait 按 D-39 留宿主 `.type.ct`，`PkgStore` 不拆；
  保留循环 import 硬错与「一文件一 trait」门禁。旧验收「15 个拆分件/PkgStore 完整拆」
  的前提已被普查推翻（正确数 = 1，见 E1/E2），将其改写为已落事实 + 未来触发条件，
  而不是继续实施一次违背 D-39 的拆分。
- 本席不修改源码/卡/规范；以下只读命令的临时夹具均在 `/tmp`。

## E1 可复制命令 + 原始输出

### E1-1 编译器与破环件现状

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ sh selfhost/seed-ct.sh build /tmp/ct-head
$ echo $?
0
$ ls selfhost/ct-ast/symbols/Field*.ct
selfhost/ct-ast/symbols/Field.type.ct
selfhost/ct-ast/symbols/FieldRow.trait.ct
$ grep -n "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.type.ct
573:impl FieldRowOps for StructDef {
979:impl FieldRowOps for StructTmpl {
$ grep -n "pub trait\|impl .* for" selfhost/ct-ast/pkg/PkgStore.type.ct
441:pub trait ct_PkgShaNsRecOps {
464:impl ct_PkgShaNsRecOps for PkgShaNsRec {
603:pub trait ct_PkgStoreNsRecOps {
626:impl ct_PkgStoreNsRecOps for PkgStoreNsRec {
$ grep -c "impl ct_PkgShaNsRecOps for" selfhost/ct-ast/pkg/PkgStore.type.ct
1
$ grep -c "impl ct_PkgStoreNsRecOps for" selfhost/ct-ast/pkg/PkgStore.type.ct
1
$ find selfhost/ct-ast -name '*.trait.ct' | wc -l
1
$ find selfhost/ct-ast -name '*.trait.ct'
selfhost/ct-ast/symbols/FieldRow.trait.ct
```

`Field.type.ct` 是 13 行纯数据字段（现 22 行含注释），`FieldRow.trait.ct` 14 行；
`FieldRow.trait.ct:8` 只 `import symbols::Field`，不再 import `Symbols`。

### E1-2 两轮 `check-seed` 逐字节（完整原始输出）

```console
$ bash selfhost/check-seed.sh
ok   no harness builds ct-ast from the L2 chain (seed-ct.sh is the only path)
ok   seed: only regular .c/.h files, no hidden/extra entry, 128 .c + 130 .h pinned by the manifest
ok   cc builds the seed warning-free (128 .c + 130 .h)
ok   the seed binary runs (ct v1.9.0)
ok   the seed CTC_VERSION (1.9.0) matches the source
ok   the seed binary reports v1.9.0
ok   negative: a seed version mismatch is rejected
ok   round 1: the seed rebuilds ct-ast byte-identically
ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
ok   negative: a hand-edited seed copy is rejected
ok   negative control: the clean fixture is accepted
ok   negative: a symbolic link named zz.c is refused (seed-files: non-regular seed entry (symbolic links, directories, FIFOs, sockets and devices are refused): /tmp/ctseedchk.bS9J2H/negseed/symlink/bootstrap/ct-ast/zz.c)
ok   negative: a FIFO named zz.c is refused (seed-files: non-regular seed entry (symbolic links, directories, FIFOs, sockets and devices are refused): /tmp/ctseedchk.bS9J2H/negseed/fifo/bootstrap/ct-ast/zz.c)
ok   negative: a directory named zz.c is refused (seed-files: non-regular seed entry (symbolic links, directories, FIFOs, sockets and devices are refused): /tmp/ctseedchk.bS9J2H/negseed/dir/bootstrap/ct-ast/zz.c)
ok   negative: a hidden file .zz.c is refused (seed-files: hidden entry is not seed content: .zz.c)
ok   negative: an extra file notes.txt is refused (seed-files: unexpected entry (only .c and .h are seed content): notes.txt)
ok   negative: an extra file zz_extra.c is refused (seed-files: the manifest does not list the seed files exactly (manifest and directory disagree))

check-seed: OK (128 .c + 130 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

### E1-3 一文件一 trait 门禁仍生效

```console
$ rm -rf /tmp/sh218-e1-two && mkdir -p /tmp/sh218-e1-two/lib /tmp/sh218-e1-two/out
$ printf 'import lib::Two;\n#include <stdio.h>\nint main(void) { return 0; }\n' > /tmp/sh218-e1-two/main.ct
$ printf 'namespace lib;\npub trait A { int f(void); }\npub trait B { int g(void); }\n' > /tmp/sh218-e1-two/lib/Two.trait.ct
$ /tmp/ct-head build --emit-c -I /tmp/sh218-e1-two /tmp/sh218-e1-two/main.ct -o /tmp/sh218-e1-two/out 2>&1
/tmp/sh218-e1-two/lib/Two.trait.ct:3:5: error: a .trait.ct unit may declare exactly one trait
ctc: 1 error(s) generated
$ echo $?
1
```

### E1-4 循环 import 硬错仍未放松

```console
$ rm -rf /tmp/sh218-e1-cyc && mkdir -p /tmp/sh218-e1-cyc/out
$ printf 'import a;\n#include <stdio.h>\nint main(void) { return 0; }\n' > /tmp/sh218-e1-cyc/main.ct
$ printf 'import b;\nint a_v(void) { return 1; }\n' > /tmp/sh218-e1-cyc/a.h.ct
$ printf 'import a;\nint b_v(void) { return 1; }\n' > /tmp/sh218-e1-cyc/b.h.ct
$ /tmp/ct-head build --emit-c -I /tmp/sh218-e1-cyc /tmp/sh218-e1-cyc/main.ct -o /tmp/sh218-e1-cyc/out 2>&1
/tmp/sh218-e1-cyc/b.h.ct:1:1: error: circular import: '/tmp/sh218-e1-cyc/b.h.ct' imports '/tmp/sh218-e1-cyc/a.h.ct', which is still being loaded
ctc: 1 error(s) generated
$ echo $?
1
```

### E1-5 未来多实现 trait 的环（同时是 E2 不利证据）

```console
$ rm -rf /tmp/sh218-e1-future && mkdir -p /tmp/sh218-e1-future/lib /tmp/sh218-e1-future/out
$ printf 'import lib::Host;\n#include <stdio.h>\nint main(void) { return 0; }\n' > /tmp/sh218-e1-future/main.ct
$ printf 'import lib::T;\nnamespace lib;\npub struct H { int x; } use T;\n' > /tmp/sh218-e1-future/lib/Host.type.ct
$ printf 'import lib::Host;\nnamespace lib;\npub trait T { struct H *h(); }\n' > /tmp/sh218-e1-future/lib/T.trait.ct
$ /tmp/ct-head build --emit-c -I /tmp/sh218-e1-future /tmp/sh218-e1-future/main.ct -o /tmp/sh218-e1-future/out 2>&1
/tmp/sh218-e1-future/lib/T.trait.ct:1:1: error: circular import: '/tmp/sh218-e1-future/lib/T.trait.ct' imports '/tmp/sh218-e1-future/lib/Host.type.ct', which is still being loaded
ctc: 1 error(s) generated
$ echo $?
1
```

### E1-6 普查口径：不是 15，正确是 1

```console
$ grep -n "多实现 trait" docs/reviews/2026-12-17-trait-usage-survey.md | head -2
56:- **多实现 trait（真多态）：全仓仅 1 个**——`FieldRowOps`（StructDef + StructTmpl，
$ sed -n '329p' docs/planning/lang73-symbols-split.md
| 「20 个多实现单元」/「15 个真拆」 | 同上，都错在计数口径；正解 **1**，与 planning 线普查（174/175 单实现）一致 |
```

## E2 当前 HEAD 的 `file:line` 锚点

### 支持 B

| 锚点 | 内容为何支持 B |
| --- | --- |
| `selfhost/ct-ast/symbols/Field.type.ct:2-5` | 文件头明写「Split so that FieldRow.trait.ct can name it without importing Symbols, which would be a circular import (Symbols uses FieldRowOps)」——破环方案已落进源码，不是计划。 |
| `selfhost/ct-ast/symbols/Field.type.ct:10` | `pub struct Field {`，纯数据类型可独立成单元。 |
| `selfhost/ct-ast/symbols/FieldRow.trait.ct:8,12-13` | 只 import `symbols::Field`；trait 仍是 `struct Field *field_at(int i);`，未降级为 `void *`。 |
| `selfhost/ct-ast/symbols/Symbols.type.ct:23-24,573,979` | 宿主 import 两个单元；`FieldRowOps` 有 `StructDef`/`StructTmpl` 两个 impl。 |
| `selfhost/ct-ast/pkg/PkgStore.type.ct:441-445,464,603-607,626` | 两个 trait 各只有 1 个 impl；D-39 下均应内联，没有拆分理由。 |
| `docs/language-spec.md:2279-2280` | 规范原文：「trait 随第二实现诞生……禁止为单实现立 trait……第二个实现真实出现的那一刻，才把接缝提升为 trait」。 |
| `selfhost/ct-ast/grammar/Parser.h.ct:6146-6161` | D-38 段 0 的解析入口计数器：`a .trait.ct unit may declare exactly one trait`。 |
| `selfhost/ct-ast/build/Module.h.ct:707-716` | 装载器仍在深度优先栈上用 `prog < 0` 识别并报 `circular import`；没有放宽。 |
| `docs/reviews/2026-12-17-trait-usage-survey.md:56-59` | 全仓真多态仅 1 个（`FieldRowOps`）；独立 `.trait.ct` 预计 0～1 个。 |
| `docs/planning/lang73-symbols-split.md:329` | 「20 个多实现单元 / 15 个真拆」被明确判为错误口径；正解 1。 |

### 不利于己方（诚实列出）

1. **旧验收字面确实没有做完**：`issues/selfhost/sh218-trait-split-circular-import.md:71-73`
   仍要求「15 个拆分件中至少一例（`PkgStore`）能完整拆开并通过两轮自举 + `check-seed`」，
   而当前 `find selfhost/ct-ast -name '*.trait.ct' | wc -l` 只有 **1**（FieldRow），
   `PkgStore` 未拆、`PkgStore` 的两个 trait 仍内联；卡第 3 行 `status: open` 也尚未回写。
   **B 不宣称旧字面已达成，而是承认并改写它**。
2. **环的物理机制没有被 B 消除**：`issues/selfhost/sh218-trait-split-circular-import.md:57`
   说「只要 trait 签名里出现本单元定义的类型，机械拆分就成环」；E1-5 实测未来多实现
   trait 仍会撞 `circular import`。B 只是把已知正确形态（类型外提）固化为既定路径并
   保留硬错，不能保证以后每个拆分件都无环。
3. **`FieldRowOps` 名字尚未按 D-37 去 `Ops` 后缀**：`FieldRow.trait.ct:5-6` 自注
   「trait 名由 D-37 改名批次处理」；它还没有改名为 `FieldRow`，属于另一条待办
   （SH-220 邻接），不是 SH-218 的破环失败，但说明「形态已收」不等于命名已收。

## E3 可证伪预测

1. **若 B 成立**：只改文档后执行
   `git diff --stat HEAD -- selfhost lib bootstrap test`，输出应为空；再执行
   `bash selfhost/check-seed.sh`，退出码为 0 且含
   `round 1: the seed rebuilds ct-ast byte-identically` 与
   `round 2: the rebuild is a fixpoint (both rounds byte-identical)` 两行。
   任一不成立，B「无需改源码、已可关闭」即被证伪。
2. **若把 `Field.type.ct` 的拆分回退**（把 `Field` 放回 `Symbols`，同时保留
   `FieldRow.trait.ct` 通过 `Symbols` 引用 `Field`），执行
   `ct build --emit-c` 应报 `circular import: ...FieldRow.trait.ct... imports
   ...Symbols.type.ct...`；若竟然构建成功，则「破环已落」被证伪。
3. **若未来新增多实现 trait 且签名引用宿主类型**（E1-5 的 `T`/`Host` 形态）：
   `ct build` 必须以退出码 1 报 `circular import`；若静默通过，说明循环 import 硬错
   已被放松，B 的「保留硬错」被证伪。
4. **一文件一 trait 门禁**：同时含 `A`、`B` 两个 trait 的 `Two.trait.ct` 必须退出 1
   且含 `a .trait.ct unit may declare exactly one trait`；若成功则门禁被证伪。

## E4 代价量化

### B（本席方案）

- **源码/夹具/种子**：`selfhost/**`、`lib/**`、`bootstrap/**`、`test/**` 改动 **0 文件 /
  0 行**；无需重新生成 seed，无需新增构建测试。
- **文档**：改动 `issues/selfhost/sh218-trait-split-circular-import.md` **1 个文件**：
  `status: open` 回写为关闭；验收段 3 条（第 71–73 行）改写为「已落事实 +
  未来触发条件」（预计 ≤25 行 diff）。若按流程另落决策记录，最多再加 1 个
  `docs/decisions/D-*.md`（约 60–80 行），仍为文档。
- **影响门禁**：`check-seed`、`check-ast` 的循环 import 用例（`selfhost/check-ast.sh:5328-5405`）、
  一文件一 trait 用例均保持绿；不需要改 `lang73` 门禁或种子清单。
- **回退步骤**：只回退文档提交 `git revert <commit>`（或恢复该卡到 `7cac64fe8` 版本）；
  源码零变动，回退后 `check-seed` 结果不变。

### A（完整拆 PkgStore，或按旧 15 件拆）

- 最小动作也要：`PkgStore.type.ct` 890 行中拆出 `ShaPaths`（第 50–54 行）到新
  `.type.ct`、拆出 `ct_PkgShaNsRecOps` 与 `ct_PkgStoreNsRecOps` 到 2 个 `.trait.ct`
  （一文件一 trait），并改 `PkgStore.type.ct` 的 import；**至少 4 个源码文件**
  （3 新 + 1 改），之后必须重新生成 seed 并跑两轮 `check-seed`。
- 更致命的是与已接受的 D-39 冲突：这两个 trait 都只有一个 impl
  （E1-1 计数 1/1；`PkgStore.type.ct:464,626`），按 D-39 不得为单实现立 trait；
  旧口径「15 件」若全拆，按普查的 174/175 单实现会波及最多 **174 个 trait**
  （一文件一 trait 即最多 174 个新文件），并需改写 D-37/D-39 或开例外。
- 回退：上述每个新文件与 import 都要逐项回退，且 seed 需重新对齐；成本与风险远高于 B。

### C（不关闭，加触发/owner/夹具）

- 源码仍可 0 行，需新增 **1–2 个** 文档/夹具文件（触发 + owner + 可复用破环夹具），
  并持续保有 1 条 open 卡；B 已把「触发条件 + owner」写进 SH-218 验收改写，
  且 `FieldRow.trait.ct`/`Field.type.ct` 就是仓内常驻夹具（每次 `check-seed` 都会编），
  C 的增量只多一个重复夹具与一条不关闭的跟踪项。

## E5 对 A、C 最强论点的 steelman 回应

> 反对席 `counter.md` 尚未落盘；以下引用 `question.md` 的方案原文及 `SH-218` 旧验收原文
> 作为对方最强立场，不虚构反对席未发出的文字。

**A 的最强论点**（原文）：「仍按旧验收实施一次完整包级 trait 拆分（PkgStore 等）并验证
循环 import」，且卡面第 71 行仍是「15 个拆分件中至少一例（`PkgStore`）能完整拆开并通过
两轮自举 + `check-seed`」。其要点是：**没真拆过 PkgStore，就没有证明问题已解决；改验收
有移动门柱之嫌。**

回应：旧验收的前提不是被 B 新改的，而是**已被 2026-12-17 普查与后续裁定推翻**：
`docs/reviews/2026-12-17-trait-usage-survey.md:56` 说全仓多实现 trait 仅 `FieldRowOps`
一个；`docs/planning/lang73-symbols-split.md:329` 直接把「15 个真拆」判为「都错在计数
口径；正解 1」。卡面当时把「文件内 impl 数」误当成「每个 trait 的实现数」。SH-218 要
证明的结构性命题是「一个真正多实现的 trait，其签名引用宿主类型时，能否拆开后仍自举且
不放松循环检查」；这个问题由 `FieldRow` 这个**唯一真实多实现 trait** 以 2 个 impl
（`Symbols.type.ct:573,979`）+ `Field` 外提 + 两轮 `check-seed` 回答了（E1-2）。PkgStore
的两个 trait 是单实现（E1-1），按 D-39 本来就不该外置；硬拆它既不能提供新信息，又
直接违反 `docs/language-spec.md:2279` 的「禁止为单实现立 trait」。B 不是移动门柱，而是
**把过时验收改写成与已接受决策和已落事实一致的验收**，并保留未来触发条件；若拒绝 B，
等于要求用一次违背 D-39 的改动去验证一个已被回答的问题。

**C 的最强论点**（原文）：「不关闭，改为『等第二实现出现/新建多实现 trait 时再按 Field
模式处理』，写明触发与 owner，并保留/新增一个未来可复用的破环夹具或文档。」其要点是：
**未来还会再遇到环；关掉卡会丢掉触发、owner 和可复用夹具。**

回应：这三点 B 全部吸收，而不需要保持 `open`：①触发条件会写进 SH-218 验收改写——
「任何新出现第二实现的 trait，或任何 trait 签名引用宿主定义类型时」按 Field 模式先外提
类型，再拆 `.trait.ct`，owner=DEV，复核挂在 SH-209/D-37 折叠窗与 LANG-73 收口；②
owner 同样写在卡内，关闭后仍可检索；③夹具体不需要另建——`Field.type.ct` 与
`FieldRow.trait.ct` 本身是常驻、每次两轮 seed 都编译的活夹具，且其文件头（
`Field.type.ct:2-5`）解释了为何这样拆。C 唯一多出来的是「保持 open」这个状态位；它
不增加覆盖率，只增加跟踪成本。若未来真的出现新环，硬错（E1-4/E1-5）会立刻把问题暴露
在首次构建，而不是静默失效；届时按卡内触发重新立项即可。

## 逐条判据回应

| ID | 本席结论 | 依据 |
| --- | --- | --- |
| J-1 | 成立 | `Field*.ct` 存在；`FieldRowOps` 2 impl；`check-seed` 两轮逐字节（E1-1/E1-2）。 |
| J-2 | 成立 | 两个 PkgStore trait 各 1 impl（E1-1），D-39 原文（`language-spec.md:2279`）；全仓 `.trait.ct` 仅 1，正解 1（E1-6）。 |
| J-3 | 成立 | 两 trait 夹具退出 1 且报 `exactly one trait`（E1-3）；最小互 import 夹具报 `circular import`（E1-4）；锚点 `Module.h.ct:707-716`。 |
| J-4 | 成立 | 唯一 `.trait.ct` = FieldRow + `Field.type.ct` 活夹具；触发条件写入卡；两轮 seed 持续编译该夹具（E1-2）。 |
| J-5 | 成立（采 B） | 旧验收第 71–73 行确未字面完成（E2 不利 1），B 改写道为已落事实 + 触发；owner=DEV，复核 SH-209/D-37 与 LANG-73 收口。 |
| J-6 | 不采 A | A 至少 4 文件 + seed 重跑，且与 D-39「单实现不立 trait」直接冲突（E4）。 |

## 生效范围与关闭文本（拟写入 SH-218）

- `status: open` → `closed`（resolved-by: LANG-73 形态 + D-37/D-39）。
- 验收替换为：
  1. 已落：`symbols/Field.type.ct` + `symbols/FieldRow.trait.ct`（2 impl），
     `check-seed` 两轮逐字节；循环 import 硬错与一文件一 trait 门禁保留。
  2. 已裁定：单实现 trait 按 D-39 留在宿主 `.type.ct`，`PkgStore` 不拆；
     「15 个拆分件」为旧普查误计（正解 1）。
  3. 未来触发：出现第二实现/new 多实现 trait 且签名引用宿主类型时，先按 Field 模式
     外提类型（`XTypes.type.ct` 或等价单元），再拆 `.trait.ct`，owner=DEV；
     若该模式失败，重新开战。
