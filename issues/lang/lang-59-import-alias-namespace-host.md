# LANG-59 · `import ... as` 支持 namespace host / 静态 trait

| 项 | 值 |
| --- | --- |
| 模块 | language（import / 名称解析） |
| 定性 | **缺陷诊断 + 语法能力**：`as` 目前只接受类型；对静态 trait/namespace host 报错误导 |
| 严重度 | P2（可用性；不影响现有类型别名） |
| 锚点 | `ct v1.5.0`，2026-12-09 |
| 状态 | **open** |
| 提出 | USER，2026-12-09 |
| 窗口 | `v1.6.0` 候选（新语法，MINOR；不进 1.5.x patch） |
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

- `import ... as` 的实现只接受**已导出的类型名**；
- `Stdout` 是 `map trait Stdout for namespace std::io`；
- 解析器把 `std::io::Stdout as out` 当成类型路径，失败后退回 `std/io`，给出误导性诊断；
- 正确调用是 `std::io::Stdout.puts(...)`；`Stdout.puts` 会报 `a static trait has no interface value`。

## 3 期望

1. **Bug 修复**：非类型目标应报固定诊断，如
   `import alias target 'Stdout' is a static trait; alias only supports types`，而不是 `cannot resolve import 'std/io'`。
2. **Feature**：允许 `as` 绑定 namespace host / 静态 trait：

```ct
import std::io::Stdout as out;
out.puts("hi");
```

3. 类型别名行为不变：

```ct
import app::model::Point as Point;  // 仍只绑类型
```

## 4 设计边界

- 只支持把 **静态 trait / namespace host** 绑定到本地名；
- 不把 trait 当类型、不产生 iface/vtable；
- 不改变 `std::io::Stdout.puts` 的限定调用；
- 别名冲突、未导出、目标不存在要有固定诊断；
- 不支持 namespace/unit 级别的别名（`import std::io as io` 另议）。

## 5 验收

- `import std::io::Stdout as out; out.puts("hi")` 编译/运行；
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
