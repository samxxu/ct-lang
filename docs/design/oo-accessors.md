# S5-01 accessor 逐项分类（only-down）

- 日期：2026-12-13
- 表：[oo-accessors.tsv](oo-accessors.tsv)
- 范围：指针返回型 accessor 候选（不含 `get()`/`host()` 单例取用器），当前 **84** 项；
  冻结审计的 **98** 为 S3/S4 删除 facade 前的旧值，本表按 only-down 记录当前值。
- 分类规则：
  - `view`：返回 `const struct X *` 或方法名以 `_view` 结尾，只读；
  - `behavior`：返回可变 `struct X *`，或会写 owner；必须挂在 host 方法上（`host` 列），
    不得作为领域对象，不得新增 setter。
  - 例外：`ct_parser_calltemps`（Parser.h.ct:495）为 S2 的自由 accessor，host 记 `Parser`，
    归类 `behavior`（返回可变 `CallTemps *`）。
- 结果：**7 view / 77 behavior**；36 个 host。
- 复核：`bash test/check-accessors.sh`（行数 = 当前扫描数；class ∈ view/behavior；host 非空）。
