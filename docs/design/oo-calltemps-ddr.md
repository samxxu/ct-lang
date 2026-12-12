# CallTemps DDR（2026-12-11；S2-01 ARCH 签 2026-12-12）

## 分类

`CallTemps`：parser-owned table object，不是 singleton namespace。

## 归属与注入（S2-01 定稿）

- **Owner**：`Parser` session（`selfhost/ct-ast/grammar/Parser.h.ct` 的
  `static struct Parser g_parse`）。`pub struct Parser` 增加按值字段
  `struct CallTemps calltemps;`；不堆分配、不做第二个单例。
- **入口**：`Parser` 增加 `pub static struct CallTemps *calltemps()`，返回
  `&g_parse.calltemps`；调用点写 `Parser::get()->calltemps()->calltemps_*()`。
- **禁止**：`CallTemps::get()`、文件级 `g_calltemps`、新的 `ct_CallTempsNs`
  转发。`ct_CallTempsNs` 的 7 个 static 改为 `impl CallTemps` 的实例方法。
- **与 `type-spec.tsv` 的差异**：`ct_CallTempsNs` 行（singleton-instance /
  `CallTemps::get()`）与 `CallTemps` 行（0 方法）是 S0.5 旧计划；本 DDR 按 S2
  卡（H-03）“owner Parser/ParseUnit session、无 `CallTemps::get()`”定稿。
  S2-02 落代码时同步更正这两行（`ct_CallTempsNs` → 删除/并入；`CallTemps`
  → 7 个实例方法），并在 `python3 tools/check-oo-ddr.py --check` 下重跑。

## 责任

- 保存 `ct_OutConv[32]` / `ct_ArgTemp[512]`；
- 提供 append/read/reset；
- 不负责解析、不负责发射。

## 不变量

- `noutconv <= 32`；
- `nargtemp <= 512`；
- 行只能由 owner 追加；
- reset 只清计数，不释放表。

## 生命周期

- `Parser` session（进程内单例 `g_parse`）按值持有一个 `CallTemps`；
- **不是“一个 unit 一个实例”**：实例随 Parser 存活，unit 开始时由
  `calltemps_reset()` 清计数（表容量静态，不重建、不释放）；
- unit 结束随 Parser 继续存活，下一个 unit 复用同一实例；
- **不提供 `CallTemps::get()`**。

## 依赖

- `Parser` 通过字段持有 `CallTemps`；
- `Expr`/`ParseUnit` 通过 parser/session 指针访问；
- 不再使用 `g_calltemps`。

## 接口

```text
CallTemps
  int nargtemp()
  void set_nargtemp(int)
  int noutconv()
  void set_noutconv(int)
  ct_ArgTemp *argtemp_at(int)
  ct_OutConv *outconv_at(int)
  void reset()
```

## 模式

Session ownership + object table；不引入 Singleton，不引入 Repository。

## 迁移

- 删除 `ct_CallTempsNs`；
- 删除 `g_calltemps`，改 `Parser` 字段 `g_parse.calltemps`；
- 7 个实例方法落 `impl CallTemps`；
- 109 个调用点改为 `Parser::get()->calltemps()->method(...)`（或先取
  `struct CallTemps *ct = Parser::get()->calltemps();` 再 `ct->method(...)`）；
- C 名由 emitter 映射。

## 签收

- ARCH `lead`：2026-12-12（责任/不变量/生命周期/无 `get` 定稿，见上）；
- REV `review-p42`：待签（S2-01 复核；`type-spec.tsv` 的 CallTemps 行
  `ddr_signed` 已含 `ARCH 2026-12-12`）；
- 状态：ARCH 已签；REV 签后 S2-02 开工。

## 验收

- `grep ct_CallTempsNs` = 0；
- `grep g_calltemps` = 0；
- 两个 parser/session 实例互不影响；
- `check-ast` 0 failed。

## 状态

DDR 已定（ARCH `lead` 签 2026-12-12）；代码未迁移；REV 签后 S2-02 开工。
