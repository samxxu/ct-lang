# REF-1 W5 单批回滚演练（R5-1 / R5-2 / R5-3）

> 中文 · 性质：**DEV 在仓库外 clone 做的 `git revert` 演练证据**，供 VERIFY 复跑。
> 未改主树、未改版本/seed/tag、未 push；版本保持 **`1.3.1`**。
> 主树基线：`44bcc4514`（W5 复核整改前 HEAD）；W5 起点：`ff1d13a2a`（W4 记录式签收钉的 sha）。
> 演练树：`/private/tmp/ref1w5fix-tmp/drill2`、`drill3`（`git clone --no-hardlinks`，仓库外），
> `TMPDIR=/private/tmp/ref1w5fix-tmp`（仓库外、独立；`/tmp` 在本机是指向 `/private/tmp` 的符号链接，
> 直接用 `/tmp/...` 作产物路径会触发 `ct_product_open` 的符号链接守卫，见 §5 注）。
> 关联：[W5 报告](ref1-w5-report.md) · [T-7 映射](ref1-w5-t7-baseline-map.tsv) ·
> [W5 REV](../reviews/2026-12-05-ref1-w5-rev.md) · [D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md)。

## 1 口径与方法

- 一个任务 = 一对提交：`test(ref1): R5-x 红` + `refactor(...): R5-x`（R5-3 的绿提交标题为
  `refactor(emit)`）。逐对回滚，即「单批」。
- **独立演练**（drill1，从 HEAD 直接 revert）：对每对单独 `git revert -n <green> <red>`，
  记录冲突文件与源码面是否可解。
- **newest-first 累积演练**（drill2）：先回滚 W5 的四个配套重钉提交
  （`e71120252` → `ee7ef1c23` → `335414b6c` → `7a2acad11`，它们都在 R5-* 绿提交之后），
  再按 `R5-3` → `R5-2` → `R5-1` 逐批回滚；每批提交一次，重钉步只做构建+emit 对照
  （簿记步，无任务夹具可跑），任务步加跑 `test/ref1/run.sh`。
- 每批判据：①`git revert` 干净；②用冻结 seed 编译回滚树成功；③`--emit-c` 与树内
  `bootstrap/ct-ast` 逐字节一致（seed 仍是不动点）；④REF-1 未被回滚的段全绿。
- 输出目录（`-o`）必须是**已存在**的目录；否则 `ctc` 报
  `cannot write the output file (...)`（见 §5 注）。这是演练脚本的前置，不是本波回归。

## 2 独立演练（从 HEAD 单批回滚）

`git revert -n <green> <red>` 在 HEAD `44bcc4514` 上：

| 任务 | 单独 revert | 非 bootstrap 冲突 | 源码面 | 结果 |
| --- | --- | --- | --- | --- |
| R5-3 | **冲突（3 文件）** | `selfhost/ct-ast/backend/emit/LirPrint.type.ct`（modify/delete）；`bootstrap/MANIFEST.sha256`、`bootstrap/ct-ast/LirPrint.c` 为生成物/簿记 | 可解：revert 要删 `LirPrint.h.ct`，HEAD 的改动只是 `ee7ef1c23` 的 cap 宏去重；`git rm` 后源码一致 | drill3：`git rm LirPrint.h.ct` + 取 `31f78cfb7~1` 的 `bootstrap/` 后 **构建 OK**；再单独 revert 红提交 `31f78cfb7`（先绿后红会在绿的冲突处中止，红提交不会自动应用）后 **REF-1 100/0**；`--emit-c` 与旧 bootstrap 只差 `EmitWriters.c` 的重复 `#define` 块与行号注释（`ee7ef1c23`/`e71120252` 的簿记），**不是 R5-3 的源码差异** |
| R5-2 | **冲突（12 文件）** | `selfhost/ct-ast/backend/emit/EmitWriters.h.ct`（modify/delete）、`backend/emit/module.toml`、`backend/lir/Lower.h.ct`、`backend/lir/LowerSession.type.ct`、`types.tsv`、`test/ref1/run.sh`、`tools/ref1-unit-name-baseline.tsv`；另有 `bootstrap/ct-ast/{EmitWriters.c,Lower.c,LowerSession.c,LowerSession.h}`、`MANIFEST` | **冲突**：R5-3 的 `LirPrint`/sink 与 R5-2 的记录/宿主改动在同一批文件上；revert R5-2 会删掉 R5-3 仍引用的 `EmitWriters`/记录类型 | 不能单独：须先回滚 R5-3（drill1 在 `module.toml`/`Lower.h.ct` 处不可机械合并） |
| R5-1 | **冲突（6 文件）** | `selfhost/ct-ast/backend/emit/EmitExpr.h.ct`（modify/delete）、`backend/lir/LowerExpr.type.ct`（内容）；`bootstrap/ct-ast/{EmitExpr.c,LowerExpr.c}`、`MANIFEST` | **冲突**：R5-2/R5-3 仍改 `LowerExpr.h.ct`/`EmitWriters.h.ct`，revert R5-1 的 891 行 `lw_expr_body` 会与后两片的切片形态打架 | 不能单独：须先回滚 R5-3、R5-2 |

