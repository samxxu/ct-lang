# battle/s3-closeout-blocked-1 主张席（REQ）— 方案 A：可论证地绕行

## 立场摘要

我主张 **A，但严格限定为「不触碰工作树、不夹带、不重签未验状态」的一种收口方式**。
反对无条件 `git stash`；但认为**以 ede4ed3d1 的归档副本为收口基准**可以同时满足
「不阻塞发布」与「不碰他人的在途改动」。

## E1 — 命令与原始输出

```console
$ git status --porcelain
 M selfhost/ct-ast/build/CheckBoundary.h.ct
$ ls -la selfhost/ct-ast/build/CheckBoundary.h.ct
-rw-r--r--@ 1 samxx  staff  3317 Dec 16 19:25 CheckBoundary.h.ct
$ git diff --stat selfhost/ct-ast/build/CheckBoundary.h.ct
 1 file changed, 4 insertions(+), 4 deletions(-)
```

静置 16 分钟无变化（19:25 → 19:41）。

## E2 — 锚点

- **【支持 A】** 该改动是**纯空白**：`diff <(git show HEAD:f | tr -d ' \t') <(tr -d ' \t' < f)`
  逐字节相同（§J-1）；
- **【支持 A，关键】纯空白不改变生成的 C**：种子里该函数为
  `bootstrap/ct-ast/CheckBoundary.c:603` `const char * ct_build_CheckBoundaryNs_check_boundary_type_key_text(const char * in)`，
  与源码符号一致——即源码缩进与 C 产物**无因果关系**，重签种子不会因缩进产生差异；
- **【不利于 A】** phase 卡 §4 明写「**不把本卡改动夹带进**快赢包 / GATE-SEC / tools 三线的批次 commit」，
  且 §0 非目标含「`ct fmt` 锁形」。把该缩进改动并入收口提交，**直接违反 §4**；
- **【不利于 A】** 该文件有 8 个 `impl CheckBoundaryNs` 块、只有 1 个被缩进
  （`grep -c '^pub static'` = 7，`grep -c '^    pub static'` = 1），是**未完成的改动**；
- **【不利于 A】** 收口动作不可逆：annotated tag 与 GitHub Release 推送后按 §6.7 V-7
  与「已推 tag 不可回改」（PN-5）不可撤回。

## E3 — 可证伪预测

若 A（以归档副本为基准收口）正确，则：

1. 在 `git archive ede4ed3d1` 的解包树里跑 `check-all` 与 `check-seed` 全绿
   ——即收口基准**自身**是自洽的，与工作树脏状态无关；
2. 由此产出的种子与 HEAD 的种子逐字节相同（因为缩进不改变产物）；
3. 若第 1 或第 2 条不成立，A 的「绕行无害」前提即被推翻。

## E4 — 代价量化

- A（归档副本）：不触碰工作树 → **对并发会话零干扰**；代价是需要一次解包与一次全量构建
  （约 30 分钟）；
- A′（`git stash`）：工作树被改写，对方若在运行中有读写会冲突；且 stash pop 需保证
  无人同时在编辑——**无法证明**；
- B（等待）：阻塞发布，且无已知恢复时间（对方已静置 16 分钟，是否继续未知）。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强的论点应该是：「收口是不可逆的，不能建立在未声明的状态上。」

回应：**我同意这个前提，但结论不同**。收口基准取 `ede4ed3d1` 的**归档副本**，
恰恰是「一个已推送、已声明、可复现的确定状态」——它比当前脏工作树**更**确定。
反对席若担心的是「工作树脏说明有未完成工作」，那么以归档副本收口**不依赖**工作树状态，
该担心不影响收口基准的正确性。真正不可接受的是 `git stash` 那种**改写他人工作树**的做法，
我也不主张。

- 席位：REQ（本会话席位；单会话偏离，见 `question.md`）
