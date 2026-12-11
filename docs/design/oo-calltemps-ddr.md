# CallTemps DDR（2026-12-11）

## 分类

`CallTemps`：parser-owned table object，不是 singleton namespace。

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

- `Parser`/`ParseUnit` session 持有；
- 一个 unit 一个实例；
- unit 结束随 session 结束；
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
- 删除 `g_calltemps`；
- 7 个实例方法；
- 109 个调用点改为 `parser->calltemps().method(...)` 或等价的 session 访问；
- C 名由 emitter 映射。

## 验收

- `grep ct_CallTempsNs` = 0；
- `grep g_calltemps` = 0；
- 两个 parser/session 实例互不影响；
- `check-ast` 0 failed。

## 状态

DDR 已定；代码未迁移。S2 开工前不再讨论 owner。
