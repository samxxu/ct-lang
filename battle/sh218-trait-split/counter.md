# battle/sh218-trait-split 反对席（ARCH）· counter

- 仓库 `/Users/samxx/dsh-ws/ct-lang`，HEAD `7cac64fe8`，工作树除本 battle 目录外干净。
- 席位：ARCH（反对席）。只证伪方案 B，不修改源码/卡/主规范；本文件是唯一产物。
- **结论（先给）：反对 B 的「关闭」形态，推荐 C（等待但不关闭）。**
   B 的**诊断**大部分成立（D-39 后 PkgStore 两个 trait 确实不该拆、FieldRow 是全仓唯一
   真多实现 trait），但 B 的**关闭动作**把一个仍然分叉、且被 D-39/D-41 排期保证会复发
   的机制问题，替换成一条没有变量名的「未来触发条件」；同时 J-3 要求的循环 import
   硬错在仓内**没有任何回归测试**，B 关闭后无物锁定它。B 若先补上 §6 的三项条件（B'），
   再关闭才可接受。

---

## E1 证据（命令 + 原始输出）

### E1-1 FieldRowOps / Field 落点（J-1）

```console
$ ls -la selfhost/ct-ast/symbols/Field*.ct
-rw-r--r--@ 1 samxx  staff  905 Dec 17 13:49 selfhost/ct-ast/symbols/Field.type.ct
-rw-r--r--@ 1 samxx  staff  370 Dec 17 13:49 selfhost/ct-ast/symbols/FieldRow.trait.ct

$ grep -c "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.type.ct
2
$ grep -n "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.type.ct
573:impl FieldRowOps for StructDef {
979:impl FieldRowOps for StructTmpl {
$ grep -rn "trait FieldRowOps" selfhost/
selfhost/ct-ast/symbols/FieldRow.trait.ct:12:pub trait FieldRowOps {
```

`Field.type.ct` 头注释自证破环口径（`FieldRow.trait.ct` 只 import `symbols::Field`，
不再 import `Symbols`）：

```console
$ cat selfhost/ct-ast/symbols/Field.type.ct
/* Field.type.ct - one struct field, split out of Symbols (LANG-73).
 * Split so that FieldRow.trait.ct can name it without importing Symbols,
 * which would be a circular import (Symbols uses FieldRowOps). */
...
$ cat selfhost/ct-ast/symbols/FieldRow.trait.ct
...
import symbols::Field;
namespace symbols;
pub trait FieldRowOps {
    struct Field *field_at(int i);
}
```

### E1-2 PkgStore：两个 trait、各 1 个 impl（J-2）

```console
$ grep -n "pub trait\|impl .* for" selfhost/ct-ast/pkg/PkgStore.type.ct
441:pub trait ct_PkgShaNsRecOps {
464:impl ct_PkgShaNsRecOps for PkgShaNsRec {
603:pub trait ct_PkgStoreNsRecOps {
626:impl ct_PkgStoreNsRecOps for PkgStoreNsRec {
```

### E1-3 `.trait.ct` 数量与 impl 计数口径

```console
$ git ls-files '*.trait.ct'
selfhost/ct-ast/symbols/FieldRow.trait.ct
test/modules/lang73_trait_unit/lib/Named.trait.ct
test/modules/lang73_trait_unit/lib/ReadsBase.trait.ct
$ git ls-files '*.trait.ct' | wc -l
3
$ grep -rhoE "pub trait [A-Za-z0-9_]+" selfhost --include="*.ct" | wc -l
180
```

> 注意：`find . -name '*.trait.ct'` 会因 `.temp/` 下多套 worktree 副本膨胀到 48 个，
> 不能用来回答「全仓 .trait.ct 数量」。以 `git ls-files` 为准：**3 个**（1 个 selfhost
> 真用例 + 2 个测试夹具）。这同时说明 B（及 question J-4）所说「现有 `.trait.ct` 的
> 唯一用例 FieldRow」在**文件层面不准确**；只算生产 trait 才成立。

多实现 trait 的真实计数（**必须排除注释**）：先用正则统计得到 4 个「2 次」候选，
逐条复核后发现 `StmtOps`/`ParseOps`/`ParseDeclOps` 的第二次匹配都在注释里：

