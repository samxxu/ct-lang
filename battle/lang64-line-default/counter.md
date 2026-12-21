# 反对席（REQ）

采 B：LANG-64 的目标是“调试器可定位”，如果默认不发射，用户体验不到；应一次性重 pin 全部基线并把 lang53 阈值调整到合理值。

## E1

```console
$ grep -c '#line' <ct-new2> --line 输出
3
```
默认构建也发射锚点（`line_mode` 默认 1）。

## E2

- `test/ast/lang53_compile.sh:37`：单文件行数上限 170，插入锚点后 938 行。
- `test/probes/p85_corpus_sha.tsv:1`：全语料基线。
- **不利于己方**：A 的默认输出稳定可直接由既有 corpus 断言证明。

## E3

若采 B，必须重签 corpus、i2、range、codegen 与 lang53；否则 check-all 红。

## E4

B 的代价是六个基线与一个体积阈值同时改动，回滚粒度差；A 可以随时打开。

## E5

主张席的“默认稳定更重要”成立，但 A 会让 LANG-64 事实上不生效，除非同时把 `--line` 写进调试文档。
