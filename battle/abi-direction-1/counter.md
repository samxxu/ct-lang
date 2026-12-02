# battle/abi-direction-1 反对席（REVIEW）— 隐藏布局阵营（B / S）

> 本稿为主张方代拟的反对席 steelman，供 REVIEW 席位采信或重写；不代表主张方结论。

- 共同前提：**私有布局自由与按值 `pub` 访问都有价值，不应为了消掉一个症状而整体推翻。**
- B 用不透明句柄保护私有布局；S 用双视图 + 检测保留现有能力。两者都必须证明自己的代价可接受、风险可闭合。
- 本文件收集 B / S 的证据；完整 steelman 见 `positions/b.md`、`s.md`。

## E1 — 现状与既有边界

```console
$ ./prog
consumer sizeof=4 producer sizeof=8
id=1 peek(v)=0 (expected 99)
after fill: arr[0].id=10 arr[1].id=99
```

双视图并非抽象风险：公开头在 `#else` 分支只发 `pub` 字段（`docs/reviews/2026-12-02-unit-parity-abi-code-walkthrough.md:49`–`:69`），消费方据此算出 4，生产方在 `#define CT_UNIT_PRIVATE` 下算出 8。B 与 S 都承认这个错值存在，但主张用「不透明」或「检测」而不是「全量布局」来解决。

## E2 — 锚点（含不利于己方）

- 有利于 B：`Vec` / `Map` 的句柄先例，`lib/core/Vec.h.ct:59`–`:60`；LANG-9 明写「不透明句柄」是已有可用手段，`issues/lang/lang-9-struct-field-visibility-abi.md:102`–`:122`。
- 有利于 B：规范已把「消费方 struct 实参 → 层头只留前向声明」写成常态，`docs/language-spec.md:2671`。
- 有利于 S：双视图由 `1e08d0c9`（2026-11-19）引入并通过 `p73_export` / `p73_abi` / `p73_docs`，`issues/lang/lang-9-struct-field-visibility-abi.md:144`–`:152`；源码零迁移。
- **不利于己方**：实测是 rc=0 的静默错值，`docs/reviews/2026-12-02-unit-parity-abi-code-walkthrough.md:127`–`:132`；
- **不利于己方**：R2 的 `duplicate struct` 检测在 AST 层按单个 `defined` 标志拒绝第二个 body（`selfhost/ct-ast/frontend/parse/Parser.h.ct:3575`–`:3584`），不比较两份字段视图；
- **不利于己方**：`test/ast/p73_abi.sh` 只用全 `pub` 的两个 struct，不触发 `#ifdef` 分支，双视图的字段差异没有被现有探针覆盖；
- **不利于己方**：规范明写「不支持跨单元实例共享」，`docs/language-spec.md:2600`，说明「不完整头」是边界而非已解决的契约。

## E3 — 可证伪预测

- 若 B 成立：所有含私有字段的导出类型都能改成「tag + 指针 API」，且不存在必须按值使用的场景；预测迁移后 REQ-UNITPARITY-1 的可观察行为一致。出现必须按值的夹具即 B 失分。
- 若 S 成立：存在一组检测（ABI 指纹、尺寸断言、按值使用诊断）能覆盖 4/8 的全部误用；给出任一漏检夹具即 S 失分。
- 若 S 成立：双视图可以归一为稳定的 ABI 指纹，不会因为两种视图产生两个哈希；做不到即 S 失分。
- 若 B / S 成立：C 宿主与既有包的迁移成本低于 A/C；给出反例即失分。

## E4 — 代价

- B：消费方从 `Vis v` 改为 `Vis *`；字段访问改成访问器；栈数组与内联布局消失；迁移面大，但私有布局彻底自由。
- S：零源码迁移，`pub` 字段继续按值可用；代价是继续维护 `#ifdef` 双视图，并把正确性押在检测完备性上。
- 共同风险：若不改，`v1.2.6`/`v1.2.7` 无法给出 ABI 方向；LANG-51 的布局修复会继续在「中间态」上打补丁。

## E5 — 对布局可见阵营最强论点的 steelman

A 最强：单一完整布局最简单，`sizeof`、按值传参、数组步长天然一致，不需要任何检测；C 最强：只让「布局完整可见」的类型按值，既消掉中间态又保留句柄先例。

回应：A 把私有字段冻结成 ABI，直接回到 LANG-9 要解决的锁死；C 的「布局完整性」对泛型实例/导入类型不是纯声明属性，可能无法在声明处静态判定（正是 LANG-51 未闭合的部分）。若 A/C 能给出「私有字段可自由演进」或「声明处可判定」的完整方案，则本席认输；否则它们只是把成本从「检测」转移到「ABI 冻结/迁移」。

## 分立场摘要

### B — 含非 `pub` 字段一律句柄

- 立场 / 机制 / 证据 / 反证据 / 认输条件：见 `positions/b.md`。
- 判据：J-3、J-7、J-9、J-10 满足；J-4、J-5 不满足；J-1 取决于 REQ 是否要求按值形态。

### S — 保留双视图，只加检测

- 立场 / 机制 / 证据 / 反证据 / 认输条件：见 `positions/s.md`。
- 判据：J-5、J-8 最优；J-1、J-2、J-10 不满足；J-3 表面满足、运行时仍可能错。
