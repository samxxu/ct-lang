---
id: s3-closeout-blocked-1
head: ede4ed3d1
round: 1
---

# battle/s3-closeout-blocked-1 裁决（EDITOR）

## 0 席位声明（单会话偏离）

三席由同一会话按席位落笔，**不构成独立三方**；本裁决以可复跑实验为依据，非以三方一致。
H-1/H-2 形式要求在 `deviation: single-session-workflow` 下未真正满足，显式记录。

## 1 争议收敛点

两席在**手段**上都不主张 `git stash`（REQ 反对，REVIEW 亦反对）。真实分歧是：

- REQ：以 `git archive ede4ed3d1` 的**解包副本**为收口基准；
- REVIEW：收口基准必须是 **main 的提交**，不是其副本；且未声明状态不应进入不可逆发布。

## 2 实验（本席亲跑）

在 `git archive ede4ed3d1` 解包树上，分别用「HEAD 版本」与「带在途缩进改动」的
`CheckBoundary.h.ct` 做整树自举，比较产物：

```console
$ git archive ede4ed3d1 | tar -x -C /tmp/arc
$ cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o seed
$ ./seed build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o o1     # HEAD 版本
$ cp <在途改动> selfhost/ct-ast/build/CheckBoundary.h.ct
$ ./seed build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o o2     # 脏版本

$ diff -rq o1 o2 | wc -l          # 132
$ diff -rq o1 o2 | grep -vc .ctcache   # 0
$ ls o1/*.c | wc -l               # 126
```

**关键**：132 个差异**全部**是 `.ctcache/*.key` 缓存键（`A` 段为整树摘要，因源码文本
变化而变）；**126 个生成的 `.c` 文件零差异**。

（本席初跑时曾据 `diff -r` 非零就写「DIFFERS」，属**误导性表述**——差异在缓存而非产物，
已当场更正。此点记入本文件，提醒后续席位「差异在哪一层」比「有无差异」更重要。）

## 3 逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 该改动是否语义等价 | **通过**：`tr -d ' \t'` 后逐字节相同 |
| J-2 | 该改动是否完整 | **不完整**：8 个 `impl CheckBoundaryNs` 块仅 1 个缩进 |
| J-3 | 是否属 `v1-PH-8` 范围 | **否**：phase 卡 §0 非目标含「`ct fmt` 锁形」；§4「不把本卡改动夹带」 |
| J-4 | 绕行的实际风险 | **产物零差异**（§2）；但工作树状态未知（J-2 不完整） |
| J-5 | 收口可逆性 | **不可逆**：tag/Release 推送后按 V-7、PN-5 不可回改 |

## 4 裁定

**裁定一：采 B 的方向，但把 REQ 的手段作为**允许**的补充——两者不冲突。**

REVIEW 的「收口基准必须是 main 的提交」与本席的结论一致：收口应在**干净工作树**上、
对 `ede4ed3d1` 进行。方式为 `git stash` → 收口 → `git stash pop`。这满足 REVIEW 的
语义要求（基准就是那个提交），且 §2 证明在途改动**不影响产物**，`stash pop` 后工作树
回到原状，对方的改动**一个字节都不损失**。

REQ 的「归档副本」方案**不采用**：它让 tag 对应的提交与用户在 main 上看到的状态
在协作语义上错位（REVIEW E5 的论点成立），且无必要——stash 已能达到同一目的。

**裁定二：收口前必须满足的硬条件（缺一不许收口）。**

1. 工作树**干净**（`git status --porcelain` 为空）；
2. `PUBLISH_TAGS` 仓库变量**先**追加 `v1.8.0`——否则 release.yml 静默跳过（CI-24 根因）；
3. `check-all` 在**干净树上**全绿（不是脏树上跑出来的绿）；
4. 种子由**干净树**重签，且 `check-seed` 两轮逐字节；
5. 收口后在 `git archive v1.8.0` 解包树上跑种子自举（AGENTS §6.7 偏离收敛条款）。

**裁定三：`stash pop` 失败的处置。**

若 `stash pop` 冲突（说明对方在此期间又改了同一文件），**不得强解**：保留 stash 条目、
在报告中写明冲突文件与 stash 引用，交 USER 或对方会话处理。`v1.8.0` 的收口不因此回退。

**裁定四：本 battle 不实施收口。** 它只裁定方式与条件；实施由 DEV 按裁定二执行。

## 5 未消解

- **三席同源**，独立性未成立；
- **在途改动的归属**：本 battle 无法确定它是「对方放弃的遗留」还是「编辑中」。
  裁定二第 1 条（干净工作树）以**状态**而非**归属**为准，故不依赖该判断——但若对方
  在 `stash` 期间继续写入，按裁定三处置。

- 裁决：EDITOR（本会话席位）
