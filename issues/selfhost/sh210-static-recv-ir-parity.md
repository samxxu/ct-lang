---
id: SH-210
title: "③ static-call 接收者物化的 AST/LIR 双路径 parity 缺口"
status: open
area: selfhost
severity: P2（当前仅内部影响：ct-ast 源改用入口绑定形态绕开；语言面用户代码可复现）
opened: 2026-12-14
confirmed-by: 本会话 REV 席位（单会话偏离，S7 开工自验）
窗口: OO S7 线随批清（发现于 S7 子批2 自验；源已规避，parity 不变式 SH-131 收口前必清）
---

# SH-210 · static-call 接收者物化的双路径产物差异

## 现象（S7 子批2 首验，`/tmp/wt-s7/e5.log` 轮）

ct-ast 源使用 `Parser::get()->ct_parse_x(...)` 链式形态时，
`test/ir/run.sh` 自举 parity 检查红：

```console
$ bash test/ir/run.sh <ct-ast>
FAIL ir: self-host tree differs under --ir=on
# Driver.c:618 基线  return ct_grammar_Parser_ct_parse_fail(ct_grammar_Parser_get(), msg);
# Driver.c:618 --ir=on return ct_grammar_Parser_ct_parse_fail(_ct_tmp417, msg);
```

AST 路径内联接收者调用，LIR 路径物化为 `_ct_tmpN`——26 个站点两侧字节不一致。

## 影响

- 语言行为两者皆正确（单次求值成立），仅破坏 SH-131 自举逐字节不变式；
- ct-ast 自身源已规避（S7 子批2 用函数入口 `struct Parser *p = get();` 绑定形态），
  用户代码写链式仍会命中。

## 修复方向（候选）

1. AST 路径对齐：接收者 N_MCALL+text4 在 AST 输出器同样走 hoist_receiver_now 具名（
   推荐——与 v1-PH-7 实参位行为一致）；
2. LIR 路径回退：接收者不物化直接内联（违背 ③ 设计初衷，不取）。

## 验收

- `bash test/ir/run.sh` 17/17（含链式形态进 ct-ast 源后）；
- 复现夹具：`test/ast/sh182_static_recv.sh` 增补 `--ir=on` 字节对照断言。
