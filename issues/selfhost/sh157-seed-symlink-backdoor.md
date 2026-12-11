# SH-157 · seed 符号链接后门与 `*.c` glob 编译

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / seed / supply chain |
| 严重度 | **Critical** |
| 状态 | **verified** |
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

## 处置（DEV，2026-12-11）

`fixed` 主张，红提交 `c3f1ca528`（baseline `642ec54fa`），实现
`c20e08dcc`，seed 重钉与版本 `v1.7.5` 在 release 提交。

- 根因：`check-seed.sh` 的 `seed_files()` 用 `find -type f`（符号链接不算
  普通文件，被跳过），`seed-ct.sh` 的 `astsrc`/`build` 与 `install.sh` 却用
  `"$dir"/*.c`（shell glob 跟随符号链接）。`ln -s .hidden_payload zz.c`
  因此不改变任何 seeded 字节、manifest 与名字集合，链接目标仍被编译进
  `ct`；同一 glob 也看不见隐藏 `.c`，并会放过额外的普通 `.c`。
- 修复：新增 `selfhost/seed-files.sh`，统一定义 seed 内容——真目录、每个
  直接子项必须是普通文件（symlink/目录/FIFO/socket/设备拒绝）、名字不得
  隐藏且必须是安全的 `.c`/`.h`、manifest 恰好列出这些文件且 digest 相符。
  `check-seed.sh` 在**任何编译之前**校验，失败即红且不构建；三个入口与
  `check-ast.sh`、`test/run.sh`、security 的 ASan 编译器、`make-dist.sh`、
  `gen-seed.sh` 全部改用校验后的显式文件列表，删除 `"$dir"/*.c` glob。
  `check-seed.sh` 新增第 6 组负例：symlink、FIFO、目录、隐藏 `.c`、
  额外文件各红，干净 fixture 作正控制；`test/security/run.sh` 新增 SEC-19
  同时覆盖 `seed-ct.sh astsrc` 与 `install.sh` 的编译前拒绝。
- 边界：正常 seed 的 123 `.c` + 125 `.h` 字节与两轮重建不变；用户语法、
  C ABI、`ABI_VERSION`、诊断码与生成物结构不变。

红证：

```console
$ bash test/security/run.sh
PASS SEC-18
EXPECTED-FAIL SEC-19 (seed-ct.sh materialised a seed that contains a symbolic link)
security probes: 11 PASS, 1 EXPECTED-FAIL
exit=1

$ find <fixture>/bootstrap/ct-ast -maxdepth 1 -type f -name '*.c'
main.c
$ cd <fixture>/bootstrap/ct-ast && echo *.c
main.c zz.c
$ SEED_CT_ROOT=<fixture> sh selfhost/seed-ct.sh astsrc out   # exit 0
$ cat out/zz.c
int zz_payload(void) { return 0; }
```

绿证：

```console
$ bash test/security/run.sh
PASS SEC-19
security probes: 12 PASS, 0 EXPECTED-FAIL
security probes: OK

$ bash selfhost/check-seed.sh
ok   seed: only regular .c/.h files, no hidden/extra entry, 123 .c + 125 .h pinned by the manifest
ok   round 1: the seed rebuilds ct-ast byte-identically
ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
ok   negative: a symbolic link named zz.c is refused
ok   negative: a FIFO named zz.c is refused
ok   negative: a directory named zz.c is refused
ok   negative: a hidden file .zz.c is refused
ok   negative: an extra file notes.txt is refused
ok   negative: an extra file zz_extra.c is refused
check-seed: OK

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

版本 `CTC_VERSION 1.7.5`，seed 重钉；goldens 33/33、emit 4/4、pkg、
security、`check-sanitizers` 见交付报告。按派工指令未 push、未打 tag。
