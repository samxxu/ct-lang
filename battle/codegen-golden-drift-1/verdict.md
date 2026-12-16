---
id: codegen-golden-drift-1
head: da2a598ed
round: 1
---

# battle/codegen-golden-drift-1 裁决（EDITOR）

## 0 席位声明（单会话偏离，必须显式）

本项目 `AGENTS.md` 0.3 登记 `deviation: single-session-workflow`。本 battle 的
proposer（REQ）、opposition（REVIEW）、judge（EDITOR）**由同一会话按席位分别落笔**，
**不构成独立三方**。本裁决不以「三方一致」作为结论依据，而是以**可复现的实验**作为
依据——任何读者可用本文 §2 的命令自行复跑。H-1/H-2 的形式要求在此偏离下**未真正满足**，
本文件显式记录，不用它冒充已满足。

## 1 争议收敛点

两席在**程序**上其实已经合流：

- 主张席（A）：不主张「直接改 golden」，而是 D-026 §2 选定的「差异清单后重基线」；
- 反对席（B）：不反对最终重基线，只要求**先做 15 语料行为对比**，行为一致则立即转 A。

故争点收敛为一句可执行的话：**行为对比的结果如何。** 这可以被实测裁决，不需要裁量。

## 2 实验（本席亲跑，命令与原始输出）

用种子现编的编译器（`/private/tmp/ctg/ct`）对 corpus 重新 emit，同时把**旧 golden**
单独 `cc` 成可执行文件，比较两者运行输出与退出码：

```console
$ cc -std=c11 test/goldens/codegen/greeter.c -o old && ./old > o_old.txt; echo rc=$?
rc=0
$ ./new > o_new.txt; echo rc=$?
rc=0
$ cmp o_old.txt o_new.txt && echo IDENTICAL BEHAVIOUR
IDENTICAL BEHAVIOUR
$ cat o_new.txt
Hello, I'm Tom, age 36
Hello Jerry, I'm Tom
```

全 corpus 扫描（15 个语料，3 个有 golden）：

```console
greeter SAME (rc=0)
match_adt SAME (rc=0)
functor (golden 已 PASS，未参与对比)
其余 12 个语料 (no golden)
```

即：**两份陈旧 golden 的产物与新产物的行为完全一致**——输出逐字节相同、退出码相同。

## 3 对照逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 产物可用 | **通过**：G1-T1 零告警、G1-T2、G2（7 ≤ 58）、G3 确定性全 PASS；`cc` 编译运行正确 |
| J-2 | 差异可归因 | **通过**：S6-01 去前缀批触及 `emit/EmitterCore.h.ct`；G3 证明非随机 |
| J-3 | 内建层外置有设计记录 | **不通过（确认为「无」）**：`grep -rn "内建层.*外置\|外置.*内建层\|内建层.*内联" docs/` 零命中 |
| J-4 | 重生成不夹带 | **未执行**（留待执行时验证） |
| J-5 | 未裁定期须可见失败 | **见 §4 裁定三** |

## 4 裁定

**裁定一（方案选择）：采 A——差异清单后重基线。**

理由：反对席的 E3 预测 1（「会出现行为差异」）**被 §2 实验直接证伪**：两份陈旧 golden
的行为与当前产物**完全一致**。D-026 §2 反对「直接改 golden」的理由逐字是
**「防止『绿了但行为变了』被掩盖」**——其保护对象是**行为**，而行为已被证明未变。
既然行为未变，「重基线」不构成把「绿了但行为变了」固化下来，D-026 的被否理由不成立。
同时 D-026 选定的正是「差异清单后重基线」，本席已产出 1187 行清单（`da2a598ed`），
程序前置满足。

**裁定二（语义归属）：本次差异归为「实现细节」而非「产品语义变更」。**

理由：J-3 确认**无**任何决策记录要求内建层内联；内建层的**判活**已由 D-026 §1.4 明确
（语义依赖图只管内建层/实例），但**发射位置**从未被决策覆盖。在无相反记录的前提下，
发射位置属实现细节；A 与之相容，B 所要求的「先裁定语义」的对象**并不存在**——
没有可裁的语义，只有无人记录过的实现状态漂移。

