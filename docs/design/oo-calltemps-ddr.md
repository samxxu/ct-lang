# CallTemps DDR（2026-12-11；S2-01 ARCH 签 2026-12-12）

## 分类

`CallTemps`：parser-owned table object，不是 singleton namespace。

## 归属与注入（S2-01 定稿；R2）

- **Owner**：`Parser` session（`selfhost/ct-ast/grammar/Parser.h.ct` 的
  `static struct Parser g_parse`）。表按值放进 **`ct_ParserScratch`**
  （`struct CallTemps calltemps;`，10→11 字段；row 类型字段不受 only-down
  限制），`Parser` 通过 `scratch` 字段持有；不堆分配、不做第二个单例。
  **不**直接加在 `pub struct Parser` 上：那会把 Parser 字段 6→7，新增一条
  `grammar/Parser fields 7 > pinned 6` 的容量红（REV S2-01 复核实测）。
- **入口**：`Parser::get()->scratch.calltemps`（字段路径；调用点可先取
  `struct CallTemps *ct = &Parser::get()->scratch.calltemps;`）。
  **不新增 `Parser::calltemps()` 访问器**：Parser 方法已是 17 > pinned 14
  （SH-178 容量红），再加一个方法只会加重该红；`ct_ParserScratch` 也不加方法
  （row 方法只降不升）。
- **禁止**：`CallTemps::get()`、文件级 `g_calltemps`、新的 `ct_CallTempsNs`
  转发。`ct_CallTempsNs` 的 7 个 static 改为 `impl CallTemps` 的实例方法。
- **与 `type-spec.tsv` 的差异（S2-02 必须同步更正三行）**：
  1. `ct_CallTempsNs`（singleton-instance / `CallTemps::get()`）→ 删除/并入；
  2. `CallTemps`（0 方法）→ 7 个实例方法；
  3. `ct_ParserScratch`（10 字段）→ 11 字段（新增 `struct CallTemps calltemps`）。
  S2-02 落代码时同步更正并重跑 `python3 tools/check-oo-ddr.py --check` 与
  `python3 tools/type_cap_report.py --check`（后者必须仍为原 6 条，无新增）。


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
- 删除 `g_calltemps`，表落 `Parser.scratch.calltemps`；
- 7 个实例方法落 `impl CallTemps`；
- 109 个调用点改为 `Parser::get()->scratch.calltemps.method(...)`，或先取
  `struct CallTemps *ct = &Parser::get()->scratch.calltemps;` 再 `ct->method(...)`；
- C 名由 emitter 映射。

## 签收

- ARCH `lead`：2026-12-12（R1 责任/不变量/生命周期/无 `get` 定稿）；
  **2026-12-12 R2 修订**：落点改 `ct_ParserScratch`、入口改字段路径、补
  S2-02 的三行 TSV 更正与 `check-oo-ddr`/`type_cap_report` 验收（按 REV
  S2-01 复核 FAIL 的容量债意见）；
- REV `review-p42`：R1 FAIL（Parser 字段 6→7 新增容量红）；R2 待复签；
- 状态：ARCH 已签；REV 复签后 S2-02 开工。

## 验收

- `grep ct_CallTempsNs` = 0；
- `grep g_calltemps` = 0；
- 同一 Parser 单例连续 parse 两个 unit 时，unit 起点 `reset()` 后计数不串
  （不承诺多 Parser 实例，Parser 是单例）；
- `check-ast` 0 failed；`type_cap_report --check` 仍为原 6 条（无新增）；
- `check-oo-ddr --check` 517/38 绿（三行 TSV 更正后）。

## 状态

DDR 已定（ARCH `lead` 签 2026-12-12，R2）；代码未迁移；REV 复签后 S2-02 开工。
