# 主张席（DEV）

修 `source_audit.py` 的 diff 模式：判定“新增 goto”时比较的是**语句指纹**（去掉空白后的 `goto` 语句文本），而不是“行是否在 diff 里”。同一函数内同一条 goto 语句前后都在 → 不算新增。

## E1

```console
$ git diff -U0 selfhost/ct-ast/grammar/ExprSubscript.type.ct
@@ -875 +875 @@ oom:
-            if (source::TextNs::cat(&buf, &cap, "$") != 0) goto fail;
+            if (source::TextNs::cat(&buf, &cap, "__") != 0) goto fail;  /* LANG-65: not `$` */
```

```console
$ python3 tools/gates/source_audit_gate.py --ct <ct>
source_audit: 571 H finding(s), 0 over baseline
source_audit: 4 H finding(s), 4 over baseline
H5/... : new goto; use defer/errdefer or a state machine exception
```

## E2

- `tools/gates/source_audit.py` 的 diff 模式：`failures = [(f["path"], f["rule"], 0, 1) for f in rows if in_diff(f, changed)]`（第 495 行附近）。
- `selfhost/ct-ast/grammar/ExprSubscript.type.ct:875`、`semantics/TraitSlot.type.ct:190`、`emit/EmitWriters.h.ct:8706`、`tir/TBuilder.type.ct:3010`。
- **不利于己方**：全树 ratchet 已经按 (path, rule) 计数，diff 模式若改用指纹，需要新的一段逻辑与负例。

## E3

若采 A，LANG-65 的 4 行替换应转绿，同时新增 goto 的负例仍红。

## E4

A 只改 diff 模式的一段判定；B（改实现写法，例如把分隔符抽成变量）已验证仍被同一判据挡住（我把注释移出 goto 行、把常量提前，仍是 4 红），因为 diff 模式只看“行是否被改”。

## E5

反对席会说“改门禁风险大”。但当前判据把**任何**字符串常量替换都判成新增 goto，属误报；误报会持续阻塞无关任务。
