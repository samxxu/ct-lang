# LANG-55 · 导出 ADT 的 retain/release 胶水在公开头被标成 `static`

| 项 | 值 |
| --- | --- |
| 模块 | selfhost emitter / 导出头（`.h.ct` → `.h`）/ ADT payload glue |
| 定性 | **导出路径 emitter/链接性缺陷**；不改语言语义、不改 `--lib` / `.abi.h` 契约 |
| 严重度 | **P0**：导出 `enum` 的 `retain`/`release` 声明为 `static`，消费者链接失败 |
| 锚点 | `ct v1.3.5`；外部报告 2026-12-07；**2026-12-07 本机复现**（见 §3，rc=1） |
| 状态 | **verified** |
| 窗口 | **1.3.6（patch，已排期，2026-12-07）**；P0 先发，不等 LANG-56 |
| 负责人 | DEV（导出头/链接性）；VERIFY（repro、递归、ASan）；REV（goldens） |
| 依据 | [本地复现](#3-复现)；生成头 `static` 原型 vs `.c` 外部定义；[LANG-51](lang-51-exported-header-generic-layout.md) 已有导出口径 |
| 关联 | [LANG-29](lang-29-adt-match-complete.md)、[LANG-36](lang-36-owning-aggregate-container-elements.md)、[LANG-51](lang-51-exported-header-generic-layout.md)、[LANG-28](lang-28-json-tree-b.md)、[LANG-56](lang-56-match-binding-ownership.md) |

## 1 现象

导出包里的公开 enum，在 `.h` 中生成：

```c
static struct V ct_V_retain(struct V *);
static void ct_V_release(struct V *);
```

但属主单元 `.c` 里是外部链接定义：

```c
struct V ct_V_retain(struct V *self) { ... }
void ct_V_release(struct V *self) { ... }
```

消费者一旦在 `main` 里触发 release（局部临时、参数、返回值、容器元素），链接失败：

```text
Undefined symbols for architecture arm64:
  "_ct_V_release", referenced from:
      _main in prog-....o
ld: symbol(s) not found for architecture arm64
```

## 2 边界

- 不是 LANG-29 B1/B2/B3/B5 未实现；单单元内递归 ADT 与 match 已可用。
- 问题只在“导出到包外”的公开头链接性。
- 不改 `--lib` / `.abi.h` 现有契约；只把本来已生成的 helper 改成正确链接性。
- 不要求改 ct-json 或任何消费方包。

## 3 复现

非递归最小例：

```text
lib/x.h.ct:
pub enum V { VNull(), VStr(String s), VArr(Vec<int> items) }
pub V make_v(Str s) { return V.VStr(s.to_string()); }
pub int take_v(V v) {
    match (v) {
        V.VStr(s) => { return s.len(); }
        V.VArr(a) => { return a.len(); }
        _ => { return -1; }
    }
}

prog.ct:
import x;
int main(void) {
    V v = make_v("abc");
    printf("take=%d\n", take_v(v));
    return 0;
}
```

命令：

```text
$ ct --version
ct v1.3.5
$ ct build -I lib prog.ct -o prog
```

本仓 2026-12-07 实测：rc=1，`-Wundefined-internal` 警告后链接失败，错误同上。

递归形态（实际使用）：

```text
pub enum JsonNode {
    JNull(),
    JBool(int b),
    JStr(String s),
    JArr(Vec<JsonNode> items),
    JObj(Map<String, JsonNode> fields),
}
```

消费者构造嵌套树并 match 后报 `_ct_JsonNode_retain` / `_ct_JsonNode_release` 未定义。外部报告称手工去掉头里的 `static` 后仅用 cc 重链即通过，运行 `obj=1 / name=ct / arr=2`；说明布局闭合、payload glue、递归释放已经正确，缺的只是公开头链接性。

## 4 修复要求（P0）

1. 导出 `.h.ct` 中的 enum（含递归）在公开头发出**外部链接**的 `retain` / `release` / `drop` 原型；定义仍只在属主单元落一份。
2. 与已正确导出的泛型实例方法同策略，例如 `int ct_Vec_JsonNode_release(void *self);`；不要发 `static` 原型。
3. 备选是 `static inline` 定义放公开头，但同一实例仍只能有一份语义定义，不能出现两套实现。**默认选 1。**
4. `ct build` 在 Ct 阶段校验“导出 enum 的胶水可链接”，失败给固定诊断并非零退出；`ct check` / `--emit-c` 路径也要能发现，不能落到 `ld: symbol(s) not found`。
5. 不改用户可见行为；只修链接性。

## 5 验收

| # | 判据 |
| --- | --- |
| A1 | 非递归 repro 在 1.3.5 基线上构建通过，运行输出 `take=3` |
| A2 | 递归 JsonNode 构造 + match 构建通过，输出 `obj=1` / `name=ct` / `arr=2` |
| A3 | 覆盖 enum 作为局部临时、函数参数、函数返回值 |
| A4 | 覆盖 `Vec<E>` / `Map<String,E>` 元素胶水 |
| A5 | 公开头不再出现 `static ... ct_*_retain/release/drop` 原型；每个实例定义仍只有一份 |
| A6 | ASan/UBSan 全绿；Linux CI 补 LSan |
| A7 | 回归保持 LANG-29 l29b1/b2/b3/b5、LANG-36 JSON tree、LANG-51 导出布局、goldens 全绿 |
| A8 | 交付给出 commit、版本与验证输出；在 1.3.x patch 内发布 |

## 6 排期与影响

- **版本**：`1.3.6` patch；基线 `ct v1.3.5`；不占 phase，不进入 1.4.0。
- **顺序**：P0 独立先做；LANG-56 的 P1 语义统一不阻塞本卡。
- **影响**：LANG-28 当初否决“递归 ADT 存储”的前提（B1/B3 未落地）已不成立；P0 修好后，递归 ADT 可直接承载 JSON 树，不需要 arena、下标池、Box 字段或指针绕行。
- **不做**：不改 ct-json 包；不重命名现有 helper；不顺手改 match 语义。

## 7 处置

### DEV 处置（2026-12-07）

主张已修复：导出 `.h.ct` 的 pub enum 在公开头以**外部链接**声明
`ct_<T>_retain` / `ct_<T>_release`，与属主 `.c` 的定义一致。非递归 enum、
递归 `JsonNode`（`Vec`/`Map` 载荷）、两层嵌套导出与单 TU 编译模式的
prototype/definition 一致性均通过；`--lib` / `.abi.h` 仍是 tag-only。

- 红：`685cd1617`（`test(ast): LANG-55 红`），baseline `5dbef08ca`。
  `bash test/ast/lang55_export_glue.sh <baseline-ct-ast>`：6 passed, 5 failed；
  三个导出消费者分别报 `-Wundefined-internal`，单 TU 报
  `static declaration of 'ct_V_retain' follows non-static declaration`。
- 绿：`3c7d72e0a`（`fix(ast): LANG-55 导出 ADT 胶水改为外部链接`）。
  - `bash test/ast/lang55_export_glue.sh`：37 passed, 0 failed（含 ASan/UBSan
    与 macOS `leaks` 0 泄漏；`--lib` 的 `.abi.h` 仍无布局、无 glue）；
  - `test/ast/l29b1_recursive.sh` / `l29b2_methods.sh` / `l29b3_glue.sh` /
    `l29b5_match_expr.sh`：OK；
  - `test/ast/lang36_s1.sh`：13 passed, 0 failed；`lang36_s2.sh`：33 passed,
    0 failed；`test/ast/lang51_export_layout.sh`：49 passed, 0 failure；
  - `bash selfhost/check-seed.sh`：OK（122 `.c` + 124 `.h`，两轮自举逐字节
    相同，hand-edit 负例红）；
  - `bash selfhost/check-all.sh`：**OK (10 hard gates green)**；其中
    `check-ast` 1855 passed / 0 failed / 7 skipped（含
    `lang55/export-glue (37 passed, 0 failed)`），`check-warnings` 746 ok，
    `check-semantics` 24 assertions，goldens 33/33，`test/pkg/run.sh`
    167 passed / 0 failed，lib-contract 27 checks，L0 4 passed；
  - `bash selfhost/check-sanitizers.sh`：OK（711 checks，无 sanitizer report）；
  - `bash test/security/run.sh`：10 PASS, 0 EXPECTED-FAIL；
  - `python3 test/docs/check-docs.py`：OK（v1.3.5，10 hard gates）。
- 实现：`emit_adt_layout_body` 的 `static` 判据由 shell writer 的
  “写 `.h` 还是 `.c`”改为与定义同一判据 `is_pub && shell_u >= 0`。build
  模式的 pub ADT 在头和属主 `.c` 都外部链接；私有 ADT 与单 TU 编译模式仍
  static（后者没有导出面，避免
  `static declaration ... follows non-static declaration`）。定义仍只在
  属主单元（`LPS_ADTLIFE` 的 unit 过滤）落一份；`--lib` / `.abi.h` 契约
  未改，无用户可见行为变化。
- 版本：仍为 `1.3.5`（按本轮指示不改版本、不打 tag）；该 fix 计入
  `v1.3.6` P0 第一项。
- `status` 保持 `open`，等待 REV 复核。
