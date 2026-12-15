---
id: SH-210
title: "③ static-call 接收者物化的 AST/LIR 双路径 parity 缺口"
status: verified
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
- 复现夹具：`test/ast/sh182_static_recv.sh` 增补字节对照断言（口径修正：
  单文件路径默认即 LIR，oracle 是 `CT_LIR=0`，不是 `--ir=on` 打印开关）。

## 处置（DEV，2026-12-14）

- 根因：`emit/EmitWriters.h.ct` 的 `em_mc_aux11`（静态方法调用发射器）缺
  `em_mc_aux9` :5355 同款的 text3 具名短路——hoist 扫描给接收者命名后，
  外层调用点 `emit_expr(receiver)` 经 aux 11 分派**早于** :4998 的通用短路，
  把 `ct_P_get()` 原样内联重发：`_ct_tmp0` 被声明却不用（unused-variable），
  静态调用**求值两次**。不是格式差异，是 AST 预言机路径的求值语义缺陷。
- 修复：`em_mc_aux11` 头部补 `text3 && n != fails.raw_call` 短路（发射具名
  临时量），与 Phase 31 O3 / SH-110 不变式对齐；`emit_hoists` 声明自身的
  原始发射由 `fails.raw_call` 豁免，行为不变。
- 红绿：红提交 `test(ast): sh210 红`（baseline `6a1582b63`，
  `rc=1, "FAIL SH-210 AST path diverges from LIR"`）；实现提交后
  `sh test/ast/sh182_static_recv.sh <ct-ast>` 2/2 OK，
  r2 夹具 `CT_LIR=0` 与默认产物 `diff` 逐字节一致。
- 全链（seed 两轮 / check-ast / test/ir）在收口批贴原始输出；本卡随 v1.7.12
  fix 入库，待 REV 复核转 verified。


## REV 复核（2026-12-15，本会话 REV 席位，单会话偏离）

- 独立复现：同 `ct v1.7.15` 跑 `test/ast/sh182_static_recv.sh` 含 SH-210 组 → OK；`CT_LIR=0` 与默认 LIR 产物对 r2 夹具逐字节一致、单次求值。- 回滚抽验：`git revert -n 4c5182cf5` 后 aux11 守卫移除、abort 后恢复（单批可 revert）。转 verified。
