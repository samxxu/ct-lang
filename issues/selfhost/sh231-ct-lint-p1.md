---
id: SH-231
title: "`ct lint` ——CT 风格检查工具 P1（AST 底座，面向任意 CT 项目的确定性诊断）"
status: open
area: toolchain
severity: P1
opened: 2027-01-02
confirmed-by: USER（2027-01-02 评估后裁定："立项，插 OO-S4 前"）
source: "用户提案《CT 风格检查工具提案-ct-lint》（2027-01-02，附件归档）"
---

# SH-231 · `ct lint` P1

## 定位（提案核心决策，评估确认采纳）

1. **AST 底座**：不做独立文本扫描——复用 ct-ast 解析器在 AST 上跑规则（文本口径
   已知 206 个误报案例：90 个 `*_free(` 误计、16 个 `vsnprintf(` 误计、68 处注释/
   字符串命中）；
2. **一次定义两端消费**：规则与 SH-194/195、SH-230、B6 信号同源——门禁是同引擎
   的钉死模式，lint 是诊断模式（"这里、这条、这么改"）；
3. **第一消费者是 AI**：双格式输出（人读 `文件:行:列 规则ID 严重级 描述 → 建议` +
   机器 JSON `{rule_id,file,line,col,severity,message,fix_hint}`），闭环 =
   AI 生成 → lint 打回 → 按 fix_hint 修；
4. **零误报准入铁律**：每规则 selfhost 全仓实跑 + 机器交叉核对（与既有计数对账）
   + 每规则人工抽查 20 处（规划线与 REV 分摊，评估调整：50→20）。

## 规划线评估补充的五项约束（已并入分期）

| # | 约束 | 落点 |
| --- | --- | --- |
| 1 | 规则注册表必须**数据文件化**（TSV，Python 门禁与 ct lint 双端各自读）——"同源"落成数据而非口号 | P1 第一步（SCHEMA 片）冻结 schema |
| 2 | 新 `lint` 模块 → **workspace-map.tsv 扩展**（`W6 pkg cli lint`） | SCHEMA 片 |
| 3 | 狗粮化度量**不随 P1 切换**到 lint 产出——census 流程正被批清高频使用；P1 仅交叉核对，切换放 P2 评估 | 全程 |
| 4 | P1 体量按 **D-119 分片**（七片，队列已录） | 全程 |
| 5 | 度量/格式化器非目标（gofmt 归 LANG-69；`.type.ct`/`.trait.ct` 另案仅预留） | 非目标 |

## P1 首批九规则（AST 可获得、零误报准入）

libc 直调（strcmp/strlen/snprintf）· 手工内存（malloc/free）· 判别链（≥3 分支
tag/kind else-if，SH-230 口径）· 容器形态（并行数组/realloc 扩容）· 函数形态
（首参本包类型指针的自由函数，REF-3c 口径）· 命名（ct_ 前缀/xxx_new 族，B6 口径）·
回调风格（void *env）· 合成 cast（SH-230 口径）。

## 豁免与压制

- `.m.ct` 全豁免（SH-194 口径）；`.h.ct`/`.ct` 全规则；`.type.ct`/`.trait.ct` 预留；
- 压制注释沿用仓内标签传统：`/* ct-style: allow CT-STYLE-NNN -- <理由必填≥8字符> */`，
  压制数量只降不升、进审计台账。

## 分期

- **P1**（本卡）：骨架 + 九规则 + 双格式 + 压制 + `--report`/`--ratchet`
  （baseline 只降不升；老项目零痛苦接入）；
- **P2**（另批）：类型感知规则（char* 参数应 Str、逃逸面扩展、跨单元 receiver
  方法化）；度量切换评估；
- **P3**（另批）：`--fix` 自动修复（机械规则先行，修复前后 goldens 逐字节）。

## 验收（P1）

- [ ] 负例测试：每规则"弄坏必红"夹具（行列精确）+ 正例零命中；
- [ ] selfhost 全仓实跑：与 SH-194/SH-230 既有计数交叉核对，偏差可解释；
- [ ] 零误报抽查：每规则 20 处（规划线 + REV 分摊）；
- [ ] AI 闭环演示：已知 C 味代码"生成 → lint → 按 fix_hint 修 → 复跑零命中"；
- [ ] 零回归：check-all 全绿；P1 为只读工具（不改任何源码）；
- [ ] 闭环接线（P1 收口后规划线操作）：dev-prompt.md 任务书收尾段加
      `ct lint --ratchet` 自查（新增行进 baseline）。

## 关联

SH-194/195（libc 棘轮）· SH-230（ADT/狗粮信号）· REF-3c · B6 ·
LANG-69（格式化器归属）· `.type.ct`/`.trait.ct` 提案（另案）·
[OO-S4](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md)（本战役为其质量前置：
OO 全程吃到 lint 反馈环）

## 门禁退役路线图（规划线交付，2027-01-02；USER 批"把退役路线图补进 SH-231"）