```console
$ for t in StmtOps ParseOps ParseDeclOps FieldRowOps; do grep -rnE "impl +$t +for " selfhost --include="*.ct"; done
StmtOps:
selfhost/ct-ast/grammar/Stmt.h.ct:2737:impl StmtOps for Stmt {
selfhost/ct-ast/grammar/StmtCore.type.ct:23:/* REF-3 O5b: the old 1,364-line `impl StmtOps for Stmt` is three narrow
ParseOps:
selfhost/ct-ast/grammar/Parser.h.ct:257:/* REF-3 O5b: the old 2,331-line `impl ParseOps for Parser` is six narrow
selfhost/ct-ast/grammar/Parser.h.ct:4565:impl ParseOps for Parser {
ParseDeclOps:
selfhost/ct-ast/grammar/Parser.h.ct:309:/* REF-3 O5b: the 716-line `impl ParseDeclOps for ParseDecl` is three
selfhost/ct-ast/grammar/Parser.h.ct:948:impl ParseDeclOps for ParseDecl {
FieldRowOps:
selfhost/ct-ast/symbols/Symbols.type.ct:573:impl FieldRowOps for StructDef {
selfhost/ct-ast/symbols/Symbols.type.ct:979:impl FieldRowOps for StructTmpl {
```

**HEAD 上真多实现 trait 确实只有 `FieldRowOps` 一个（2 个真实 impl）**；180 个 trait
声明中其余均单实现。B 的「唯一」前提在实测口径下成立。

### E1-4 循环 import 硬错实测（J-3）

用两条最小的、trait 签名引用宿主类型的互 import 单元（临时目录，未碰仓库）：

```console
$ cat lib/Host.type.ct   # import lib::Tow; struct Host { int v; } use Tow; impl Tow for Host {...}
$ cat lib/Tow.trait.ct   # import lib::Host; pub trait Tow { int f(Host *h); }
$ ./a.out build --emit-c -I "$W/cyc" "$W/cyc/main.ct" -o "$W/cyc/out"
/tmp/sh218c.U3q014/cyc/lib/Tow.trait.ct:1:1: error: circular import:
  '/tmp/sh218c.U3q014/cyc/lib/Tow.trait.ct' imports
  '/tmp/sh218c.U3q014/cyc/lib/Host.type.ct', which is still being loaded
ctc: 1 error(s) generated
rc=1
```

### E1-5 「一文件一 trait」门禁实测（J-3）

```console
$ ./a.out build --emit-c "$W/two/main.ct" -o "$W/two/out"   # Two.trait.ct 内含 trait A + trait B
/tmp/sh218.4j0KYT/two/lib/Two.trait.ct:4:5: error: a .trait.ct unit may declare
  exactly one trait
ctc: 1 error(s) generated
rc=1
```

该行为**有 CI 夹具**：`test/gates/lang73_file_types.sh` 的 N6 段同时断言多文件 build
与单文件 check 都拒、且报错指向第二个 trait 所在行（`Two.trait.ct:4:`）。接线：

```console
$ grep -rn "lang73_file_types" --exclude-dir=.temp --exclude-dir=.git .
./selfhost/check-ast.sh:10294:if bash test/gates/lang73_file_types.sh "$work/ct-ast" ...
$ grep -n "check-ast.sh" selfhost/check-all.sh
134:run_gate "8) AST compiler (...)" bash selfhost/check-ast.sh
```

### E1-6 循环 import 无回归测试（关键缺口）

```console
$ grep -rn "circular" test tools --include="*.sh" --include="*.py" --include="*.ct"
（无输出，exit 1）
$ grep -rn "circular import" selfhost --include="*.ct"
selfhost/ct-ast/symbols/Field.type.ct:5: * which would be a circular import (Symbols uses FieldRowOps).
selfhost/ct-ast/build/Module.h.ct:707:               (`prog == -1`), so reaching it again is a circular import:
selfhost/ct-ast/build/Module.h.ct:715:                    "circular import: '%s' imports '%s', which is still being loaded",
```

