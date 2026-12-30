# battle/sh209-dg09-gpkg 主张席（REQ）claim

## 主张

**选方案 B：接受 DG-09 阶段 II 以 `b_mutable_defs = 1`（唯一登记 `g_pkg`）收口，并把
`selfhost/ct-ast/pkg/PkgText.h.ct:101` 的 `pub struct Pkg g_pkg;` 登记为明示例外**
（跨单元、非 `static`、触 ABI，不迁；例外以增补/新 decision 记录形式落在何处由受理方定，
本 claim 不预设编号与落点）。

**理由一句话**：D-117 对 `(b)` 的契约是"冻结登记"而非"清零"（只有 `(a)` 的收口目标是 0），
现有硬门禁对 `(b)` 只做"只降不增 + register 与扫描精确相等"，`g_pkg` 又已被 register /
owner 台账 / 两个 checker 当作"AUC 存在且必须存在"钉死；迁它要改跨单元导出符号与三处门禁 +
seed + 基线，属于 D-117 明言"另立 D"的 ABI 变更，不该塞进阶段 II 收口。

## J-1…J-4 逐条

- **J-1 与 D-117 相容性**：D-117:63–64 只说"**不授权迁移** `g_emit`/`g_parse`/`g_pkg`
  （后者非 `static`、跨单元可见，**动它须另立 D**）"——这是"动手的前置条件"，不是"必须现在动手"。
  B 不动它，因此**不违反** D-117 的授权边界；它只把既成事实（`--class b` 54→1、`--register`
  只留 `g_pkg` 一行，见 `000a3d96b`）显式登记为终态例外。D-117:1 的标题本身就是
  "`(a)` 清零、`(b)` 冻结登记"。
- **J-2 ABI**：B 不改 `--emit-c` 产物、不改 `.abi.h`/生成的 `PkgText.h`。`g_pkg` 当前在 seed
  头文件里是导出符号（`bootstrap/ct-ast/PkgText.h:63 extern struct pkg_Pkg pkg_g_pkg;`），
  在 6 个 seed C 文件里有 128 处 `pkg_g_pkg` 引用；A 会移除该导出符号并改变跨单元调用路径。
- **J-3 完成态可机械验证**：B 的完成态就是**当前 HEAD 的机检态**——
  `--class a` rc=0（a=0）、`--class b` rc=0（b=1，ratchet ok）、`--register` rc=0
  （rows=1 scan=1 diff=0）、`dg09_tozero_state_check.py --selftest` rc=0。
- **J-4 代价**：见 E4。B 为文档/台账级增补；A 为 ABI 触碰型改动，且按 D-120/D-123
  "ABI 触碰类提交不适用轮次制，仍逐次等 CI"。

## E1：命令与原始输出（本次实跑）

```console
$ python3 tools/check-dg09-scope.py --class b
dg09(b): b_mutable_defs=1  baseline=130  ns_stateful_types=5  baseline=26  files=1 [info]
dg09(b): ratchet ok
(rc=0)

$ python3 tools/check-dg09-scope.py --register
dg09(b-register): rows=1  scan=1  diff=0
(rc=0)

$ python3 tools/check-dg09-scope.py --class a
dg09(a): a_mutable_defs=0  (target 0)  files=0 [info]
dg09(a): ratchet ok (a=0 <= baseline=13, remaining=0)
(rc=0)

$ python3 tools/dg09_tozero_state_check.py --selftest
dg09_tozero selftest: ok (positive + one retired-name negative per 53 migration point + g_pkg negative)
(rc=0)

$ grep -rn "pkg_g_pkg" bootstrap/ct-ast | wc -l
128

$ grep -rln "pkg_g_pkg" bootstrap/ct-ast | sort
bootstrap/ct-ast/Pkg.c
bootstrap/ct-ast/PkgLock.c
bootstrap/ct-ast/PkgMeta.c
bootstrap/ct-ast/PkgStore.c
bootstrap/ct-ast/PkgText.c
bootstrap/ct-ast/PkgText.h

$ grep -rc "g_pkg" selfhost/ct-ast --include='*.ct' | grep -v ':0$' | sort -t: -k2 -nr
selfhost/ct-ast/pkg/Pkg.h.ct:60
selfhost/ct-ast/pkg/PkgMeta.type.ct:46
selfhost/ct-ast/pkg/PkgLock.type.ct:16
selfhost/ct-ast/pkg/PkgStore.type.ct:9
selfhost/ct-ast/pkg/PkgInstall.type.ct:2
selfhost/ct-ast/pkg/PkgText.h.ct:1
selfhost/ct-ast/build/Module.h.ct:1
```

