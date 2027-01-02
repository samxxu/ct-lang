# v1-PH-6 S0 设计：import alias 目标身份与 `CharStr` type class 边界

| 项 | 值 |
| --- | --- |
| 阶段 | `v1-PH-6`（[卡片](../phases/v1-PH-6/card.md)），`v1.6.0` |
| 基线 | `d523683ac`（tag `v1.5.0`；`CTC_VERSION "1.5.0"`，`selfhost/ct-ast/main.ct`） |
| 性质 | S0 只读设计 + 决策记录；本提交不改源码 |
| 依据 | [LANG-59](../../issues/lang/lang-59-import-alias-namespace-host.md) · [LANG-60](../../issues/lang/lang-60-mapping-host-type.md) · [D-058](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-058.md) · [阻塞调研](../reviews/2026-12-09-lang59-60-blockers.md) |
| 决议 | [D-059](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-059.md)：alias 行存目标全名 + 种类；import 两条路径探测；type class 只做局部初始化式推断 |
| 被测编译器 | 冻结 seed 现场构建：`cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctc`，0 warning |

---

## 0. 结论摘要

1. **alias 行补两列即可，不需要新解析器**：`AliasRow` 现在只有 `name` / `full`（C 名），
   使用点只能做名字替换；补 `target`（目标源全名）与 `kind`（type / trait / static trait）后，
   `out.puts` 可还原成 `std::io::Stdout.puts` 的既有静态 trait 形态（`parse_qual_path` form 3）。
2. **import 路径必须探测两条，不能靠“最后一段是类型”**：`app::model::Point`（父路径是 unit）
   与 `std::io::Stdout`（整条路径是 unit）今天由同一段代码按前一种假设截断，后者被截成
   `std/io`，于是报 `cannot resolve import 'std/io'`。两条路径都探测，命中两条即歧义硬错。
3. **`CharStr` 不是类型**：它是 `.m.ct` 的静态 map trait（`lib/core/CharStr.m.ct`），
   按 D-058 只在**局部声明 + 初始化式**处物化；`CharStr cs;`、参数/返回值/容器首版一律固定诊断。
4. **C ABI 不变**：`CharStr cs = "..."` 发射 `char *cs = "...";`，不生成 struct/iface/vtable；
   静态 trait alias 调用走既有 map recipe，不生成 iface/vtable。
5. **不改诊断码**：新增文案沿用 `E-DRIVER-001` / 现有 sem-error 通道，不新增 `E-*`。

## 1. 基线探针（原始输出）

夹具 `/tmp/v160probe/src`：`std/io/Stdout.m.ct`（`namespace std::io;` +
`pub trait Stdout` + `map trait Stdout for namespace std::io`）、`app/model.h.ct`
（`namespace app; pub struct Point`）、`main.ct`：

```ct
import std::io::Stdout as out;
import app::model::Point as P;
int main(void) { out.puts("hi"); struct P p; p.x = 1; return p.x - 1; }
```

```console
$ ctc build -o /tmp/v160probe/a.out main.ct
ctc: cannot resolve import 'std/io'
exit=1
```

`CharStr` 边界（`CT_CORE_DIR=<repo>/lib/core`）：

| 夹具 | 现行诊断 |
| --- | --- |
| `CharStr cs = "some char";` | `c1.ct:2:18: error: a static trait has no interface value` |
| `CharStr cs;` | 同上（位置在类型） |
| `int f(CharStr s)` | `c3.ct:2:7: error: a static trait has no interface value` |
| `Vec<CharStr>` | `c4.ct:3:22: error: a static trait has no interface value` |
| `import core::CharStr as cs; cs s = "x";` | `ctc: cannot resolve import 'core'`（同 §2 的截断 bug） |

结论：S1 是 import 路径构造 bug；S2 是 alias 行缺列；S3 是静态 map trait 没有可物化的类型身份。

## 2. import 路径探测（S1）

### 2.1 现状

`ParseDeclOps::skip_import`（`selfhost/ct-ast/grammar/Parser.h.ct`）在 `as` 分支把
`rel` 构造成“丢掉最后一段”的 unit 路径，并假设最后一段是 unit 内符号；`Module::resolve_import`
（`selfhost/ct-ast/build/Module.h.ct`）只按这一个 `rel` 找 `.h.ct` / `.m.ct`。

两种合法布局：

| 源码 | unit 路径 | unit 内符号 | 目标 C 名 |
| --- | --- | --- | --- |
| `app::model::Point` | `app/model` | `Point` | `app_Point`（去掉 unit 文件段 `model`） |
| `std::io::Stdout` | `std/io/Stdout` | `Stdout`（与 unit 文件同名） | `std_io_Stdout`（整条路径） |

### 2.2 规则

1. **扫描期一律记整条路径**（`rel = a/b/C`），不再预截断；`parse_entry_import_rel` 的读者只增不减。
2. `resolve_import` 先按整条路径解析；未命中再按“父路径”解析（去掉最后一段）。
3. 两条都命中 → 歧义硬错：`import 'a/b/C' is ambiguous: both '<full>' and '<parent>' are units`。
4. 两条都未命中 → 保留现行固定文案 `cannot resolve import '<rel>'`（`rel` 是整条路径，
   不再是错误截断出来的 `std/io`）。`core/` 只按整条路径走内置层，不参与父路径探测。
