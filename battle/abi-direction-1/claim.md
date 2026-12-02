# battle/abi-direction-1 主张席（REQ）— 布局可见阵营（A / C）

- 共同前提：**不允许「同一个 tag、两种尺寸」的中间态存在。** A 与 C 都要求导出头里的布局只有一种含义；分歧只在「所有类型都给完整布局」还是「只给完整可见的类型」。
- 本文件收集 A / C 的证据；四个立场的完整 steelman 见 `positions/a.md`、`c.md`。

## E1 — 实测：双视图产生了静默错值

环境：macOS `arm64` + Apple clang，`ct v1.2.4` 自举构建；夹具见 `docs/reviews/2026-12-02-unit-parity-abi-code-walkthrough.md` §1–§4。

```console
$ ./prog
consumer sizeof=4 producer sizeof=8
id=1 peek(v)=0 (expected 99)
after fill: arr[0].id=10 arr[1].id=99
$ echo $?
0
```

同一份源码、同一个 `struct Vis`：消费方按 4 字节、生产方按 8 字节；`peek` 读到 0，`arr[1].id` 读到 99，进程返回 0。A 与 C 都要求消除这个中间态。

## E2 — 锚点（含不利于己方）

- 有利于 A / C：实测输出与解释，`docs/reviews/2026-12-02-unit-parity-abi-code-walkthrough.md:127`–`:132`；双视图头原文 `:49`–`:69`。
- 有利于 A：完整布局后 `sizeof=8`、`peek=99`、步长一致，`docs/reviews/2026-12-02-unit-parity-abi-code-walkthrough.md:159`–`:169`。
- 有利于 C：规范已有「层头只留前向声明」的先例，`docs/language-spec.md:2671`；C 把特例升级为规则。
- 有利于 C：双视图由 `1e08d0c9`（2026-11-19）引入、规范由 `f46b5d18`（2026-11-13）写入消费方实例，两者都没有 ADR 记录，`issues/lang/lang-9-struct-field-visibility-abi.md:144`–`:152`。
- **不利于己方**：`Vec` / `Map` 是句柄先例，`lib/core/Vec.h.ct:59`–`:60`，支持 B；
- **不利于己方**：规范明写「不支持跨单元实例共享」，`docs/language-spec.md:2600`，说明「不完整头」长期被当作合法边界；
- **不利于己方**：LANG-9 把「不透明句柄」判为能力缺口、不算缺陷，`issues/lang/lang-9-struct-field-visibility-abi.md:121`–`:122`；
- **不利于己方**：A 会把私有字段冻结为 ABI；LANG-9 的原始痛点正是「私有字段被锁进 ABI」，`issues/lang/lang-9-struct-field-visibility-abi.md:14`–`:17`。

## E3 — 可证伪预测

- 若 A 成立：任何包都可以接受「加一个私有字段 = ABI 破坏」；预测找不到一个必须在不重编消费方的前提下改私有字段的真实用例。反例出现即 A 失分。
- 若 C 成立：`Option` / `Result` 消费方 struct 的「层头只前向」不再需要特例，可由「布局是否完整可见」统一解释；预测所有导出类型都能在声明处被分类。出现一类无法在声明处分类的类型（尤其泛型实例/导入别名）即 C 失分。
- 若 A 或 C 成立：用同一份 `vis` 夹具，修复后 `sizeof` 双侧一致、`peek=99`、`arr[1].id=20`、rc=0；任一不一致即方向未达成。
- 若「只加检测的 S」足够：预测存在一组检测能覆盖 4/8 的全部误用；若给出漏检夹具，则 S 的兜底不成立。

## E4 — 代价

- A：所有导出类型的私有字段进入 `.abi.h` 与 golden；私有实现不再能自由演进；换来单一、可验证的布局。
- C：含隐藏状态的导出类型改成指针 API；全可见类型保留按值；迁移面集中在「有私有字段」的类型；删掉 `#ifdef` 后 ABI 指纹可归一。
- 共同代价：golden / `.abi.h` / seed 重钉；但这是把「不可检测的 UB」换成「可枚举的 ABI 变更」。

## E5 — 对隐藏布局阵营最强论点的 steelman

B 最强：私有布局自由是包作者的刚需，句柄已在 `Vec` / `Map` 验证；把私有字段冻结进 ABI 等于退回 LANG-9 之前的锁死。

S 最强：零源码迁移，`pub` 字段仍可按值使用；只要检测足够，双视图可以既保留能力又挡住误用。

回应：两者都必须回答「中间态是否可被完备检测」。实测已经出现 rc=0 的静默错值；R2 的 `duplicate struct` 检测只看 AST 的单个 `defined` 标志（`selfhost/ct-ast/frontend/parse/Parser.h.ct:3575`–`:3584`），`test/ast/p73_abi.sh` 只覆盖全 `pub`，对 `#ifdef` 字段差异结构性失明。若 B 能给出端到端等价夹具、S 能给出完备检测，则本席认输；否则两者都只是把风险后移。

## 分立场摘要

### A — 一律完整布局

- 立场 / 机制 / 证据 / 反证据 / 认输条件：见 `positions/a.md`。
- 判据：J-1、J-2、J-4、J-9、J-10、J-12 满足；J-3、J-7、J-8 不满足。

### C — 按布局完整性划界

- 立场 / 机制 / 证据 / 反证据 / 认输条件：见 `positions/c.md`。
- 判据：J-2 是核心主张；J-1 依赖判定可靠性；J-3、J-9、J-10 满足；J-4、J-7 部分。
