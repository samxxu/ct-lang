# battle/s3-w-facts-gap 主张席（DEV）

## 立场

允许 S3 在 **不破坏现有 schema 字段语义** 的前提下，对 `ct-audit/v1` 的 selected `nodes` 做 additive facts 扩展，以补齐 W1/W3/W5/W6 需要的判别式/条件/循环事实；W2/W4 可先用现有 fields 实施。规则仍留在 `tools/gates/source_audit.py`，不引入第二套 parser。

## E1 命令与原始输出

```console
$ python3 - <<'PY'
import json
d=json.load(open('.temp/rev2-facts.json'))
for k in ['switch','if','for','while']:
 xs=[n for u in d['units'] for n in u['nodes'] if n.get('kind')==k]
 print(k, len(xs), 'fields-filled', len([n for n in xs if n.get('fields')]))
PY
switch 45 fields-filled 0
if 16126 fields-filled 0
for 1734 fields-filled 0
while 1097 fields-filled 0
```

## E2 锚点

- `docs/decisions/D-070.md:121`：新增节点/字段升 schema minor（支持 additive 扩展）。
- `docs/decisions/D-069.md:27`：H/W/R 规则在 `tools/gates/source_audit.py`，读 JSON（不在编译器写规则）。
- **不利于己方**：`docs/decisions/D-069.md:29` 禁止第二套 parser/typechecker；因此 fact 扩展必须走既有 compiler/model 路径，不能用外部正则 parser 冒充。

## E3 可证伪预测

若允许 additive facts 扩展：S3 可在不改 D-070 既有字段语义、且不加源码正则 parser 的前提下，为 W1/W3/W5/W6 提供判别条件；若无法在不破坏既有字段/不改规则位置的情况下补齐，则本主张不成立，应缩小 S3 或延后。

## E4 代价量化

- 需要改 compiler facts/model 或既有 S1b enrichment 一层，并补 S1 回归测试；
- 不改变已发布的 S1 schema 字段含义；新增字段走 schema minor，预计比 S3 规则本身多做一轮验证；
- 不补 facts 的替代方案是用源码正则/第二 parser，违反 D-069:27/29。

## E5 对反对席最强论点的 steelman 回应

反对席可能指出：S1 已由 REV 复核通过，S3 不应借规则需求重新打开 S1 facts。这个治理顾虑成立；因此本席只要求 **additive、schema-minor、不能改既有字段语义** 的扩展，并接受 S1 夹具/REV 回归作为前置；如果 REQ 认为连 additive 扩展也不允许，则应明确缩小 S3 并记录剩余 W 规则为 deferred，而不是用源码正则硬凑。