即：硬错**实现在源码里**（`Module.h.ct:707/715`），但 `test/`、`tools/` 下**没有一条
测试/夹具会因删除或放宽该检查而变红**。J-3 要求「最小互 import 夹具应报 circular
import」——目前只能靠一次性手工复现，不能靠门禁复现。

### E1-7 D-39 / D-41 / 旧验收原文

- 规范 §5（`docs/language-spec.md:2279`）：
  「**trait 随第二实现诞生**（USER 2026-12-17，D-39）：禁止为单实现立 trait——单实现 =
  固有 impl；**第二个实现真实出现的那一刻，才把接缝提升为 trait**。」
- D-41（`docs/planning/task-dispatch-2026-12-13.md:80`）已排期真实晋升：
  「DiagnosticSink 晋升（文本/JSON 双实现真 trait）改挂 LANG-69 起步窗 01-22～28；
  PkgFetcher 晋升维持 SH-209 窗」。当前 HEAD 中 `DiagnosticSink`/`PkgFetcher`/
  `EmitterBackend`/`Visitor` 四个 trait 名字**均不存在**（grep 无输出），即它们尚未诞生。
- SH-218 旧验收（`issues/selfhost/sh218-trait-split-circular-import.md:71-73`）：
  「15 个拆分件中至少一例（`PkgStore`）能完整拆开并通过两轮自举 + `check-seed`；
  现有 128 个单元行为不变；`ct build` 对循环 import 仍报错」。
- D-105（`docs/decisions/D-105.md:71`，2026-12-25）明写：「本决策**不关闭** SH-218、
  SH-220；折叠也不会自动关闭它们。」同日另一场 battle 没有把 SH-218 顺带关掉。

### 证据局限（显式记录，不默绿）

- 本次实测用的是仓库里现成的 `a.out`（`ct-ast` 二进制，Dec 18 01:01 构建），**不是**
  从 HEAD `7cac64fe8` 重新构建的二进制；HEAD 之后若改动过 loader/Module.h.ct，结论需
  证据席用新构建件复跑。另：循环 import 夹具必须加 `-I <root>`，否则 `a.out` 报的是
  `cannot resolve import 'lib/Tow'`（解析阶段先失败），不能当成「循环检查失效」。
- 我**没有**重跑 `selfhost/check-seed.sh` 两轮逐字节（预算内未做重活），故「FieldRow
  破环已自举」在本 counter 中只以文件落点 + 2 impl 计数的静态事实呈现，动态收口交证据席。

---

## E2 不利于己方（即支持 B）的事实

按席位要求，至少列一条对我方不利的硬事实：

1. **旧验收的「15 个拆分件」前提已被同一份方案文件公开撤回。**
   `docs/planning/lang73-symbols-split.md:329-330`：

   > 「20 个多实现单元」/「15 个真拆」 | 同上，都错在计数口径；正解 **1**，与 planning
   > 线普查（174/175 单实现）一致。

   并且同一文件的工具核算输出（§2，`:63-68`）明确：

   ```console
   $ python3 tools/gates/lang73_census.py --by-target
   D-36 target split over 128 unit(s):
     rename only (.type.ct)         31
     rename only, impls no decl     96
     split (.type.ct+.trait)         1
   units that must split a .trait.ct:
     seg1 symbols/Symbols.type.ct    multi-impl trait(s)=1  impls=17 types=52  4729 lines
   ```

   即按最终规则**唯一需要拆 `.trait.ct` 的单元是 `symbols/Symbols.type.ct`**（就 1 个
   trait：`FieldRowOps`）；PkgStore 的两个 trait 都是单实现（E1-2），不是拆分候选。
   所以 SH-218 验收点名 PkgStore 当「15 个拆分件之一」，建立在已撤回的计数 + 一个非候选
   例子上。B 改写旧验收有正当性，A 反而是在复活一个被撤回的错误前提。

2. **A 直接与 D-39/D-37 冲突。** 规范 §5 禁止为单实现立 trait；PkgStore 两个 trait 各
   恰 1 impl。现在为它们各建 `.trait.ct`，等于制造两个投机 trait，D-37 折叠批次随后还要
   删一次（D-105:46「折叠仍是 D-37/D-39 终态」）。A 不仅无用，还会新增待删资产。

