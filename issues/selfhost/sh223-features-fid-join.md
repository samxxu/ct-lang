# SH-223 · S1b `features`（F-ID 计数）的归属与注入点未定

| 项 | 值 |
| --- | --- |
| 模块 | audit / selfhost |
| 定性 | 设计分歧（D-070 §5 与 S1b 字段清单冲突） |
| 严重度 | P2 |
| 状态 | **verified** |
| 锚点 | `3392693a6`，2026-12-18 |
| 来源 | S1b 交付 `nodes` 后的最后一项 |

## 现状

`ct-audit/v1` draft 的 `coverage.missing` 现只剩 `["features"]`。D-070 §2 要求：

```json
"features": { "F-15": {"count": 12, "units": 5} }
```

但 F-ID 与源码之间**没有注解机制**：

- F-ID 只在 `docs/planning/capability-fid-map.tsv`（capability→F-ID）与
  `test/planning/feature-audit-coverage.tsv`（F-ID→夹具）这类**外部表**里；
- 源码里没有 `ct-feature: F-15` 之类的标记可供编译器计数；
- D-070 §5 又明确写「**不把 `ct-free` 判断写进编译器**」，即注解解释权在
  编译器之外。

## 冲突

两种实现路线互斥：

| 路线 | 做法 | 与 D-070 的关系 |
| --- | --- | --- |
| A. 编译器内建 | Ct 源码加 `#[fid("F-15")]` 之类注解，编译器计数 | 与 §5"判断不进编译器"张力；且要动语言语法 |
| B. 编译器只看注解文本 | 编译器把注解**原样**导出（`annotations[]`），计数由外部工具做 | 与 §5 一致；但 JSON 里就没有 `features` 计数，需改 S1 验收口径 |
| C. 外部规则匹配 | 用已交付的 `nodes[]` + 类型/调用事实，在 `tools/` 里按规则推断 F-ID | 不动编译器；推断准确率需要证据 |

## 待裁定

1. S1 的 `features` 字段是否必须由**编译器**产出，还是允许由审计包装器
   （`tools/ct_audit_all.py`）在编译器输出之上补齐？
2. 若选 B/C，D-070 §2 的 `features` 形如 `{"F-15":{"count":12}}` 的语义
   需要重述（谁计数、口径是什么）。
3. 源码是否需要引入 F-ID 注解语法；如需，归哪个 phase。

## 建议

倾向 **C**：`nodes` 已经交付，外部按规则匹配不需要动编译器，也不违反 §5；
若准确率不足再回退 B（引入纯数据注解、编译器原样导出）。

按 AGENTS 5.4，状态词由 REV/REQ 定；本卡提交 battle 待裁。

## REV 裁定（2026-12-18，D-46）：**已裁，采路线 C，可开工**（卡状态维持 open=待实施；三验收门过由 REV 翻 verified）

**采路线 C（外部规则匹配），B 为回退，A 不在本 phase。**

1. **口径修订**：S1 验收"features 由编译器产出"不是硬要求——`tools/ct_audit_all.py` 在编译器事实输出（`nodes[]`/types/calls）之上产出 `features`；`ct-audit/v1` 形态不变；产出分两层：编译器=事实层，tools=解释层。D-070 §5 红线不动。
2. **三验收门**：(a) 每个 F-ID 匹配规则登记入 tools 规则表、与 `capability-fid-map.tsv` 对齐，count 可追溯（规则名 + nodes 事实）；(b) 准确率证据：与 `feature-audit-coverage.tsv` 夹具锚点对账，抽验 ≥10 个 F-ID（语法型 + 语义型）；语义型不稳的标 `inferred:false` 降级 manual，不硬凑；(c) (a)(b) 过后 `coverage.missing` 清空。
3. **回退序**：C 准确率不足 → B（纯数据注解 + 编译器原样导出）；A（`#[fid]` 注解语法）= 语言变更，不在本 phase，如需立 LANG 卡走 phase 流程。
4. D-070 §2 补语义注记（计数由审计层产出，编译器只供事实）。

