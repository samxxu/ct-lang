# CORE-STR · `Str` 工厂（插队）

| 项 | 值 |
| --- | --- |
| 编号 | `CORE-STR`（维护工作流，不占 phase、不 bump） |
| 状态 | **已排期（2026-12-09），插在 v1.4.1 前** |
| 来源 | `std/issues/0021-str-from-cstr-factory.md`；用户 2026-12-09 修正 |
| 范围 | `Str.from_char_str` / `Str.from_bytes` / `CharStr.to_str`；`ct_str_view` 从消费端撤下 |
| 非目标 | 不改 `Str` 为 owning；不复制数据；不改 STD 包 |

## 1 API

```ct
Str.from_char_str(const char *p)
Str.from_bytes(const char *p, int len)
char_str.to_str()
```

- `from_char_str`：NUL 结尾；`NULL` 返回空视图；
- `from_bytes`：显式长度；可含内嵌 `\0`；`len < 0` 拒绝/归一为空；
- `to_str()`：等价于 `from_char_str`；
- 全部只借用，不复制；生命周期由调用方保证。

## 2 `ct_str_view`

- 从公开文档/示例/消费端用法撤下；
- 内部可保留为 private/internal helper；
- 能安全内收再删，不在首版强行全删；
- 不为“删函数”改所有调用点，避免扩大范围。

## 3 排期

| 日期 | 任务 |
| --- | --- |
| 2026-12-09 | 实现三个入口 + `ct_str_view` 收口；core 测试 |
| 2026-12-10 起 | v1.4.1 R1 顺延一天 |

## 4 验收

- `"hello".to_str().len() == 5`；
- `from_char_str("hello").len() == 5`；
- `from_char_str(0).len() == 0`；
- `from_bytes("a\0b", 3).len() == 3`；
- `char_str.to_str()` 等价；
- 借用逃逸负例；
- 公开文档/示例不再要求 `ct_str_view(p, len)`；
- Linux/GCC + macOS/clang。

## 5 理由

- `ct_str_view(p, len)` 把长度计算和 C 风格自由函数暴露给消费端，不符合类型化写法；
- 工厂/成员方法更适合 STD/JSON 的消费端；
- 插队因为它小、只动 core，是 STD issue 0021 的直接解阻项。
