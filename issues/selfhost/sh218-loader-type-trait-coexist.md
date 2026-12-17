---
id: SH-218
title: "loader 拒绝 .type.ct 与 .trait.ct 并存：LANG-73 的 15 个拆分件全部受阻"
status: open
area: selfhost
severity: P2
opened: 2026-12-17
confirmed-by: DEV（真拆 PkgStore.h.ct 时实测）
---

# SH-218 · `.type.ct` + `.trait.ct` 并存被判歧义

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / `build/ModuleBoundary.h.ct` |
| 严重度 | **P2**（功能阻塞：LANG-73 段 0 必须解决，否则 15 个拆分件一个都拆不了） |
| 状态 | **open** |
| 窗口 | **LANG-73 段 0（02-09～13）** —— D-36 已列为硬前置，本条是它的具体判据 |
| 锚点 | `0adbc7dcd` |
| 来源 | LANG-73 迁移方案 §2.7（真拆 `pkg/PkgStore.h.ct` 实测） |

## 现象

按 battle `lang73-multi-impl-meaning` 裁定二，把 `pkg/PkgStore.h.ct` 的两个 trait
声明拆到 `PkgStore.trait.ct`：

```console
$ ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o out
selfhost/ct-ast/pkg/Pkg.h.ct:34:1: error: import 'pkg/PkgStore' is ambiguous:
  both selfhost/ct-ast/pkg/PkgStore.h.ct and selfhost/ct-ast/pkg/PkgStore.trait.ct exist
```

把 `.h.ct` 改名 `.type.ct` 后再试，**同样报错**：

```console
error: import 'pkg/PkgStore' is ambiguous:
  both selfhost/ct-ast/pkg/PkgStore.type.ct and selfhost/ct-ast/pkg/PkgStore.trait.ct exist
```

## 根因

`selfhost/ct-ast/build/ModuleBoundary.h.ct:332-350`：逐个尝试四个后缀，
每命中一个 `nh++`，然后：

```c
if (nh > 1) {
    ...
    "import '%s' is ambiguous: both %s and %s exist"
}
```

**`nh > 1` 即判歧义——任何两个后缀并存都不允许。**

## 为什么这是缺陷而非设计

D-36 ① 规定的导入搜索顺序是：

> `.trait.ct` → `.type.ct` → `.h.ct` → `.m.ct`

**「搜索顺序」这个说法本身就意味着「按序取第一个命中」**。
若语义是「多命中即歧义」，就不需要规定顺序——顺序只对「取哪个」有意义。

而 LANG-73 的整个迁移目标就是「一个逻辑单元拆成 `.type.ct` + `.trait.ct`」。
两者并存是**目标形态**，当前实现把它判为错误。

## 影响

- **15 个拆分件全部无法实施**（`tools/gates/lang73_census.py --by-target` 的
  `split-trait` 类别）；
- 108 个纯改名 + 5 个无移单元**不受影响**（它们只涉及单后缀）；
- 因此 LANG-73 可以「先改名、后拆分」，但拆分一律卡在段 0。

## 建议的修法（未实施）

`nh > 1` 的判定按**并存组合**分类，而不是一律报错：

| 并存组合 | 应判 | 理由 |
| --- | --- | --- |
| `.type.ct` + `.trait.ct` | **合法** | 一个逻辑单元的类型层与契约层，正是 LANG-73 的目标形态 |
| `.h.ct` + `.type.ct` 或 `.h.ct` + `.trait.ct` | **合法**（取新后缀） | 兼容期双认；但若同一逻辑单元的旧名与新名同存，可能是迁移半途，宜警告 |
| `.type.ct` + `.h.ct` 且新文件为空/单薄 | 歧义 | 迁移未完成 |
| `.m.ct` + 任意其它后缀 | **歧义** | `.m.ct` 是纯映射层，不可拆分 |
| 其它任意两个 | 歧义 | 保持现行为 |

**风险**：放宽后若两个文件都有实质内容，会静默只取一个。
建议在合法并存时**两者都加载**（而非取第一个）——但这需要改加载器结构，不是一处判定的改动。
**最小可行第一步**：先只允许 `.type.ct` + `.trait.ct` 并存且**两者都加载**，
其余组合保持现行为。

## 验收

- `.type.ct` + `.trait.ct` 并存的单元能正常编译，两个文件的内容都生效；
- 现有 128 个单元行为不变（`check-seed` 两轮逐字节、`check-all` 全绿）；
- 负例：`.m.ct` + `.type.ct` 仍报歧义；
- 负例：同一逻辑单元的 `.h.ct` 与 `.type.ct` 同时存在时给出明确诊断（不是笼统 ambiguous）。

## 与 D-36 的关系

D-36 段 0 写的是「loader 双扩展名」，**没有说明并存时「报错」还是「都加载」**。
本条把它具体化为可验收的判据。若 ARCH/REQ 认为应保持「报错」，
那 LANG-73 的拆分步就无法实施，需要重新定义迁移目标形态——**两种走向都必须先裁定**。
