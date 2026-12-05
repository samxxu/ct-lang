# REF-1 W4 单批回滚演练（R4-1 / R4-1b / R4-2a / R4-2b / R4-3 / R4-4）

> 中文 · 性质：**DEV 在仓库外 clone 做的 `git revert` 演练证据**，供 VERIFY 复跑。
> 未改主树、未改版本/seed/tag、未 push；版本保持 **`1.3.1`**。
> 主树基线：`d904855d0`；W4 起点：`4e3232019`。演练树：`/tmp/ref1w4fix-tmp/drill`
> （`git clone --no-hardlinks`，仓库外），`TMPDIR=/tmp/ref1w4fix-tmp`。
> 关联：[W4 报告](ref1-w4-report.md) · [T-7 映射](ref1-w4-t7-baseline-map.tsv) ·
> [W4 REV](../reviews/2026-12-05-ref1-w4-rev.md)。

## 1 口径与方法

- 一个任务 = 一对提交：`test(ref1): R4-x 红` + `feat(...): R4-x`；R4-1 另加
  `fix(ref1): R4-1 sym_layout selftest 锚点...`（`acffbeade`）。
- **独立演练**：从 `d904855d0` 直接 `git revert -n <feat> <test>`，看能否单批落地。
- **newest-first 累积演练**：按 `R4-4 → R4-2b → R4-2a → R4-1b → R4-3 → R4-1`
  逐批 revert，每批提交一次，再构建与跑 REF-1。
- 每批判据：①`git revert` 干净；②用冻结 seed 编译回滚树成功；③`--emit-c` 与树内
  `bootstrap/ct-ast` 逐字节一致（seed 仍是不动点）；④REF-1 未被回滚的段全绿。
- 冲突只允许落在生成物/计数簿记（`bootstrap/**`、`docs/history/p88_metrics.md`、
  `test/ref1/run.sh`）；处理方式是保留 HEAD 的这些文件并
  `CT_BOOTSTRAP_CT=<seed> bash selfhost/gen-seed.sh` 重生成 seed，不动源码判定。

## 2 独立演练（从 HEAD 单批回滚）

| 任务 | 单批 revert | 非 bootstrap 冲突 | 源码面 | 结果 |
| --- | --- | --- | --- | --- |
| R4-4 | **干净** | — | 干净 | 构建 OK；`--emit-c` 与 bootstrap 一致；REF-1 **24/24 段全绿**（夹具随 test 提交一并回滚） |
| R4-2b | 冲突（3 文件） | `docs/history/p88_metrics.md`、`test/ref1/run.sh` | 干净 | 保留 HEAD 簿记 + 重生成 seed 后构建 OK、emitted==bootstrap；REF-1 **90 passed / 8 failed**，失败仅 R4-2b 夹具（3）与 `types.tsv` 266→263 的计数（5） |
| R4-1b | 冲突（2 文件） | `docs/history/p88_metrics.md` | 干净 | 重生成 seed 后构建 OK、emitted==bootstrap；REF-1 **95/3**，失败为 R4-1b 夹具与 R4-1 的 `owner=9` 断言（依赖 R4-1b 的 owner 回指） |
| R4-3 | 冲突（2 文件） | `docs/history/p88_metrics.md` | 干净 | 重生成 seed 后构建 OK、emitted==bootstrap；REF-1 **96/2**，失败仅 R4-3 两个夹具 |
| R4-2a | 冲突（216 文件） | `TModule.h.ct` / `TModuleTypes.h.ct` / `TBuilder.h.ct` / `module.toml` / `types.tsv` / `run.sh` | **冲突** | 不能单独：R4-2b 仍引用 `TirStats`/`TirFiles`；须先回滚 R4-2b |
| R4-1 | 冲突（215 文件） | `Symbols.h.ct` / `Parser.h.ct` / `Expr.h.ct` / `ExprTypeParse.h.ct` / `run.sh` | **冲突** | 不能单独：R4-1b 的 9 个记录 trait 仍挂在 R4-1 的表上；须先回滚 R4-1b |

结论：**R4-4 可完全单独回滚**；**R4-2b / R4-1b / R4-3 的源码面可单独回滚**，但要把
p88 注、`run.sh` 计数与 `bootstrap/**` 当生成物/簿记处理（重生成 seed）；
**R4-2a 与 R4-1 需要批次边界**（各自等 R4-2b / R4-1b 先回滚）。

## 3 newest-first 累积演练（每批一个任务）

