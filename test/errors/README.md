# `test/errors`：负例语料（TEST-28 驱动）

本目录是 61 组 `.ct` + `.expected-err` 负例。它们最初由 L0（`ctc`）驱动；
L0 随 SH-119 S3 退役后，驱动随 `test/run.sh` 的 L0 段一起消失，目录变成
「有夹具、无驱动」（[TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) FR-03）。
本目录现在由 [`run.sh`](run.sh) 驱动，分为两组：

| 组 | 数量 | 判据 |
| --- | --- | --- |
| active | 35 组 | 当前 ct-ast 必须非 0 退出，且输出 `<path>:<line>:<col>: error: ...`，其中包含 `.expected-err` 最后一条非注释行 |
| retired | 26 组 | 当前 ct-ast 已接受该构造，或当前诊断与原规则无关（级联错误）；逐条理由在 [`retired.tsv`](retired.tsv) |

retired 夹具**保留在树内**：它们是 L0 的历史证据，删除会丢失“当时拒绝什么”
的记录；`run.sh` 会统计并报告它们，不做静默跳过。新增 active 夹具时不要往
`retired.tsv` 里塞条目来凑绿：只有「当前编译器接受」或「诊断已与原规则无关」
才允许退休。

## 运行

```sh
sh test/errors/run.sh <ct-ast>
```

`check-ast.sh` 在 seed 构建出 ct-ast 后调用本驱动（gate 8 的一个断言），
所以 `bash selfhost/check-all.sh` 会覆盖它。驱动本身也有负例：
[`selftest.sh`](selftest.sh) 用 `CT_ERRORS_DIR` 建三个临时语料，证明
「编译器接受的程序」「stderr 里没有的固定行」都会让驱动变红。驱动只读
夹具、不写产品：

- `CT_C_BOUNDARY=allow`：夹具写于 strict 边界成为默认之前，统一放开，
  让断言只针对语义诊断；
- `CT_CORE_DIR=lib/core`：与其它 ct-ast 夹具一致；
- 每次运行在 `$TMPDIR` 下建临时目录，退出即删。

## 与 `.expected-err` 的关系

`.expected-err` 只有一条稳定断言：最后一条非 `#`、非空行。注释行可以保留
历史说明；路径、行号、列号由驱动按形状校验，不写死在夹具里。诊断文案变化
时更新该行，并在提交正文说明为什么这是文案迁移而不是放宽判据。
