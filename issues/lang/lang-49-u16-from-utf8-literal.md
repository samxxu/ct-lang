# LANG-49 · `U16String.from_utf8("abc")` 静默通过检查但生成非法 C

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/parse）+ lib/core/utf16 + language-spec |
| 定性 | **bug**：端到端失败（`ct check` 不报错，生成 C 编译失败），不是新语法 |
| 严重度 | **High（P1：假绿 + `ct build` 直接失败）** |
| 锚点 | `dceca175`；`2026-12-02` 所有者裁定“有问题的地方都修改” |
| 状态 | **open** |
| 窗口 | **v1.2.3**（紧接 LANG-48；TEST-29 让位到 v1.2.18） |
| 负责人 | DEV（Expr/emit）；ARCH（§4.70 口径）；VERIFY（端到端/零拷贝）；REV（回归） |
| 依据 | `ct --emit-c` 返回 0，生成 `U16String_from_utf8("abc")`；`cc` 报 `passing 'char[4]' to parameter of incompatible type 'struct Str'`；`ct check` 无诊断 |
| 关联 | [LANG-48](lang-48-adt-ctor-literal-binding.md)、§4.70、`lib/core/utf16/U16String.h.ct:260`、`Expr.h.ct:5963-5977` / `6476`、[TEST-29](../testing/test29-perf-sec08-threshold.md)（让位） |

## 1 现状（可复现）

```ct
int main(void) {
    U16String u = U16String.from_utf8("abc");   // ct check 通过；cc 失败
    u.release();
    return 0;
}
```

- `ct --emit-c` 成功，生成 C 第 2509 行直接写 `U16String_from_utf8("abc")`；
- `cc -std=c11` 报 `passing 'char[4]' to parameter of incompatible type 'struct Str'`；
- `ct check` 不报错——用户拿到的是“检查绿、构建红”，比显式拒绝更糟。
- 规范 §4.70 当前写的是“本轮不做隐式绑定，先绑定到 `Str` 变量再传”，但实现没有给出 Ct 级诊断，因而变成静默的非法 C。

## 2 根因位置

- `lib/core/utf16/U16String.h.ct:260`：`pub static U16String from_utf8(Str s)`，形参是 by-value `Str`。
- `selfhost/ct-ast/frontend/parse/Expr.h.ct:5963-5977`：`strview_rewrite` 负责“期望类型导向的字面量”在调用实参位绑定；静态工厂路径没有走到该重写（`fi` 未解析或 form=3 分支）。
- `Expr.h.ct:6476`：`core::utf16::U16String::from_utf8` 的限定名映射只处理 C 符号拼写，未触发实参绑定。
- `ExprTypes.h.ct:986`：只拦“UTF-16 字面量”，不覆盖“UTF-8 字面量传给 `Str` 形参”。

## 3 修复方案

1. **首选（所有者口径）**：让静态工厂 `U16String.from_utf8`（及 `u16_from_utf8`）的 `Str` 形参成为绑定点：
   `"abc"` 物化为 immortal `Str` 视图（零拷贝、不分配，`refs=-1`），生成 C 直接传 `struct Str`。
2. 若暂不支持，也必须在 `ct check` 给出明确 Ct 诊断（“bind to Str first”），**不得**再静默生成非法 C。
3. 同步修规范 §4.70：删掉“本轮不做隐式绑定”的绝对表述，写明该工厂的 `Str` 形参接受字面量/`Str`；
   `U16String x = "abc"` 仍保持硬错（UTF-16 无隐式字面量）。
4. 更新 `docs/tutorial.md` 与 `examples/72_u16_strings`：保留先绑 `Str` 的写法，并补一条直传字面量的示例。

## 4 验收判据

- `U16String.from_utf8("abc")` 端到端 `ct build` 成功；`cc` 无类型错误。
- `ct check` 与 `ct build` 结论一致：要么接受并生成合法 C，要么给出 Ct 诊断，禁止“检查绿、构建红”。
- 生成 C 中实参是物化后的 `struct Str`（immortal 视图），无额外 `malloc`/复制；结果 UTF-16 内容正确。
- `U16String x = "abc"` 仍是硬错；先绑 `Str` 的旧写法不回归。
- tutorial / examples/72 更新；`check-all` 绿；`check-seed` 两轮字节一致；golden 差异经 REV 签收。

## 5 风险

- 只放开该静态工厂的 `Str` 形参，不把“普通函数实参”整体放宽；否则与 §4.76 的表达式禁令冲突。
- 静态工厂可能走 trait/限定名分支，修复需覆盖 `U16String.from_utf8`、`U16String::from_utf8` 与 `u16_from_utf8` 三种拼写。
