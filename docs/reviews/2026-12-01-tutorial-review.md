# ct-lang `tutorial.md` 评审报告（v1.2 文档增量）

| 项 | 值 |
| --- | --- |
| 基线 | `493a687a` + 工作区未提交的 `docs/tutorial.md`（71 行增量） |
| 日期 | 2026-12-01 |
| 修订 | 2026-12-01 按 DOC-88 将 `language-spec.md` 行锚改为段锚（§4.77 / §4.70）；tutorial 引用同步改为段锚，避免文档修订后失效 |
| 复核 | 2026-12-01 复核工作区：F1–F10 已按建议修正，F11 英文镜像待办；下表保留评审时原貌 |
| 席位 | REV（文档评审；只读，不改代码） |
| 对象 | `docs/tutorial.md` 工作区版本：安装示例、§10 导读、§10.20 函子糖、§11 命令表、§19 提示、§22.3 UTF-16、TOC 第 14 章 |
| 方法 | 独立评审单元静态走查 + REV 逐项复核；从工作区源码构建编译器，实跑样例与新代码块；`test/docs/check-docs.py` 全量校验 |
| 环境 | macOS 27.2 / arm64；Apple clang 21.0.0；`ct v1.2.0` |
| 结论 | **不建议按现状直接合并**：P1 × 1、P2 × 5、P3 × 4；功能主体描述准确，示例全部可运行 |
| 产物 | 本报告；构建与运行产物在 `/tmp/ctdoc`（未入库），仓库除本文件外无改动 |

> 本报告只记录评审结论与复现证据，不包含代码或文档修改。评审期间未执行 `git add` / `commit`。

## 1. 范围、方法与约束

### 1.1 范围

本次未提交的 5 处改动及其对全文一致性、锚点的影响：

1. 安装章节：删除已不存在的 `selfhost/l0/ctc.c` 试编译命令，改为 `CT_SOURCE_DIR=. sh install.sh --prefix /tmp/ct-try`。
2. §10 开头新增“本章两部分”导读。
3. 新增 §10.20 函子签名糖 `(A, B) => R`。
4. §11 命令表新增 `ct pkg check` 与 `ct index verify`。
5. §19 开头新增“§19–§21 属编译器内部实现”提示；新增 §22.3 UTF-16 类型对 `U16String` / `U16Str`。
6. TOC 第 14 章标题从“可选链”改为“可选链 `?.` / `?[`”。

不在范围：同批未提交的编译器源码改动本身（仅作为验证依据）；英文镜像 `docs/tutorial.en.md` 的正文质量。

### 1.2 方法

- 静态走查 `git diff -- docs/tutorial.md`，逐条对照代码、规范、样例与 Phase 记录。
- 从工作区源码构建：`cc -std=c99 -O1 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctdoc/bin/ct`。
- 把示例复制到 `/tmp` 后构建运行，设 `CT_CORE_DIR=<repo>/lib/core`；不在仓库内生成 `.ctbuild`。
- 链接与锚点由 `python3 test/docs/check-docs.py` 校验（4516 个相对链接、2259 个片段）。
- 级别：**P1** 事实错误 / 坏示例 / 坏链接；**P2** 不一致或误导；**P3** 措辞与表述。

## 2. 结论

- 两个新功能（函子糖、UTF-16）的主体描述准确，示例全部可运行，函子糖与手写函数指针生成 C 逐字节一致。
- 主要问题集中在命令行为描述（`ct pkg check`）、版本口径（U16 的“v1.2 起可用”）、闭包绑定规则与安装示例的清理语义。
- TOC 第 14 章锚点**没有**破坏，新标题 slug 与 TOC 一致。

## 3. 发现

