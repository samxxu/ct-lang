---
id: trait-naming-oo
head: 93144c3b9
round: 1
---

# battle/trait-naming-oo 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 两问分开裁

| 问 | 裁定 |
| --- | --- |
| **Q1** `XxxOps` 是否违背 OO | **成立** |
| **Q2** 现在是否值得改 | **应改，但不在 LANG-73 迁移批内**——排在收口之后，或仅在段 0 |

## 2 关键实验（本席亲跑）

**反对席的核心证据我复现并确认**：trait 名进入生成 C 的**符号名**。

```console
$ grep -n "MethodSigOps" bootstrap/ct-ast/Symbols.c
572: const struct symbols_MethodSigOps_vtbl
       ct_symbols_MethodSig_symbols_MethodSigOps_vtable;
666: {... .__symbols_methodsigops_vptr = &ct_symbols_MethodSig_symbols_MethodSigOps_vtable };

$ grep -c "MethodSigOps" bootstrap/ct-ast/Symbols.c
11
```

**一个 trait 名在单个生成文件里出现 11 次。** 160 个 trait 全改 = 种子全量重签。

**主张席「搭车零成本」的判断不成立**——源码层零成本，产物层不是。

**反对席对命名建议的批评部分成立、部分不成立**：

```console
$ grep -rn "struct AliasTable" selfhost/ct-ast/ | head -1
selfhost/ct-ast/tir/TBuilder.h.ct:1020          <-- 确实存在
$ grep -rnE "(struct|enum|trait) (TypeAliasTable|MethodSignature|ScopeStore)" selfhost/ct-ast/
（空）                                            <-- 这三个不撞名
```

反对席说「`TypeAliasTable` 会与 `AliasTable` 撞名」——**`AliasTable` ≠ `TypeAliasTable`，不撞**。
但他指出的**风险方向是对的**：命名必须同时避开既有类型名。

## 3 对照逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 项目既有 OO 惯例 | `lib/` 是 `CharStr` / `Drop` / `Handback`——**OOP 风格，零个 Ops** |
| J-2 | `Ops` 里是否只是操作 | **是**。`ScopeCoreOps` 全是 `grow`/`ensure_*_capacity`；`MethodSigOps` 里只有一个 `has_params()` 算特征 |
| J-3 | 有无成文命名要求 | **无**。语言规范三个 trait 章节（§4.1/§4.8/§4.39）均无命名条款；`ct-package-coding-general.md` 在本机不存在 |
| J-4 | 改名时间窗口 | LANG-73 段 1～3 **不适合**（种子重签与迁移收口互相干扰）；段 0 或收口后可 |
| J-5 | 如何命名 | 见裁定三 |

## 4 裁定

### 裁定一：Q1 成立，登记为技术债

`XxxOps` 不表达实现者「是什么/能做什么」，只是「一组操作的打包」。
与 `lib/` 对外的一致 OO 风格（`Drop` / `Handback` / `CharStr`）冲突。

**登记为 `P3`**——不影响功能、不进产物语义（只进符号名），是风格债。

### 裁定二：不改在 LANG-73 迁移批内

理由（采纳反对席 E3）：

- 迁移每段收口都要 `check-all + seed` 绿；同时改 160 个 trait 名会**全量重签种子**，
  收口红了无法区分「迁移引入」还是「改名引入」；
- 排序：**LANG-73 收口（03-06）之后独立开批**；
- **唯一例外**：若 ARCH 认为必须内建，只能在**段 0**（02-09～13）做——
  段 0 本来就动 loader、种子变动可一并接受。

### 裁定三：命名规则（供改批执行）

> **trait 名描述「实现者承担什么角色」，不描述「这组操作叫什么」。**
>
> 1. **禁用无信息后缀**：`Ops` / `Core` / `Aux` / `Mgr`；
> 2. **用角色名词**，与 `lib/` 的 `Drop` / `Handback` 同风格；
> 3. **必须避开既有类型名**（SH-219 的同一个坑，方向相反）——改名后
>    `trait 名 ∩ 类型名 = ∅` 是硬判据，可机械检查。

**样例（本席已验证不撞名）**：

| 现名 | 建议 | 撞名检查 |
| --- | --- | --- |
| `ScopeCoreOps` | `ScopeStore` | ✅ 无既有类型同名 |
| `TypeAliasOps` | `TypeAliasTable` | ✅ 无（`AliasTable` 是另一个名字，不冲突） |
| `MethodSigOps` | `MethodSignature` | ✅ 无 |

**注意**：这三条只是示范，**不是最终名单**。160 个 trait 的逐个命名是设计判断，
应由 ARCH 出表、DEV 执行。

## 5 未消解

- **没有成文规范支撑 Q1**：J-3 确认语言规范与 CG 均无 trait 命名条款。
  本裁定是**基于一致性的设计判断**，不是规范推导——若要升格为硬约束，需先改规范；
- **160 个 trait 的新名未逐一定**（本席只给规则与 3 个样例）；
- **未评估种子重签的实际耗时**（160 个 trait 全改后的 `check-seed` 两轮）；
- 反对席提出「若在段 0 做才安全」，本席采纳为唯一例外，但**未验证段 0 的实际窗口余量**。

## 6 与 SH-219 的关系

两条指向同一个坑：**trait 名与类型名的共存规则**。

- SH-219：名字**同时**是 trait 和类型 → `Foo.type.ct` + `Foo.trait.ct` 撞；
- 本裁定三第 3 条：改名时**不要**造成新的双栖。

**建议合并处理**：两者共用一条门禁——`trait 名 ∩ 类型名 = ∅`。

- 裁决：EDITOR（本会话席位）
