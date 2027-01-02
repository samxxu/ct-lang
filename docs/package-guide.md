# 包作者指南

> 中文 · [English](package-guide.en.md)
>
> 状态：v1（Phase 18.1 初稿，2026-11-02；2026-11-21 按 v0.88.1 复核；2026-11-28 按 v1.2.0 补 `c-boundary` / `leaks` 与 D-032 包根口径）。工具实现见
> [`selfhost/ct-ast/tool/pkg/`](../selfhost/ct-ast/pkg/)；binding 写法见
> [test/bindings/README.md](../test/bindings/README.md)；首批官方包见
> [phase18.md](phases/v0-PH-18/card.md) 的 18.3–18.5。

---

## 目录

- [0. 三个角色：消费者 / 发布者 / 索引](#0-三个角色消费者--发布者--索引)
- [1. 一个包长什么样](#1-一个包长什么样)
- [2. `ct.pkg` 的键](#2-ctpkg-的键)
- [3. 命名与依赖版本范围](#3-命名与依赖版本范围)
- [4. 消费](#4-消费)
- [5. C ABI 静态库（`ct build --lib`）](#5-c-abi-静态库ct-build---lib)
- [5.2 trait 方法的 C ABI 适配（v1.4.0）](#52-trait-方法的-c-abi-适配v140)
- [6. 常见失败](#6-常见失败)
- [7. 现状契约与陷阱（改契约前必读）](#7-现状契约与陷阱改契约前必读)
- [8. v1 迁移：`ct migrate`](#8-v1-迁移ct-migrate)

## 0. 三个角色：消费者 / 发布者 / 索引

| 角色 | 你是谁 | 入口 | 不该做的事 |
| --- | --- | --- | --- |
| 消费者 | 用别人的包 | `ct get` + `ct build`（`ct install` / `ct verify` / `ct update` / `ct migrate` 辅助） | 不把包源码复制进项目；不假设裸名能解析第三方 |
| 发布者 | 发布自己的包 | 本文件：`ct.pkg` + `ns-root` + 目录布局；发布脚本在 `ct-pkg/index` 仓的 `tools/package.sh` | 不自造清单键；不把 token 带进 `ct` |
| 索引维护者 | 让包可被 `ct get <pub>/<name>` 解析 | `ct-pkg/index` 仓的索引生成器与 CI | 不在客户端扫描组织；不手改生成物 |

三者职责与当前可解析范围见 [ct-pkg](ct-pkg.md)；索引字段与信任边界见 [ct-pkg-index](ct-pkg-index.md)。
包 API 怎么设计（对象式调用、能力寄生、①/②/③ 三层、资源与错误处理）见
[package-coding-conventions](package-coding-conventions.md)；本文件只讲清单与工具行为。

## 1. 一个包长什么样

> 包仓的发布、tag、release dispatch、digest 与索引接入规则（提案，待目标组受理）：
> [ct-pkg-package-maintainer-rules.md](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-package-maintainer-rules.md)。

包仓库的**根目录是包根**：`ct.pkg` 放在根，源码单元放在清单
`ns-root` 指定的子目录（`ns-root = .` 时单元与 `ct.pkg` 并列）。消费者拿到的 `-I` 是
`<store>/<publisher>/<name>/<version>/<ns-root>`，不再假设「包根 = 单元根」。

```text
hello/
├── ct.pkg          # 清单（唯一由工具强制的文件）
├── LICENSE         # 可选；工具不校验
└── src/            # ns-root，可换成别的相对目录或 .
    └── hello.h.ct  # 源码单元，可多个
```

源码单元遵守 [AGENTS.md](../AGENTS.md) §2 的「一单元一主类型」：

- `.h.ct`：`trait` / `struct` 声明、全局实例，以及 `pub fn` 函数——**`.h.ct` 可以导出函数**；
  std 把实现放在 `.ct` 只是风格选择；
- `.ct`：普通实现单元，不发布接口；需要跨单元导出的顶层函数仍要写在 `.h.ct` 里并标 `pub`；
- `.m.ct`：零成本静态映射，不产 `.c` / `.h`；
- binding 形式（`#include` 直通 + `map`）按 [test/bindings/README.md](../test/bindings/README.md)。

`pub` 的作用范围：顶层声明（顶层函数、`typedef`、`struct` / `trait` 与全局变量）由 `pub` 决定是否
跨单元可见；未标 `pub` 的顶层函数和全局只属于本单元。`impl` 里的固有方法**默认私有**——不进 `.h`、
定义发 `static`、跨单元调用报错；写 `pub` 才公开。`pub` 只允许出现在 `.h.ct` 单元的 `pub struct`
固有 `impl` 方法上，trait impl 的方法写 `pub` 是硬错（[language-spec §4.60](language-spec.md)，
Phase 42）。单元内私有 helper 既可以是不带 `pub` 的固有方法，也可以是 `.ct` 文件里的 `static`
自由函数。

### 单元目录 = 命名空间

单元声明了文件级命名空间，就必须坐在同名目录里：`namespace a::b;` 的单元位于 `<包根>/a/b/`。

```text
acme/
├── ct.pkg
├── acme/
│   ├── Uart.h.ct        # namespace acme;
│   └── uart.m.ct        # namespace acme;
└── examples/
    └── main.ct          # import acme::Uart;  无 namespace，不受目录规则约束
```

- 这是编译器的既有语义（D13 方案 A：只校验、不推导）。传 `--ns-root <包根>` 时，`ct build` 对每个
  声明了命名空间的入参单元检查目录，不符即报
  `namespace 'a::b' does not match the directory '...'`。
- 不带 `--ns-root` 时**不做**这项校验；`--ns-root` 只检查落在该根下的单元（根外文件静默跳过），
  所以自检要传包根、并把包内单元都作为入参。
- 没有 `namespace` 声明的单元不受目录规则约束（C 映射单元与 `.m.ct` shim 多属此类），它们的位置
  只由 `import a::b::Unit` 的解析路径决定。向这类单元补命名空间会改变其导出符号，属于破坏性变更。

## 2. `ct.pkg` 的键

行式清单：`key = value`，`#` 起注释，`dep` 可重复，未知键**忽略**（向前兼容）。

| 键 | 必填 | 含义 |
| --- | --- | --- |
| `name` | 是 | 包名，见 §3 |
| `publisher` | S1 起是 | 发布方；与 `name` 组成 `<publisher>/<name>`，store 路径的第一段；`local` 保留字 |
| `ns-root` | S1 起是 | 包内单元树根（相对包根，无 `..`，目录必须存在）；`-I` 指向 `<版本目录>/<ns-root>` |
| `version` | 是 | `x.y.z`（工具只解析前三位数字；预发布 / 构建元数据不纳入） |
| `dep` | 否，可重复 | 依赖，`name` 或 `name@range`；格式与 Phase 8 一致 |
| `c-boundary` | 否 | `strict` \| `allow`：本包单元的 C 边界策略。**缺键即 strict**（v1.2 起，不再有旧包 allow 窗口）；从 v1 lock 迁移的项目由 `ct migrate` 一次性写入 `allow`，显式键不被改写 |
| `leaks` | 否 | `warn` \| `error`：本包泄漏诊断与 `Box<X>` 字段直接环告警的级别（v0.82.0，D-012）。缺省 `warn`；`error` 让 `ct build` / `ct compile` 失败；与 `c-boundary` 无关 |
| `cflags` | 否 | 消费者编译该包时附加的编译选项，`ct install` 折进打印的命令 |
| `ldflags` | 否 | 链接选项（如 C 映射包的 `-lm`），同上 |
| `requires` | 否 | 对编译器版本的约束；**不满足时 `ct get` / `ct install` 失败**，`--force` 才降级为告警 |
| `licence` | 否 | 许可证标识（SPDX 风格，如 `MIT`）。**仅约定，工具不解析** |

S1 起 `publisher` + `ns-root` 是 store 与 lock v2 的必填身份；写 `ns-root` 不再被静默忽略。
**S7 后**：`publisher` / `ns-root` 是必填身份；缺失直接失败，不再退回 `vendor/`；
只缺一个、或 `publisher = local`、`ns-root` 为绝对路径/含 `..`/目录不存在时硬错。

包的 `.ct` 不写 `#include <stdio.h>`：`printf` 族由编译器**按直接调用补头**（语言规范 §4.67）；
需要 `syslog`/`open` 这类集合外的符号时，用 `.m.ct` 映射或在 shim 里声明。

`c-boundary` 由 `ct build` / `ct pkg check` 读取：`strict` 时包内 `.ct/.h.ct` 不得直接
`#include`、不得 `#ct-raw`/`extern`/函数式宏，出口是 `<base>.shim.h` 或 `.m.ct`；`allow` 保持旧行为。
**v1.2 起缺键即 strict**：新包写 `c-boundary = strict` 是显式声明，旧包在 `ct migrate` 时自动获得
`c-boundary = allow`（见语言规范 §4.66、本文 §8）。

**包根覆盖子树（D-032）。** `c-boundary` 与 `leaks` 共用同一套作用域：从单元所在目录**向上**找最近的 `ct.pkg`，该 manifest 即单元所属包的包根，其键作用于整棵子树；向上查找止于单元的**所属根**（`-I` 根或内置层根），不越过、不走到文件系统根。子目录自带 `ct.pkg` 时**以最近者为准**，父包的键不外溢到子包；找不到 manifest 或键时 `c-boundary` 为 strict、`leaks` 为 warn。内置层 `lib/core/ct.pkg` 因此覆盖含 `utf16/` 的整棵子树；`selfhost/ct-ast/ct.pkg` 与 `lib/core/ct.pkg` 是仓库内仅有的两处显式 `allow`，不是路径特判。消费者默认仍是 strict（[D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md)、[language-spec §4.66](language-spec.md)）。

`leaks` 由 `ct build` / `ct compile` / `ct check` 读取，与 `c-boundary` 同源解析（D-032；包根覆盖子树，父键不外溢；语言规范 §4.72）：`error` 时本包的
`potential leak` 诊断与 `Box<X>` 字段直接环告警升为构建失败，写任何 `.c` 之前退出；缺键、
未知值与旧包保持 `warn`。它不改变 `c-boundary`，也不改 `--debug-leaks` 的语义。

`cflags` / `ldflags` / `requires` 由 `ct install` 读取；`install` 把每个包的 `cflags` / `ldflags`
拼进**一条** `ct build` 命令，遇到不满足的 `requires` 直接失败（`ct install --force` 才继续，
并把原因打到 stderr）。`requires` 也在 `ct get` 里检查，且**发生在写 `ct.lock` 之前**：不满足时本次
`get` 失败、既有 `ct.lock` 一个字节都不改（`ct get --force` 才继续并告警）。

## 3. 命名与依赖版本范围

- 包名：`[a-z0-9][a-z0-9-]*`（小写字母、数字、连字符；不以连字符开头）。
- 包内源码命名遵循 [language-spec §5.1](language-spec.md)：函数 / 方法 `snake_case` 且动作动词开头，
  类型 `PascalCase`，任何位置不用小驼峰；libc 直映射（`printf` 等）保留原名。包 API 的命名判据
  （不重复宿主、缩写准入、数学记号）见 [package-coding-conventions CG-1](package-coding-conventions.md#1-命名)。
- `dep` 的范围沿用 Phase 8 子集：`^x.y.z`、`~x.y.z`、`>=` / `>` / `<` / `<=` / `=`、裸版本（精确）
  或 `*`，多个条件用空格表示 AND。省略 range 或写 `*` 时取最新版本；显式范围用
MVS（取满足范围的最低版本）。

## 4. 消费

官方包的身份是 `publisher = ct`，规范名 `ct/std`（锁行与 store 路径都是 `ct/<name>`）。本构建
**没有内置官方 pin 表**，也不按名字解析任何外部包；每个来源都必须显式给出。

解析规则（[D-010](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-010.md) 的 pin 部分已由本构建移除）：

| 输入 | 解析 |
| --- | --- |
| 裸名 `std` | **硬错**：没有解析器，诊断指向 git URL / 本地目录 / 显式索引 |
| `ct/<name>` | 必须显式索引（`--index` / `CT_INDEX`）；未提供即硬错 |
| `<pub>/<name>` | 必须索引 / URL / 本地目录；索引缺失即硬错 |
| 显式 URL / 本地目录 | 直连 |

命名包必须写 `publisher/<name>`，同名也不例外；`CT_REGISTRY` 不再是裸名的回落路径。
索引是纯文本、空白分隔的六字段行：

```text
name version publisher git-url tag sha256v2:<64 hex>
```

五字段旧行（`name version git-url tag sha256v2:<hex>`，无 `publisher`）**按行硬错**：请求命中即失败并
提示六字段，索引里其余六字段行不受影响（契约 v1，[D-014](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md) 第 5 条）；
生成端已停止产出。字段与信任模型见 [ct-pkg-index](ct-pkg-index.md)。

摘要按 `ct.lock` 的同一算法计算（按路径排序后把每个文件的相对路径与内容汇入单流 SHA-256）。
本地可用 `CT_INDEX=<file>` 或 `--index <file>` 指向任意纯文本索引。消费端与发布端（`package.sh`）
的完整契约见 [ct-pkg-get-contract](planning/ct-pkg-get-contract.md)。

### 4.1 信任模型：显式索引 / URL，无内置强校验

| 来源 | 信任来源 | 校验 | 失败行为 |
| --- | --- | --- | --- |
| 命名包 `ct/<name>`、`<pub>/<name>` | 调用方显式给出的索引 / URL / 本地目录 | 索引行的 `tag` + `sha256v2` 与拉到的内容比对；索引本身**无签名** | 索引不可读、缺行或摘要不符即硬错；不因缺索引回落到裸名 |
| 显式 URL / 本地目录 | 调用方写下的地址 | 直接按来源取内容，`ct.lock` 钉住摘要 | 地址不可达或摘要不符即硬错 |

- **没有内置 pin 强校验**：本构建不携带官方版本、tag 或摘要；要更强保证，用显式 URL，并让
  `ct.lock` 钉住摘要。
- **索引只是便利**：它集中 `name → url/tag/sha256` 的映射，不提供发布方身份签名。信任边界是
  「你选择的索引文件 + 你显式写的 `<publisher>/<name>`」。

```sh
ct get --index <file> ct/std@0.20.0   # 命名包：显式索引
ct get --refresh <spec>               # 丢弃 git 缓存并重新 fetch（缓存损坏时）
ct get <pub>/<name>@<range>           # 第三方：发布方限定 + --index/CT_INDEX
ct get <git-url>                      # 直接给来源
ct get ./path                         # 本地目录同样按清单的 publisher/ns-root 落 store
ct verify [--strict]         # 离线：v2 校验 store、v1 校验 vendor；--strict 拒绝 dir/v1
ct install                   # 离线：校验摘要与依赖覆盖，打印带 store ns-root 的 ct build 命令
ct migrate                   # 离线：把 vendor/ 搬进 store，重写 v2 lock（保留版本/发布方）
ct update                    # 离线：v2 校验 store 并保留钉住的版本；迁移旧 std/std 身份
ct index verify ./index      # 只读：逐行校验索引；不联网、不写 store/lock
ct index verify ./index --json   # 同一判定，CI 可解析（退出码 0/1/2）
```

索引行是 **六字段** `name version publisher git-url tag sha256v2:<64 lowercase hex>`。
**五字段旧行按行硬错**（[D-014](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md) 第 5 条）：`ct get` 的请求解析命中旧行即失败
（`index row for '<spec> <version>' is legacy (five fields); a six-field row is required`），
同一文件里的六字段行照常可用；`ct index verify` 扫描整份索引，逐行给出行号与类别
（`legacy-five-field` / `field-count` / `identity` / `tag-version` / `digest` / `duplicate`）。
发布前置：index 仓先清零旧行，再发带硬错的 `ct`。

> SH-175（v1.7.6）起树摘要版本化为 `sha256v2:`（长度前缀框架）。旧
> `sha256:<64 hex>` 行仍能被解析，但不再被当作当前摘要：`ct index verify`
> 报 `digest`（legacy），`ct get --index` 明确拒绝；lock 侧由 `ct migrate`
> 重钉 v2。索引发布方需用 `ct index refresh` 或等价工具重新生成。

`ct update` 对旧官方身份 `std/std` 只报错、不改写（本构建没有可解析的 pin 目标）；`ct verify`
对旧身份只告警 `legacy publisher 'std'`，不判失败。`ct install` / `ct build` 永不重写锁。

`ct verify` 只做摘要校验，**不读 `ct.pkg`**；清单里的 `dep` 是否被 `ct.lock` 覆盖由 `ct install` 判定
（缺依赖时报 `dependency '<spec>' is not satisfied by ct.lock`）。
`ct get` 默认逐包打印 `requested`、`resolved`、`source`（单个 `url@<包版本>`）、`tag`、
`commit`、`store`、`digest` 与 `action`；`-q` / `--quiet` 每包一行 `name version url@version`；
`--json` 输出 `requested`、`packages[]`、`summary`，每个包另有 `"spec":"<url>@<version>"`。

`ct get` 一次只解析一个 spec，但会保留 `ct.lock` 中本次没有重解的其它行；重复 get 同一个包只替换
该包的行，不会重复。这样再 get 一个新包不会把先前钉住的版本弄丢，随后的 `ct update` 仍按锁里的
commit 解析。
`ct get` 可用 git——它是**包管理路径**里唯一的子进程调用点；`ct update` / `ct verify` / `ct install`
零网络、零子进程。编译器侧 `ct compile` / `ct build --emit-c` 零网络、零子进程，但 `ct build`
的默认形态会经 `$CC` 派生子进程去链接（`--cc` > `$CC` > `cc`）。

**git 失败可诊断、可恢复（PKG-23）。** `git clone` / `git fetch` / `git checkout` 失败时，
`ct get` 先打印 `ctc: git fetch of '<url>' failed`（clone/checkout 同理），再给最后 8 行 git
stderr（脱敏：URL 的 userinfo 换成 `***`），然后归类并给动作：
`network/proxy unreachable`（重试、查 `https_proxy`/`ALL_PROXY` 与 DNS）、
`authentication/permission denied`（查凭据/SSH key；git 不交互，`GIT_TERMINAL_PROMPT=0`）、
`remote tag/object missing`（pin/tag 不在远端，核对 pin/tag 或发布它）、
`package cache is corrupt`（给缓存路径与 `rm -rf '<cache>'`，或 `ct get --refresh <spec>`）、
未分类兜底。`--refresh` 只在该次调用里丢弃缓存并重新 clone，正常缓存不受影响；成功路径与 v2
锁行不变。失败仍发生在写 `ct.lock` 之前，旧锁保持逐字节不变（不会留下半行）。git 子进程已有
有界超时（`CT_GIT_TIMEOUT`，默认 180s；另有 `http.lowSpeedTime=60`）与 `GIT_TERMINAL_PROMPT=0`
（CI-9）；探针外层仍建议再加一层 `timeout`。

## 5. C ABI 静态库（`ct build --lib`）

包作者可以把根 `.h.ct` 的 C 兼容 `pub` 函数做成静态库，供纯 C 工程直接链接：

```sh
ct build --lib mylib.h.ct --outdir .ctbuild
# .ctbuild/mylib.abi.h
# .ctbuild/libmylib.a
cc -I .ctbuild consumer.c .ctbuild/libmylib.a -o consumer
```

- 只有**根 `.h.ct`** 内有定义、且签名只含 C 标量 / `void` / 指针 / 数组参数（decay）/ 函数指针的 `pub` 函数进入导出面；按值 struct、trait 值、`Vec`/`Map`/`Option`/`Result`/`Str`、`own` 一律硬错。
- 泛型模板不导出，给 `L39-1w`；根单元内的 `main`、`pub` 全局、带 C shim 的 `.m.ct` 分别 `L39-3/4/5`；被 import 单元的 `pub` 只给 `L39-6` 汇总，不进 ABI。
- `ref` / `out` 形参在 C ABI 里就是普通指针：`pub int bump(ref int x)` 发射为
  `int bump(int *);`，C 消费者直接传 `&value`。`out` 的“调用方初始化 / 每条路径赋值”
  是 Ct 源层检查，C 侧只能看到 `T *`，无法从 ABI 头区分 `ref` 与 `out`；契约由包文档
  与函数注释承担。
- 归档里还会出现 `Str_*`、vtable 等**内部符号**；`nm -g` 面 ⊋ 导出面，**只有 `.abi.h` 的声明是 ABI**。不要把 `nm` 输出当公开契约。
- `Box<T>`（v0-PH-81）是编译器生成的 nominal 句柄，不是 C ABI 类型：导出面只允许 C 标量 /
  `void` / 指针 / 数组参数 / 函数指针，按值 `Box<T>` 与按值 struct 一样被拒。C 消费者看到
  的是 `T *` / 普通 struct；句柄 16 字节、8 字节头是 Ct 内部布局（golden 断言），不承诺
  跨编译器 ABI。`ct build` 跨单元 `Box<T>` 在 v0.81.0 不支持，导出签名里不要写 `Box<T>`。
- 非 `pub` 顶层函数/全局在 `--lib` 下是 `static`；导出定义是 `visibility("default")`，其余以 `-fvisibility=hidden` 编译。
- 不做按值 struct / `pub` 全局 / 泛型函数 / dylib / MSVC；这些是 T39-1–T39-3 的开放项（见 [phase39 卡](phases/v0-PH-39/card.md) §7）。

### 5.1 归档为什么是全量的：契约面与自用面

`--lib` 的归档是 **ABI 契约面**：编译器把本次构建加载的**所有**单元（含 `Vec` / `Option` /
`Result` / `Str` / `String` / `U16Str` / `U16String` 等内置层）、所有 `pub` 定义、所有实例与
vtable 都发进归档，**不按库内部的调用图裁剪**。同一个 `libX.a` 对任何消费者符号面一致；
即使库内部只用到 `String.println()`，归档里仍有完整的 `String` / `Str` / `U16String` 符号。
这是刻意的：消费者可能在另一时间、另一仓库调用库导出的类型与方法，契约不能依赖某次构建的
调用图。

与之相对，**自用产物**按入口可达性裁剪：

| 产物 | 用途 | 内容 |
| --- | --- | --- |
| 默认 `ct build` 的可执行文件 / `.ctbuild/` 中间 C | 自己运行 | 只含入口可达的运行时定义；`hello_str` 的 `String.c` 不带未调用的方法 |
| `ct build --emit-c=multi/single` | 自己查看/编译 | 同上；`single` 把裁剪后的运行时折叠进一个 `.c` |
| `ct build --lib` + `.abi.h` | 第三方链接 | **全量契约面**，不裁；体积优化只能在消费者链接期做 |

因此：

- 不要用 `--emit-c` 的产物当库的 ABI。它随时可能因入口变化而增删符号；需要稳定面时用 `--lib`。
- 不要把 `nm` 的“符号很多”当成缺陷。`--lib` 的 `nm -g` 面 ⊋ 导出面，只有 `.abi.h` 是 ABI（见上一条）。
- 想减小最终程序：在**消费者**侧加 `-ffunction-sections -fdata-sections -Wl,--gc-sections`
  （ELF）或 `-Wl,-dead_strip`（macOS）；不要让库作者把归档裁小。
- 口径依据：[D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) §2.5。

### 5.2 trait 方法的 C ABI 适配（v1.4.0）

> `v1.4.0` 起，impl 方法可以标 `ABI` 进入 `.abi.h`；这是 §5 的 **additive** 扩展。
> 既有 `pub` 导出面、既有 `.abi.h` 声明与 `ABI_VERSION` 不变。完整契约见
> [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md) 与 [spec §4.57.1](language-spec.md#4571-trait-方法的-c-abi-适配v140)。

**标记。** `ABI` 写在 impl 方法定义的第一个 token，`pub` / `static` 按既有顺序跟在
后面。它只影响 C 出口，不改变 Ct 可见性。trait impl 仍不能写 `pub`；固有方法可以
`ABI pub` 同时出现（`pub` 的既有符号被复用，不再生成同名 wrapper）。

**A：单实现。** 一个不透明句柄 + 每个方法一个 C 自由函数：

```ct
pub struct Counter { int n; }

impl Counter {
    ABI static struct Counter *new(int n)
    {
        struct Counter *p = malloc(sizeof(struct Counter));
        if (!p) return 0;
        p->n = n;
        return p;
    }

    ABI static void free(struct Counter *p) { free(p); }
}

impl Step for Counter {
    ABI int step(int n) { return self.n + n; }
}
```

生成的 C 面（`ct build --lib counter.h.ct`）：

```c
struct Counter;                                  /* 不透明 */
struct Counter *ct_Counter_new(int n);
void ct_Counter_free(struct Counter *self);
int  ct_Counter_step(struct Counter *self, int n);
```

C 消费者：

```c
struct Counter *c = ct_Counter_new(7);
if (!c) return 1;
int r = ct_Counter_step(c, 5);
ct_Counter_free(c);
```

规则：

- 实例方法名 `ct_<Type>_<method>`（沿用 §5 的 `ct_` 前缀），receiver 是 `struct <Type> *self` 第一参数；静态方法
  无 receiver。重载与撞名是硬错，不自动加后缀。Ct 侧调用静态 `ABI` 方法同样写
  `Type::name(...)`（v1.5.0 起统一为 `::`；旧 `Type.name(...)` 是硬错，迁移配方见
  [language-spec §4.51](language-spec.md#451-泛型-struct固有方法与内置容器phase-29)）。
- 参数/返回只允许 §5 的 C ABI 类型；泛型方法/impl、trait/接口值、`Box<T>`、按值
  struct、`Vec`/`Map`/`Option`/`Result`/`Str`/`String`、`own`、变参、ADT/泛型 receiver
  一律拒绝，错误带位置。
- **构造/销毁不由编译器合成**：上面的 `ct_Counter_new` / `ct_Counter_free` 是作者标了 `ABI`
  的静态方法（推荐方法名 `new` / `free`，生成的 C 名带 `ct_` 前缀）。构造失败返回 `NULL`；析构必须接受 `NULL`。
  wrapper 不拥有 receiver；`self == NULL` 是调用方违约（未定义行为），wrapper 不做
  隐式检查，也没有错误通道。
- bridge 在定义单元生成，hidden、只在 `.abi.c` 里声明；公共 wrapper/B 函数定义带
  default visibility（`.abi.c` 以 `-fvisibility=hidden` 编译）。`.abi.h` 不出现
  vtable/`_iface`。
- 一个项目至多一个 `<root-base>.abi.h` + 一个 `<root-base>.abi.c`；只有需要 wrapper 的
  `ABI` 方法或 B 分派时才写 `.abi.c`，否则保持既有产物集合。`.abi.c` 是中间产物，
  不要求安装，不要手改。

**B：多实现。** 同一个 trait 有 ≥2 个参与 impl 时，额外生成不透明 `StepObj` 分派：

```c
struct ct_StepObj;
struct ct_StepObj *ct_StepObj_from_Counter(struct Counter *self);
struct ct_StepObj *ct_StepObj_from_Other(struct Other *self);
int  ct_StepObj_step(struct ct_StepObj *self, int n);
void ct_StepObj_free(struct ct_StepObj *self);
```

C 侧只依赖 `ct_StepObj`，不依赖具体类型或 vtable；factory 只包装、不拥有底层对象，
`ct_StepObj_free` 只释放 wrapper。底层对象仍用 A 的 `ct_Counter_free` / `ct_Other_free` 释放。
B 只在多实现且方法被每个参与 impl 都标 `ABI` 时出现；单实现不生成 B。

**迁移边界。** 既有包不需要改源码；不写 `ABI` 时生成面不变。要给 C 增加方法出口，
只加 `ABI`，不需要把 trait impl 方法改成 `pub`，也不需要手写 adapter C 文件。既有
手写 adapter 可以保留；与生成名撞车时按硬错改名或删除。`ABI_HASH` 只在该项目新增
`ABI` 方法时变化；`ABI_VERSION` 在 `1.4.0` 仍为 1。

## 6. 常见失败

| 现象 | 原因 | 处置 |
| --- | --- | --- |
| `cannot read '<dir>/ct.pkg'` | 缺清单，或 `name` / `version` 为空 | 补键；值不能为空白 |
| `... does not satisfy '<range>'` | 版本不在范围内 | 改 `dep` 范围或发新版 |
| `no tag of '<name>' satisfies '<range>'` | git 源没有匹配 tag | 归包仓处理；本仓不复述发布步骤 |
| `digest ... does not match ct.lock` | `vendor/` 被改动或锁过期 | 重新 `ct get` / `ct update` |
| `requires 'ct >= …'` 报错 | 编译器版本偏旧 | 升级编译器；确需继续时用 `ct get --force` / `ct install --force` |
| 索引读不到 | `--index` / `CT_INDEX` 路径错 | 检查路径；无索引时裸名无法解析 |
| `git fetch ... failed` + `network/proxy unreachable` | 网络、DNS 或代理不可达 | 重试；检查 `https_proxy` / `ALL_PROXY` / DNS；`CT_GIT_TIMEOUT` 可调超时 |
| `... authentication/permission denied` | 凭据、token 或 SSH key 不可用 | 换有效凭据；git 以 `GIT_TERMINAL_PROMPT=0` 运行，不会弹窗 |
| `... remote tag/object missing` | 远端没有索引/URL 指定的 tag | 核对 tag 或先发布该 tag；显式版本用 `ct get --index <file> ct/std@0.20.0` |
| `... package cache is corrupt` | 缓存 `.git` 损坏或 origin 不符 | `rm -rf '<cache>'` 后重试，或 `ct get --refresh <spec>` |

## 7. 现状契约与陷阱（改契约前必读）

> 本节记录 **`ct v0.88.1` 的真实行为**（2026-11-21 复核）；2026-11-28 按 v1.2.0 增补 D-032 包根口径，其余条目未重测。机制来源见
> [提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md) 与 [需求定稿](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ct-pkg-shared-store-requirements.md)；
> 早期版本的差异只在 §8 的兼容期成立。

- **容器读接口是借用视图（G-15）**：包 API 若返回 `Vec.get` / `Map.get` / `Map.entry`
  的结果，调用方只可读到下一次修改（`Map`）或容器释放（`Vec`）为止，不得 `release`
  或存进更长寿命的位置；越界 / 缺键的零值要用 `has()` / `len()` 区分。`Vec.pop()` 是
  例外（`retain` 后移交所有权）。`Map<String,V>.put(Str)` 深拷贝键，`.as_str()` 实参安全。

### 7.1 `ns-root` 取代「包根 = 单元根」

- 包根仍是仓库根（放 `ct.pkg`），单元树根由 `ns-root` 声明；`ns-root` 必须是相对
  包根、不含 `..`、目录存在。
- `import a::b::U` 在 `-I <store>/<pkg>/<ver>/<ns-root>` 下按 `<ns-root>/a/b/U.h.ct` 查找；
  目录名仍须与命名空间首段一致。
- 旧的「包根 = 单元根」只在 §8 的兼容期成立，不再是新包的契约。

### 7.2 单元在 `src/` 的包现在可直接消费

例如 `ns-root = src` 的 fsguard，`ct get` 后 `ct build` 自动补 store 的 `-I …/src`，消费者不再
手写 include root；`ct install` 打印的也是这个目录。旧工程若仍把单元放在包根，只在 §8 的 v1
兼容路径下工作。

### 7.3 `ct install` 的 `-I` 形态，且不校验 import

- v2 lock：`-I $CT_HOME/pkg/<publisher>/<name>/<version>/<ns-root>`（`ns-root = .` 时省掉末段）。
- 它只做三件事：校验 store 摘要、校验 `dep` 被 lock 覆盖、拼 `cflags`/`ldflags`。
  锁里含 `dir` 行时，打印的 build 命令带 `--allow-dev-override`（SH-176：活本地树
  必须显式 opt-in，否则打印出来的命令跑不起来）。
- **不解析 import**：包内单元找不到时它照样 `rc=0`。`ct install` 退出码 0 ≠ 消费者能编译。

### 7.4 `namespace` 与 `ns-root`

- S1 起 `ns-root` 是清单的必填键：store 的 `-I` 指向 `<版本目录>/<ns-root>`，`ct pkg check` 校验
  相对路径、无 `..`、目录存在。
- 旧的 **`namespace = <首段>`** 仍被编译器读取（`Module.h.ct` `ct_rel_cands`），作为兼容键保留；
  新包不要再写它，两者语义相反：`namespace` 剥掉 import 首段，`ns-root` 给根目录加一层前缀。
- `ct build --ns-root <dir>` 仍是独立的单元格级目录校验，与清单键无关。

### 7.5 共享库与构建（S1/S2）

- store：`$CT_HOME/pkg/<publisher>/<name>/<version>/`（`CT_HOME` 默认 `$HOME/.ct`）；同版本重装
  摘要相同即 no-op、不同即硬错且不覆盖；不同版本目录可并存。
- v2 lock 每行七字段 `<pub>/<name> <version> <type> <locator> <commit|-> <ns-root> <sha256v2:…>`；
  S7 后不再写 `vendor/`；旧工程迁移见 §8。
- **`ct build` 默认读 `./ct.lock`**：v2 git 行先按第 7 字段校验 store 树摘要，不符即报
  `does not match ct.lock`（不再是只在 `--locked` 下校验），再自动补
  `-I $CT_HOME/pkg/<pkg>/<ver>/<ns-root>`。v2 `dir` 行是活本地树：默认拒绝，必须显式
  `--allow-dev-override` 才使用，并在 stderr 打
  `note: '<pkg>' resolves to the local directory (dev override)`。用户显式 `-I` 仍然有效且排在前面；
  重复根由既有导入规则去重。
- `ct build --locked`：store 缺失报 `is not installed`、摘要不符报 `does not match ct.lock`，不回退；
  `dir` 行按**实际本地树**重算 `sha256v2:` 摘要并与 lock 比对（不符即红，缺 `sha256v2:` 摘要也红）；
  无 lock 或 v1 lock 也直接失败；`--locked` 与 `--allow-dev-override` 互斥。
- 无 `ct.lock` 时不再回退 `vendor/`；旧工程先 `ct migrate`，见 §8。
- `ct get` 合并 lock 与 `ct verify` 按 **`<publisher>/<name>` 完整身份**去重：同一身份只保留一行，
  同名不同 publisher（如 `a/hello`、`b/hello`）可以两行共存；`ct build` 读 lock 时仍要求依赖图内
  同一裸包名只有一行（不论发布方）→ `package '<name>' is required twice: a/<name> and b/<name>`。
- `ct verify`：逐行校验 build 实际加入 `-I` 的路径——v2 git 行查 store 的版本目录与第 7 字段摘要；
  `dir` 行哈希本地树（与 build 使用的同一路径，含 `ns-root` 子目录存在性），不再校验未被 build 使用的
  store 副本。缺失报 `is not installed` / `is not a directory`、不符报 `does not match ct.lock`。
  `--strict` 拒绝任何 `dir` 行或 v1 lock。
- `ct migrate`：读 v1 lock 与 `vendor/<name>`，把每棵树写入 store（摘要必须与 lock 一致），
  重写为七字段 v2 lock；随后 `mv vendor /tmp/v && ct build main.ct -o build` 不再需要 vendor。
  迁移行是 store-backed 的 `git - -`（v1 未记录 URL；commit 若存在则保留）。
- `ct update` 对 v2 是**离线 pin 审计**：校验 store、要求 `ct.pkg` 的每个直接依赖都被 lock 覆盖，
  把钉住的 v2 行原样写回；不会在无网络时凭空选择新版本。缺依赖报 `is not satisfied by ct.lock`。
- 边界：包仓的 `publisher` / `ns-root` / tag 声明归各包仓，不属于本仓任何 phase。
  S7 已删除 vendor 路径；缓存键仍按裸包名（PKG-5）。
- 逐条缺陷见 [PKG-3 … PKG-8](../issues/packages/pkg-3-unknown-keys-silently-ignored.md)。

#### 7.6 切片 `T[]` 不进包边界（v0-PH-79）

切片是 `{ptr,len}` 借用视图，只允许出现在参数、局部变量、表达式临时量与返回值；**不能**作
struct 字段、全局、接口值、`Box<T>`、`Option`/`Result`、容器元素、泛型实参或闭包捕获，
因此也不会出现在 `--lib` 的 ABI 头里。跨包传只读数据请传 `String`/`Str`（v0-PH-80）或：
C 边界用 `(const T *data, size_t len)`；包内调用直接传 `T[]`，由调用方保证底层存活。
`T a[]` 形参/无初始化器声明已告警（v1 硬错），新代码写 `T[]`（视图）或 `T a[N]`（数组）。

## 8. v1 迁移：`ct migrate`

S7 已删除 `vendor/` 读写；v1 lock 与无 lock 的 vendor 工程不再构建。唯一保留的桥是
`ct migrate`：它读取旧 `vendor/<name>` 树，校验摘要后写入共享 store，并把 `ct.lock` 重写为 v2。

```sh
ct migrate                  # 读取 v1 + vendor/，写入 store 与 v2 lock
mv vendor /tmp/v            # 迁移后可移走
ct build main.ct -o build   # 从 store 取包
```

v1.2 起 `ct migrate` 还做一件事：若项目自己的 `ct.pkg` 没有 `c-boundary` 键，就写入
`c-boundary = allow`，让旧项目在全局 strict 默认下保持原来的 C 用法；已经有该键（任一值）的
项目不被改写。迁移失败（缺 `publisher` / `ns-root`、摘要不符、vendor 缺项）时 `ct migrate`
返回非零，不会把旧目录当成成功。v1 lock 的 `ct build` / `install` / `verify` / `update` 都直接报错并提示
`run 'ct migrate'`；`ct get` 也拒绝在 v1 lock 上追加 v2 行。
