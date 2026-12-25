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
| 窗口 | **LANG-73 收口（03-06）之后独立开批**；或仅在段 0（02-09～13） |
| 锚点 | `93144c3b9` |
| 来源 | battle `trait-naming-oo` 裁定一/二 |

## 现象

USER 2026-12-17：

> `ScopeCoreOps` 这种命名有问题。`XxxOps` 根本不是 OO 的方式。作为一个 trait，
> 它要描述的是一种**特征**，而不是宽泛地说它是一系列操作的打包。

实测：

```console
$ # selfhost/ct-ast
trait 总数 182, 带 Ops 后缀 160 (88%), 不带 22

$ # lib/ —— 用户可见面
pub trait CharStr
pub trait Drop
pub trait Handback        <-- 零个 Ops
```

**两套风格并存**：库层对外是 OO 的能力命名，编译器内部 88% 是操作打包。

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
   当前 `trait-name: OK`；159 个 `Ops` trait 的改名与 ARCH 最终名单仍待做。

样例（已验证不撞名）：`ScopeCoreOps` → `ScopeStore`；`TypeAliasOps` → `TypeAliasTable`；
`MethodSigOps` → `MethodSignature`。**仅示范，最终名单由 ARCH 出表。**

## 验收

- `grep -rc "^\s*\(pub \)\?trait .*Ops\s*{" selfhost/ct-ast/` 为 0（或达成 ARCH 批准的白名单）；
- `trait 名 ∩ 类型名 = ∅`（与 SH-219 共用门禁）；
- 种子重签后 `check-seed` 两轮逐字节；`p88_metrics` 按实测重 pin。

## 与 SH-219 的关系

同一个坑的两个方向：
- SH-219：名字**同时**是 trait 和类型 → `Foo.type.ct` + `Foo.trait.ct` 撞基名；
- 本条规则 3：改名时**不要**造出新的双栖。

**建议合并为一条门禁**：`trait 名 ∩ 类型名 = ∅`。