裁定：REV（`review-p42` 席位）。三验收门过 → 本卡 verified。

## 处置（DEV，2026-12-18，路线 C）

按 D-46（采路线 C）实现审计层规则匹配：
- 新增 `tools/audit_feature_rules.tsv`（57 F-ID；**13 条 `R_*` 事实规则 + 44 条
  `manual`**；逐行带 `fact` / `anchor` / `anchor_signal` / `capability` / `note`；
  与 `ct-feature-audit-register.md`、`feature-audit-coverage.tsv`、
  `capability-fid-map.tsv` 对齐）；
- 新增 `tools/audit_feature_rules.py`：从编译器事实计算 features；`manual` 行
  一律 `inferred:false` 且 count/units=0（不硬凑）；`tools/ct_audit_all.py`
  接入：填 `features`、清空 `coverage.missing`（原编译器事实层仍列
  `missing:["features"]`，产出分两层已写入 `coverage.note`）；
- 三验收门对应证据：
  - (a) `python3 tools/audit_feature_rules.py --check` →
    `OK (57 F-IDs, 13 inferred facts, 44 manual)`（对齐三份台账 + capability map）；
  - (b) 13 条 inferred 规则的 `anchor` 与 `feature-audit-coverage.tsv` 的第一个
    夹具锚点逐一对上且锚点源内确有对应语法信号（`test/audit/ct_audit_all.sh`
    的 "feature anchors" 断言；语法型 8 + 语义型 5，≥10 覆盖）；
  - (c) wrapper 输出 `coverage.missing == []`、features 57 项、计数抽查
    （F-35 switch / F-38 static local / F-18 pub method / F-36 goto 与 facts 完全相等）。
- 全树实测例子：F-02=3130/115 units、F-15=34/15、F-18=2872/111、
  F-35=46/8、F-36=279/17、F-38=23/14、F-39=79/10、F-44=2286/111；
  F-05=0（selfhost 类型事实中没有 String/Str 记号，不是漏计）。
- 验证：`sh test/audit/ct_audit_all.sh <ct>` → **7 passed, 0 failed**；
  `docs` / `type-cap` / `libc` / `g0` / `g1` / `g6` / `g8` 绿。

边界（如实）：44 条 manual 是既有 facts 不足的显式登记（规则表 `note` 逐条写明
为什么）；D-46 允许的 B 回退（注解原文导出）未启用。待 REV 复核（status 保持 open）。

## 复核（2026-12-25）

Checker（`checker-sh223`，D-60②）：**绿**——D-46 三验收门逐项满足，卡保持 open
（状态词归 REV）。复核对象 `fcc48c509`（后续调整 3819e3084 / 7bd30d2d9 /
07580a20b），在当前树 `63c1285c2` 重跑：

- (a) `python3 tools/audit_feature_rules.py --check` →
  `OK (57 F-IDs, 13 inferred facts, 44 manual)`；13=8 syntax+5 semantic；
  F-ID 集合与 register / coverage 表相等，capability map 无错配。
- (b) 13 条 inferred 的 anchor 与 `feature-audit-coverage.tsv` 首个夹具锚点
  13/13 对上，且锚点源内均有对应信号（`test/audit/ct_audit_all.sh` 断言）。
- (c) wrapper 输出 `coverage.missing == []`、features 57 项、manual 44 项
  `inferred:false` 且 count/units=0；检查器独立用 facts 重算 13 条 inferred
  全部相等（F-35=0 是 SH-195 D4 switch 归零，非漏计，断言 count==facts 成立）。
- 门禁：`sh test/audit/ct_audit_all.sh <ct>` → **11 passed, 0 failed**；
  libc/charstr/dogfood/g1/g6/g0/g8/docs/oo-gates 绿。
