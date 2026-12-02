# battle/unit-parity-1 主张席（REQ）

- 主张：**A — 同一语言能力不得因单元边界而退化；做不到即缺陷。** 句柄只能作为**已证明等价**的实现选择，不能作为未验证时的兜底声明。
- 理由：单单元已能表达的形态（递归 ADT、递归树、容器嵌套），一旦跨单元就出现 parse 失败、头不闭合、实例无 owner；这与用户的文件切分方式绑定，不应成为语言语义。

## E1 — 实测：单单元可表达，泛型跨单元直接失败

环境：macOS arm64，`/tmp/rc/ct`（`v1.2.2` seed 构建），`CT_CORE_DIR=<repo>/lib/core`。

```console
$ printf 'enum Value { Null(), Num(double v), Text(String s), Arr(Vec<Value> v) }\nint main(void) { return 0; }\n' > /tmp/ub1c.ct
$ /tmp/rc/ct compile /tmp/ub1c.ct -o /tmp/ub1c.c; echo rc=$?
rc=0
$ printf 'struct Tree { int value; Vec<Tree> children; }\nint main(void) { return 0; }\n' > /tmp/ub2.ct
$ /tmp/rc/ct compile /tmp/ub2.ct -o /tmp/ub2.c; echo rc=$?
rc=0
$ printf 'enum N { Nil(), Arr(Vec<N> v) }\nint main(void) { return 0; }\n' > /tmp/ub5.ct
$ /tmp/rc/ct compile /tmp/ub5.ct -o /tmp/ub5.c; echo rc=$?
rc=0
$ printf 'struct Node<T> { T value; Node<T> *next; }\nint main(void) { return 0; }\n' > /tmp/ub3.ct
$ /tmp/rc/ct compile /tmp/ub3.ct -o /tmp/ub3.c; echo rc=$?
/tmp/ub3.ct:1:31: error: expected a field name
rc=1
$ printf 'struct Tree<T> { T value; Vec<Tree<T>> children; }\nint main(void) { return 0; }\n' > /tmp/ub4.ct
$ /tmp/rc/ct compile /tmp/ub4.ct -o /tmp/ub4.c; echo rc=$?
/tmp/ub4.ct:1:35: error: expected '>' after the type arguments
rc=1
```

结论只到事实层：非泛型递归与递归 ADT 单单元通过；泛型自引用与泛型容器递归在 parse 阶段失败。是否把它们认定为缺陷，见各辩题。

## E2 — 锚点（含不利于己方）

- 有利于 A：[评审报告:46](../../docs/reviews/2026-12-02-generic-tree-support-review.md)（状态漂移：B1/B3 已 `verified`，原阻塞失效）、[评审报告:193](../../docs/reviews/2026-12-02-generic-tree-support-review.md)（导出头 `struct Vec_String;` 后直接按值使用）。
- 有利于 A：规范 [language-spec.md:2616](../../docs/language-spec.md)（“由模板所在单元发布到生成头”与消费方实例化矛盾）。
- 有利于 A：代码 [selfhost/ct-ast/backend/emit/EmitDecl.h.ct:1980](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct)（`shell_owned_here` 用模板属主与当前单元判定归属）、[selfhost/ct-ast/backend/emit/EmitDecl.h.ct:1867](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct)（`inst_visible_in_unit` 按可达单元判可见）。
- **不利于己方**：规范 [language-spec.md:2600](../../docs/language-spec.md) 明写“不支持跨单元实例共享”；[language-spec.md:2431](../../docs/language-spec.md) 说泛型函数实例 `static`、不跨单元可见；[language-spec.md:2671](../../docs/language-spec.md) 把 `Option` / `Result` 的“层头字段不完整、只留前向声明”写成常态。这些说明“跨单元退化”在现规范里是**已声明**的边界，不是纯实现遗漏。
- 不利于己方：`Vec` / `Map` 本身是句柄（[Vec.h.ct:59](../../lib/core/Vec.h.ct)、[Vec.h.ct:60](../../lib/core/Vec.h.ct)），说明句柄路径在核心库长期存在。

## E3 — 可证伪预测

