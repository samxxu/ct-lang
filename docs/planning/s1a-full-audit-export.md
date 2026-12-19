# S1a 全量事实导出（draft）— 实现记录

- 日期：2026-12-18
- 状态：**S1a/S1b 实现已交付**（raw 探针保留 draft；S1 包装器输出最终 v1）；见 [S1 facts 收口报告](s1-facts-report.md)
- 裁定：`battle/s1-facts-scope`（v1 验收对象不缩）、`battle/s1a-early-start`
  （12-18 起可提前开工，REV/REQ 的 P1 一插队就让位）
- 入口（S1a 包装器，一条命令）：`tools/ct_audit_all.py --json`
  （发现全部 `.ct`/`.h.ct` 单元，只把 main 与未被任何文件导入的根交给编译器，
  其余由 loader 经 import 拉入；不解析源码、不合并事实，失败不输出半截 JSON）；
- 编译器底层：`ct build --emit-c --emit-model-all <file> -o <dir> -I selfhost/ct-ast <roots>`

## 输出（draft）

顶层：

```json
{"schema":"ct-audit/v1","schema_version":0,"draft":true,
 "compiler":"ct v1.8.2",
 "coverage":{"missing":[]},
 "features":{"F-15":{"count":34,"units":15,"rule":"R_ADT_MATCH",
                     "fact":"types[].kind==adt + nodes[].kind==match",
                     "inferred":true}},
 "units":[]}
```

`units[]` 覆盖构建中加载的、路径在 `selfhost/ct-ast/**` 且非 `.m.ct` 的单元；
每单元含 `path` / `kind`（`ct`|`hct`）/ `namespace` / `types` / `functions`：

- `imports`：导入目标单元的路径数组；
- `globals`：文件作用域 `N_GLOBAL`（name/type/visibility/mutable/line/dims/span）；
- `calls`：单元的调用片段（caller/callee/line/args/span；来自 Unit 的 call 区间）；
  函数级 `calls[]` 另见 functions（同样带 span）；
- `locals`：单元内 `N_DECL` 局部声明（name/type/line/dims/static/own）；函数级
  `locals[]` 由 `audit_function_groups.py` 按行区间归组后另见 functions；
- `types`：struct / union / enum（字段名、类型、可见性、`loc.file/line/col`、`span`；
  另有 `qualified` = `ns::Type`）+ trait 声明（`visibility`、`line`、
  `methods[]`：name/kind/pub/returns/params）+ ADT（`full`、`variants[]`：
  name/line/payload[{name,type}]）；含 trait/ADT 泛型实例（`tmpl >= 0`
  的具体行，例如 fixture 中的 `Opt_int` / `Iter_int`）；
- `nodes`：D-070 §3 的选中结构节点（if/switch/match/for/while/call/field/
  subscript/cast/return/goto/assignment）：`id`（AST 节点序号）/`kind`/
  `file`/`line`/`children[]`/`parent`/`type:null`/`fields:{}`；`children` 只保留
  选中节点，`parent` 由反向边回填（无选中直接父节点时为 null）。**已知缺口**：
  AST 节点只记 `line`，没有列号与结束位置；审计层通过源码扫描补齐：**全部
  73716 个选中节点均有 span**（return/goto 13426、if/while/for/switch/match
  19007、field 2286、assignment 17558、call 8533、subscript 9387、cast 3519）。
  `field` 节点已从 types[].fields 回填 `type`/`fields.name`，`call` 节点已填
  `fields.callee`，其余节点 `type` 为 null、`fields` 为空对象；
- `features`：D-46 路线 C 的审计层规则匹配（`tools/audit_feature_rules.tsv`
  57 行：13 条 `R_*` 事实规则 + 44 条 `manual`）。每项含 `count` / `units` /
  `rule` / `fact` / `inferred`；`inferred:false` 为 manual，不硬凑。编译器事实层
  原始文档仍列 `missing:["features"]`，消费入口 `tools/ct_audit_all.py` 填充
  `features` 并把 `missing` 清空（`coverage.note` 记两层产出）；
- `functions`：自由函数（name/cname/visibility/returns/file/line/params[].{name,type}）
  + impl 方法（kind=method，target/trait/visibility/returns/file/line/
  params[].{name,type}）；函数级字段详见下方。

## 全量跑法的实测（2026-12-19，行号修复后的编译器）

- 单传 `main.ct`：**127** 个已加载单元（不包含 4 个未被 main 导入的 `.h.ct`）；
- `tools/ct_audit_all.py --json`：**131/131 单元**，**713 types（含 181 trait）、
  3131 functions、6395 params、73765 nodes、1019 calls、12244 locals**；
  4 个孤立单元（NodeRef、Limits、SourceFile、LineIndex）也在内；
- 为什么不能把 131 个都当根：导入单元会被重复解析（`duplicate struct 'LexerNs'`）；
  包装器只传 main + 未被导入的根（NodeRef、SourceFile、Limits），LineIndex 由
  SourceFile 的 import 带入；
- 全量耗时：冷跑约 **53.1s**（`real 0m53.07s`，2026-12-19 实测）；审计结果
  原始事实缓存命中约 **1.80s**（`tools/ct_audit_all.py` 默认读
  `.temp/ctaudit-cache/`，`--no-cache` 可强制冷跑）——**冷路径远未达到
  D-069 的 <5s**，缓存命中路径已 <5s；
  这是 S1a 的性能基线，S1 报告必须如实记录并给优化项；
- 失败面：不存在的输入 → 非零退出，且**不写入 audit 文档**（`ct_audit_all.sh`
  的第二个用例）。

## 已知缺口（S1b / 后续 minor）

