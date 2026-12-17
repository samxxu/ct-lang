# battle/trait-naming-oo 反对席（REQ）— Q1 成立但 Q2 应缓，且改名不是零成本

## 立场摘要

**Q1 我同意**：`XxxOps` 确实不表达特征，与 `lib/` 的风格不一致。

**Q2 我反对「搭迁移的车」这个具体主张**，理由是主张席的代价估算错了——
他说「改名零额外成本」，但**实测：trait 名进入生成 C 的符号名，改名会改变种子**。

## E1 — 命令与原始输出

**trait 名在生成 C 里，不只是源码标识符：**

```console
$ grep -n "MethodSigOps" bootstrap/ct-ast/Symbols.c
572: const struct symbols_MethodSigOps_vtbl
       ct_symbols_MethodSig_symbols_MethodSigOps_vtable;
666: static ... struct symbols_MethodSig symbols_g_msig_template =
       { .__symbols_methodsigops_vptr =
         &ct_symbols_MethodSig_symbols_MethodSigOps_vtable };

$ grep -c "MethodSigOps" bootstrap/ct-ast/Symbols.c
11          <-- 一个 trait 名在单个生成文件里出现 11 次
```

改名会把 `ct_symbols_MethodSig_symbols_MethodSigOps_vtable` 变成新名字，
**整个 `bootstrap/ct-ast/` 种子要重签**，`check-seed` 两轮逐字节重跑，
`p88_metrics` 的发射行数基线可能变。

**160 个 trait 全改 = 种子几乎全量重签。**

## E2 — 锚点

- **【核心】** `selfhost/ct-ast/symbols/Symbols.h.ct:391` 的 `trait MethodSigOps`
  在 `bootstrap/ct-ast/Symbols.c:572` 与 `:666` 变成 vtable 符号——
  改名必然改产物。
- **【反对主张席的 E4】** 主张席说「迁移本来就要 `git mv` 每个文件，改名零额外成本」——
  这在**源码层**成立，但在**产物层**不成立：种子重签是独立工作量，且 D-36 收口
  「seed 两轮逐字节」本身是收口五连之一；
- **【支持 Q1 但削弱其紧迫性】** `lib/core/String.h.ct:26` 的 `CharStr` 等是用户可见面，**编译器内部命名用户看不到**——两套风格并存的实际伤害有限；
- **【不利于己方，承认】** 主张席的 J-2 证据成立：`ScopeCoreOps` 里确实全是操作，
  「这个 trait 描述的是什么特征」答不出来。这一点我无法反驳。

## E3 — 可证伪预测

若我正确：

1. 按「搭车」方案改名后，`check-seed` 会红，需要重签种子；
2. 重签后 `p88_metrics` 的 `emitted_after` 会变化（符号名长度不同），需再次重 pin；
3. 也就是说「搭车」实际是**迁移批 + 种子重签批**两件事挤在一起，且互相干扰验收。

预测 3 是关键的：LANG-73 段 1～3 每段收口都要 `check-all + seed` 绿，
若同时在改 trait 名，**收口时无法区分「迁移引入的问题」和「改名引入的问题」**。

## E4 — 代价量化

| 方案 | 源码改动 | **种子重签** | 验收干扰 |
| --- | --- | --- | --- |
| 搭 LANG-73 车 | 160 trait + impl | ✅ 全量 | **高**——两件事挤一个批 |
| 单独开批（迁移后） | 160 trait + impl | ✅ 全量 | 低——独立验收 |
| 不改 | 0 | 无 | 无 |

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：「`lib/` 和 `selfhost/` 是两套心智模型，`MethodSigOps` 里的
`has_params()` 说明作者自己也想表达特征。」

**我接受这两点观察。** 但「该改」和「现在按他说的方式改」是两件事：

- 我同意这是**技术债**，应登记；
- 我反对**把它塞进 LANG-73 迁移批**——迁移本身已经是「128 个文件改名 + 分类落位 + 拆分 +
  三段收口」的大动作，再叠 160 个 trait 改名 + 全量种子重签，任何一步红了都难定位。

**我的建议**：
1. **Q1 立 issue 登记为技术债**（`P3`，不是 P2——不影响功能，只是风格）；
2. **Q2 排序在 LANG-73 收口（03-06）之后**，作为独立批；
3. 若 ARCH 认为必须在 LANG-73 内解决，则**只有在段 0**（loader 双扩展名、还没开始改名）
   一起做才安全——段 0 本来就是动 loader 的批，种子的变动可以一并接受。

## 关于「怎么命名」

主张席给的三个样例我**不完全同意**：

| 现名 | 主张席建议 | 我的看法 |
| --- | --- | --- |
| `ScopeCoreOps` | `ScopeStore` | ⚠️ `Store` 暗示持久化，实际是容量管理 |
| `TypeAliasOps` | `TypeAliasTable` | ⚠️ 但 `AliasTable` 已经是**类型名**（`impl TraitOps for AliasTable`），会与既有类型撞名 |
| `MethodSigOps` | `MethodSignature` | ⚠️ `MethodSig` 已经是类型名 |

**主张席的三个建议里有两个会撞既有类型名**——这恰恰是 SH-219（trait 名与类型名双栖）
的同一个坑，只是方向反过来。**命名规则必须同时避开两类撞名。**

- 席位：REQ（本会话席位；单会话偏离见 `question.md`）
