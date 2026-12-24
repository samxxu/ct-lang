# SH-226 · `ct_str_stdout()` 在 strict C boundary 下被拒（`undeclared function`），lang32/lang35 三个夹具长期红

| 项 | 值 |
| --- | --- |
| 模块 | lib/core shim 边界 / 发射器 strict-C-boundary 校验 |
| 严重度 | **P2**（不影响发布产物；夹具长期红掩盖真实回归） |
| 状态 | open |
| 窗口 | 源码线批间空隙随批清 |
| 来源 | 2026-12-22 做 SH-224 时对照基线发现 |

## 现象

任何走 `s.println_to(ct_str_stdout())` 形态的 Ct 程序，在 `ct build` 时报：

```
error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout';
declare it in <base>.shim.h or map it in .m.ct
```

最小复现（`/tmp/pt.ct`）：

```ct
int main(void) {
    int n = 1;
    String s = ("x {n}").format();
    s.println_to(ct_str_stdout());
    s.release();
    return 0;
}
```

```
$ CT_CORE_DIR=$PWD/lib/core <ct> build /tmp/pt.ct -o /tmp/pt.bin
/tmp/pt.ct:4:1: error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout'; ...
```

## 影响

- `test/ast/lang32_r2.sh` → `F1 paren_t` 用例红
- `test/ast/lang32_t.sh` → `ct build format` 用例红
- `test/ast/lang35_print.sh` → 部分用例红

## 基线确认（非 SH-224 引入）

在 v1.9.0 发布编译器（`CTC_VERSION "1.9.0"`，不改任何源码）上跑同一探针，报**同一个错**：

```
$ CT_CORE_DIR=$PWD/lib/core ./.temp/m2/v190/ct build /tmp/pt.ct -o /tmp/pt2.bin
/tmp/pt.ct:4:1: error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout'; ...
```

`git stash` 掉全部 SH-224 改动后跑 `selfhost/check-all.sh`：AST 段 `1908 passed, 1 failed`，失败项即 `lang32/r2`。

## 待查方向（未定，需 REG/ARCH 判定）

1. `ct_str_stdout` 是否存在于 `lib/core` 的 shim prologue？若存在，`println_to` 路径为何没把它带进来；
2. strict C boundary 的白名单（`<base>.shim.h` 声明 / `.m.ct` 映射）是否需要显式登记 `ct_str_stdout`；
3. 是否有调用路径（如 `println_to` 直写流）绕过了 `Str`/`String` 单元的 include 链。

## 验收

| # | 判据 |
| --- | --- |
| A1 | 上面的最小复现 `ct build` 退出码 0，产物运行输出 `x 1` |
| A2 | `test/ast/lang32_r2.sh` / `lang32_t.sh` / `lang35_print.sh` 在**基线编译器**上由红转绿（不是靠放宽断言） |
| A3 | shim 边界修复带负例：构造一个仍引用未声明函数的探针，确认 boundary 检查仍会红（防止修复变成"关掉检查"） |

## 备注

SH-224 在 2026-12-22 改造 `.format()` 发射形态时，把 `lang32_t` / `lang35` 里断言旧 `ct_str_alloc` + `ct_str_append` 形态的那几条更新为断言 `ct_str_format`；本卡只跟踪 `ct_str_stdout` 这一条独立缺陷，与发射形态变更无因果关系。

## 红证（DEV，2026-12-24）

契约依据：`docs/language-spec.md` §4.82 明文「标准流句柄 `ct_str_stdout()` /
`ct_str_stderr()`（返回 `void *`），strict 下无需 include」——因此「待查方向（未定）」
由规范直接裁决：实现未把这两个句柄列进 strict 调用的内置 IO 例外，是缺陷不是设计分歧。

新增 `test/ast/sh226_stdout_handles.sh`（strict 默认下 `println_to(ct_str_stdout())` /
`print_to(ct_str_stderr())` 须编译运行；未声明 C 函数仍须被拒的负例）。

`baseline: ef977d3a6`：

```console
$ sh test/ast/sh226_stdout_handles.sh .temp/sh229/ct-new
FAIL sh226: the strict boundary refused the standard-stream handles: probe.ct:4:1:
  error: a strict C boundary forbids a call to undeclared function 'ct_str_stdout'; ...
ok   an undeclared C function is still refused
sh226_stdout_handles: 1 passed, 1 failed
exit=1
```
