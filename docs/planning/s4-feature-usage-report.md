# SOURCE-AUDIT S4 R feature_usage 报告

- 日期：2026-12-20
- 状态：DEV 提前交付，REV 复核通过（2026-12-20，见[复核报告](../reviews/2026-12-20-source-audit-s1-s2-s4-rev.md)）
- 事实源：`ct-audit/v1` 的 `features`，57 个 F-ID 全部列出（D-46 规则表；manual 行 count=0 不是“未使用”）

| fid | feature | count | units |
| --- | --- | ---: | ---: |
| F-01 | paths 两档写法 | 0 | 0 |
| F-02 | trait / impl / use / 默认方法 / 接口值 | 3130 | 115 |
| F-03 | memory：Drop/delete/own/defer/borrow/泄漏 | 0 | 0 |
| F-04 | ref/out 参数与切片 | 0 | 0 |
| F-05 | String / Str | 0 | 0 |
| F-06 | namespace / import / pub | 4170 | 121 |
| F-07 | map trait 静态映射与 shim | 0 | 0 |
| F-08 | `#ct-raw` 透传 | 0 | 0 |
| F-09 | 泛型函数与约束 | 0 | 0 |
| F-10 | 泛型 struct 与嵌套 impl | 0 | 0 |
| F-11 | Vec / Map / foreach | 35 | 11 |
| F-12 | 泛型 trait | 0 | 0 |
| F-13 | Option / Result | 4 | 1 |
| F-14 | Box / new | 0 | 0 |
| F-15 | ADT 与 match | 34 | 15 |
| F-16 | C ABI 静态库 | 0 | 0 |
| F-17 | atomic / ct_atomic_* | 0 | 0 |
| F-18 | impl 方法级 pub | 2872 | 111 |
| F-19 | errdefer / return err | 0 | 0 |
| F-20 | 后缀 `?` | 0 | 0 |
| F-21 | 静态方法 `Type::name` | 0 | 0 |
| F-22 | type class / mapping host | 0 | 0 |
| F-23 | `import ... as` | 0 | 0 |
| F-24 | 类型别名 `type` | 0 | 0 |
| F-25 | 闭包 / `=>` / 函子糖 | 0 | 0 |
| F-26 | `?.` / `?[` 可选链 | 0 | 0 |
| F-27 | `expr$name` 链中物化 | 0 | 0 |
| F-28 | `into` 接收者块 | 0 | 0 |
| F-29 | `loop(n)` / `loop(a..b)` | 0 | 0 |
| F-30 | `foreach` | 0 | 0 |
| F-31 | 链式构建器（两档路径） | 0 | 0 |
| F-32 | 类型契约一致性 | 0 | 0 |
| F-33 | 自定义类型下标 | 0 | 0 |
| F-34 | 可选类型检查 `ct check --types` | 0 | 0 |
| F-35 | `switch` / `do-while` | 45 | 7 |
| F-36 | `goto` / 标签 | 279 | 17 |
| F-37 | `union` / 位域 / 匿名成员 | 0 | 0 |
| F-38 | `static` 局部 / 复合字面量 | 23 | 14 |
| F-39 | 变参函数 / 函数指针 | 79 | 10 |
| F-40 | attribute / inline asm / `#ct-raw` | 0 | 0 |
| F-41 | `_Static_assert` / `alignof` / `_Generic` | 0 | 0 |
| F-42 | 头文件类型/顺序/C 拼写 | 0 | 0 |
| F-43 | 数组/范围/位宽等 C 表达式 | 0 | 0 |
| F-44 | 字段级可见性 | 2286 | 111 |
| F-45 | libc I/O 内置补头 | 0 | 0 |
| F-46 | 泄漏防护 / 直接环 | 0 | 0 |
| F-47 | 绑定点转换 | 0 | 0 |
| F-48 | print/println/printf 数据/格式通道 | 0 | 0 |
| F-49 | 常量键折叠 | 0 | 0 |
| F-50 | 接口值下标 | 0 | 0 |
| F-51 | 解析器/检查器/发射器内部切片 | 0 | 0 |
| F-52 | 外部 C 符号识别 | 0 | 0 |
| F-53 | 数组 range 初值 | 0 | 0 |
| F-54 | 内置层宿主映射/CharStr | 0 | 0 |
| F-55 | 模板字面量 `.format()` | 0 | 0 |
| F-56 | 方法可变参数 | 0 | 0 |
| F-57 | 静态 type class `CharStr` | 0 | 0 |
