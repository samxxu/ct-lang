# battle/codegen-golden-drift-1 主张席（REQ）— 方案 A：差异清单后即刻重基线

## 立场摘要

我主张 **A，但带 D-026 的程序前置**：先产出完整差异清单（本席已产出），再审 diff、
随即 `--update-goldens`。不是「直接改 golden」，而是 D-026 §2 明文选定的
**「差异清单后重基线」**。反对把 golden 继续悬空在未裁定状态。

## E1 — 命令与原始输出

当前 HEAD `da2a598ed`，种子编译器现编（`cc -std=c99 -I bootstrap/ct-ast *.c`）：

```console
$ bash selfhost/check-codegen-quality.sh <ct-ast>
PASS G1-T1 (0 warnings on 15 corpora)          # -std=c11 -Wall -Wextra -Wpedantic 零告警
PASS G1-T2 (every count <= baseline)           # 扩展警告集只降不升
PASS G2 greeter/T: 7 <= baseline 58            # 全局 T 符号 7，baseline 58
PASS G3 (two directories, byte-identical after path normalisation)
FAIL golden greeter: generated C differs from test/goldens/codegen/greeter.c
FAIL golden match_adt: generated C differs from test/goldens/codegen/match_adt.c
PASS golden functor
```

产物本身可用性：

```console
$ cc -std=c11 /tmp/ge/greeter.c -o app && ./app; echo rc=$?
Hello, I'm Tom, age 36
Hello Jerry, I'm Tom
rc=0
```

## E2 — 锚点

- **【不利于 A，但实际支持 A 的程序部分】** D-026 §2 明确把「直接改 golden」列为**被否**，
  选了「差异清单后重基线」，理由逐字为「防止『绿了但行为变了』被掩盖」，
  `docs/decisions/D-026.md:38`。→ 本席方案因此**不是**「直接改」，而是先出清单（即本文件）；
- **【不利于 A】** 无任何 decision/ADR 记载「内建层应当外置」：`grep -rn "内建层.*外置\|外置.*内建层\|内建层.*内联" docs/` **零命中**；
- **【不利于 A】** 差异由 27 个 S6-01 去前缀提交的**副作用**产生，非显式设计动作；
  `b7f2ff49a` / `c574a4bb3` / `962c4d648` 触及 `emit/EmitterCore.h.ct`；
- **【有利于 A】** D-026 §1.4 已定「语义依赖图只管内建层/实例，不做用户单元 DCE」，
  即内建层的**判活**已是明确设计；发射**位置**（内联 vs 外置）未被该决策覆盖，
  属实现细节而非产品语义；
- **【有利于 A】** COMMIT golden 停在 `b2a9b66f2`（2026-12-11），此后 27 个去前缀提交；
  TEST-30 §1.7 要求「发射器改动需人工看 diff」，该要求**已连续两个月未被执行**。

## E3 — 可证伪预测

若 A 正确（当前发射形态是合理实现细节、非缺陷），则：

1. 重生成后 `check-codegen-quality` 三项 golden 全 PASS；
2. 重生成只动 `test/goldens/codegen/` 下路径（`git status` 可验证）；
3. 对同一源码，新旧两份产物**运行输出逐字节相同**（本席已对一个样例验过：
   两行 Hello 输出正确；完整验证需对新 golden 重跑 15 语料）；
4. 若发射形态实为缺陷，则某些语料在**行为**上（非文本上）会不同——此即 A 的风险，
   也是 B 存在的理由。

预测 3 若被推翻（行为变了），A 即被证伪，应转 B。

## E4 — 代价量化

- A：一次 `--update-goldens` + 审 diff（本席已产出 1187 行差异清单），约 1 次提交；
  之后每次 emit 变更由 golden 硬拦。
- 维持现状：每新增一次 emit 变更，陈旧度继续累积；且**软失败不阻断**，
  该守护对回退的实际拦截力为 **0**（本席实测：`--soft` 下退出码恒 0）。
- B：需一次 REV/REQ 裁定 + 一次 decision 落档，且裁定期内守护仍为 0，只多出一个记录。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强的论点是：「重生成会把一个未经审定的副作用**钉成基线**，此后任何回退到
旧形态的改动都会被误判为回归。」

回应：该论点的前提是「内联是正确形态」——但**内联从未被任何决策记录选定**，
它同样是某个历史时点的实现状态。把旧状态钉住并不比把新状态钉住更「正确」；
真正的差别是：**旧状态从未被审过（漏审两个月），新状态至少在本次被审了 1187 行 diff**。
若反对席能指出某条 decision 明确要求内联，A 应立即让位；本席检索结果为零命中。

- 席位：REQ（本会话席位；单会话偏离，见 `question.md` §席位与边界）
