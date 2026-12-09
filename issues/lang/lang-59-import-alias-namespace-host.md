# LANG-59 · `import ... as` 支持所有可导入类型/静态映射名

| 项 | 值 |
| --- | --- |
| 模块 | language（import / 名称解析） |
| 定性 | **缺陷诊断 + 语法能力**：`as` 目前只接受部分类型名；静态 trait / mapping host 未纳入 |
| 严重度 | P2（可用性；不影响现有类型别名） |
| 锚点 | `ct v1.5.0`，2026-12-09 |
| 状态 | **verified** |
| 提出 | USER，2026-12-09 |
| 窗口 | `v1.6.0` 候选（新语法，MINOR；不进 1.5.x patch） |
| 调研 | [实现前阻塞调研](../../../docs/reviews/2026-12-09-lang59-60-blockers.md) |
| owner | REQ（口径）；ARCH（设计）；DEV（parser/resolver）；REV（复核） |

## 1 现象

```ct
import std::io::Stdout as out;
int main(void) { out.puts("hi"); return 0; }
```

当前报：

```text
ctc: cannot resolve import 'std/io'
```

但 `Stdout` 是 `.m.ct` 的静态 map trait / namespace host，不是类型。

## 2 根因

- `import ... as` 的实现只接受**部分已导出的类型名**；静态 trait / mapping host 未纳入；
- `Stdout` 是 `map trait Stdout for namespace std::io`；
- 解析器把 `std::io::Stdout as out` 当成类型路径，失败后退回 `std/io`，给出误导性诊断；
- 正确调用是 `std::io::Stdout.puts(...)`；`Stdout.puts` 会报 `a static trait has no interface value`。

## 3 期望

1. **Bug 修复**：非类型目标应报固定诊断，如
   `import alias target 'Stdout' is a static trait; alias only supports types`，而不是 `cannot resolve import 'std/io'`。
2. **Feature**：允许 `as` 绑定所有可导入的已导出类型名：
   struct / union / enum / typedef / trait / static trait / mapping host / mapping type：

```ct
import std::io::Stdout as out;
out.puts("hi");
```

3. 类型别名行为不变：

```ct
import app::model::Point as P;
import std::io::Stdout as out;
import core::CharStr as cs;   // LANG-60 后
```

## 4 设计边界

- 支持所有**可导入的已导出类型名**：类型、typedef、trait、static trait、mapping host、mapping type；
- 不把 trait 当类型、不产生 iface/vtable；
- 不改变 `std::io::Stdout.puts` 的限定调用；
- 别名只换本地引用名，不产生新类型/新 iface；
- 别名冲突、未导出、目标不存在要有固定诊断；
- 不支持 namespace/unit 级别的别名（`import std::io as io` 另议）；
- 依赖 LANG-60 的 mapping type 身份；

## 5 验收

- `import std::io::Stdout as out; out.puts("hi")` 编译/运行；
- `import app::model::Point as P; P p;` 不回归；
- LANG-60 的 `import core::CharStr as cs; cs s = "x";` 通过；
- `import std::io::Stdout; std::io::Stdout.puts("hi")` 不回归；
- 类型别名 `import ... as` 不回归；
- 非类型目标错误信息固定，不再出现 `cannot resolve import 'std/io'`；
- 冲突/未导出/目标不存在负例；
- 生成 C 与 ABI 不变。

## 6 不做

- 不在 1.5.x patch 中加新语法；
- 不把 `Stdout` 改成类型；
- 不支持任意 namespace 别名；
- 不改 map trait 的运行时形状。

## 7 红证（DEV，v1-PH-6 S1 test 提交，先于实现）

`baseline: d523683ac`（v1.5.0；本 test 提交是实现提交的父提交）。

```console
$ git archive d523683ac | tar -x -C /tmp/v160base
$ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I /tmp/v160base/bootstrap/ct-ast \
      /tmp/v160base/bootstrap/ct-ast/*.c -o /tmp/v160base/ctc
$ /tmp/v160base/ctc -v
ctc v1.5.0
$ TMPDIR=/tmp/v160tmp bash test/ast/p160_alias.sh /tmp/v160base/ctc
FAIL p160alias: S1 build: ctc: cannot resolve import 'std/io'
FAIL p160alias: S1: the truncated 'std/io' path is still reported
FAIL p160alias: S1 missing unit diagnostic: ctc: cannot resolve import 'std/io'
FAIL p160alias: S1 ambiguity diagnostic: main.ct:3:1: error: the imported unit does not export that name
FAIL p160alias: S1 function target diagnostic: main.ct:3:1: error: the imported unit does not export that name
ok   S1: a plain unit import and the qualified call are unchanged
p160alias: 1 passed, 5 failed
$ echo exit=$?
exit=1
```

