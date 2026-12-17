# battle/trait-naming-oo 主张席（DEV）— Q1 成立，Q2 应搭迁移的车

## 立场摘要

- **Q1（是否违背 OO）：成立。** 项目的**对外**风格已经是 OO（`lib/` 的 `CharStr` / `Drop` /
  `Handback`），`selfhost/` 的 88% `*Ops` 背离了这个风格。
- **Q2（是否现在改）：值得，但**不单独开批**——搭 LANG-73 迁移的车**，因为迁移本就要重命名每个文件，
  在同一批里改名零额外成本。

## E1 — 命令与原始输出

**J-1：两套命名习惯并存，`lib/` 是 OO 的。**

```console
$ grep -rhoE "pub trait [A-Za-z_]+" lib/ | sort -u
pub trait CharStr
pub trait Drop
pub trait Handback      <-- 零个 Ops

$ # selfhost/ct-ast
trait 总数 182, 带 Ops 160 (88%), 不带 22
```

`lib/` 是**用户可见面**——用户写代码时看到的 trait 命名风格。项目对外的 OO 形象由它定义。

**J-2：`Ops` 里确实只是操作打包。**

```ct
pub trait ScopeCoreOps {          /* 全部是操作 */
    int  grow(void);
    int  ensure_var_capacity(int need);
    int  ensure_scope_capacity(int need);
    int  ensure_closure_capacity(int need);
}
pub trait TypeAliasOps {          /* 全部是操作 */
    int find_type_alias(const char *name);
    int begin_type_alias(...);
    int finish_type_alias(const char *target);
    void abort_type_alias(void);
}
pub trait MethodSigOps {          /* 有 has_params() 一个特征，混在三类操作里 */
    int  ann_at(int k);
    int  has_params(void);
    void set_param(int k, const char *type, int ann);
}
```

**这三个 trait 都无法回答「`Scope` 是什么特征」**——它们回答的是「`Scope` 能被怎么操作」。

## E2 — 锚点

- **【支持 Q1】** 用户可见 trait 的能力型命名在 `lib/core/String.h.ct:26` 附近（`CharStr`）、
  `lib/core/Box.h.ct`（`Drop` / `Handback`），与 OO 一致；
- **【支持 Q1】** 语言规范 `docs/language-spec.md:380`（§4.1「trait → vtable 类型」）、
  `:613`（§4.8「接口多态」）——trait 在 Ct 的语义是**接口**，不是「操作组」；
- **【不利于 Q1，我承认】** 规范**没有**任何 trait 命名条款；CG-1（`ct-package-coding-general.md`）
  在本机**不存在**（`ls` 无输出）。所以「违背」的依据只有 `lib/` 的既有惯例与 OO 通识，
  **没有成文规范可引**；
- **【不利于 Q2】** 160 个 trait + 160 个 impl + 全部调用点，改名的 diff 会很大。

## E3 — 可证伪预测

若 Q1 成立且有价值：

1. 改名后 `grep -c "^pub trait .*Ops$" selfhost/ct-ast/` 应为 0；
2. **生成 C 应逐字节不变**（trait 名不进 ABI——Ct 的 trait 编译成 vtable 结构体，
   名字只影响符号名；若 `check-seed` 两轮逐字节变化，说明名字进了产物，需先查清）。

预测 2 是可检验的关键：**若改名会改变生成 C，那么它不是纯命名问题，成本要高得多。**

## E4 — 代价量化

| 方案 | 改动 | 风险 |
| --- | --- | --- |
| **搭 LANG-73 的车** | 迁移时每个文件本就改名（`.h.ct` → `.type.ct`），顺带把 trait 名改掉 | 低——同一批 diff 里完成 |
| 单独开批 | 160 个 trait 全仓改名 | 中——与 LANG-73 的 diff 冲突风险高 |
| 不改 | 0 | 低（但对外形象与 `lib/` 不一致） |

**搭车的额外成本接近零**：迁移本来就要 `git mv` 每个文件，trait 名出现在文件内，
改名与文件改名在同一 commit 里。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点应是：「Ct 不是 OOP 语言，trait 就是操作组；强加 OO 命名是教条。」

**我部分同意**，但这里不是教条问题，是**一致性问题**：

- 同一个项目里，`lib/` 对用户说「trait 是 `Drop` / `Handback`」（能力），
  `selfhost/` 内部说「trait 是 `ScopeCoreOps`」（操作包）——**两套心智模型**；
- `MethodSigOps` 里的 `has_params()` 说明**作者自己**也想表达特征，
  只是被「这个 trait 是操作组」的框架限制住了。

**我不主张全盘改名**。建议的规则是：

> **trait 名描述「实现者能做什么」，不描述「这组操作叫什么」。**
> 具体：去掉 `Ops`/`Core`/`Aux` 这类无信息后缀；用**能力名词**（`Drop` `Handback`
> `CharStr` 已是范例）；纯操作打包的 trait，改成它服务的**角色的名词**。

例：

| 现名 | 建议 | 理由 |
| --- | --- | --- |
| `ScopeCoreOps` | `ScopeStore` | 它是 Scope 的存储能力 |
| `TypeAliasOps` | `TypeAliasTable` | 它是别名表的能力 |
| `MethodSigOps` | `MethodSignature` | 它描述签名这一角色 |

**这三条建议我自己也不确定**——命名是设计判断，本席只提供规则与样例，最终交 ARCH。

- 席位：DEV（本会话席位；单会话偏离见 `question.md`）
