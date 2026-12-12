# SH-181 · SH-158 strict 边界误拒内部测试 helper

| 项 | 值 |
| --- | --- |
| 模块 | grammar / C boundary / tests |
| 严重度 | **P1** |
| 状态 | **open** |
| 锚点 | `v1.7.11`，2026-12-12 |
| 来源 | S1-03/S1-05 基线复现 |

## 现象

默认 strict `check-ast`（不带 `CT_C_BOUNDARY=allow`）有 6 项失败，均可在干净 HEAD 复现：

```text
1887 passed / 6 failed / 7 skipped
p64_freestanding / lang32/r2 / lang32/t
lang37/format / lang43/payload / PH-72-R1 maxcalls
```

代表：

```console
$ test/ast/lang37_format.sh <ct-ast>
FAIL lang37: format build: f.ct:3:1: error: a strict C boundary forbids a call to
undeclared function 'ct_str_stdout'; declare it in <base>.shim.h or map it in .m.ct
```

`ct_str_stdout()` 是 `lib/core/Str.shim.h` 的 internal helper，测试夹具直接调用它来捕获 stdout；SH-158 的 allow-list 把这类调用当未声明函数拒绝。

## 影响

- 默认 `check-ast` 不能 0 failed，S1-05 无法按默认口径验收；
- 不是 S1-03 引入：干净 `bf721e7b2` 同样失败；
- 不修则每次 S1/S2 只能以 `CT_C_BOUNDARY=allow` 跑门禁，削弱 SH-158 的保护。

## 修复方向

1. 测试夹具改用公开 API（如 `Str::println()`）或显式 `.m.ct` 映射，不直接调 internal helper；
2. 或为测试提供受控的 shim 声明路径，不放开 strict allow-list；
3. 逐项复跑 6 个失败，确认是夹具问题还是 SH-158 规则误伤；
4. 以默认 `check-ast` 0 failed 为验收。

## 验收

```sh
bash selfhost/check-ast.sh
# 1893 passed / 0 failed / 7 skipped
```

且 `check-oo-view` 六项仍全 0。