结论：**R5-3 的源码面可单独回滚**（机械删除迁移文件；build OK），但「单批 revert + 逐字节等价」仍要
先处理共享重钉；**R5-2 / R5-1 不能单独回滚**，批次边界见 §3。

## 3 newest-first 累积演练（每批一个任务 + 重钉批）

| 步骤 | 批次 | `git revert` | 构建 | emitted vs bootstrap | REF-1 |
| --- | --- | --- | --- | --- | --- |
| 0 | HEAD `44bcc4514` | —（sanity） | OK | 一致 | **101/0** |
| 1 | 重钉 `e71120252` | 干净 | OK | 一致 | 簿记步，跳过 |
| 2 | 重钉 `ee7ef1c23` | 干净 | OK | 一致 | 簿记步，跳过 |
| 3 | 重钉 `335414b6c` | 干净 | OK | 一致 | 簿记步，跳过 |
| 4 | 重钉 `7a2acad11` | 干净 | OK | 一致 | 簿记步，跳过 |
| 5 | R5-3（`9b7b03d6a` + `31f78cfb7`） | 干净 | OK | 一致 | **100/0** |
| 6 | R5-2（`2da7ea21c` + `a0d021e66`） | 干净 | OK | 一致 | **99/0** |
| 7 | R5-1（`ee431a1dd` + `6835a1f30`） | 干净 | OK | 一致 | **98/0** |

> 原始日志：`/private/tmp/ref1w5fix-tmp/logs2/{step}-{build,emit,diff,ref1}.log`；
> 每步的 `emitted == bootstrap` 是 `diff -rq -x .ctcache` 无输出。
> 回滚序列的提交为 `fb066e7b1`（W5 docs）… `d5c212352`（e711），见演练树的 `git log`。
> 重钉步的 REF-1 跳过理由：它们只改 cap 宏/ seed / 探针与基线，没有对应的任务夹具；
> 任务步的 REF-1 覆盖了未被回滚的段。

回滚后的树与 W5 起点 `ff1d13a2a` 对比：

```console
$ git diff --stat ff1d13a2a -- selfhost/ct-ast test/ref1 bootstrap tools docs/history
(空)
```

再做一次**全波回滚**，把 W5 的两笔文档提交（`44bcc4514` W5 REV、`028d08446` W5 报告）
也按 newest-first 回滚后：

