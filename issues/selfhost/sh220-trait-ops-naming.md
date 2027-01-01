---
id: SH-220
title: "160 个 trait 用 XxxOps 命名，不表达特征（与 lib/ 的 OO 风格不一致）"
status: open
area: selfhost
severity: P3
opened: 2026-12-17
confirmed-by: battle trait-naming-oo（USER 2026-12-17 提出）
---

# SH-220 · trait 命名 `XxxOps` 不表达特征

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / 全部单元 |
| 严重度 | **P3**（风格债：不影响功能，但 trait 名进产物符号） |
| 状态 | **open** |
| 窗口 | **触发式（2026-12-25 改写）**：本审计窗（12-23～01-16）只交付 13j Ops 冻结 + 卡/排期改写；D-37 设计窗（01-27～02-06）定名，D-37 折叠批同批改名；设计窗后无确定折叠窗时按 backstop 单独改 `FieldRowOps`（见下） |
| 锚点 | `93144c3b9` |
| 来源 | battle `trait-naming-oo` 裁定一/二 |

## 现象

USER 2026-12-17：

> `ScopeCoreOps` 这种命名有问题。`XxxOps` 根本不是 OO 的方式。作为一个 trait，
> 它要描述的是一种**特征**，而不是宽泛地说它是一系列操作的打包。

实测：

```console
$ # selfhost/ct-ast（2026-12-25 重测；2026-12-17 的 182/160/22 旧口径已过期）
trait 声明 181（180 pub + 1 私有 DriverOps），带 Ops 后缀 160（159 单实现 +
1 多实现 FieldRowOps），不带 21

$ # lib/ —— 用户可见面
pub trait CharStr
pub trait Drop
pub trait Handback        <-- 零个 Ops
```

**两套风格并存**：库层对外是 OO 的能力命名，编译器内部 88% 是操作打包。

**2026-12-25 口径**：这 160 个 `Ops` trait 里，**159 个是单实现**，属于 D-37 单实现
接缝 trait 折叠的删除对象；**唯一多实现 Ops 是 `FieldRowOps`**（`StructDef`/`StructTmpl`
2 个 impl），才是当前真正的改名对象。`FieldRowOps` 的改名义务归本卡（D-106:72），
角色名由 ARCH 在 D-37 设计窗定。

`ScopeCoreOps` 的全部成员：

```ct
pub trait ScopeCoreOps {
    int  grow(void);
    int  ensure_var_capacity(int need);
    int  ensure_scope_capacity(int need);
    int  ensure_closure_capacity(int need);
}
```

**答不出「Scope 是什么特征」**——只答得出「Scope 能被怎么操作」。

## 为什么不在 LANG-73 迁移批里改

**trait 名进入生成 C 的符号**：

```console
$ grep -c "MethodSigOps" bootstrap/ct-ast/Symbols.c
11
$ grep -n "MethodSigOps" bootstrap/ct-ast/Symbols.c | head -1
572: const struct symbols_MethodSigOps_vtbl ct_symbols_MethodSig_symbols_MethodSigOps_vtable;
```

160 个 trait 改名 = **种子全量重签**。而 LANG-73 每段收口本来就要 `check-all + seed` 绿，
同时改会导致**收口红时无法区分迁移问题与改名问题**。

## 命名规则（裁定三）

> trait 名描述「实现者承担什么角色」，不描述「这组操作叫什么」。

1. **禁用无信息后缀**：`Ops` / `Core` / `Aux` / `Mgr`；
2. **用角色名词**，与 `lib/` 的 `Drop` / `Handback` 同风格；
3. **避开既有类型名**——`trait 名 ∩ 类型名 = ∅`，可机械检查（与 SH-219 同一条门禁）。
   **例外（D-105，2026-12-25）**：`EmitInvariant` / `ExprBinding` / `ExprTraitInst` /
   `ExprTry` 4 对单实现、内联 `.type.ct`、无 `.trait.ct` 的名字按 SH-219 的限时命名
   例外放行；门禁白名单恰为这 4 对并校验单实现/内联/无 `.trait.ct`，陈旧白名单判红。
   这 4 个名字都不带 `Ops`，不属于本卡改名对象。门禁已落（2026-12-25）：
   `tools/gates/trait_name_check.py`（`tools/check.sh trait-names` / check-all 13j），
   并已补 **Ops 逐名冻结**（`tools/gates/ops-trait-baseline.tsv`，160 名，只减不增）；
   当前 `trait-name: OK`。159 个单实现 Ops 随 D-37 折叠删除；`FieldRowOps` 的改名与
   ARCH 最终名单仍待做。

样例（已验证不撞名）：`ScopeCoreOps` → `ScopeStore`；`TypeAliasOps` → `TypeAliasTable`；
`MethodSigOps` → `MethodSignature`。**仅示范，最终名单由 ARCH 出表。**

## 验收（两阶段；2026-12-25 battle `sh220-ops-naming` 判 B / D-107）

- **过渡期（本审计窗 12-23～01-16）**：13j 绿；`Ops` 后缀 trait 名集合等于冻结的
  160 名基线（`tools/gates/ops-trait-baseline.tsv`），无新增、无陈旧项（折叠批未到
  时基线行必须保留）；`trait 名 ∩ 类型名 = ∅` 绿且 D-105 4 对白名单不变。
- **折叠后（终态）**：`grep` 的 `Ops` 后缀 trait 声明为 0；`ops-trait-baseline.tsv`
  清空（仅注释行）；`FieldRowOps` 已按 ARCH 角色名改名；D-105 白名单随 4 对被折叠
  同批清理；seed 重签两轮逐字节；`p88_metrics` 按实测重 pin；13j 绿。
- 卡保持 open，直到改名/折叠实际完成；旧「现在改 160 个」与段 0 窗口不再作为验收。

