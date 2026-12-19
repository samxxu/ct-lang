# battle/s3-w-facts-gap 反对席（REQ）

## 立场

S1 facts 已经 REV 复核通过；S3 的目标是把 W 规则建立在既有 facts 上，不应为了规则实现无限扩 schema。若既有 facts 不足，应缩小 S3 或延后相应规则，而不是在 S3 内重新打开事实层。

## E1 命令与原始输出

```console
$ grep -n "新增节点" docs/decisions/D-070.md
121:- 新增节点/字段升 schema minor；
```

```console
$ python3 - <<'PY'
import json
d=json.load(open('.temp/rev2-facts.json'))
print('switch', sum(1 for u in d['units'] for n in u['nodes'] if n.get('kind')=='switch'))
print('if', sum(1 for u in d['units'] for n in u['nodes'] if n.get('kind')=='if'))
PY
switch 45
if 16126
```

## E2 锚点

- `docs/decisions/D-070.md:15`：selected nodes 只含规则需要的 AST 结构（反对席认为这要求规则先接受现有事实粒度）。
- `docs/decisions/D-069.md:27`：规则在 `source_audit.py` 读 JSON。
- **不利于己方**：`docs/decisions/D-070.md:121` 明确允许新增节点/字段升 schema minor；完全禁止扩展缺乏依据。

## E3 可证伪预测

若现有 facts 足够，S3 应能只用现有字段实现 W1/W3/W5/W6；实际条件/判别式 fields 全为 0，说明该假设不成立，需要显式缩小或事实扩展。

## E4 代价量化

- 缩小 S3 会留下 W1/W3/W5/W6 未实现，需要后续重排；
- 允许 additive facts 会增加一次事实层改动与 S1 回归，但不改既有字段语义；
- 用源码正则替代 facts 会违反 D-069:27/29，代价更高。

## E5 对主张席最强论点的 steelman 回应

主张席指出逐节点 facts 为 0，规则无法凭空获得判别式；这个事实证据成立。反对席接受它，但要求扩展必须是 **可验证、additive、schema-minor、规则仍读 facts**；否则应记录为 deferred，不得在 S3 假称 W 规则完成。