**原则**：门禁不"取消"而是**逐条退役成薄比对层**——三条件全满足才撤：
①信号已被 lint 规则覆盖；②baseline 比对接上 `ct lint --ratchet` profile；
③与旧门禁交叉核对连续两批次无偏差。**入口保留、引擎换芯**：
`tools/check.sh` 聚合入口（含 `ratchets`）签名不变、PI 收口必跑集一字不改。

### 覆盖矩阵与退役时点

| 门禁（tools/gates/） | 信号 | lint 覆盖 | 退役时点 |
| --- | --- | --- | --- |
| `libc_ratchet_check.py` | strcmp/snprintf/malloc/realloc 直调计数 | P1 RULES-1/2 + RATCHET | **P1 收口后首个试点** |
| `dogfood_adt_check.py`（adt-signals） | else-if 链/合成 cast/负载信号 | P1 RULES-2/3（负载 ADT 只升信号 P2） | P2 |
| `free_fn_check.py`（g1 内，ct-free baseline） | 首参本包类型指针自由函数 | P1 RULES-3 | P2 |
| `lang73_census.py` | 分类普查度量 | --report 产出（收口愿景） | **迁移**（产出换芯，非退役）P2 评估 |
| `charstr_ratchet_check.py` | charstr 专项 pin | P1 无覆盖 | P2+ 评估 |
| `trait_name_check.py`（trait-names） | Ops 冻结名单/白名单 | 命名规则部分覆盖；名单是治理决策 | **不退役**（折叠清零后再评估） |
| `fmt_lock_check.py`（fmt-lock） | fmt golden 行为锁形 | 非风格信号 | **不退役** |

**永不退役**（治理/审计门禁，与风格信号无关）：ws-scope、g6 台账、g7 secret、
g8 版本、g9 spec-pin、g2 acc_map、phase 系列、battle-selftest、source_audit。

### 退役流程（每条一份退役单）

交叉核对两批次无偏差 → 规划线出退役单（门禁名/覆盖证据/偏差记录）→
**USER 签** → check.sh 该入口内部换芯调 lint profile（签名不变）→ 本卡台账记档。

### 效率账（兑现点）

P1 并行期新增 lint 运行成本、门禁效率不变；**P2 起引擎合并兑现**：
单次 AST 解析取代 ~6 次重复文本扫描（g1 三扫 + ratchets 四扫中的风格信号部分），
门禁层只剩 TSV 比对。隐性效率（AI 闭环降返工/降 REV 打回）自 P1 上线起计。

## P1 片1 SH231-P1-SCHEMA 交付记录（2027-01-03）

- **规则注册表 schema v1 冻结**：`tools/gates/ct_lint_rules.tsv`（8 列：`rule_id`
  `severity` `category` `signal` `title` `message` `fix_hint` `autofix`），P1 九条
  `CT-STYLE-001`…`CT-STYLE-009`；schema 说明见
  [ct-lint-p1-schema](../../docs/planning/ct-lint-p1-schema.md)。
- **双端读取**：Python 门禁 `tools/gates/ct_lint_rules_check.py`（10 类负例 selftest +
  实树校验，接入 `tools/check.sh g1`）；Ct 端 `selfhost/ct-ast/lint/Lint.h.ct`
  `ct lint --rules [--registry PATH]` 读同一 TSV（`rule_id<TAB>severity<TAB>autofix` 九行）。
- **模块骨架**：`selfhost/ct-ast/lint/` + `module.toml`（`module = "lint"`，exports `Lint`），
  `main.ct` 挂 `ct lint` 子命令；`tools/module_check.py` / `tools/layering_check.py`
  的 module 集合扩 `lint`；`selfhost/types.tsv` 记 `lint Lint host`。
- **workspace-map**：`W6 pkg cli lint`。
- **Seed**：两段自举（旧 seed 发射→阶段一→新 seed 发射）后 `bootstrap/ct-ast/` 重签：
  130 `.c` + 133 `.h` / 156,094 行；`check-seed.sh` round 1 / round 2 两轮逐字节一致；
  warning-free 子项仍为既有 match 守卫 `if ((cond))` 继承红（与 HEAD 同因，非本片引入）。
- **夹具与证据**：`test/ast/sh231_lint_schema.sh` 接 `selfhost/check-ast.sh` gate 8，
  12/12 通过；红证 `35e1e72b8`（baseline `c1e728bff`，`.temp/ct-seed` 跑出
  `4 passed, 8 failed`，`ct lint` 尚不存在）；绿证 12/12（`.temp/ct-finalseed`）。
- **门禁**：`g0/g1/g2/g4/g6/g8/g9`、`oo-gates`、`ratchets`、`ws-scope`（multi）、
  `check-docs`、`lang73_census --check-expected`、`check-seed` round1/2 全绿；
  `p88_metrics` 文档 `emitted_after` 重钉 141,676。
