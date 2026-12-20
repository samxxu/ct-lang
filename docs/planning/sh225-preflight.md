# SH-225 字符串转换 API 对称化 — 开工前核实（2026-12-20）

- 来源：issues/selfhost/sh225-string-conversion-symmetry.md；D-59
- 结论：R1 已有 green 证据；R2 内部调用面小；R3 参数位转换当前 `String → Str` 可编译、`char * → Str` 不可；C1–C8 尚未实施。

## R1：map trait 方法按值返回 struct

- 现有 `lib/core/CharStr.m.ct` 已声明 `Str to_str()` 并映射到 `ct_Str_from_char_str`；`CharStr` 的 `to_str` 返回 `Str`（struct）按值；
- `bash test/ast/core_str_factories.sh ./.temp/m2/ct-rc8` → `core-str: OK (20 checks, 0 skipped)`；
- 现有证据表明确支持按值返回 struct；C5/C6 新增 `CharStr::as_str()` / `to_string()` 暂未实施。

## R2：恒等/旧 cstr 调用点盘点

- `lib/core` + `selfhost`：`.as_str()` 0、`.to_string()` 3、`.cstr()` 1（以 grep 计；含注释/定义需实施时逐点核对）；
- `test`：`.as_str()` 114、`.to_string()` 312、`.cstr()` 9（以 grep 计）；
- 说明：测试面调用量大，C1/C2/C3/C4 需要测试与示例批量迁移，R2 必须在动手前归零清单。

## R3：参数位隐式转换现状

探针（`.temp/m2/sh225-r3.ct`）：

```ct
void f(Str s) { }
int main(void) { String x = "a".to_string(); f(x); return 0; }
```

当前 `ct-rc8 build` **rc=0**（`String → Str` 已可编译）。

探针（`.temp/m2/sh225-r3b.ct`）：

```ct
void f(Str s) { }
int main(void) { char *p = "a"; f(p); return 0; }
```

当前报：

```text
error: type mismatch: 'f' argument 1: expected 'struct Str', got 'char *'
```

说明 C8 至少还需补 `CharStr`/`char * → Str` 的参数位路径；完整实现仍受 SH-225 C1–C8 约束。

## 下一步

1. 在正式改动前完成 R2 清单与 C8 类型层挂点定位；
2. 按卡顺序实施 C1–C8；不 bump 版本/不发版；完成后按 A1–A6 验收。

## C5/C6 预探（2026-12-20）

- 试加 `CharStr::as_str()` / `to_string()` 后，`to_string(s) -> ct_str_alloc(s, ct_str_len(s))` 的 map recipe 被编译器拒绝：`map recipe names 'ct_str_len' but it is not a binding parameter`（嵌套 C 调用不受 recipe 表达式支持）。
- 该试改已回退（lib/core 未留下半成品）；C5/C6 需要：
  1. 一个 C 侧单一 helper（或 map trait recipe 表达式扩展），让 `to_string(char *)` 单调用返回 owning `String`；
  2. 不改变现有 `to_str(s) -> ct_Str_from_char_str(s)` 语义。
- 结论：C5/C6 不能在“仅加 trait 声明 + 嵌套 recipe”层面完成；先记录为 SH-225 R1 的发射/recipe 约束，后续与 C1–C4/C8 一并实施。


## C2 修订（2026-12-20）

- battle `s225-c2-tostring` 已裁定：`String::to_string()` 是 `ct_str_alloc` 深拷贝，不是恒等；p81 夹具依赖深拷贝，`copy()` 不兼容；保留深拷贝，C2 的恒等删除前提撤销。

## 验收（2026-12-20）

- `selfhost/check-all.sh` → `check-all: OK (16 hard gates green)`；SH-225 后重新构建并跑完 16 门。
- `selfhost/check-ast.sh` → `1907 passed, 0 failed, 6 skipped`，含 SOURCE-AUDIT S5 hook。
- `check-goldens-ast` 33/33、`check-emit-goldens` 4/4、`check-codegen-quality` OK；lib-contract 27 checks OK（baseline 重 pin）。
- C1/C3/C4/C5/C6/C7/C8 已完成；C2 按 `battle/s225-c2-tostring` 保留深拷贝并修订卡片。
- 仍待：A6 MINOR 发版三件套（按已批准窗口，不提前发版）。
