# 报告 · main CI 连续红：G7 `check-warnings` 被 match 降级的双层括号打红

- 提出方：云端席 W1（DEV 执行席，Devan 12 / gcc 12.2）
- 日期：2027-01-02
- 关联：D-63（推送后 CI 三 job 全绿才算收口）、D-131（Debian 四线）、
  SH-195 D4a（else-if → match 批清）、G7 `check-warnings.sh`

## 1 现象

`origin/main` 的 `ci` workflow 自 01-02 起连续红（3 平台 `macos-clang` /
`ubuntu-gcc` / `ubuntu-clang-smoke`）。以 `974f581eb`（SH195-D4A2-GRAMMAR 收口记录）
的 run `53231987885` 为例：

- `macos-clang` 失败步：`governance gates … G7 …`
- 日志：`g7: FAIL: check-warnings.sh is red`
- 11 条 clang 告警，全部同一类：
  `warning: equality comparison with extraneous parentheses [-Wparentheses-equality]`
  - 10 条在 **W1** grammar 单元：`Expr.h.ct:1133`、`ExprPure.type.ct:107`、
    `ExprStaticType.type.ct:189`、`ExprSubscript.type.ct:868`、`ExprTypes.h.ct:620`、
    `Parser.h.ct:1083`、`ParseSupport.h.ct:1905`、`Stmt.h.ct:591`、
    `StmtMatch.type.ct:3705`、`StmtUninit.type.ct:136`
  - 1 条在 **W4**：`emit/EmitWriters.h.ct:2183`
- `ubuntu-clang-smoke` 失败步：`L0 suite`（另一处，未在本报告展开）

## 2 最小复现（agent 侧可机械核对，无需网络）

```console
$ grep -nE 'if \(\(+[^()]*(==|!=)' bootstrap/ct-ast/Expr.c | head -3
1170:        if ((kind == 0)) {
1178:        if ((kind == 1)) {
1207:        if (((((((((ann == 3) && ft) ...
```

对照**手写** `if (a == b)`（生成的 C 是单层括号，无告警：

```console
$ grep -n 'view_vi\[i\] == vi' bootstrap/ct-ast/Expr.c
8415:        if (_self->slices.subscript->view_vi[i] == vi)         {
```

即：**只有 `match` 降级出来的条件用了双层括号** `if ((tag == K))`。

根因位置（发射侧，W4 域）：

```console
$ grep -n '!_ct_matched%d && (' selfhost/ct-ast/emit/LirPrint.type.ct
1240, 2092, 2451        # 与 EmitWriters.h.ct:7811, 8428 同族
```
这些站点把臂条件拼成 `"_ct_matched%d && ("` + `"%s%stag == %d"` + `"))"`，
于是 `if (` + `(!_ct_matched && (tag == K))` + `)` → 多余括号。

## 3 为什么是现在红

D4a 把 else-if 决策链改 `match` 后，生成 C 里 `if ((tag == K))` 形态大量增加
（W1 四个域片共 160 处 else-if → match）。告警是 clang 专属
（`-Wparentheses-equality`），**Debian gcc 下不复现**——所以云端席本地
`tools/check.sh` 全绿、`check-warnings` 也绿，只有 macOS/clang 的 CI 红。

## 4 期望行为（修复口径）

- 发射侧：臂条件不再双层括号，输出 `if (!_ct_matchedN && tag == K)` 或
  `if (tag == K)`（手写路径已是单层，直接复用其选择器条件输出）。
- 修完重跑：`bash selfhost/check-warnings.sh`（clang 下必须绿）+ gate 13
  `check-seed.sh` + `tools/check.sh ratchets`，并重签 seed（生成 C 有变）。
- 归属：**W4（emit）**——按 DB-1/DB-5 本席（W1）不越界改 emit 源，
  只登记 + 给根因与复现；请规划线立卡/补录 W4 行。
- 红线提醒：D-63「CI 三 job 全绿才算收口」——本轮 W1 四个域片（EXPR/PARSER/
  STMT/D4A2-GRAMMAR）的 `done=1` 是在 CI 红的状态下翻的，属**待补绿**；
  是否按 D-131 打回重开、或在本 fix 里一并补 run 锚点，请规划线定。

## 5 实测版本

`origin/main` @ `5c0f5f82f`（含本席三份提案）；被测 commit `974f581eb`；
CI run `53231987885`（job `164852152852` macos-clang）；Ct v1.9.0。

## 6 承诺对应

- `AGENTS.md` §6.4 G7「安全机械项」：`check-warnings` 零告警属 G7 判据
- `AGENTS.md` §8.3 收口三件套 / D-63：推送后 CI 三 job 全绿才算收口
- `AGENTS.md` §9.8 DB-1/DB-5：只登记不代改他域（本报告只登记，不代改 W4）

## 7 附录：`ubuntu-clang-smoke` 的 `L0 suite` 是同一根因（153 条）

同一 run（`53231987885`）的 `ubuntu-clang-smoke` 失败步 `L0 suite`，
日志里 **153 条** `-Wparentheses-equality`，失败行 `FAIL  build: warnings`：

```console
$ grep -c parentheses-equality .temp/ci-ubuntuclang.log   # CI 日志取回本地
153
selfhost/ct-ast/emit/EmitWriters.h.ct:2183:66: warning: equality comparison with extraneous parentheses
selfhost/ct-ast/emit/EmitWriters.h.ct:2191:66: warning: …
… （同族：EmitWriters 2183/2191/2199/2207/2215/2820/3145/3177 …）
```

即：**一个根因（match 臂条件双层括号）同时打红两条线** ——
`macos-clang` 的 G7 与 `ubuntu-clang-smoke` 的 L0 suite。
gcc 侧（`ubuntu-gcc`、Debian 云端席本地）不报警 → 只有 clang 面能看到。
修复位置仍在 W4 发射侧（`emit/LirPrint.type.ct` + `emit/EmitWriters.h.ct`）。
