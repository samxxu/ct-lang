# LANG-48 · ADT 构造实参不接受字符串字面量（与普通调用不一致）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（frontend/parse、typecheck）+ language-spec |
| 定性 | **bug 修复**（既有绑定点转换漏了 ADT payload），不是新特性 |
| 严重度 | **High（P1：阻断常见 ADT 写法，且与普通调用不一致）** |
| 锚点 | `2026-12-02` 所有者裁定“这明显是个 bug，之前已确定能自动转换”；`a5c249c9` |
| 状态 | **verified** |
| 进度 | 已交付并 `verified`（2026-12-02）：ADT 构造 payload 接入 §4.76 绑定点转换；`Msg.Text("hi")` 直传通过并物化 immortal `String`（`refs=-1`），`Msg.Text(String)` 不回归；`CT_BINDING_CONVERSION=0` 恢复旧 `expected/got` 硬错；裸 `Str` payload 与 `int` payload 负例保持硬错 |
| 窗口 | **v1.2.3**（字面量绑定 bug 批；v1.2.2 已被安装器 hotfix 占用） |
| 负责人 | DEV（frontend/parse）；ARCH（规范口径）；VERIFY（owning/ASan）；REV（回归） |
| 依据 | `Msg.Text("hi")` → `expected 'struct String', got 'char *'`；`g("hi")`、`String s = "hi"`、struct 初始化器均通过 |
| 关联 | [LANG-26](../../docs/language-spec.md#476-绑定点转换lang-26--d-020v11-切片)、[LANG-43](lang-43-option-result-payload-autodrop.md)、[SH-129](../selfhost/sh129-arena-initial-capacity.md)（让位） |
| 处置证据 | 实现提交 `ecf66f8e`。实现：[ExprAdtCtor.h.ct](../../selfhost/ct-ast/frontend/parse/ExprAdtCtor.h.ct) payload 逐参 `lit_coerce` + `binding_convert`（受 `CT_BINDING_CONVERSION` 门控）；规范 [§4.76](../../docs/language-spec.md#476-绑定点转换lang-26--d-020v11-切片) 把 owning ADT payload 加入绑定点表并把“普通实参”限定为自由函数/方法形参；展示层改直传（README / examples/53 / guide），测试层保留造非 immortal 副本的 `.to_string()`。夹具：[p84_syntax.sh](../../test/ast/p84_syntax.sh) 新增“ADT 字面量直传 + rollback”断言；`lang22_str_store`（裸 `Str`）、`p84`/`p115`（`int` payload）、`l29b3_glue`/`300_adt_payload_glue`/`vec_gadt` 全绿。门禁（clean-host）：gate 1 `test/run` 4/0、gate 7 `pkg` 165/0、gate 8 `check-ast` 1818 passed / 0 failed / 7 skipped、gate 9 `warnings` 633/0、gate 10 `semantics` 24/0、gate 11 `check-docs` OK、gate 12 `goldens` 25/25、gate 13 `check-seed` 两轮字节一致。本机沙箱的 `leaks`/Renode/外网不可用项单独复跑记录：`l29b3` 与 `lang44` 的 `leaks` 断言对任意二进制均报 `Couldn't get task port`（宿主权限而非泄漏；同夹具 ASan/UBSan 与 `live`/`refs` 断言全绿），Renode podman 的 `uart.txt` 未生成，`PH-77-S5 external` 上游 `std` digest 与内置 pin 不符；四项与本次改动无关。 |

## 1 现状（可复现）

```ct
enum Msg { Text(String), Ping }

void g(String s) { }

void main() {
    g("hi");                    // 通过：普通函数实参走绑定点转换
    String s = "hi";            // 通过：声明初始化
    Msg m = Msg.Text("hi");     // 失败：expected 'struct String', got 'char *'
}
```

- 普通函数调用、声明初始化、struct 初始化器都接受 `"hi"`；
- 只有 `Type.Variant(args)` 的 payload 参数被当作“普通实参”精确匹配，报类型不匹配。

## 2 规范出处

- [language-spec §4.76 绑定点转换](../../docs/language-spec.md#476-绑定点转换lang-26--d-020v11-切片)：
  四类绑定点表（声明初始化 / 赋值 / `return` / `out`），见该节表格；
- 同节末尾明确“表达式内（算术、普通实参、条件、下标）**不转换**”——当前 ADT 构造实参被归入“普通实参”，
  因此漏掉了本应属于“初始化/赋值”的 owning payload 绑定。
- **修复需同步改规范**：把“ADT 构造 payload（owning）”加入绑定点表，并把“普通实参”限定为自由函数/方法的普通形参。

## 3 实现位置

- `selfhost/ct-ast/frontend/parse/ExprAdtCtor.h.ct:165-196`：遍历 payload 实参；
  - `ExprAdtCtor.h.ct:175` 调 `str_store_warn` 做借用视图告警；
  - `ExprAdtCtor.h.ct:179-182` 取 `aty` 并调 `arg_class_text` 精确比较字段类型；
  - `ExprAdtCtor.h.ct:192-195` 直接抛 `expected/got`，**没有先做绑定点转换/字面量物化**。
- 对照：普通调用与声明初始化在各自绑定路径上已有 `"hi"` → `String` 的转换；ADT 构造缺同一段。

## 4 修复方案

1. 在 payload 逐参匹配前，按“声明初始化”的绑定点规则处理：字面量 `char *` → `String` 物化为 owning 字面量句柄（`refs=-1`），或按既有 `as`/binding 规则转换。
2. 保持 owning 语义：payload 只接受 owning 值，不得把非 immortal `Str` 视图存进 ADT；`str_store_warn` 与 LANG-22/43 的告警/硬错不变。
3. 模板 ADT（`Opt<String>.Some("x")`）与 `Opt<int>.Some(7)` 共用同一路径；类型实参推断不受影响。
4. `CT_BINDING_CONVERSION=0` 时必须回到旧行为（报 `expected/got`），开关语义不破坏。
5. 同步修改 language-spec §4.76 的绑定点表与“普通实参”措辞。

## 5 验收判据

- `Msg.Text("hi")` 编译通过并能 `match` 到 `Text("hi")`；`Msg.Text(existingString)` 不回归。
- `g("hi")`、`String s = "hi"`、struct `{ .name = "hi" }` 继续通过；普通实参的非绑定转换不被放宽。
- owning 语义：payload 为 owning `String`（字面量 `refs=-1` 或 copy），ASan 下无泄漏/双释放；`test/ast/300_adt_payload_glue`、LANG-43 相关夹具全绿。
- **展示层改为直传**（去掉 `.to_string()`）：`README.md` L180-181 说明与 L189 示例、`README.en.md` L198-199 说明与 L207 示例、`examples/53_match_adt/prog.ct` L11、`examples/README.md` L149、`examples/README.en.md` L163、`docs/guide-for-c-programmers.md` L166；README 说明同步改为“字面量直接在 payload 位绑定”，不再解释为“接收者位按 `Str` 绑定”。
- **测试层保留 `.to_string()`**：这些是在造非 immortal 堆副本，断言依赖 `live`/`refs` 计数——`test/ast/lang36/vec_gadt.ct` L13、`test/ast/300_adt_payload_glue/prog.ct` L41-42 与 L96-97、`test/ast/l29b3_glue.sh` L225 与 L284；另需新增直传 compile-only 夹具；`test/ast/c2p_limits.sh` L963 可选。
- **负例保持硬错**：`test/ast/lang22_str_store.sh` L92（裸 `Str` payload 仍硬错）、`test/ast/p84_syntax.sh` L146、`test/ast/p115_bplus.sh` L193（`int` payload 不应放宽）。
- `CT_BINDING_CONVERSION=0`：`Msg.Text("hi")` 恢复 `expected 'struct String', got 'char *'`。
- `check-all` 绿；`check-seed` 两轮字节一致；golden 差异经 REV 签收。

## 6 风险

- 只放开 ADT payload，不得顺手把算术/条件/下标也放宽；否则违反 §4.76 的表达式禁令。
- 泛型 payload 的字段类型可能是模板实参，转换必须在实例化后匹配，避免把 `Opt<T>` 的 `T` 误判为 `String`。
