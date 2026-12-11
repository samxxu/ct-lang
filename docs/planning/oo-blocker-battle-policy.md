# 执行层阻塞 → battle 路由（2026-12-12）

## 1 原则

- 决策层已定，不再重开；
- 执行层出现**真实分歧/证据不足**，才进 battle；
- 普通编译错误、调用点漏改、测试失败由 DEV 修，不进 battle；
- battle 不是拖延工具，必须有明确争点和截止。

## 2 触发条件

满足任一条才立 battle：

1. 两个以上可行设计，DDR 不能裁决；
2. 现有证据互相矛盾；
3. 跨角色对验收口径不一致；
4. 改 ABI/命名/容量会破坏既有契约。

不满足：直接按现有 D-087 / type-spec / DDR 执行。

## 3 路由

| 阻塞 | battle id | 争点 | 裁判 |
| --- | --- | --- | --- |
| E1 `#c-name` 机制 | `oo-cname-1` | 指令语义、raw 映射、ABI 对照 | EDITOR |
| E3 DDR/view/naming checker 语义 | `oo-checker-1` | 判据与负例边界 | EDITOR |
| E4 容量拆分 vs pin | `oo-capacity-1` | companion 边界/是否抬 pin | EDITOR |
| E5 owner/c_name 数据缺口 | `oo-ddr-data-1` | 缺失值如何补齐 | EDITOR |
| E2 517 DDR 覆盖 | 不立 battle | 工程执行 | ARCH/DEV |
| E6 TModule 未 green | 不立 battle | 工程执行 | DEV |
| E7 试点脚本接 CI | 不立 battle | 工程执行 | DEV |

## 4 battle 材料

- `question.md` front matter + J 判据；
- `claim.md` / `counter.md` E1–E5；
- `verify.json` 环境/证据/anchors/checks；
- `verdict.md`（EDITOR）；
- `check-battle.py <id>` 必须 PASS。

## 5 裁决效力

- A+ 级裁决写回 D-087 / type-spec / schedule；
- 未写回的裁决不生效；
- battle 期间暂停该争点相关源码改动；
- 裁判不得由主张/反对席兼任。

## 6 当前状态

- E1/E3/E4/E5 待触发；
- E2/E6/E7 不立 battle；
- 已有 battle `oo-refactor-1` PASS，可作为模板。