- 计数漂移（非阻断）：卡面交付示例 F-35 46/8→0/0、F-18 2872→2867、
  F-36 279→287、F-38 units 14→13、F-02 3130→3127，均为后续 SH-195 等代码
  变化；门禁只断言 count 与 facts 相等。

## 最终复核（`checker-sh223`，2026-12-27）—— 通过，verified

复核对象 main HEAD `352a4e39b`（较上次 `63c1285c2` 共 95 个提交，代码面含 SH-195 D2/D4 等）。
按 D-46 三验收门独立重跑：

- (a) `python3 tools/audit_feature_rules.py --check` →
  `audit-feature-rules: OK (57 F-IDs, 13 inferred facts, 44 manual)`；13 = 8 syntax + 5 semantic；
  F-ID 集合仍与 register / coverage 相等，capability map 无错配。
- (b) 13 条 inferred 的 anchor 与 `feature-audit-coverage.tsv` 首个夹具锚点 13/13 一致，
  锚点源内均有对应信号；`test/audit/ct_audit_all.sh` 的 `feature anchors` 断言通过。
- (c) 从冻结 seed 重建 `ct-ast`（128 个 `.c`，cc rc=0）后，wrapper 输出 schema v1、
  `coverage.missing == []`、features 57 项、manual 44 项 `inferred:false` 且 count/units=0；
  13 条 inferred 独立按 facts 重算全部相等（F-35=0/0、F-38=23/13、
  F-18=2867/112、F-36=284/17）。
- 门禁：libc-ratchet / charstr-ratchet / dogfood / g0 / g1 / g6 / g8 / docs 均 OK。
- 非 D-46 门的事实现象：共享夹具 `test/audit/ct_audit_all.sh` 当时为 10 passed / 1 failed：
  `call` 8239≠8326、`subscript` 8105≠9207 为 SH-195 D2/D4 后全树节点计数漂移；
  随后还发现一个泛型 cast `(Vec<Unit> *)` 未被 `audit_node_cast_spans.py` 识别而缺 `span`。
  **后续已修（2026-12-27）**：重钉为 8239/8105，并让 cast span 扫描支持 `Vec<Unit> *` 等
  泛型实参后，`sh test/audit/ct_audit_all.sh <ct>` → **11 passed / 0 failed**；与 features
  断言独立，不影响 D-46 三验收门。

**结论**：D-46 三验收门 (a)(b)(c) 仍全部满足，SH-223 置 **verified**。

## 回归修复（DEV，2027-01-02）—— features↔F-ID 关联与审计夹具重钉

F-58（LANG-77 M3 显式 `unsafe` 边界）登记后，规则表/覆盖表/register 已是 58 项，
但 `test/audit/ct_audit_all.sh` 仍硬编码 `len(feats) == 57`，且全树节点计数与 D-117
后的 globals 断言滞后，`sh test/audit/ct_audit_all.sh <ct>` 红（draft shape / wrapper /
计数断言失败；红证见 `.temp/sh223/red.log`）：

- features 断言改为直接对齐 `tools/audit_feature_rules.tsv`：F-ID 集合与 `features`
  键集合相等、每项 `rule` 与 `inferred` 逐行与规则表一致（不再写死 57）；
- 全树 re-pin：call 8239→8332、subscript 8105→8306（LANG-77 / M4 / SH-209 后代码变化）；
- 小根 `NodeRef` 闭包断言改用实际加载的 `ast/Arena.type.ct`，并校验 D-117 后闭包无
  文件作用域可变 globals；全树 globals 断言由 `>100`（D-117 已把单例收进
  function-local static，现 16 条）改为非空 + 字段形状校验。

验证：`sh test/audit/ct_audit_all.sh .temp/sh223/ct-ast` → **11 passed, 0 failed**；
`python3 tools/audit_feature_rules.py --check` → `OK (58 F-IDs, 13 inferred facts,
45 manual)`；`tools/check.sh g0/g1/g6/g8/ratchets` 绿。