3. **「一文件一 trait」门禁在 HEAD 不仅生效，而且已进本地硬门链。** 见 E1-5：
   `check-all.sh:134` 跑 `check-ast.sh`，`check-ast.sh:10294` 跑 N6。B「保留门禁」这半句
   今天是真事实，不是空话。

4. **循环 import 今天确实是硬错。** 见 E1-4，我自建最小环，`ctc` 以 `circular import`
   失败、rc=1。B「保留循环 import 硬错」在行为层面成立。

5. **FieldRow 确为唯一真多实现 trait。** 排除注释后只有它 2 impl（E1-3）；`Field` 是纯
   数据、无反向依赖，破环成功。以现有事实看，B 的「已落事实」没有造假。

这些事实决定了我的反对**不能**是「B 的前提错」或「A 才对」，只能是：**B 关得太早，
关闭会把一个仍会复发、且今天无人看守的机制问题做成既成事实。**

---

## E3 可证伪预测

1. **D-41 的晋升一批会把 SH-218 重新打开。** 预测：`DiagnosticSink`/`PkgFetcher` 任一个
   出现第二实现并按 D-39 晋升为真 trait 时，若其签名（如 PkgFetcher 取 `Pkg`/`ShaPaths`
   一类宿主类型）引用宿主类型，则把它移入独立 `.trait.ct` 会在与 E1-4 同形的夹具上得到
   `circular import`，除非先把被引用类型提成独立 `.type.ct`（Field 模式）。若届时无需提出
   任何类型就一次通过，本预测被证伪。
2. **B 关闭后，循环 import 检查可被无声删除。** 预测：在副本上删掉
   `Module.h.ct` 的 `circular import` 分支或把它降级，现有 `check-all` 的硬门不会变红
   （因为 E1-6 显示 `test/`、`tools/` 无任何 `circular` 断言）。若 evidence 席能指出一条
   我漏掉的、会因此变红的测试，本预测被证伪。
3. **24 个保留 `.h.ct` 的后续迁移是第二个复发点。** 预测：按 Q1 保留的 24 个含 callback/
   ffi 顶函数的 `.h.ct` 若后续再有人尝试拆出 trait，将在同名验收下再次撞环。
4. **`.trait.ct` 夹具层面的「唯一用例」说法会误导 J-4。** 预测：只按 FieldRow 做保护时，
   仓内 2 个测试夹具（`Named`/`ReadsBase`）不会被替换成「环 + 破环」负/正例；J-4 的
   「可复用保护」仍为空。若 B 关闭后三周内出现新增环夹具，则说明 B 的「已解决」叙事
   没有留在测试里。

---

## E4 代价量化

| 方案 | 一次性代价 | 长期/风险代价 | 与 D-37/D-39 关系 |
| --- | --- | --- | --- |
| **A** 现在完整拆 PkgStore | 新建 2 个 `.trait.ct`（PkgStore 的 2 个单实现 trait）；trait 签名引用的 `ShaPaths` 等需先外提（Field 先例是 8 个文件改动：1 新建 + 1 改 + 5 补 import + 1 规范，见 SH-218:142）；再跑两轮 seed 逐字节 | D-37 折叠落地时这 2 个 trait 还要被删一次（D-105:46）；等于重复资产 | **违背**：规范 §5 禁单实现立 trait；D-37 要折叠 |
| **B（现状文本）** 关闭 + 改写验收 | 0 源码；只改卡/文本 | 循环 import 检查仍 **0 测试**（E1-6）；未来晋升触发无人/无夹具；复发时重新走一遍 SH-218 的排障与 Field 式 8 文件外提 | 一致，但把风险留白 |
| **C（本方推荐）** 不关闭，等第二实现 | 加 1 个未来可复用的破环夹具（最小互 import 负例 + Field 式正例，约 2–3 个小文件/数十行）＋ 1 段文档/规范注记＋ 卡面写明触发（D-39 第二实现）与 owner | 保留 SH-218 作为活卡；晋升时可直接照夹具施工 | 一致；不新增任何待删 trait |
| **B'（可接受的 B）** | C 的三项 + 关闭 SH-218 | 关闭后仍有测试与触发 | 一致 |

