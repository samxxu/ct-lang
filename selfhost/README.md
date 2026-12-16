# selfhost/ — 自举链

> 中文

本目录承载 Ct 编译器自身的源码与门禁脚本。**每一代编译器占一个目录**（`l0/` / `l1/` / `l2/` /
`ct-ast/`），代际边界就是目录边界；门禁脚本（`check-*.sh` / `ct-tour.sh`）留在本目录顶层。

脚本与源码平级存放是刻意的——它们要在仓库根构建 `./ctc`，且冻结文件 `l1/ctc.ct` 的头注释里
写着 `selfhost/check-*.sh` 的路径；把脚本再下沉一层会让那句注释失真，也会拉长所有用户命令。

## 源码（四代编译器）

| 路径 | 代号 | 身份 |
| --- | --- | --- |
| `l0/ctc.c` | L0 | C 写的最简编译器（Phase 1 起冻结为种子 / 差分 oracle，只修 bug）；由宿主 C 编译器构建，二进制落**仓库根** |
| `l1/ctc.ct` | L1 | 冻结种子：用 Ct OO 子集、单文件手写全部能力，由 L0（`l0/ctc.c`）编译；能力停在 Phase 2，**不再新增**（含注释） |
| `l2/{core,driver}.ct` | L2 | 同一编译器拆成多单元（`import` / `pub`），由 L1 自身的 `build` 编译；自 Phase 10.7 起只作**回归 oracle** |
| `ct-ast/**` | ct-ast | Phase 9 的 AST 版编译器，自 v1.0 起由冻结 seed `bootstrap/ct-ast` 用宿主 `cc` 构建（D-022）；L2 只作回归 oracle：**分组多单元**，每个单元自持状态、只导出 `pub` 原语——`main.ct` 只做绑定与分派，`tool/driver` 是 compile 模式驱动（`ct <file> -o <file>`），`frontend/module` 是 build 驱动（单元表、import、`pub` 路由），`frontend/parse` 是解析器（含共享原语、表达式与类型文法及 `map` 构造器），`frontend/{lex,sym,type}` 是词法器、符号表与类型/装箱层，`runtime/arena` 是节点与字面量池，`backend/{mem,emit}` 是 AutoDrop/泄漏分析与 C 发射器，`tool/{pkg,diag,cache}` 是包管理器、告警存储与增量缓存；**自 Phase 10.7 起提供安装入口**（`ct` / `ctc`） |

**单元命名**：每个单元以它的主类型命名（`Parser.h.ct` ↔ `struct Parser`），一个单元一个主类型，附属记录类型可同文件；主类型过大可拆子对象单元（文件头注明所属主对象），入口 `main.ct` 例外。这条与其它命名约定同在 [AGENTS.md](../AGENTS.md) §3，并由 `check-ast.sh` 的 unit-name lint 校验。

## 脚本（10 道硬门禁）

`check-all.sh` 是聚合入口，依次跑下面 10 道硬门禁，任一失败即整体非零：

