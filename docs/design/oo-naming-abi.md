# Ct 源名与 C ABI 命名规则（D-087 A）

## 1 总则

两条规则不冲突：

```text
Ct 源类型：严格 Ct 命名，PascalCase，无 ct_ 前缀
生成 C：符合 C / C ABI，c_name 显式映射
```

- 源名是设计名；
- C 名是 ABI 名；
- emitter 负责把源名映射为 C 名；
- 不允许反过来让 C 拼写污染源名。

## 2 Ct 源名

- `^[A-Z][A-Za-z0-9]*$`；
- 禁止 `^ct_`；
- 禁止 snake_case；
- 禁止 `Ns` 作为行为对象名；facade 应删除或并入 host。

## 2.1 c_name 语法

在类型声明前加一行：

```ct
#c-name ct_lcleanup
pub struct LCleanup { ... }
```

- parser 预扫描取走 `#c-name`；
- 源 AST/类型名保持 PascalCase；
- emitter 用该 C 名；
- 没有指令时按 emitter 默认规则；
- 同类指令只允许一行，重复即红。

## 3 C 名

每个源类型有且只有一个 `c_name`：

| 源名 | c_name | 说明 |
| --- | --- | --- |
| `CheckOpts` | `ct_CheckOpts` | 保持现有 ABI |
| `OwnHost` | `ct_OwnHost` | 保持现有 ABI；`ct_OwnDecl` 合并后不保留 |
| `LCleanup` | `ct_lcleanup` | 历史 C 名，显式保留 |
| `LExpr` | `ct_lexpr` | 历史 C 名，显式保留 |
| `TModule` | `TModule` | 已是 C 名 |

规则：

- 源码 `#c-name` 是权威；`type-spec.tsv` 的 `c_name` 是登记副本；
- 源文件不写 `ct_`；
- `.abi.h` 只引用 `c_name`；
- 改源名不改 `c_name` 时，C ABI 不变；
- 如必须改 `c_name`，单独走 ABI 变更，不与源名重构混批。

## 4 迁移

1. type-spec 的 `target` 是源名；
2. type-spec 的 `c_name` 是 ABI 名；
3. 先改源名，再跑 emitter 对照；
4. C 生成物 diff 必须可解释：
   - 只允许 C 名不变、声明/定义位置变化；
   - 不允许 ABI 符号意外变化；
5. 例外：`.m.ct`/FFI 保持 C 名，源类型显式标 `c_name`。

## 5 验收

```sh
grep -RIn '^pub struct ct_' selfhost/ct-ast lib/core   # 0
grep -RIn '^pub struct [a-z]' selfhost/ct-ast lib/core # 0
```

- `type-spec.tsv` 每行有 `c_name`；
- 生成 C 的 ABI 符号对比 baseline；
- 源名和 C 名不再互相污染。