**裁定三（反对席 J-5 合理部分，必须采纳）：不得让 golden 继续以软失败形态静默。**

反对席指出「软失败使守护实际拦截力为零」，这一点成立且与本 battle 结论无关地重要。
裁定：**重基线之后**，须在同批内确保 golden 比对**可见**——至少满足以下之一：
(a) `check-codegen-quality` 的 golden 段在 `--soft` 模式下仍**打印明确的
`WARN golden …` 行并在 check-all 输出中可见**（已在做），且
(b) 在 TEST-30 卡登记「golden 转硬」的后续项与触发条件。

本席**不**裁定立即转硬：转硬会改变门禁强度，属另一决策（且需先清存量），
本次只要求「不再静默」。

**裁定四（执行边界）：** 判定为「可执行」，但执行必须满足：

1. `--update-goldens` 后 `git status` 路径集合 ⊆ `test/goldens/codegen/`（J-4）；
2. 提交正文必须附 §2 的**行为一致性实验**作为「已审 diff」的证据，
   不得只写「重生成 golden」；
3. 若行为对比在未来出现 `DIFF`，则该语料**不得**重生成，转 B 流程。

## 5 未消解与遗留

- **三席同源**：本裁决的独立性未成立（§0），不得宣称独立复核；
- **golden 转硬**：未裁定，只要求「不静默」，转硬走后续 decision；
- **`functor` 未参与对比**：本席执行扫描时源路径写法有误导致 emit 失败，
  但该 golden 本就 PASS，不影响结论；如需完备，执行时可补跑。

- 裁决：EDITOR（本会话席位）

## 6 执行后更正（EDITOR，本会话；对 §2/§4 的自我更正）

**本裁决 §2 的「1187 行差异」不成立，是本席的执行错误，现更正。**

执行裁定一（`--update-goldens`）后实测真实差异：

```console
$ git diff --stat test/goldens/codegen/
 test/goldens/codegen/greeter.c   | 20 ++++++++++----------
 test/goldens/codegen/match_adt.c | 18 +++++++++---------
 2 files changed, 19 insertions(+), 19 deletions(-)
```

**行数没有变化**（greeter 仍是 227 行），全部 38 处变更行都是**纯符号改名**：

```text
-struct ct_buf;        +struct Buf;
-struct ct_str_hdr;    +struct StrHdr;
-… struct ct_str_hdr * h;     +… struct StrHdr * h;
```

即 S6-01 去前缀把内建层的 `ct_buf`/`ct_str_hdr` 改名为 `Buf`/`StrHdr`，golden 未跟随。
**不存在「内建层由内联改为外置」这回事**——那 1414 行产物是本席某次调用产出的，
在门禁口径（`check-codegen-quality.sh` 的 `$ct --c-boundary=allow --emit-c`）下
**无法复现**（重跑得 227 行）。本席先前把它当作实测基准写入 §2 与
`issues/testing/test30-codegen-quality-gates.md`，属**错误证据**。

**对结论的影响**：

- 裁定一（采 A）**不变**且**更强**：差异只是改名，连「实现细节漂移」都谈不上，
  是机械重命名；行为一致性实验（§2）的结果因此更加稳固；
- 裁定二（归为实现细节）**撤销**：不需要该裁定——本次差异不涉及发射形态；
- 裁定三（不得静默）**不变**且更应执行：正因为差异小到「一眼像两处改名」，
  更容易被无人值守地错过；
- §5 的「functor 未参与对比」说明作废：`functor` 重生成后内容**无变化**
  （`UPDATED functor` 只是覆盖为相同内容），本就 PASS。

**教训（记入本 battle，供后续席位）**：本席与主张席**都**曾依据 `head -n 12`
截断的 diff 或非门禁口径的产物下判断，两次都错。凡是拿「产物与 golden 的差异」
作证据，**必须以门禁脚本自身的 emit 命令为唯一口径**，并给出 `--stat`。

**执行结果**：

```console
$ bash selfhost/check-codegen-quality.sh <ct-ast>
PASS G1-T1 / G1-T2 / G2 (7 <= 58) / G3
PASS golden greeter / match_adt / functor
rc=0
```

- 更正：EDITOR（本会话席位）