| 步骤 | 批次 | `git revert` | 构建 | emitted vs bootstrap | REF-1 |
| --- | --- | --- | --- | --- | --- |
| 1 | R4-4（`5c741047f` + `a113bcba0`） | 干净 | OK | 一致 | 24/24 绿 |
| 2 | R4-2b（`b6ef1326a` + `85727fab1`） | 干净 | OK | 一致 | 24/24 绿 |
| 3 | R4-2a（`dc0ba4626` + `25a69dd5d`） | 干净 | OK | 一致 | 24/24 绿 |
| 4 | R4-1b（`d12ffb516` + `acb989e45`） | 干净 | OK | 一致 | 24/24 绿 |
| 5 | R4-3（`8e9d9e550` + `66bff813e`） | 干净 | OK | 一致 | 24/24 绿 |
| 6 | R4-1（`98fa82e20` + `8c2caa2b7`） | 干净 | OK | 一致 | 24/24 绿 |
| 6b | R4-1 fix（`acffbeade`） | 干净 | OK | 一致 | 24/24 绿 |

累积回滚后的树与 W4 起点 `4e3232019` 对比：

```console
$ git diff --stat 4e3232019 -- selfhost/ct-ast test/ref1 bootstrap tools docs/history
(空)
```

即：源码、夹具、seed/生成物、`tools/` 与 p88 度量全部回到 W4 起点；剩余差异只有
W4 期间新增的文档报告（不属于实现交付）。

**门禁口径（重要）**：在这棵“代码已回滚、W4 报告保留”的树上跑全量
`check-all`，只有 **门禁 11 docs** 红，原因是 W4 报告仍链接到已被回滚的
`selfhost/ct-ast/frontend/parse/{TypeSpelling,CallSite,PrecedenceChain}.h.ct`；
其余 9 道硬门禁（含 check-ast/seed/goldens）全绿。这是“报告保留”造成的文档
死链，不是源码/门禁回归。

为把“整个 W4 回滚”验完整，另做一次**全波回滚**：在上面基础上再把 W4 的 5 个文档
提交（`5f7c90117`、`14836525a`、`e65f70f27`、`a1f54c346`、`d904855d0`）按
newest-first 回滚；回滚后树与 `4e3232019` 的 `git diff` 为**空**（逐字节回到 W4
起点）。该树的全量 `check-all`：**`check-all: OK (10 hard gates green)`**
（gate 8 check-ast 1845/0/6、gate 13 seed 104 .c + 106 .h 两轮逐字节、gate 12
goldens 25/25、gate 11 docs 5372 links/587 files、security 10 PASS）。

## 4 结论

1. **6/6 任务都能以“一对提交”为单批回滚**；前提是按 newest-first 顺序，或先回滚依赖
   它的后继片。
2. **可单独回滚**：R4-4（完全）；R4-2b / R4-1b / R4-3（源码面，需同步簿记与 seed）。
3. **需批次边界**：R4-2a 依赖 R4-2b 先回滚；R4-1 依赖 R4-1b 先回滚。原因是后继片
   仍引用被回滚的记录（`TirStats`/`TirFiles`、9 个 `Symbols` 记录 trait）。
4. 非 newest 提交的 `bootstrap/**` 三向合并会冲突；这是生成物的历史快照，不是源码
   回归。回滚时可保留 HEAD 生成物并 `gen-seed.sh` 重生成，或用 newest-first 避免冲突。
5. **主树未受影响**：所有演练在仓库外 clone 与仓库外 `TMPDIR` 完成，主树
   `git status` 在演练前后均为干净。

## 5 复跑命令

```console
$ export TMPDIR=/tmp/ref1w4fix-tmp
$ git clone --no-hardlinks <worktree> "$TMPDIR/drill"
$ sh selfhost/seed-ct.sh build "$TMPDIR/ct-seed"
# newest-first，每步：
$ git revert -n <feat> <test> && git commit -m "drill: revert R4-x"
$ CT_C_BOUNDARY=allow "$TMPDIR/ct-seed" build --emit-c -I selfhost/ct-ast \
    selfhost/ct-ast/main.ct -o "$TMPDIR/out-R4-x"
$ diff -rq -x .ctcache "$TMPDIR/out-R4-x" bootstrap/ct-ast
$ sh test/ref1/run.sh
# 全部回滚后：
$ git revert -n acffbeade && git commit -m "drill: revert R4-1 fix"
$ TMPDIR=/tmp/ref1w4fix-tmp bash selfhost/check-all.sh
```