## E2：file:line 证据（含不利于己方的）

**支持 B / 说明门禁口径只要求登记与棘轮：**

- `docs/decisions/D-117.md:1`：标题 "单位=定义、`(a)` 清零、`(b)` 冻结登记"。
- `docs/decisions/D-117.md:49`：`--class b` / `ns_stateful_types` / `--register` / `--selftest`
  为硬门禁（b 是 ratchet，不是 0 目标）；`selfhost/check-ast.sh:11073-11080` 对 `--class b`
  与 `--register` 只判 rc（上升/失配才红）。
- `issues/selfhost/sh209-dg09-stage2.md:71`：阶段 II 验收原文"`--class b` 的 `b_mutable_defs`
  随片**只降不增**，`--register` diff=0，`--class a` 仍为 0"——**没有** `b=0` 的验收条件。
- `tools/gates/dg09-b-register.tsv:9`：`selfhost/ct-ast/pkg/PkgText.h.ct	101	g_pkg	3e6d11b8b`
  （唯一登记行，与扫描精确相等）。
- `docs/design/oo-global-owners.tsv:9`：`g_pkg ... PkgText.h.ct 101 1 GpkgNs`。
- `tools/pkg_layout_check.py:263-268`：硬要求 `g_pkg` 在 `PkgText.h.ct` 定义一次，
  且**禁止** `static struct Pkg g_pkg;`（A 必须同步改这条门禁）。
- `tools/dg09_tozero_state_check.py:156-157` 与 `:197-200`：正例要求 `pub struct Pkg g_pkg;`
  **存在**，并设了"移除 `g_pkg` 即红"的负例（A 必须改门禁正/负例；见 §8.3 门禁变更带负例）。

**不利于己方（B 的反证，必须承认）：**

- `docs/decisions/D-117.md:63-64`："不授权迁移 … `g_pkg`（后者非 `static`、跨单元可见，
  **动它须另立 D**）"——字面承诺了 A 的前置路径。
- `docs/decisions/D-117.md:2072-2073`：DG09-TOZERO 记录"故 `b=0` 不可在本卡达成；本批停在
  `b=1` 并登记待裁决"——暗示 `b=0` 曾是期望终态，B 需要显式裁定合上这个期望。
- `issues/selfhost/sh209-dg09-stage2.md:17`："`g_pkg`…**须另立触及 ABI 的 D**，本卡不动"。
- `selfhost/ct-ast/pkg/PkgText.h.ct:101`：`pub struct Pkg g_pkg;`
  与 `bootstrap/ct-ast/PkgText.h:63`：`extern struct pkg_Pkg pkg_g_pkg;`——证明 `g_pkg` 确实
  是跨单元导出符号，其迁移不是纯文件内重构，这正是 A 风险高、须单独立项的核心事实。

## E3：可证伪预测

1. 若按 B 收口（除例外登记外不改源码/基线）：
   - `python3 tools/check-dg09-scope.py --class b; echo rc=$?`
     → 仍输出 `dg09(b): b_mutable_defs=1 ... ratchet ok` 且 `rc=0`。
   - `python3 tools/check-dg09-scope.py --register; echo rc=$?`
     → 仍输出 `dg09(b-register): rows=1  scan=1  diff=0` 且 `rc=0`。
   - `grep -c 'extern struct pkg_Pkg pkg_g_pkg;' bootstrap/ct-ast/PkgText.h`
     → `1`（ABI/导出符号零变化）。
2. 对 A 的即时代价预测（可被反证）：若在未同步门禁/登记前删除 `PkgText.h.ct:101`，
   - `python3 tools/check-dg09-scope.py --register` → `rc=1`（scan=0 vs rows=1，diff≠0）；
   - `python3 tools/pkg_layout_check.py --check` → `rc≠0`
     并报 `g_pkg must be defined once in PkgText.h.ct, found none`；
   - `python3 tools/dg09_tozero_state_check.py --selftest` → `rc=1`
     （`pkg/PkgText.h.ct: out-of-scope g_pkg definition is missing`）。
   即 A 至少必须同批改动这三处门禁/台账。

