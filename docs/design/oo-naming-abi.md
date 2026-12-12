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
- 语法：行首 `#c-name`、至少一个空格、合法 C 标识符、行尾；只作用于紧随其后的类型声明；
- 同类指令只允许一行，重复即红；
- 源 AST 的 `Name` 不变，只把 `c_name` 记入类型记录；
- parser 预扫描拥有该指令；emitter 只读 `c_name`，不反推源名；
- 缺失、非法、重复、与 TSV 副本不一致均红（§8 负例）。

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

## 6 raw C 映射（S0-06）

`#ct-raw` 块内是直接 C 拼写，必须使用 `c_name`，不得写源名或旧 `ct_*` 名。

下表由以下命令生成（2026-12-12；源内配对块 8 个、37 个 C 名、464 次出现；此前「90 处」为过期计数）：

```sh
python3 - <<'PY'
import re, glob, collections
names = collections.Counter()
for p in glob.glob('selfhost/ct-ast/**/*.ct', recursive=True) + glob.glob('lib/core/**/*.ct', recursive=True):
    s = open(p, encoding='utf-8').read()
    for m in re.finditer(r'#ct-raw(.*?)#ct-endraw', s, re.S):
        for n in re.findall(r'\bct_[A-Za-z0-9_]+', m.group(1)):
            names[n] += 1
print(sum(names.values()), len(names))
PY
```

逐名映射：

| raw C 名 | 次数 | 源类型 / kind |
| --- | ---: | --- |
| `ct_DiagBanner` | 78 | `DiagBanner` / `host` |
| `ct_DiagStats` | 7 | `DiagStats` / `host` |
| `ct_ExprCoreNs` | 29 | `ExprCoreNs` / `host` |
| `ct_InternNs` | 46 | `Intern` / `host` |
| `ct_ParseBody` | 1 | `ParseBody` / `host` |
| `ct_ParseDecl` | 5 | `ParseDecl` / `host` |
| `ct_ParseEnum` | 1 | `ParseEnum` / `host` |
| `ct_ParseGeneric` | 1 | `ParseGeneric` / `host` |
| `ct_ParseImpl` | 2 | `ParseImpl` / `host` |
| `ct_ParseTrait` | 1 | `ParseTrait` / `host` |
| `ct_ParserCallNs` | 4 | C 函数/宏，无源类型改名 |
| `ct_PosNs` | 80 | `PosNs` / `host` |
| `ct_PsLeakNs` | 6 | `PsLeakNs` / `host` |
| `ct_PsProbeNs` | 1 | `PsProbe` / `type_with_static` |
| `ct_PsUtilNs` | 86 | `PsUtil` / `type_with_static` |
| `ct_ScratchNs` | 3 | `Scratch` / `type_with_static` |
| `ct_StrPoolNs` | 4 | `StrPool` / `host` |
| `ct_TextNs` | 33 | `TextNs` / `host` |
| `ct_TypeChkNs` | 1 | C 函数/宏，无源类型改名 |
| `ct_TypeInstNs` | 15 | `TypeInstNs` / `host` |
| `ct_TypeTextNs` | 1 | `TypeTextNs` / `host` |
| `ct_adt_add_field` | 1 | C 函数/宏，无源类型改名 |
| `ct_adt_add_tparam` | 1 | C 函数/宏，无源类型改名 |
| `ct_adt_add_variant` | 1 | C 函数/宏，无源类型改名 |
| `ct_adt_find` | 2 | C 函数/宏，无源类型改名 |
| `ct_adt_set_template` | 1 | C 函数/宏，无源类型改名 |
| `ct_adts` | 2 | C 函数/宏，无源类型改名 |
| `ct_impl_add` | 1 | C 函数/宏，无源类型改名 |
| `ct_impl_matches` | 1 | C 函数/宏，无源类型改名 |
| `ct_inst_find` | 1 | C 函数/宏，无源类型改名 |
| `ct_insts` | 2 | C 函数/宏，无源类型改名 |
| `ct_internf` | 15 | C 函数/宏，无源类型改名 |
| `ct_scratch_fmt` | 17 | C 函数/宏，无源类型改名 |
| `ct_text_printf` | 1 | C 函数/宏，无源类型改名 |
| `ct_tmpl_add` | 2 | C 函数/宏，无源类型改名 |
| `ct_tmpl_find` | 4 | C 函数/宏，无源类型改名 |
| `ct_tmpls` | 7 | C 函数/宏，无源类型改名 |

规则：

- 类型名一律走 `c_name`；函数/宏名（`ct_scratch_fmt`、`ct_internf`、`ct_tmpl_*`、`ct_adt_*`、`ct_impl_*`、`ct_inst*`）无源类型改名，保持 ABI 符号；
- 迁移后 `#ct-raw` 中不得出现旧 `ct_*` 源名；
- 只有 `.m.ct`/FFI 例外可保留外部 C 名，并在行内注明。

## 7 ABI 对照（S0-06）

baseline 文件：[oo-cname-abi-baseline.tsv](oo-cname-abi-baseline.tsv)，510 行数据 + 1 行表头（517 存活类型中 `c_name` 非 `-` 的 510 行），列 `target / c_name / kind_after`，来自 S0-01 冻结的 `type-spec.tsv`。

```sh
# 1 迁移前快照（已入库，可复算）
awk -F'\t' 'NR>1 {print $1"\t"$2}' docs/design/oo-cname-abi-baseline.tsv | LC_ALL=C sort > /tmp/cname.before

# 2 迁移后从 type-spec 取当前映射
awk -F'\t' 'NR>1 && $6!="-" {print $5"\t"$6}' docs/design/oo-type-spec.tsv | LC_ALL=C sort > /tmp/cname.after

# 3 只改源名时，ABI 行必须逐字相同
diff -u /tmp/cname.before /tmp/cname.after
```

判据：

- 只改源名时，`c_name` 与 ABI 符号不变，`diff` 为空；
- 改 `c_name` 时单独 decision，不混批；
- 不允许用源名变化解释 ABI 变化；
- 生成头/目标文件的符号对照同样以该 baseline 为准。

## 8 负例（S0-06）

S5.5 实现 parser/emitter 后，以下四条必须红：

| # | 构造 | 期望 |
| ---: | --- | --- |
| 1 | 源类型有历史 C 名（如 `LCleanup`）但缺 `#c-name` | 红：缺少 c_name 指令 |
| 2 | `#c-name 9bad` / `#c-name ct-bad` | 红：非法 C 标识符 |
| 3 | `#c-name ct_LExpr` 与 TSV 副本 `ct_lexpr` 不一致 | 红：TSV 副本不一致，以源码为准 |
| 4 | 改名后 `#ct-raw` 仍写旧源名 | 红：raw 使用旧名 |

负例在 S0 只登记；实现与红证归 S5.5（B5.5 卡）。

## 9 normative

**源码 `#c-name` 是唯一权威；`type-spec.tsv` 的 `c_name` 是登记副本。** 两者不一致时以源码为准并红，不允许只改 TSV 掩盖。该 normative 与 D-087 §9.1 一致，S6 命名批按此执行。
