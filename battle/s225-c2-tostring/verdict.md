# battle/s225-c2-tostring 裁决（EDITOR）

判决：**C2 的“恒等”前提不成立；在获得独立深拷贝替换 API 与完整调用点迁移方案前，保留 `String::to_string()` 的当前深拷贝语义**。不要把 `copy()` 当作删除后的替代（它是共享引用，会改变 p81 语义），也不要未经调用点迁移就删除。

## 理由

- 源码显示 `String::to_string()` 是 `ct_str_alloc` 深拷贝；卡片 C2 文本需要事实修订；
- p81 `record`/`boxstr` 期望依赖深拷贝；`copy()` 输出已证明不兼容；
- `s.as_str().to_string()` 在 aggregate initializer 中触发 LANG-45，迁移需要显式临时绑定/测试改造；
- 因此 C2 未闭合：由 REQ 修订卡片（明确保留深拷贝或另立 `dup`/迁移方案），再进入删除批次。

## 后续

1. SH-225 其他已完成项继续保留；C2 不签完成；
2. REQ 在下一个 planning 批修订 C2 文本/命名；
3. 若要求删除，迁移批次需覆盖 7 个测试文件并附 aggregate initializer 的负例/正例。
