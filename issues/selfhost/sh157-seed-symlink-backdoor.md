# SH-157 · seed 符号链接后门与 `*.c` glob 编译

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / seed / supply chain |
| 严重度 | **Critical** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-1 |

## 现象

- `check-seed.sh` 的 `seed_files()` 用 `find -type f`，**忽略 symlink**；
- `compare_seed_tree` 也看不到 symlink；
- 但 `cc "$seeddir"/*.c` 与 `seed-ct.sh` 的 `"$seed"/*.c` **会编译 symlink**。

攻击者可在 `bootstrap/ct-ast/` 放：

```sh
ln -s .hidden_payload zz_backdoor.c
```

manifest、name-set 检查均通过，constructor 后门进入 `ct`。

## 修复

- 拒绝 `bootstrap/ct-ast/` 下任何非普通文件；
- 编译使用 manifest 校验后的**显式文件列表**，不用 `*.c` glob；
- 覆盖 `check-seed.sh`、`seed-ct.sh`、`install.sh`；
- 对 hidden/extra 文件也 fail closed。

## 验收

- symlink `.c` 负例：manifest 检查红；
- 非普通文件/隐藏文件负例；
- 正常 seed 两轮逐字节；
- `check-all`/seed 绿。

## 关联

- CWE-59 / CWE-345。