```console
$ git diff --quiet ff1d13a2a && echo tree-equals-W5-start
tree-equals-W5-start
$ TMPDIR=/private/tmp/ref1w5fix-tmp/tmpx bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

即：源码、夹具、seed/生成物、`tools/`、p88 度量与文档全部回到 W5 起点，`git diff` 为空；
该树的 `check-all` 与 W4 终点一致（10 道硬门禁绿）。W5 的 R5-* 与重钉全部可回滚且回滚后
不残留行为/门禁债务。

## 4 批次边界与结论

1. **3/3 任务对都能以「红+绿」为单批回滚**，前提是按 newest-first 或先回滚依赖它的后继片。
2. **可单独回滚**：R5-3（源码面；需机械删除迁移文件 + 生成物取 pre-R5-3 快照/重生成）。
3. **需批次边界**：
   - R5-2 的边界 = 重钉批 + **R5-3** + R5-2；
   - R5-1 的边界 = 重钉批 + **R5-3 + R5-2** + R5-1。
   原因是后片仍引用前片引入的记录/宿主（`EmitWriters`、`Emitter`/`LowerSession` 记录、sink）。
4. **四个重钉提交是共享簿记**：`ee7ef1c23` 删重复 cap 宏并重生成 seed，`e71120252` 改 p88 计数，
   `335414b6c`/`7a2acad11` 改 test25/探针与基线；它们不承载产品行为，但从 HEAD 直接
   revert 任一对会撞上它们（源码 modify/delete）。因此「单批回滚」必须先回滚这四个提交。
5. **主树未受影响**：所有演练在仓库外 clone 与仓库外/独立 `TMPDIR` 完成，主树
   `git status` 在演练前后均为干净（仅为本次整改的文档改动）。
6. **与 W4 的差异**：W4 的冲突主要在生成物；W5 的 R5-1/R5-2 有**源码** modify/delete 与内容冲突，
   批次边界更硬，不能靠「保留 HEAD 生成物 + 重生成 seed」单独消掉。

## 5 复跑命令

```console
$ export TMPDIR=/private/tmp/ref1w5fix-tmp
$ git clone --no-hardlinks <worktree> "$TMPDIR/drill2"
$ cd "$TMPDIR/drill2"
# 0) sanity：构建冻结 seed、emit、逐字节对照、REF-1
$ sh selfhost/seed-ct.sh build "$TMPDIR/ct2-head"
$ mkdir -p "$TMPDIR/out2-head"
$ CT_C_BOUNDARY=allow "$TMPDIR/ct2-head" build --emit-c -I selfhost/ct-ast \
    selfhost/ct-ast/main.ct -o "$TMPDIR/out2-head"
$ diff -rq -x .ctcache "$TMPDIR/out2-head" bootstrap/ct-ast
$ sh test/ref1/run.sh
# 1) newest-first：重钉批（簿记，只构建+emit）
$ git revert -n e71120252 && git commit -m "drill: revert re-pin e711"
$ git revert -n ee7ef1c23 && git commit -m "drill: revert re-pin ee7e"
$ git revert -n 335414b6c && git commit -m "drill: revert re-pin 3354"
$ git revert -n 7a2acad11 && git commit -m "drill: revert re-pin 7a2a"
# 2) 任务对，newest-first
$ git revert -n 9b7b03d6a 31f78cfb7 && git commit -m "drill: revert R5-3"
$ git revert -n 2da7ea21c a0d021e66 && git commit -m "drill: revert R5-2"
$ git revert -n ee431a1dd 6835a1f30 && git commit -m "drill: revert R5-1"
$ git diff --stat ff1d13a2a -- selfhost/ct-ast test/ref1 bootstrap tools docs/history
# 独立 R5-3（drill3）：源码面可解，但 emit 与旧 seed 只差 ee7ef1c23 的宏去重簿记
# 先 revert 红提交（干净），再 revert 绿提交（冲突在 LirPrint），避免 -n 序列在绿冲突处中止
$ git clone --no-hardlinks <worktree> "$TMPDIR/drill3"
$ cd "$TMPDIR/drill3"
$ git revert -n 31f78cfb7 && git commit -m "drill: revert R5-3 red"
$ git revert -n 9b7b03d6a
$ git rm selfhost/ct-ast/backend/emit/LirPrint.type.ct bootstrap/ct-ast/LirPrint.c
$ git checkout 31f78cfb7~1 -- bootstrap
$ git add -A && git commit -m "drill: revert R5-3 green"
$ sh selfhost/seed-ct.sh build "$TMPDIR/ct3" && mkdir -p "$TMPDIR/out3"
$ CT_C_BOUNDARY=allow "$TMPDIR/ct3" build --emit-c -I selfhost/ct-ast \
    selfhost/ct-ast/main.ct -o "$TMPDIR/out3"
$ diff -rq -x .ctcache "$TMPDIR/out3" bootstrap/ct-ast
$ sh test/ref1/run.sh
```

> 注 1：`-o` 指向的目录必须先 `mkdir -p`；否则 `ctc` 的产物守卫报
> `cannot write the output file (a symbolic link or non-regular file is in the way)`。
> 注 2：`/tmp` 在 macOS 是指向 `/private/tmp` 的符号链接；本演练显式用 `/private/tmp/...`，
> 避免产物路径里带符号链接父目录。`/tmp/ref1w5fix-tmp/drill*` 是同一棵树的别名。