| # | 门禁 | 作用 |
| --- | --- | --- |
| 1 | `./test/run.sh` | L0 八层套件（见 [test/README.md](../test/README.md)） |
| — | gate 2–5 | 已随 `selfhost/l1`/`l2` 退役（SH-119 S2）；编号保留，不重排 |
| 6 | — | 已随编辑器插件迁出退役（现由 [ct-vscode](https://github.com/samxxu/ct-vscode) 的 `npm test` 负责）；编号保留，不重排 |
| 7 | `test/pkg/run.sh` | 包管理器 `ct get` / `ct update` / `ct install` / `ct verify`（含比较器范围、显式索引、构建元数据） |
| 8 | `check-ast.sh` | ct-ast 行为、语料等价、不动点、负例、缓存与诊断 |
| 9 | `check-warnings.sh` | 全部生成 C 在 `-Wall -Wextra` 下零告警 |
| 10 | `check-semantics.sh` | `ct check` 语义入口（D19-4：诊断按 error、不写产物） |
| 11 | `test/docs/check-docs.py` | 文档链接、版本标记、门禁条数与阶段状态（见 [docs/README.md](../docs/README.md)） |
| 12 | `check-goldens-ast.sh` | ct-ast 静态 goldens（不读 L1/L2，SH-105） |
| 13 | `check-seed.sh` | 冻结 seed：manifest 逐文件 sha256、两轮重建逐字节、手改负例（D-022） |
| 14 | `test/security/run.sh` | F00 安全探针；任一探针非 PASS 即失败（TEST-28 FR-03，fail-closed） |
| 15 | `test/ast/lib_contract.sh` | `--lib` 契约面全量（7 个层单元 + 符号族/G6 基线 + `.abi.h`；TEST-32，fail-closed） |

规则：改动 `selfhost/**` 后必须跑 `bash selfhost/check-all.sh`；各层（L0 / L1 / L2 / ct-ast）的冻结
约定与硬边界见 [AGENTS.md](../AGENTS.md) §2、§6。

### 安装（`install.sh` 的等价步骤）

```sh
cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o "$HOME/.local/bin/ct"   # 冻结 seed → ct
ln -s ct "$HOME/.local/bin/ctc"                                  # ctc 兼容别名
```

`install.sh` 做的事与这段相同，外加下载源码归档。seed 由 `bash selfhost/gen-seed.sh`
在发版时重新生成（D-022），并由 gate 13 校验只读；L0→L1→L2 链已随 SH-119 S2 退役，
历史归档由 `test/archive/MANIFEST.sha256` 与 gate 12 守。

### 干净 clone 与容器复验

发布前在空目录里重跑全部门禁，确认「仓库自洽」而不是「本机残留产物恰好能跑」：

```bash
git clone <repo> /tmp/ct-clean && cd /tmp/ct-clean
bash selfhost/check-all.sh         # 期望末行：check-all: OK (10 hard gates green)
```

### 手工跑单个夹具时，必须用「包装件」

`check-ast.sh` 不直接用裸 `ct-ast` 跑夹具：`check-ast.sh:594` 先用
`test/make-ct-ast-wrapper.sh` 把 `test/c-boundary-wrap.sh` 包在编译器前面
（`CT_AST_KEEP` 也是包装件，见 `:10237-10238`）。wrapper 会按
`test/c-boundary-allow.tsv` 对**仓内语料**放行 C 边界，并拒绝**仓内临时根**。

**手工用裸 `ct-ast` 跑夹具会得到假红**——这不是编译器坏了。2026-12-16 一天内曾三次
据此误判（`lang32_r2` 的 `F1 paren_t`、`check-goldens-ast` 的 6 项 strict-boundary、
codegen golden 的 1187 行「形态差异」）。正确姿势：

```bash
cc -Wall -Wextra -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o "$PWD/.temp/ct"
sh test/make-ct-ast-wrapper.sh "$PWD/.temp/ct" "$PWD"     # 原地变成包装件
CT_HARNESS_TEMP_ALLOW=1 TMPDIR=/private/tmp/x bash test/ast/<fixture>.sh "$PWD/.temp/ct"
```

两条硬约束：**TMPDIR 必须在仓库外**（`selfhost/tmp-outside.sh` 会拒绝仓内临时根，rc=2），
**编译器必须是包装件**。任一条不满足，看到的红都不是产品的红。

干净 clone 不需要预处理：`.gitignore` 只忽略按名字的生成物（`/ctc`、`*.o`、`a.out`、`examples/*/*.c|h`、
`.ctcache/` 等），门禁用 `bootstrap/ct-ast` 构建 ct-ast；L0/L1/L2 已退役（SH-119），不再构建 oracle。Linux 容器只需 `gcc`、`git`、`python3`
与常规 POSIX 工具（`sh`/`bash`、`diff`、`sed`、`awk`、`mktemp`）。两点平台差异属预期：

- **GCC 的警告集更宽**：`-Wall -Wextra` 下 GCC ≥ 8 额外启用 `-Wformat-truncation`，会对冻结层的 `snprintf`
  报疑似截断（误报）；`check-all.sh` 检测到 GCC 时自动包一层只追加 `-Wno-format-truncation`（与
  `-Wno-implicit-fallthrough`）的 wrapper，两边语义一致。
- **两个探针需要 BSD libc**：`cli/short-read` 与 `cli/tmpfile-cannot-create` 在 glibc 上以 `skip` 呈现、
  不计失败，因此 Linux 下 `./test/run.sh` 的总项数比 macOS 少 2 项。

## 实现注记：判别式切片与发射器不动点（20 / 21）

这两节原先在 [docs/tutorial.md](../docs/tutorial.md) 里，属编译器内部实现，迁到这里以免打断
消费端教程的阅读线；小节编号保留原章节号，方便对照教程目录。

### 20. 解析器/检查器的判别式：先切片，再换 `match`（v0-PH-87，v0.87.0）

编译器自己要判断“这是哪种节点”。最直接的写法是 `switch (n->kind)`，但漏一个
分支不会报错——它只会静默走进 `default`。v0-PH-84 的 `match` 能证明穷尽，但要求
主语是 ADT；ct-ast 的节点池是 `int kind` 的扁平结构，且 **ct-ast 源码由 L2 引导
编译**，L2 还不认识 ADT/`match`（见 `battle/p87-kind-match`）。所以 v0-PH-87 先做
可验证的一步：把每种 kind 的分支体搬进具名函数，判别式只读一次 kind；切片与
将来的 `match` 变体一一对应。

下面这段是“换过去之后”的形状。v1-PH-0 的 seed cutover 后，ct-ast 自己已经
这样写（对 `NodeKind` 视图做穷尽 `match`，见 language-spec §4.75）：

```ct
#include <stdio.h>

enum Shape {
    Circle(int r),
    Rect(int w, int h),
    Point(int x, int y),
}

int area(Shape s)
{
    match (s) {
        Shape.Circle(r) => { return 3 * r * r; }
        Shape.Rect(w, h) => { return w * h; }
        Shape.Point(x, y) => { return x + y; }
    }
}

int main(void)
{
    printf("%d\n", area(Shape.Circle(2)));
    printf("%d\n", area(Shape.Rect(3, 4)));
    printf("%d\n", area(Shape.Point(5, 6)));
    return 0;
}
```

输出：

```text
12
12
11
```

漏掉一支就是编译错，不会静默兜底：

```ct
match (s) {
    Shape.Circle(r) => { return r; }
}   // error: match does not cover variant 'Shape.Rect' (add the arm or write '_ => { … }')
```

为什么先切片：切片是纯函数边界移动，能立刻用“语料逐字节 + 345 条诊断逐字 +
自举不动点”验收；等 v0-PH-88 把引导链搬开，再把每个 `tc_expr_*` / `ctype_*` 换成
`Shape.Variant(binding) => { … }` 即可。误报情况见
[v0-PH-87 dogfood 报告](design/p87_dogfood.md)。

### 21. 发射器切片与自举不动点：日常 2 轮，tag 前 3 轮（v0-PH-88，v0.88.0）

v0-PH-87 把解析器和检查器的 kind 判别切成一张函数表；v0-PH-88 对发射器做同一件事：
`emit_node` / `emit_expr` / `emit_type_decl` / `emit_inline` / `emit_field`
不再各自背一条 1000 行的 `if` 链，而是**读一次 kind、调用一个切片函数**。
判别式只出现一次，新增 kind 忘了写切片时，探针会把它当“清单外的一支”报红。

切片形状（示意，ct-ast 自己暂时还不能写 `match`，原因同 §20）：

```ct
#include <stdio.h>

enum NodeKind {
    Num(int v),
    Add(int l, int r),
    Mul(int l, int r),
}

int eval(NodeKind n)
{
    match (n) {
        NodeKind.Num(v) => { return v; }
        NodeKind.Add(l, r) => { return l + r; }
        NodeKind.Mul(l, r) => { return l * r; }
    }
}

int main(void)
{
    printf("%d\n", eval(NodeKind.Num(7)));
    printf("%d\n", eval(NodeKind.Add(2, 3)));
    printf("%d\n", eval(NodeKind.Mul(2, 4)));
    return 0;
}
```

输出：

```text
7
5
8
```

自举不动点也顺带升级成“轮数参数化”：**日常 2 轮**（第 1 轮发射、第 2 轮用
编出的编译器重发，逐字节比较），**v1.0 tag 候选 3 轮**。轮数是唯一参数，
`check-ast.sh` 里只有一个 `fixpoint_stage`、一次 `diff -r`：

```console
$ CT_FIXPOINT_ROUNDS=2 bash selfhost/check-ast.sh --fixpoint-only .temp/ct-ast
fixpoint: 2 rounds byte-identical
$ CT_FIXPOINT_ROUNDS=3 bash selfhost/check-ast.sh --fixpoint-only .temp/ct-ast
fixpoint: 3 rounds byte-identical
```

为什么不是 `match`：ct-ast 源码由 L2 引导编译，L2 不实现 ADT/`match`，写进去会
断链。切片与 `match` 的臂一一对应，等 v1.0 seed cutover（`v1-PH-0`）后机械替换；
承接范围与判据见 [battle/p88-emit-match](../battle/p88-emit-match/verdict.md)。
度量与 sharp edge 见 [p88_metrics](history/p88_metrics.md)。
