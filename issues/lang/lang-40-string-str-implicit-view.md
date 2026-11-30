# LANG-40 · 实参位 `String` / 字面量 → `Str` 隐式零拷贝视图转换（REQ-STRVIEW）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（前端实参走查：`lit_coerce` 绑定路径 + trait/recipe 派发路径） |
| 定性 | 易用性增强（调用点现硬错，须手写 `.as_str()`；零拷贝方向隐式化开销为零） |
| 严重度 | **Medium**（有可用绕行写法 `.as_str()`，但每个 `Str` 形参调用点都要写，观感差；所有者 2026-11-30 点名） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29`；硬错实测于安装版 `ct v1.2.0` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [REQ-STRVIEW](../../docs/planning/requirements-pool.md)（实测硬错原文 + ARCH 评估结论）；[D34-8 评估报告 §4 第一行](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；`battle/string-cast-1/verdict.md:29-33`（留口条件）；README §4.1 greeter 样例 |
| 状态 | open |
| 进度 | REQ 已立案（2026-11-30），ARCH 评估已签名（评估报告即签名基础）；待 DEV |
| 负责人 | ARCH（✅ 评估即签名基础）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-B**（排期见 [s10 收口 §13](../../docs/phases/v1-PH-2/s10-closeout.md)）；评估报告 §4 的「v1.3 首批」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | [LANG-41](lang-41-arg-temp-owner-release.md)（分配方向的门，不在本卡）；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md)；spec §4.70（`String` 引用计数与 `Str` 借用边界） |

## 1 问题

形参为 `Str` 的方法，实参位传 `String` 或字符串字面量现在都是硬错（REQ 实测原文，安装版 `ct v1.2.0`）：

```console
p.greet(jerry)    → error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'struct String'
p.greet("Jerry")  → error: type mismatch: 'greet' argument 1: expected 'struct Str', got 'char *'
```

所有者 2026-11-30：「这里还要将 string 转换成 STR，这不是给人显得很麻烦嘛？」
`String→Str` 是同布局 `{ptr,len}` 的零拷贝视图（`lib/core/String.h.ct:43-46` / `lib/core/Str.h.ct:22-25`），
字面量的 ptr/len 编译期已知（`ExprTypes.h.ct:960-962`）——隐式插入的开销为零。

## 2 方案 / 路线（引用评估报告，不重复正文）

技术路线以 [D34-8 评估报告 §4 第一行](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)
与 [REQ-STRVIEW](../../docs/planning/requirements-pool.md) 的 ARCH 评估结论为准：

- **仅零拷贝方向、仅实参位强制**：形参为 `Str` 时，实参 `String` → 直接取 `{ptr,len}` 视图；
  字符串字面量 → 编译期 `Str`。前端 2–3 文件，复用既有 `lit_coerce` 绑定
  （`frontend/parse/Expr.h.ct:5609-5619`），补 trait/recipe 路径（`Expr.h.ct:3669` / `:4348` / `:5141`）；
  改动面约 battle 全案 1/3；
- **分配方向不在本卡**：`Str→String`、`String→char*` 必然分配，隐式化等于把泄漏变默认行为
  （`verdict.md:11`；评估 §1 小结），待 [LANG-41](lang-41-arg-temp-owner-release.md)（D34-8 档1）开门后再议；
- **负例硬错保留**：`Str→String`、`String→char*`、U16（`U16String`）相关实参位、变参段、
  `out` 形参槽一律不隐式转换；
- **方法解析无歧义**：同名方法（`len`/`print`）只在接收者位分派（`Expr.h.ct:633-653`），
  实参位强制不产生二义（评估已核实）；
- **Z6 单向放宽**：全仓夹具无「expected 'struct Str', got 'struct String'」断言（评估核实
  test/ast 0 命中，审计 2026-11-30 复验仍 0；`p80_retain.sh:170` 为 return 位反向断言，不受影响），
  既有报错调用变合法、无既有合法程序变非法，不破坏已冻结语义；
- **与 LANG-41 同区排序**：本卡（B-B）与 LANG-41（B-C）同触碰 `frontend/parse/Expr.h.ct`
  实参走查区，本卡先行，LANG-41 以本卡合入后的树为基。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | `p.greet(jerry)`（`String` 实参）直接编译运行，输出 `Hello, Jerry! I am Tom`（REQ 探针转绿，先红后绿） |
| J2 | `p.greet("Jerry")`（字面量实参）直接编译运行，同输出 |
| J3 | 零拷贝：夹具断言调用前后 `ct_str_live_count()` 不变，生成 C 直接取 ptr/len、无新增 `ct_str_alloc` 调用 |
| J4 | 既有 `.as_str()` 写法仍合法、输出逐字节不变（单向放宽，零回归） |
| J5 | 负例硬错保留：`Str→String`、`String→char*`、U16、变参段、`out` 槽各一条夹具，仍报类型不匹配 |
| J6 | README §4.1 greeter 样例同批改回免 `.as_str()` 形态：`README.md` 代码块、`docs/snippets/README/0.1_greeter.ct`、`.expected.out` 同批（DOC-96 逐字节一致断言通过） |
| J7 | 全门禁：`check-all`、`check-ast`（含新夹具）+ fixpoint、`check-seed` 两轮、goldens、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-B）

1. DEV 红证：把 §1 两条硬错探针收进夹具（如 `test/ast/lang40_strview.sh`），先红后绿
   （AGENTS 6.6 T-7，红证带 `baseline: <sha>` 与原始输出）；
2. DEV 实施：实参位单向强制（路线见 §2，前端 2–3 文件）；
3. 同批改 README §4.1 样例与 snippet（J6）；
4. REV 复核：J1–J7 逐条对照，独立复跑两条探针 → EDITOR 签收（非作者席位）。

> 批次注：本卡独立成批 B-B，独立过 `check-all`；p85/p88/bootstrap 重钉、seed 两轮、
> goldens 重 bless、D1 dist 重出统一在最终树一次完成（见 s10 收口 §13 收口段）。

## 5 签收（留空）

> 待 REV 复核通过后由 EDITOR（非作者席位）填写；立案时本节为空。
