# 主张席（DEV）

采 **C**：保留「`.abi.h` 是唯一 ABI」的既有契约，只补两处真实缺口——`.abi.h` 自包含（前向声明 + `<stddef.h>`/`<stdint.h>`）与私有布局泄漏检查。不把 `nm` 面收窄，也不改私有类型规则。

## E1

```console
$ grep -n 'nm -g 面 ⊋ 导出面' docs/package-guide.md
254:- 归档里还会出现 `Str_*`、vtable 等**内部符号**；`nm -g` 面 ⊋ 导出面，**只有 `.abi.h` 的声明是 ABI**。不要把 `nm` 输出当公开契约。
```

```console
$ bash test/ast/sh161_lib_abi_surface.sh <ct>
ok   every .abi.h export exists in the archive
ok   .abi.h compiles standalone
skip a private type in the export signature (SH-161 clause 2 blocked on D-038)
sh161: 5 passed, 0 failed
```

## E2

- `docs/decisions/D-038.md:37`、`docs/decisions/D-038.md:46`。
- `test/modules/p39_lib/lib.h.ct`（`struct Point` 私有 + `point_x` 导出）。
- **不利于己方**：C 不能消除「内部符号可被 `nm` 看到」这一事实，只强调它不是契约。

## E3

若采 C，p39 与 lib_contract 基线全部不变；`.abi.h` 自包含性可用独立编译夹具断言。

## E4

A 要改 ABI 语义并重签 5 个以上基线；B 零改动但不修真实缺口；C 只需补前向声明与头文件包含。

## E5

反对席会说 C 回避了卡的原始诉求。但卡的诉求前提（`nm` 面必须是 ABI）与契约相反，且 A 会打断既有消费者。