六条里唯一在基线为绿的是“普通 unit import + 限定调用不回归”，它是既有能力的守门断言；
其余五条是 S1 的交付：整条路径是 unit 的布局（`std::io::Stdout`）在依赖解析就失败，
缺路径/歧义/函数目标分别落到被截断的 import 或“没有导出该名字”，都不是固定诊断。

## 8 红证（DEV，v1-PH-6 S2 test 提交，先于实现）

`baseline: 81dd43c14`（S1 实现 + seed 再生之后；本 test 提交是实现提交的父提交）。

```console
$ git archive 81dd43c14 | tar -x -C /tmp/v160baseS2
$ cc -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE -I /tmp/v160baseS2/bootstrap/ct-ast \
      /tmp/v160baseS2/bootstrap/ct-ast/*.c -o /tmp/v160baseS2/ctc
$ /tmp/v160baseS2/ctc -v
ctc v1.5.0
$ TMPDIR=/tmp/v160tmp bash test/ast/p160_alias.sh /tmp/v160baseS2/ctc
...
FAIL p160alias: S2 build: main.ct:5:5: error: a static trait has no interface value
FAIL p160alias: S2 run: main.ct:5:5: error: a static trait has no interface value
ok   S2: a type alias stays out of the static-trait alias path
FAIL p160alias: S2 unknown method diagnostic: main.ct:3:18: error: a static trait has no interface value
FAIL p160alias: S2 no-host diagnostic: main.ct:3:18: error: a static trait has no interface value
p160alias: 8 passed, 4 failed
$ echo exit=$?
exit=1
```

S1 的 7 条保持绿；S2 的 4 条红：`out.puts` / `out.nope` / `cs.puts` 都还在
“静态 trait 没有接口值”处失败，说明 alias 行没有目标种类，使用点无法还原成
静态 trait 调用；唯一在基线为绿的是“类型别名不被误吞”的守门断言。

## 9 处置（DEV，2026-12-10，v1-PH-6 S1/S2；主张 fixed，状态待 REV）

### 交付

| 阶段 | 提交 | 内容 |
| --- | --- | --- |
| S1 | `c83ef152a` + seed `81dd43c14` | 扫描期记整条 import 路径；`resolve_import` 先整条、后父路径探测（歧义硬错，`core/` 不参与）；`as` 按两条候选 C 名绑定；函数目标/未导出的固定文案；文件系统大小写不折叠 |
| S2 | `b261d39cb` + seed `6294d12a5` | `AliasRow.target/kind`；`pp_alias_static_call` 把 `out.puts` 还原为 `std::io::Stdout.puts` 的静态 trait 调用（form 3）；`is_decl_start` 区分值位置 |

### 验证（原始输出）

```console
$ TMPDIR=/tmp/v160tmp bash test/ast/p160_alias.sh /tmp/ctc-v160
ok   S1: both import layouts resolve (parent-unit + whole-path-unit)
ok   S1: the program runs and the by-name alias still names the struct
ok   S1: no truncated 'std/io' import path in the diagnostic
ok   S1: a missing unit keeps the full import path in the fixed diagnostic
ok   S1: a unit and a whole-path unit with one name are an ambiguity
ok   S1: a function target gets its own fixed diagnostic
ok   S1: a plain unit import and the qualified call are unchanged
ok   S2: a static-trait alias call expands to the trait's namespace host
ok   S2: the emitted C is the map recipe (no iface / vtable)
ok   S2: the alias call runs
ok   S2: a type alias stays out of the static-trait alias path
ok   S2: an unbound method is a fixed diagnostic
ok   S2: a static trait with no namespace host is refused through an alias
p160alias: 13 passed, 0 failed
$ echo exit=$?
exit=0
```

`import app::model::Point as P; struct P p;` 不回归（S1 前两条）；`std::io::Stdout.puts(...)`
限定写法与生成 C 不变（S2 发射 `puts(("hi"))`，无 `iface` / `vtable` / `_vtbl`）。
红证见 §7（S1，baseline `d523683ac`）与 §8（S2，baseline `81dd43c14`）。
