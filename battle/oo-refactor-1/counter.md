# 反对 B：对象化

- `return &m->pools` 仍是 Tell, Don't Ask；
- 调用方可以绕过 `TModule` 直接改表；
- 只读无法由 C 类型系统强制；
- 如果以后要换存储，view 会让调用方绑定布局；
- 真正 OO 应让 `TModule` 提供行为，记录不暴露。

结论：把 6 个记录对象化，删除 view。
