# 反对席（REV）

采 B：不改门禁，改为把 `$`→`__` 的替换放在**另一个文件/函数**完成，或先重构这 4 处 goto 为 defer 风格，再改常量。

## E1

```console
$ python3 tools/gates/source_audit_gate.py --ct <ct>
source_audit: selfhost/ct-ast/grammar/ExprSubscript.type.ct/H5 1 > baseline 0
source_audit: selfhost/ct-ast/semantics/TraitSlot.type.ct/H5 1 > baseline 0
```

## E2

- `tools/gates/source_audit.py:495` 的 diff 判定。
- `selfhost/ct-ast/grammar/ExprSubscript.type.ct:875`。
- **不利于己方**：B 需要先做 4 处 defer 化重构，改动面比 A 大，且会牵动同一批函数的行为验证。

## E3

若采 B，LANG-65 仍可收口，但会被一次额外的重构任务拖长。

## E4

B 的额外成本是 4 处控制流重构 + 对应红证；A 的成本是一段门禁逻辑 + 1 个负例。

## E5

主张席的“误报持续阻塞”成立；但门禁放宽需要更硬的负例证明不放过真新增。
