# B2 CallTemps

- 起止：03-08～03-19
- Owner：DEV `dev-v136`
- 范围：`CallTemps` + 109 调用点
- owner：Parser/ParseUnit session，无 `CallTemps::get()`
- 验收：`grep ct_CallTempsNs|g_calltemps` = 0；`check-ast` 0 failed
- 回滚：按 parser/session 调用方分批