| ID | 级别 | 位置 | 证据 | 建议 |
| --- | --- | --- | --- | --- |
| F1 | **P1** | [`tutorial.md §11`](../tutorial.md#11-命令行速查) | `ct pkg check` 只校验 `name` / `publisher` / `version` / `ns-root`（[`PkgMeta.h.ct:78-133`](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L78-L133)）；实测 `c-boundary = banana` 仍返回 `ok: 4 criteria`、rc=0 | 删去 `c-boundary`，改为“清单 / `ns-root` / 版本等四项”；[`ct-pkg.md`](../ct-pkg.md) 第 34 行同错需同步 |
| F2 | P2 | [`tutorial.md §22.3`](../tutorial.md#223-utf-16-类型对u16string--u16strphase-80v0800-起可用) | §22 章头为“Phase 80，v0.80.0 起可用”；[`v0-PH-80/card.md`](../phases/v0-PH-80/card.md) 的目标/范围已含 `U16String` / `U16Str`，v1.2 只是规范名改为 `core::utf16::*` | 改为“Phase 80，v0.80.0 起可用；v1.2 起规范名 `core::utf16::*`” |
| F3 | P2 | [`tutorial.md §10.20`](../tutorial.md#1020-函子签名糖-a-b--rv12-起可用) | “闭包字面量不能塞进来”过于绝对：实测 `(int,int)=>int g = (int a,int b)=>{…}` 编译并输出 `3`；[`language-spec.md §4.77`](../language-spec.md#477-函子签名糖-a-b--rv1-ph-2-s3仅-ct-ast) 明确“非捕获闭包可在声明处绑定” | 限定为“捕获闭包不能作值传递/存储；非捕获闭包只能在声明处绑定，typedef 别名不行” |
| F4 | P2 | [`tutorial.md §0 安装`](../tutorial.md#0-安装) | `install.sh` 取 `top=$(dirname "$prefix")`（[`install.sh:236-240`](../../install.sh#L236-L240)）；`--prefix /tmp/ct-try` 实际写入 `/tmp/share/ct` 与 `/tmp/libexec/ct`，删 `/tmp/ct-try` 不会清理；“不安装”与“装进前缀”也矛盾 | 改为 `--prefix /tmp/ct-try/bin`（top 即 `/tmp/ct-try`，可整目录删除），并把“不安装”改为“临时安装” |
| F5 | P2 | [`tutorial.md §10`](../tutorial.md#10-内置层std-包与语言特性专题) | 导读插在 `namespace 固定为 std::<mod>` 段之前，其后仍有约 115 行纯 `std` 内容（含 import 说明）；“读到本节即可”会让读者漏掉这些 | 把导读移到 `### 10.1` 之前，或改为“读完本章开头（10.1 前）即可” |
| F6 | P2 | [`tutorial.md §11`](../tutorial.md#11-命令行速查) | 表格新增 `ct index verify` 退出码 `0/1/2`，但紧随其后的总述仍写“成功 `0`，语法或 I/O 错误 `1`” | 总述补上 `2`，或注明“`ct index verify` 另有 `2`（不可读/用法错误）” |
| F7 | P3 | [`tutorial.md §19`](../tutorial.md#19-词法边界长名字长字符串与相邻字面量v0-ph-86v1-ph-2-s1a-0-c2o-起按需) | §19 前半是用户可见的 2000B / 65536B 名字与字面量上限，并含可编译样例；§20 / §21 才是解析器 / 发射器内部实现 | 改为“§20–§21 属内部实现；§19 仅在写超长标识符 / 字面量时需要” |
| F8 | P3 | [`tutorial.md §22.3`](../tutorial.md#223-utf-16-类型对u16string--u16strphase-80v0800-起可用) | [`language-spec.md §4.70`](../language-spec.md#470-string--strutf-8-owning-与借用phase-80仅-ct-ast) 的标题是“`String` / `Str`：UTF-8 owning 与借用”，UTF-16 条款在同节正文；段锚只能指向 §4.70 开头 | 在 §4.70 内为 UTF-16 加子段锚点，或直接写“spec §4.70 的 UTF-16 段” |
| F9 | P3 | [`tutorial.md §22.3`](../tutorial.md#223-utf-16-类型对u16string--u16strphase-80v0800-起可用) | U16 共享 8 字节 `ct_str_hdr`，生成代码复用 `ct_str_seq_len` / `ct_str_decode` / `ct_str_alloc`；“没有 `ct_str_*` 基座”易误读（[`lib/core/README.md:65`](../../lib/core/README.md#L65) 同源） | 改为“共享 8B `ct_str_hdr`；U16 自有 `ct_u16_*` 分配，UTF-8 解码复用 `ct_str_*`” |
| F10 | P3 | [`tutorial.md §10.20`](../tutorial.md#1020-函子签名糖-a-b--rv12-起可用) | `ct build` 只编译，不运行、不输出 `5 9 42` | 改为“样例运行输出 `5 9 42`” |
| F11 | P3 备注 | `docs/tutorial.en.md` | 英文镜像尚无 §10.20 / §22.3；文件头声明“Chinese is normative, informative only” | 可接受，建议记入镜像同步待办 |

### 3.1 复核状态（2026-12-01 复核）

| ID | 状态 | 复核依据 |
| --- | --- | --- |
| F1 | 已修正 | §11 行改为“`name` / `publisher` / `version` / `ns-root` 四项”，与 `Pkg.c` 实现一致 |
| F2 | 已修正 | §22.3 标题改为“Phase 80，v0.80.0 起可用” |
| F3 | 已修正 | 改为“非捕获闭包只能在声明处直接绑定；捕获闭包不能存储、返回或传递” |
| F4 | 已修正 | 改为 `--prefix /tmp/ct-try/bin`，并注明删 `/tmp/ct-try` 即清理 |
| F5 | 已修正 | 导读移到 §10 开头、`### 10.1` 之前 |
| F6 | 已修正 | 退出码总述补上“`ct index verify` 另有 `2`” |
| F7 | 已修正 | §19 注改为“用户可见的标识符 / 字面量长度上限” |
| F8 | 已修正 | 链接改为“spec §4.70 的 UTF-16 段” |
| F9 | 已修正 | 改为“共享 8B `ct_str_hdr`，UTF-8 解码复用 `ct_str_*`” |
| F10 | 已修正 | 改为“样例运行输出 `5 9 42`” |
| F11 | 待办 | 英文镜像尚无对应节，不影响中文规范文本 |

## 4. 已验证无误

- `examples/66_functor` 输出 `5 9 42`；`examples/72_u16_strings` 输出 `2 2 2 2`；两个新代码块实跑分别得到 `5` 与 `2 2 2 2`。
- 函子糖与手写 `int (*)(int,int)` 生成的 C 逐字节相同；typedef、struct 字段、数组表、形参、双向赋值均成立。
- U16 生成类型为 `{ uint16_t *ptr; int len; }`，8 字节头；`from_utf8(Str)`、`as_str() -> U16Str`、字面量硬错（`a UTF-16 string literal is not implicit`）均与文档一致。
- `ct pkg check`、`ct index verify [<file>] [--json]` 存在；`index verify` 退出码实测 `0/1/2`。
- 删除 `selfhost/l0/ctc.c` 试编译命令正确：该路径在当前树与 HEAD 均不存在。
- `check-docs` 全量通过，TOC 与交叉链接无坏锚点。

## 5. 处置建议

1. 先修 F1（P1）与 F2–F6（P2）。
2. F7–F10 可同批处理；F11 记入英文镜像同步。
3. 修改 `docs/tutorial.md` 时同步检查 [`docs/ct-pkg.md`](../ct-pkg.md) 第 34 行的同类表述。

## 6. 复现

```sh
# 构建工作区编译器
cc -std=c99 -O1 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctdoc/bin/ct

# 样例（先复制到 /tmp，避免在仓库生成 .ctbuild）
cp -R examples/66_functor examples/72_u16_strings /tmp/ctdoc/
cd /tmp/ctdoc/66_functor && CT_CORE_DIR="$REPO/lib/core" /tmp/ctdoc/bin/ct build prog.ct -o prog && ./prog

# 文档检查
python3 test/docs/check-docs.py
```