量化要点：全仓只有 3 个 tracked `.trait.ct`，真多实现 trait 只有 1 个；因此补一个环夹具
并把「第二实现 → 晋升 → 先提类型再拆 trait」写成触发条目，是**小成本**；相反，B 关闭后
把发现成本留到 D-41 窗（DiagnosticSink/PkgFetcher 晋升）再付，且那时同时面对排期压力
（D-105 已记录窗口互相冲突），返工成本更高。

---

## E5 对 B 最强论点的 steelman 与回应

**Steelman（把 B 说到最强）：** D-39 已经否定了 SH-218 的适用对象——它担心的 PkgStore
两个 trait 按规范永远不该离开 `.type.ct`；「15 个拆分件」是同一方案文件已撤回的误算
（§6：正解 1）；唯一真正要独立的多实现 trait `FieldRowOps` 已经用「外提 `Field`」
破环并通过 3 轮构建（SH-218:113-147），且它的 `Field.type.ct` / `FieldRow.trait.ct`
就在 HEAD 上；两条门禁今天都真实存在（E1-4/E1-5）。因此 SH-218 记录的结构性告警已被
D-39 的形态选择**消解**，A 反而违背原则；继续挂一张 P2 open 卡会把一个已不存在的
工作项伪装成待办，制造伪工作。**结论：B 是唯一不浪费且与原则一致的选择。**

**回应：** 这个 steelman 击穿的是「A 才对」和「PkgStore 该拆」，我全部接受；它击不穿
B 的**关闭动作**，原因有三：

1. **被消解的是「当前对象的拆法」，不是「机制」。** D-39 不是「以后不再产生 trait」，
   而是「第二实现出现时就晋升」（规范 §5 原文，E1-7）。D-41 已把 2 次真实晋升排进
   LANG-69 与 SH-209 窗（E1-7）。Field 模式成立的隐含条件是「被引用类型是可外提的纯数据、
   无反向依赖」；PkgStore 原案里的 `ShaPaths` 正是反例（SH-218:62 甚至把「搬类型会换一个
   环」列为方向 1 的代价）。所以「LANG-73 形态已解决」严格说只验证了**一个满足额外条件的
   实例**，没有验证**晋升时的一般流程**。
2. **B 的「未来触发条件」没有可执行的三件套。** J-4 要求选 B/C 后「不丢失未来多实现
   trait 的破环保护」；C 的文本明确要求「写明触发与 owner，并保留/新增夹具或文档」。
   B 的文本只有「改写为已落事实 + 未来触发条件」——没有 owner、没有夹具、没有检查点，
   等于把保护寄托在下一个人的记忆上。D-105:71 也特意声明本决策不关闭 SH-218，说明
   编辑线并不认为该机制问题已自然终结。
3. **今天没有任何测试锁定循环 import 硬错。** B 说「保留硬错」为真，但保留的是源码行为，
   不是可回归的门禁（E1-6）。关闭一张以「保留该硬错」为验收项的卡，却在仓内找不到一条
   会让该硬错回退变红的断言，属于**验收证据与验收字面脱节**。同一场 battle 的 J-3 明确
   要求「最小互 import 夹具应报 circular import」——B 现文本不承诺交付该夹具。

因此：**要么按 B' 补三件套后关闭，要么按 C 留卡等待。** 把「已落事实」与「仍待验证的
一般机制」混成一句「已由 LANG-73 形态解决」，是我反对 B 的核心。

---

## B 的失效条件（逐条；任一命中，B 的「关闭」结论即失效）

1. **晋升即复发：** 任一 trait 出现第二实现并按 D-39 晋升，其签名引用宿主类型且该类型
   无法像 `Field` 一样无反向依赖地外提 → E1-4 同形环重现，B 的「已解决」失效。
2. **检查失守：** `Module.h.ct:707/715` 的循环 import 分支被改弱/删除，而现有硬门不变红
   → B 承诺「保留循环 import 硬错」失效（今天无测试可挡，E1-6）。