## 窗口、触发与 owner（2026-12-25）

- 窗口：**触发式**。本审计窗只交付 13j Ops 冻结 + 卡/排期改写；D-37 设计窗
  （01-27～02-06）由 ARCH 定角色名；D-37 折叠批（D-41 晋升先行）与改名同一次 seed
  重签。若设计窗结束仍无排在设计窗之后的确定折叠实施窗，或折叠越过 LANG-73 收口
  仍未落地，则下一可用审计/源码窗按 backstop 单独改 `FieldRowOps`（源 7 处/3 文件
  量级，一次重签）。
- 触发 1：D-37 设计窗产出 `FieldRowOps`/任一存活 `Ops` trait 角色名；
- 触发 2：任一 `*Ops` trait 折叠前因第二实现晋升（D-39）→ 它逃出折叠，进入改名集；
- 触发 3：D-41 的 `DiagnosticSink`/`PkgFetcher` 晋升（非 Ops，不属本卡改名对象，
  但会改变折叠时存活集合/排期，需复核）；
- 触发 4：D-37 折叠实施删除任一 `Ops` 声明或 D-105 四对之一 → 同批更新 Ops 基线/
  D-105 白名单，否则 13j 陈旧项变红。
- owner：定名 ARCH；门禁/卡面 DEV；折叠执行 SH-209；排期对齐 ARCH/REQ；
  `FieldRowOps` 改名的义务 owner 为 SH-220（D-106:72）。

## D-105 白名单注记

D-105 的 4 个名字都不是 `Ops` 后缀，不属于本卡改名对象；但未来为存活 trait 定角色名时
不得占用这 4 个名字。D-37 折叠若删除 4 对中的任一 trait，D-105 例外与 13j 白名单必须
同批清理，否则 `trait_name_check.py` 因陈旧白名单变红。

## 与 SH-219 的关系

同一个坑的两个方向：
- SH-219：名字**同时**是 trait 和类型 → `Foo.type.ct` + `Foo.trait.ct` 撞基名；
- 本条规则 3：改名时**不要**造出新的双栖。

**建议合并为一条门禁**：`trait 名 ∩ 类型名 = ∅`。

## 2027-01-02 SH-220 派发 · 待裁决阻塞（未自裁）

待裁决: 队列行 SH-220（D-136 补录：`160 个 trait XxxOps 命名批改（战役：按域分片随批，首批 W7）`，domain=multi）与已收口决策 D-107（2026-12-25 accepted）直接冲突——请 REQ/USER/ARCH 裁定：按 D-107 等 D-37 设计窗定名 + 折叠批同批改名，还是撤销/改写 D-107 改按域分片立即改 160 个。推荐**按 D-107**（本轮不实施、`done` 保持 0）。

- **冲突点**：D-107 规定本审计窗（12-23～01-16）SH-220 只交付 13j Ops 冻结 + 卡/排期改写，
  改名触发 D-37 设计窗（01-27～02-06，ARCH 定角色名）；而 D-136 队列行把 SH-220 写成当前窗
  「160 个 trait 命名批改、按域分片随批」，恰命中 D-107 失效条件 6（「排期再次把 SH-220 写成
  当前审计窗无条件改 160 个名字」→ 须重开裁定，DEV 不得自行引用 D-107 继续或改判）。
- **裁定阶梯**：立即改 160 个 trait 名触及生成 C 符号/ABI 与 seed 重签，并改动排期语义，
  属预授权包络外（ABI/排期），按 dev-prompt 纪律 §7c 登记待裁决后让位，不空烧、不自裁。
- **角色名未出**：D-107「未落（后续）」明确 ARCH 在 D-37 设计窗才出角色名；现无任何
  `FieldRowOps`/存活 `*Ops` 的 ARCH 角色名表，DEV 不得自造（命名规则 3：禁 `Ops`/`Core`/
  `Aux`/`Mgr`，不撞类型名，不占 D-105 四名）。
- **改名对象口径**：当时实测 160 个 Ops 中 159 个单实现属 D-37 折叠删除对象，唯一多实现
  `FieldRowOps` 才是当前改名对象（D-106:72）；先改 159 个会随折叠再经历一次 seed 重签。
- **「首批 W7」无对象**：`lib/core` 现 0 个 Ops trait（仅 `CharStr`/`MutableCharStr`/`Drop`/
  `Handback`）；160 个 Ops 声明分布在 30 个文件、跨 W1–W6，非 W7。
- **过渡期门禁现状**：`tools/check.sh trait-names` 绿（`Ops traits = 160, baseline = 160`）。
- 本轮无源码/队列/基线变更；`docs/planning/dev-queue.tsv` 本行 `done` 保持 `0`。

## 2027-01-02 待裁决收口（USER 裁定，计划线执行）

- **USER 裁定**：全仓库唯一一份实现的 trait 应删除、改为 methods 直接定义
  （"这个是显而易见的"）；该塌缩工作此前有决策与卡面（D-107 触发式 +
  SH-209 DG-09 子项）但**队列无行**，按裁定纳入排期。
- **落库**：①队列新增 SH-209 行（架构卫生四子项随批，插主线 MAWK-FIX 后）；
  ②本卡队列行改写为触发式（deps=SH-209，159 个单实现 Ops 随塌缩删除不单独
  改名，FieldRowOps 及存活 Ops 随折叠批改名 + seed 一次重签）。
- **D-107 维持**：原待裁决两选项中按 A 收口——159/160 单实现 Ops 为折叠删除
  对象、立即改名双重 seed 重签成本无收益；角色名表（禁 Ops/Core/Aux/Mgr）
  由 ARCH/规划线随 SH-209 收口交付，命名义务 owner 不变（D-106:72）。