- `features`（F-ID 计数/annotation 机制）：S1b 补；`nodes` 已由 S1b 交付（见下）。
  `imports`、`globals`、`calls`、`locals`（单元级）已进入 S1b 前四批；
- `types`：struct / union / enum + trait（含 trait 方法）+ ADT（含 variants/payload）
  + trait/ADT 泛型实例（`tmpl >= 0`）+ inherent/static 方法（types[].methods[]
  中 kind=method/static，来自 impl 方法）；types 均有声明块 `span`；interface
  类别未单独导出；
- `functions` 已含自由函数与 impl 方法，并已按函数归组 `calls`（callee/line）、
  `locals`（name/type/line/dims/static/own）、`kind`（free/method/static/entry；
  entry 来自 `ct-free: entry` 注解）、`has_goto`、`return_type`（返回类型）、`returns[]`（return 节点
  行号列表，13147 个）、`annotations[]`（源码注释里的 `ct-free:` /
  `ct-audit:` 原样截取，129 个函数）、`qualified`（ns::name / Type::method）、
  `body_span`（源码花括号匹配，3085 个定义有体、46 个 prototype 为 null）、
  `params[].name/type/span`（6395 个参数均有名字与源码位置）、`calls[].span`（1019 个）
  与 `calls[].args`（源码实参文本列表）；
  方法补了合成 `cname` 供 caller 匹配；
- 函数按单元的 `fn_start..fn_end` 区间取；
- 已有 `tools/ct_audit_all.py` 包装层（发现全部单元并传根 + 审计层 features）；
  尚无编译器内的 `ct audit` 子命令；
- 44/57 个 F-ID 在既有 facts 下可靠推断不足，按 D-46 降级 manual（规则表逐条
  注明原因）；不是空实现，是**不硬凑**的显式边界；
- 性能：49.9s vs D-069 的 <5s。

## 回归

- `sh test/audit/ct_audit.sh <ct>`：3/3（普通 `--emit-model` 行为不变）；
- `sh test/audit/ct_audit_all.sh <ct>`：11/11（包装器最终 v1、缺输入不写半截、
  包装器 131/131 单元覆盖、空源根不输出、feature 规则/锚点、节点 kind、
  S1b 字段负例、泛型实例 `Opt_int`/`Iter_int` 导出）；
- `check-seed`：128 .c + 130 .h，两轮逐字节；
- AST goldens 33/33、emit goldens 4/4、codegen quality OK。
- LANG-67 后节点计数重钉：`call 8534` / `subscript 9396`，提交 `cf01f2a55`；当前夹具 11/11。

## 验证（2026-12-18，实现提交 `64f6fd103`）

- `selfhost/check-all.sh` → **check-all: OK (15 hard gates green)**；
- `selfhost/check-seed.sh` → OK（128 .c + 130 .h，两轮逐字节）；
- `tools/check.sh g0/g1/g6/g8`、`check-docs`、`type_cap_report --check`、
  `libc_ratchet_check` 全绿。

## 性能构成（2026-12-18 实测）

同一棵 `selfhost/ct-ast`、同一批 131 单元输入，`.temp/k3/ct`：

| 动作 | 耗时 |
| --- | --- |
| `ct build --emit-c -o <dir>`（不做 audit） | 47.5s |
| 其中 `--emit-model-all` 的 audit 自身 | 47.8 - 47.5 = **0.3s** |
| `ct check selfhost/ct-ast/main.ct`（无 emit） | 17.0s |

**结论**：47.8s 里几乎全是完整构建 + C 发射；audit 写文档本身可忽略。
要接近 D-069 的 <5s，需要一条独立的 **audit 路径**：加载/检查后直接取事实，
不进入 C 发射和链接（可参考 check 的 17s），并在其上继续削减不必要的语义检查；
只优化文档输出没有意义。S1 报告必须把这条列为未达标的性能缺口与优化项。

- trait 与显式 `features: {}` 实现提交 `b2986e845` 后，`selfhost/check-all.sh` 再次
  **OK (15 hard gates green)**。

- S1b 第一批（imports）提交 `2de26ec93` 后，`selfhost/check-all.sh` 再次
  **OK (15 hard gates green)**。

- S1b 第二批（globals）提交 `712c425a2` 后，`selfhost/check-all.sh` 再次
  **OK (15 hard gates green)**。

- S1b 第三批（calls）提交 `d5efb9181` 后，`selfhost/check-all.sh` 再次
  **OK (15 hard gates green)**。

- S1b 第四批（locals）提交 `79e88fbcb` 后，`selfhost/check-all.sh` 再次
  **OK (15 hard gates green)**。

- S1b ADT（variants/payload）提交 `c310038ca` 后，`selfhost/check-all.sh` 再次
  **OK (15 hard gates green)**。

- S1b 第五批（impl 方法 / trait 实现进入 functions）提交 `098bb404d` 后，
  `selfhost/check-all.sh` 再次 **OK (15 hard gates green)**。

## CI-25/26 插队（D-44/D-45，2026-12-18）

S1b methods 批（`098bb404d`）后按 D-44 让位于 CI 红灯归零：
- CI-25：ubuntu-gcc check-warnings 772 ok/2 failed → **774 ok/0 failed**
  （StmtMatch lit 缓冲、AST/LIR fallthrough 注释、g7 FAIL 行打印；LIR 阴影对齐）；
- CI-26：dash `exec -a` 自举 bash + stable_path #line 修复 + ci.yml sh193 参数 +
  check-install 门禁计数动态化；
- run `50235653423` **三 job 全绿**（ci 线自 12-11 首次），记录在
  `issues/ci/ci-25-gcc-check-warnings.md` / `ci-26-c-boundary-wrap-dash.md`。
S1b 下一批从「函数级 calls/locals 分组」或「nodes/features」继续。
