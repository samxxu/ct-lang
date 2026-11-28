---
id: SH-124
title: "ct 接受 cast 到 struct/未知类型并 emit 非法 C，ct check 仍 rc=0"
status: open
area: selfhost
severity: P1
opened: 2026-11-28
confirmed-by: battle/string-cast-1
---

# SH-124 · struct/未知类型 cast 被静默接受

## 来源

[battle/string-cast-1](../../battle/string-cast-1/verdict.md)；v1.2.0 实测。

## 现象

```ct
String t = (String)v;     /* v: Str */
Str u = (Str)s;           /* s: String */
```

- parser 接受任意 type text 的 cast；
- `ct compile` rc=0，发射 `(struct String)(v)`；
- cc 报 `used type 'struct String' where arithmetic or pointer type is required`；
- `(NoSuchType)n` 也被接受；
- `ct check` / `ct check --types` 均 rc=0。

## 期望

- 非标量 cast 在 ct 层硬错；
- 未知类型 cast 硬错；
- String/Str 的 cast 不在本缺陷中“实现语义”；见 battle 判决（不做 cast 糖）；
- 负例覆盖：struct cast、未知类型、`(String)String` 同 struct（若语法保留也必须明确语义）。

## 验收

- `ct compile` 对上述 cast rc!=0，不落 `.c`；
- 诊断指向 cast 的 `(` 或类型；
- `ct check`/`--types` 一致；
- 不改变现有标量 cast 行为；golden 不变。

## 范围

P2；类型/诊断修复，不涉及 String/Str 转换语义。

## 处置方案（REQ，2026-11-28，未实施）

### 原则

**只做拒绝，不实现 String/Str cast 语义。**  
`(String)str`、`(Str)string` 仍然不是转换语法；转换继续用 `.as_str()` / `.to_string()`。

### 修复层次

1. **Parser 早拒绝（主）**
   - `Expr.h.ct` 的 cast 分支拿到 `tbuf` 后、创建 `N_CAST` 前，分类目标：
     - 标量 / 指针 / 函数指针 / enum → 允许；
     - `struct` / `union` / 数组 / 函数 → 硬错；
     - 未知类型 → 硬错。
   - 诊断位置：cast 的 `(` 或类型名；文案例如：
     - `a cast target must be a scalar or pointer type, got 'struct String'`
     - `unknown type 'NoSuchType' in cast`
   - 不依赖 `--types`；`ct compile` 也必须红。

2. **类型别名解析（S2）**
   - `String` / `Str` 是 typedef/内置别名，不能只 grep `struct`；
   - 用类型表把 `String` 解析到 `struct String`，再判定非标量；
   - 不改变现有标量 cast 的解析/发射。

3. **Emitter 防守（S3）**
   - 即使 parser 漏洞，`EmitExpr.h.ct` 的 `em_expr_cast` 也不得 emit `(struct X)(...)`；
   - 发现非标量直接 `fail`，不落 `.c`。

### 负例

- `(struct S)x`、`(union U)x` → 硬错；
- `(String)str`、`(Str)string`、`(String)String` → 硬错；
- `(NoSuchType)x` → 硬错；
- 正例：`(int)x`、`(char *)p`、`(enum E)e`、函数指针 cast 不回归；
- `ct check` / `ct check --types` / `ct compile` 三入口一致。

### 验收命令

```sh
ct compile test/ast/errors/cast_struct.ct -o /tmp/cast.c   # rc!=0，无文件
ct check --types test/ast/errors/cast_unknown.ct           # rc!=0，位置在 cast
ct compile test/ast/p_cast_scalar.ct -o /tmp/scalar.c      # rc=0
bash selfhost/check-ast.sh
python3 test/docs/check-docs.py
```

### 不做什么

- 不新增 `(String)` / `(Str)` 转换语义；
- 不放宽到 C++ 式 struct cast；
- 不改标量 cast 的生成物。

## 排期（REQ，2026-11-29）

- Owner：DEV；复验：VERIFY/REV。
- 位置：**v1.2.0 tag 前置 S0**，先于 SH-123/SH-94；完成前不 tag。
- 切片：parser 分类 → 别名解析 → emitter 防守；每片独立提交/回退。
- 门禁：`ct compile`、`ct check`、`ct check --types` 三入口一致；标量 cast 正例不回归；`check-docs` 绿。
