# battle/s225-c2-tostring 反对席（REQ）

## 立场

SH-225 C2 明确要求删除 `String::to_string()`。即使实现是深拷贝，也应把深拷贝调用点统一迁移到明确的 `Str.to_string()`/`s.as_str().to_string()` 形态，然后删除，不应保留一个被卡面判为删的成员。

## E1 命令与原始输出

```console
$ grep -n "String::to_string\|C2" issues/selfhost/sh225-string-conversion-symmetry.md
| C2 | 删 | `String::to_string()`（恒等，...） | ... |
```

## E2 锚点

- `issues/selfhost/sh225-string-conversion-symmetry.md:23`：C2 删除项；**不利于己方**：卡面称其“恒等”，与源码深拷贝不一致，说明卡面需要事实核对。
- `lib/core/String.h.ct`：`to_string` 实现是 `ct_str_alloc` 深拷贝。
- `test/ast/lang45_agginit_call.sh`：迁移 `s.to_string()` 为 `s.as_str().to_string()` 触发方法调用接收者限制，需测试迁移配合。

## E3 可证伪预测

若接受保留当前方法，SH-225 的 C2 验收将无法闭合；若实施迁移+删除，需要同时改夹具与可能的调用绑定。

## E4 代价量化

- 保留：C2 未完成，卡片需改；
- 立即删：需要迁移 7 个测试文件的 String 接收者调用，其中 aggregate initializer 用例需要临时绑定；附带测试期望核对。

## E5 对主张席最强论点的 steelman 回应

主张席证明了当前不是恒等，这成立；但它不能推出“永远保留”。若保留深拷贝是目标，应明确新事实与新卡面；若目标是删除，则必须付出调用点迁移代价并配套验证。