3. **保护无载体：** B 关闭后仓内仍没有可复用的「环负例 + 破环正例」夹具，也没有把
   Field 模式写成触发条目（owner/触发/复核路径） → J-4「不丢失未来保护」失效。
4. **旧验收被当作已满足：** 若有人据 B 的改写宣称「PkgStore 完整拆分已通过两轮自举 +
   check-seed」 → 事实不成立（PkgStore 未拆、其两个 trait 是单实现；普查的唯一拆分单元
   是 `symbols/Symbols.type.ct`），B 的验收改写若被这样引用即失效。
5. **唯一性前提被打破：** 一旦出现第二个真多实现 trait（今天为 0 个除 FieldRow 外，E1-3），
   B 的「全仓唯一」与「未来触发」立即从假设变成现案；若此时仍按「已落事实」关闭，失效。
6. **保留单元再迁移：** 24 个按 Q1 保留的 `.h.ct` 中任一在后续迁移里需要拆 trait
   → 触发条件命中而 B 已关闭。
7. **D-37 折叠/白名单变动：** 若 D-37 折叠把 `PkgStore` 的单实现 trait 删掉，B 论证依赖的
   「两个 trait 都内联、不用拆」对象消失，B 必须重述「哪些 trait 会独立」的新清单；
   否则其「未来触发」指向的对象集合与 HEAD 不一致而失效。
8. **`check-all` 接线变动：** 若 `check-ast.sh` 不再跑 `lang73_file_types.sh`（E1-5 的接线
   被改），B 的「一文件一 trait 门禁保留」失去硬门保障而失效。
9. **`.trait.ct` 唯一用例说法被引用：** B 文本若以「现有唯一用例 FieldRow」作为 J-4 依据，
   该说法与 3 个 tracked `.trait.ct`（含 2 个测试夹具）冲突；一旦据此跳过夹具，J-4 失效。

> 失效条件 1 与 3 是本席认为**最可能真实命中**的两条：它们分别由 D-39/D-41 的排期与
> J-4 的字面要求直接指向。

---

## 逐条判据（J-1…J-6）本席判定

| ID | 判定 | 依据 |
| --- | --- | --- |
| J-1 | ✅ 基本通过（动态自举待证据席复核） | E1-1 文件落点 + 2 impl；两轮 seed 我未重跑 |
| J-2 | ✅ 通过 | E1-2 PkgStore 2 trait 各 1 impl；E1-3 3 个 tracked `.trait.ct`；规范 §5 D-39 原文 |
| J-3 | ✅ 行为通过，⚠️ 循环侧无测试锁定 | E1-4/E1-5 实测；E1-6 无 `circular` 测试；E1-5 N6 已接线 |
| J-4 | ❌ 按 B 现文本不通过 | B 无夹具/文档/owner；`Named`/`ReadsBase` 两个测试夹具未被用作环保护 |
| J-5 | ⚠️ 部分通过 | 旧验收前提确已撤回（E2-1 §6「正解 1」、普查唯一拆分单元是 `Symbols`）；但须写明「PkgStore 非拆分候选」与未来触发/owner |
| J-6 | 不适用（不选 A） | A 违背规范 §5 / D-37（E2-2） |

## 本席立场

1. **A：反对。** 违反 D-39/D-37，制造 D-37 随后要删的资产。
2. **B（现文本）：反对。** 方向对、关闭早；见 E5 与失效条件 1/3。
3. **C：推荐。** 保持 SH-218 open，写明：
   - 触发：任一 trait 出现第二实现（D-39）；当前明确的未来对象：D-41 的
     `DiagnosticSink`/`PkgFetcher` 晋升；
   - owner：ARCH 登记表 + DEV 实施（按 D-39 的变盘点登记归属）；
   - 保护物：新增最小循环 import 负例 + Field 式破环正例夹具（并接进
     `test/gates/lang73_file_types.sh` 或 `check-ast.sh`），以及「先外提被引用类型、再拆
     trait；成环即失败」的文档条目。
4. **若必须关闭：** 先落 B'（上述三项），再关 SH-218；否则 J-4 与 J-3 的循环侧证据仍开。
