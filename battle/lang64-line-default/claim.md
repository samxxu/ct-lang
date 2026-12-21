# 主张席（DEV）

采 A：`#line` 函数锚点只在 `--line` 显式开启时发射；默认输出与现状逐字节一致，基线零改动。

## E1

```console
$ bash test/ast/lang64_line_mapping.sh <ct-c22>
FAIL lang64: every function entry is anchored on its .ct line
  main: want 11 got 1
```

插入锚点后的临时编译器：

```console
$ bash test/ast/lang64_line_mapping.sh <ct-new2>
ok   every function entry is anchored on its .ct line
lang64: 3 passed, 0 failed
```

## E2

- `docs/decisions/D-098.md:1` 方向 H：漂移 p95 目标 0。
- `test/probes/p85_corpus_sha.tsv:1`：生成 C 逐字节基线。
- `test/ast/lang53_compile.sh:37`：单文件行数预算 170。
- **不利于己方**：`line_mode` 目前默认 1（`selfhost/ct-ast/build/Module.h.ct:3112`），所以“显式开启”需要先改默认或让锚点跟随 `line_force`。

## E3

若采 A，默认构建的 corpus manifest 不变，`--line` 下新夹具 3/3。

## E4

A 只需读 `line_force` 与 `line_mode` 的组合判定，改动面 1 处；B 要重签全语料 + i2/range 归一化 + codegen goldens + lang53 阈值，改动面跨 6+ 夹具。

## E5

反对席会说“默认就该有调试映射”。但 `--line` 已是既有开关，调试场景显式开启即可；默认输出稳定对 seed/corpus 更重要。
