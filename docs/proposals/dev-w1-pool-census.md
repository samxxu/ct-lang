# 报告 · W1 域余量普查（云端席 W1 → 规划线，供补录参考）

- 提出方：云端席 W1（DEV 执行席，阿里云上海）
- 日期：2027-01-02
- 关联：D-128（队列不空窗，计划线补录）、D-137（W1 域切分与余量随批补录）、
  SH-195（D4a/D3/D2 三域批清）、SH-126 S11（dogfood 棘轮）

## 1 结论

**D-136 排给 W1 的口粮已吃完；W1 域内的机械债（else-if / snprintf / strcmp / realloc）
普查为 0。** 本席在 `SH195-D4A2-GRAMMAR` 收口后将进入 IDLE，请规划线决定下一步：
补录新 W1 片，或将本席临时调到其他域（改一行 `DEV_LOOP_DOMAIN`）。

## 2 已交付（W1，2027-01-01 23:50 ～ 2027-01-02）

| 任务 | 结论 | 依据 |
| --- | --- | --- |
| CLOUD-SHADOW-1 | 影子自检通过；发现 Debian mawk 缺陷 → 立卡 MAWK-FIX | D-137 附录二 |
| SH195-D4A-EXPR | else-if 65 → 0（9 片） | `git log --grep="D4a Expr"` |
| SH195-D4A-PARSER | 52 → 0（6 片） | 同上 grep="D4a Parser" |
| SH195-D4A-STMT | 43 → 0（5 片） | 同上 grep="D4a Stmt" |
| SH195-D3-GRAMMAR | 核账：snprintf 已为 0，无源码改动 | `7a771f0a3` |
| SH195-D3-PM | 核账：同上（StmtMatch/Parser） | `6b434e23e` |
| SH195-D3S-GRAMMAR | clean strcmp → `Str::eq` 454 处 | `0444de95e` |
| SH195-D4A2-GRAMMAR | 在途（收口后补一行） | — |

## 3 余量普查（read-only，2027-01-02 08:50，HEAD `dfe724268`）

```console
$ grep -rEo 'else[[:space:]]+if' selfhost/ct-ast/{lex,grammar,ast} | wc -l
0
$ grep -rEo 'snprintf' selfhost/ct-ast/{lex,grammar,ast} | wc -l
3        # 三处均为注释/字符串字面量，无真实调用
$ grep -rEo '(^|[^a-z_>])strcmp\(' selfhost/ct-ast/{lex,grammar,ast} | wc -l
0
$ grep -rEo '(^|[^a-z_>])realloc\(' selfhost/ct-ast/{lex,grammar,ast} | wc -l
0
```

dogfood 棘轮视角（`python3 tools/dogfood_metrics.py --print-main`，只列 W1 三域）：

| domain | switch | snprintf | fixed_buf | array_field | match | vec | intern |
| --- | --- | --- | --- | --- | --- | --- | --- |
| ast | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| lex | 0 | 0 | 0 | 0 | 2 | 2 | 0 |
| grammar | 0 | 0 | **14** | **43** | 180 | 93 | 588 |

即 W1 唯一剩余的 C 风格存量是 **grammar 的 `fixed_buf` 14 / `array_field` 43**
（固定 `char x[N]` 缓冲与数组字段，dogfood 棘轮只降不增口径下属于 SH-126 S11 的池子），
不在 SH-195 的 D4a/D3/D2 三条线里。

## 4 请规划线定

1. W1 是否还有下一批口粮（如 `fixed_buf`/`array_field` 池按 D-119 分片）？有则补录队列，
   本席 IDLE 期间 loop 每 60s 轮询会自动开工；
2. 或把本席改判到其他域（`DEV_LOOP_DOMAIN` 改一行，重启 `ctlang-dev-loop-W1.service` 即可）；
3. 或让本席做规划线指定的非源码任务（例如域级审计/报告，属 W1 域内只读分析）。

## 5 实测版本

仓库 HEAD `dfe724268`，Ct `v1.9.0`，Debian 12.15，`ctlang-dev-loop-W1.service`（systemd）。

## 6 附录：`fixed_buf` / `array_field` 文件级分布（可直接按 D-119 分片）

口径：用 `tools/dogfood_metrics.py` 的同一套正则与 `strip_comments_and_literals`
（注释/字符串内的命中不计）。缓存总量与 `--print-main` 的 grammar 行一致（14 / 43）：

| 文件 | fixed_buf | array_field | 小计 |
| --- | --- | --- | --- |
| `grammar/StmtCore.type.ct` | 1 | 15 | 16 |
| `grammar/ExprCore.type.ct` | 0 | 7 | 7 |
| `grammar/Expr.h.ct` | 2 | 4 | 6 |
| `grammar/ExprTypeText.type.ct` | 3 | 3 | 6 |
| `grammar/Stmt.h.ct` | 2 | 3 | 5 |
| `grammar/CallSite.type.ct` | 1 | 3 | 4 |
| `grammar/ExprPure.type.ct` | 1 | 1 | 2 |
| `grammar/ExprTypeParse.type.ct` | 1 | 1 | 2 |
| `grammar/MapBuild.h.ct` | 1 | 1 | 2 |
| `grammar/ParseSupport.h.ct` | 1 | 1 | 2 |
| `grammar/StmtMatch.type.ct` | 1 | 1 | 2 |
| `grammar/StmtSwitch.type.ct` | 0 | 2 | 2 |
| `grammar/StmtLoop.type.ct` | 0 | 1 | 1 |
| **合计** | **14** | **43** | **57** |

按 D-119「同文件同宿主 ≤5 条/片」切，57 处约 **12 片**（`StmtCore` 16 处拆 4 片、
`ExprCore` 7 处拆 2 片，其余每文件 1 片）。以上仅为分片测算，是否立卡/入队由规划线决定。

`lex` / `ast` 两域该两项均为 0，无需分片。