## E4：代价量化

| 项 | B（接受 b=1 + 显式例外） | A（另立 ABI D 迁 g_pkg） |
| --- | --- | --- |
| 源码面 | 0 文件改动 | 1 处定义（`PkgText.h.ct:101`）+ 7 个 `.ct` 文件内 135 处 `g_pkg` 引用（`Pkg.h.ct` 60、`PkgMeta.type.ct` 46、`PkgLock.type.ct` 16、`PkgStore.type.ct` 9、`PkgInstall.type.ct` 2、`PkgText.h.ct` 1、`Module.h.ct` 1）；且 Ct 禁链式静态调用（`T::get()->m()` 形态见 SH-182/SH-210），多为逐调用点局部指针绑定 |
| ABI/产物面 | 0 | 移除导出符号 `pkg_g_pkg`（`bootstrap/ct-ast/PkgText.h:63`），seed 中 6 个 C 文件 128 处引用改为访问器；seed 全量重签、`p88_metrics` 发射 C 行数（当前 131622）与 `.abi.h`/cname 类基线需重校 |
| 门禁/台账 | 1 条例外登记（D-117/阶段 II 卡增补或新 decision，落点归受理方）+ 收口台账 | 改 3 处机检：`tools/pkg_layout_check.py:263-268`、`tools/dg09_tozero_state_check.py:156-157,197-200`、`dg09-b-register.tsv` 删行 + `oo-global-owners.tsv` 删行 + 对应负例/红证；按 §8.3 门禁变更必须带负例 |
| 流程/时间 | 1 次文档级裁定即可放行 `DG09-CLOSE` | 需先立新 D（触及 ABI）+ 迁移片 + seed 两轮 + `check-all` + ABI 触碰类提交逐次等 CI（D-120/D-123），阻塞后续队列 |

## E5：对反方最强论点的 steelman 回应

**对方最强论点（steelman）**：D-117:63-64 与阶段 II 卡:17 白纸黑字承诺"`g_pkg` 须另立触及 ABI
的 D"，且 `g_pkg` 是 DG-09 想消灭的"文件作用域可变状态"的最后一块——留下这个 b=1 例外会让
"零文件作用域可变数据"的架构不变式永久破口，未来作者可能援引它扩大例外；而 A 的范围其实很窄
（就 1 条定义、7 个同模块文件），`function-local static` 的语义与零初始化等价，迁完 `b=0` 才是
真正干净的终态。

**回应**：
1. "须另立 D"是**迁移的前置授权条件**，不是"必须迁移"的义务；D-117 的收口判据里只有 `(a)=0`
   是目标（D-117:1、:49；阶段 II 卡:71），`(b)` 自始至终是"冻结登记 + 只降不增"。B 不迁，
   因此不构成对 D-117 任何一条的违反。
2. B 不是"新开一个口子"，而是**承认已存在的机械事实**：`g_pkg` 早已被登记为唯一 (b) 行
   （register:9、owners:9），且两处 checker 反向钉死"它必须存在"
   （`pkg_layout_check.py:263-268`、`dg09_tozero_state_check.py:156-157`）。把它写成明示例外
   反而比"停在待裁决"更可审计——例外有名字、有行号、有 register 行，不会静默扩散；
   真正防止扩散的是 register 精确相等与 ratchet，这两条在 B 下仍然硬红。
3. A 的"范围很窄"只在定义条数上成立，在**符号/合同面**并不窄：它删的是跨单元导出符号
   `pkg_g_pkg`（`bootstrap/ct-ast/PkgText.h:63` + 6 个 C 文件 128 处），并把三处机检正例
   全部翻面，需要动 `--emit-c`/`.abi.h` 类基线（D-117:62 明列"不授权"）与 ABI 提交逐次等 CI；
   这是一项独立 ABI 工作，不是阶段 II 收口的尾部清理。
4. B 与"将来做 A"不互斥：B 是**可逆**的——若后续架构线仍要 `b=0`，只需按那份 ABI D 迁完后
   删 register 行即可；而 B 此刻能让 `DG09-CLOSE`/SH-209 不被一项 ABI 变更无限期阻塞。
