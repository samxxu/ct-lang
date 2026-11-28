# battle/string-cast-1 判决

> **状态：`closed`**（2026-11-28；裁判 EDITOR；1 轮 claim/counter/evidence）。
> **结论：B 胜。不做 String/Str 的普通实参隐式转换，也不把 C 风格 cast 作为方法糖。保留 `.as_str()` / `.to_string()`；当前 cast 接受 struct/未知类型并 emit 非法 C，是独立缺陷（SH-124）。**

## 1 逐项判决

| J | 结论 | 依据 |
| --- | --- | --- |
| J-1 所有权 | **B 胜** | 当前 `(String)v` 只是 C cast：不 retain/不分配；同 struct 下双 release 触发 ASan UAF。`(Str)s` 只是 alias，owner 释放后悬垂。 |
| J-2 隐式成本 | **B 胜** | `Str→String` 每调 1 次 malloc+copy；`takeo(v.to_string())` 1000 调 live=1000，临时 owner 未释放。隐式化会把泄漏变成默认行为。 |
| J-3 生命周期 | **B 胜** | `take(s.as_str())` 被 callee 存储后 ASan UAF；cast 形态绕过 SH-106 逃逸 lint；A 明说不防 callee 存储。 |
| J-4 解析/兼容 | **B 胜** | C99/C11 6.5.4 禁止 cast 到 struct；跨 struct 直接 cc 硬失败；同 struct 是扩展且所有权错误；`(NoSuchType)n` 也被接受。 |
| J-5 诊断/重载 | **B 胜** | ct 层无 cast 诊断，只从 cc 报错；普通实参 mismatch 在 `ct check` 下 rc=0（`--types` 才能抓）；加上隐式转换会让误用更难定位。 |
| J-6 实现/回归 | **B 胜** | A 需要 parser/type/emit/调用点临时清理 220–360 行，seed regen；B 只需拒绝 cast + 负例，不改变现有 154 个显式调用点。 |

## 2 采纳：B

1. `String` → `Str` 仍用 `s.as_str()`（借用，零分配）；
2. `Str` → `String` 仍用 `v.to_string()`（独立 owning 副本）；
3. **普通实参不自动转换**；`f(String)`/`g(Str)` 的类型不匹配保持硬错；
4. **不把 `(String)`/`(Str)` 作为方法糖**；C cast 不承载 borrow/copy 语义；
5. 当前 cast 到 struct/未知类型应报错，而不是 emit 非法 C（SH-124）。

## 3 为什么不接受 A 的“优雅”

- 154 个显式跨越点确实存在，但 `as_str`/`to_string` 是**自解释**的；
- cast 隐藏“是否分配/是否借用/谁释放”，不是优雅，是把成本藏起来；
- 如果将来要做语法糖，另立**显式**提案：
  - 只允许 `Str(s)` / `String(v)` 这类明确命名的转换；
  - 不允许 C 风格 `(T)`；
  - 不在普通实参隐式转换；
  - 必须先解决临时 owner 释放与视图逃逸。
- 本判决不否定“更短写法”的需求，否定的是“用 C cast + 隐式参数”这两个载体。

## 4 证据限制

- `check-ast` 未完整跑完（442 ok / 0 FAIL 后停在 p77 网络段），不作为全量门禁结论；
- LeakSanitizer 本平台不支持，泄漏用 `ct_str_live_count`；
- 当前树 `ct` 对 struct cast 的接受是既有缺陷，不因本判决合法化。

## 5 后续

- SH-124：拒绝非标量/未知类型 cast，补负例；
- 若用户要显式语法糖，另开提案，限定“显式命名、无隐式参数、borrow/copy 语义可见”。