- 若 B-1 成立（应作为硬需求），则一旦跨单元实现补齐，`ub3` / `ub4` 在单单元与多单元两种组织下都应 `rc=0`，且 A7 的 `diff` 为空。
- 若 B-2 成立（句柄可长期等价），则应存在**端到端**多单元夹具：导出头按值字段、实例作元素、嵌套实例、owning ADT payload 全部可构建运行；若拿不出这套夹具，B-2 的“等价”不成立，最多是“部分场景可用”。
- 若 B-3 成立（可放弃逐字节不变），则关闭逐字节断言后 `check-seed` 两轮仍稳定、差异可枚举；若关闭后 seed 无法复现，B-3 不成立。
- 若 B-5 应由产品裁定，则两方向的后果必须能用同一组探针量化；若一方无法给出后果清单，则“默认实现方自选”也不成立。

## E4 — 代价

- A：需要动 EmitHeader / EmitDecl / LModulePlan / Symbols，并改 §4.51 口径；golden、`.abi.h`、seed 都会变；但换来“文件怎么切不影响能力”。
- B（现状）：零改动，但每新增一种树形需求都要重新踩同一面墙；用户必须接受“换单元就换写法”，并把这一限制写进文档与诊断。
- 句柄兜底：消费方 API 从值语义变为句柄语义，`Vec<T>` 的内部字段与生命周期规则外溢；且至今缺少端到端跨单元验证，代价被隐藏而非消除。

## E5 — 对反对席最强论点的 steelman

反对席最强：Ct 本来就用句柄（`Vec` / `Map` 内部是 `ct_buf *`），值语义跨单元从未承诺；把“未承诺”改写成“硬需求”是扩大语言契约。

回应：本主张不要求所有类型都值语义化，只要求**单单元已能表达的形态**在跨单元不消失，并且若用句柄，必须证明可观察行为等价、把差异写成语义差异而不是宣称等价。PoC-9 已显示用户泛型 `Pair<int>` 跨单元可过，说明值语义并非完全未承诺；因此至少需要一场以夹具为准的裁定，而不是先验地把它归为设计选择。

## 分辩题材料

### B-1 一致性是否硬需求

- 立场：是。
- 证据：E1 的 `ub1c` / `ub2` / `ub5` 单单元 `rc=0`，而泛型形态 parse 失败；E2 的 §4.51 归属矛盾。
- 反证据：E2 的 §4.51 2600 / 2431 / 2671 已把跨单元限制写成规范。
- 可裁决判据：J-1、J-2。

### B-2 不透明句柄能否长期等价

- 立场：不能，除非端到端证明。
- 证据：`Vec` / `Map` 句柄路径存在（E2）；但评审只给出单实例观察，未提供“导出头按值字段 + 实例作元素 + 嵌套 + owning payload”的完整跨单元夹具。
- 反证据：核心库长期用句柄且工作正常，说明句柄不是不可行。
- 可裁决判据：J-3、J-4。

### B-3 能否放弃生成 C 逐字节不变

- 立场：可以放弃，但必须有量化与回滚。
- 证据：报告 §8 明说本变更不要求逐字节不变；LANG-51 §4 也不要求。
- 反证据：seed 自举与 `check-seed` 依赖稳定生成物；`v1.2.5` 架构批要求逐字节不变。
- 可裁决判据：J-5、J-6。

### B-4 LANG-28 维持 A 是否重议

- 立场：应重议结论，不是翻案存储选择。
- 证据：LANG-29 已 `verified` 并交付 B1/B3（[LANG-29:10](../../issues/lang/lang-29-adt-match-complete.md)）；LANG-28 的 `blocked-by` 已失效（[LANG-51:11](../../issues/lang/lang-51-exported-header-generic-layout.md)）。
- 反证据：LANG-28 的 `rejected` 只针对“JSON 树存储切 B”，与跨单元缺陷不是同一命题。
- 可裁决判据：J-7、J-8。

### B-5 导出 ABI 方向

- 立场：本席不替产品选择；要求两方向后果可执行量化，并由 EDITOR / 所有者裁定。
- 证据：评审 §3.1⑤ 的双尺寸实测（消费方 `sizeof(Vis)=4`、生产方 8、退出码 252）。
- 反证据：句柄方向会让所有消费方改写 API，值布局方向会扩大 ABI 面；两者都有成本。
- 可裁决判据：J-9、J-10。