5. `as` 绑定在解析期按两条候选 C 名探测符号表：`<dir>_<last>`（父路径 unit）与
   `<all>_<last>`（整条路径 unit）；命中一条即绑定，命中两条即歧义，均未命中给固定诊断。

### 2.3 固定诊断（C3）

| 构造 | 文案（固定） |
| --- | --- |
| 两条路径都不是 unit（`as`） | `cannot resolve import '<整条路径>'` |
| unit/type 两条都存在 | `import '<整条路径>' is ambiguous: both '<A>' and '<B>' are units` |
| 目标符号是函数/全局 | `import alias target '<X>' is a function, not a type or static trait` |
| 目标符号不存在 | `the imported unit does not export that name`（沿用） |
| 同一 alias 两个目标 | `one alias names two imports`（沿用） |

`import std::io::Stdout;`（无 `as`）与 `std::io::Stdout.puts(...)` 不回归。

## 3. alias 目标身份（S2）

```ct
pub struct AliasRow {
    const char *name;    /* 本单元内别名 */
    const char *full;    /* C 名（既有） */
    const char *target;  /* 目标源全名，如 "std::io::Stdout" */
    int  kind;           /* 0 type / 1 trait / 2 static trait */
}
```

- **种类判定**：先查 trait 表（`is_static` 决定 1/2），再查 types / struct 表（0）。
- **使用点**：
  - 类型位置：仍走 `resolve_type_text`（C 名替换），行为不变；
  - `alias.m(...)`：仅 `kind == 2` 时接管。按 C 名在 map 表找 `is_static && ns_host`
    且含该方法名的行，取该行的 `inst`（源命名空间）作为 form 3 的 `qv`，再复用
    `pp_qual_trait_ns`（与 `std::io::Stdout.puts(...)` 同一节点、同一 recipe），不新增发射形态；
  - `kind == 0`（`Point as P`）与无 `as` 的既有路径零改动；
  - 动态 trait（`kind == 1`）保持现状（可作 iface 类型），别名不做运行时多态。
- **负例**：目标不存在 / 目标为函数 / 目标为静态 trait 却用在值位置 / 同一 alias 两个导入。

## 4. `CharStr` type class 边界（S3/S4）

按 D-058：`CharStr` 是约束，不是运行时类型。首版只支持 **局部变量 + 初始化式**。

| 写法 | 结果 |
| --- | --- |
| `CharStr cs = "some char";` | 物化为 `char *cs`；`cs.len()` 走 `map trait CharStr for type char *` |
| `CharStr cs;` | 固定诊断：`the type class 'CharStr' needs an initializer to infer its host type` |
| `CharStr f(CharStr s)` / 返回值 / 字段 | 沿用固定诊断 `a static trait has no interface value`（首版不支持，另立卡） |
| `Vec<CharStr>` | 同上（容器元素不物化） |
| `CharStr cs = 1;` | 初始化式与宿主不兼容：`initializer: ...` 类固定诊断 |

**推断算法**：收集该 trap 的静态 type-host 行（`is_static && type_host`，按 `trait` 名匹配）：

1. 初始化式的静态类型（`chk_type_text`）命中某个宿主 → 用该宿主；
2. 否则若恰好一个宿主 → 用该宿主，并按 `chk_assignable` 校验初始化式；
3. 否则 → 固定诊断 `cannot infer the host type of type class '<T>' from this initializer`。

**发射**：声明节点 `text` 写宿主 C 拼写（`char *`），变量表同理；不写 `CharStr` 进任何 C
声明，因此无 `struct CharStr`、无 iface/vtable、ABI 不变。

**检测点**：`Stmt::parse_decl_node` 入口先判“当前 token + 可选 `::` 路径”是否解析为静态 map
trait；是则走 type-class 声明分支（要求 `名字 = 表达式`，单个 declarator），否则原路径不变。
`parse_type_text` 不动，所以参数/返回值/容器/`pub type` 等上下文继续给现行固定诊断。

## 5. 不做（与卡片 §4 一致）

- 动态接口值 / fat pointer / vtable；异构 `Vec<CharStr>`；未初始化推断；
- namespace/unit 别名（`import std::io as io`）；隐式泛型参数；
- 参数/返回值的泛型物化（另立后续卡）；
- 不改 `std::io::Stdout.puts` 限定调用、不改 map recipe 运行时形状、不改 C ABI。

## 6. 验收与门禁

| 层 | 命令 |
| --- | --- |
| 红/绿 | `test/ast/p160_alias.sh`（S1/S2）、`test/ast/p160_charstr.sh`（S3/S4） |
| 回归 | `bash selfhost/check-all.sh`（10 门）+ `bash selfhost/check-seed.sh`（两轮逐字节） |
| 文档 | `python3 test/docs/check-docs.py`；`python3 tools/gates/phase_id.py .` |
| 版本 | `g4-version`；`CTC_VERSION "1.6.0"` 四处一致 |
