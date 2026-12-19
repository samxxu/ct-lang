# battle/s3-w-facts-gap 裁决（EDITOR）

判决：**允许以 additive / schema-minor 方式扩展 ct-audit/v1 的 selected node facts**，用于 S3 的 W1/W3/W5/W6；不得改既有字段语义、不得把规则写进编译器、不得用源码正则/第二 parser 替代 AST facts。W2/W4 可先用现有 facts 实施；补 facts 的提交必须保留 S1 facts 夹具全绿并记录 schema minor。

## 理由

- E1 实测：switch/if/for/while 的 fields 填充数为 0，W1/W3/W5/W6 无法仅凭现有 facts 判别；
- D-070:121 明确「新增节点/字段升 schema minor」，因此 additive 扩展不违反已签收 schema；
- D-069:27 要求规则在外部读 JSON，D-069:29 要求单 parser；扩展事实层比源码正则更符合边界；
- 反对席的治理要求成立：不得借 S3 重开既有字段语义；新增字段需带 S3 正/负例与 S1 回归。

## 后续

1. W2/W4 可直接按现有 facts 推进；
2. 为 W1/W3/W5/W6 补最小 selected-node fact 字段（schema minor）；
3. S3 报告明确记录 additive 字段、S1 回归与 W 规则正负例；未完成项不得签完成。
