# 反对席（REQ）

采 **A**：卡的原始诉求是「archive 只导出 `.abi.h` 声明的符号」，这才是可机械验证的 ABI 定义；`nm` 超集让内部符号事实上可用，属于隐性契约。

## E1

```console
$ bash test/ast/sh161_lib_abi_surface.sh <ct>
ok   every .abi.h export exists in the archive
```

## E2

- `docs/package-guide.md:254`（`nm` 超集合法）。
- `test/modules/p39_lib/expected.internal`（120 行内部符号基线）。
- **不利于己方**：A 会推翻 D-038 §2.5 与 p39 基线，属于契约级变更，需要用户签字。

## E3

若采 A，必须一次性重签 p39 r3/r4/r5 与 lib_contract，并改文档。

## E4

A 的改动面是 ABI 语义 + 5 组基线 + 文档；C 是两处小的发射修正。

## E5

主张席的「会打断既有消费者」成立；但隐性契约本身就是风险。
