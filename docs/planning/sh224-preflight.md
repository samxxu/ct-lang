# SH-224 预检（模板 `.format()` 单分配）

- 日期：2026-12-20
- 任务卡：[SH-224](../../issues/selfhost/sh224-template-format-single-alloc.md)
- 状态：DEV 预检，红证已录；实现待做

## 红证

```console
$ sh test/ast/sh224_format_single_alloc.sh .temp/m2/ct-c15
FAIL sh224: generated C has no ct_str_format call
```

当前 `.format()` 仍发射 `ct_str_alloc` + 多个 `ct_str_append`/`ct_str_append_*`；目标形态为
`Str` 视图片段数组 + 一次 `ct_str_format(parts)`（`len=-1` 哨兵），运行时无字符串类型分支。

## 计划

1. `lib/core` 手写 C：`ct_str_format(const struct Str parts[])`，sizing → 单 malloc → 一趟 memcpy；
2. 发射器将 `emit_format` 改为生成 `const struct Str parts[]`（字面段 `ct_str_lit`、`Str`/`String` 零拷贝视图、`char *` 一次 `strlen`、标量栈缓冲 helper）；
3. `test/ast/sh224_format_single_alloc.sh` 接入 check-ast 前先完成 A1/A3/A4，golden 按 D-48① 重 pin；
4. 保留 `ct_str_append`/`ct_str_append_int`（其他调用方仍用）。

## 约束

- 依赖 SH-165 已完成；与 SH-225 同批，先 API 后格式化发射。
- 窗口约束：原排期最早 02-04；本次按 USER“继续推进”指令提前进入预检/红证阶段。
