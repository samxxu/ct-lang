# string-cast-1 关闭

| 项 | 值 |
| --- | --- |
| 状态 | `closed`（2026-11-28；EDITOR 判决 B） |
| 争点 | `(String)str` / `(Str)string` cast 糖 + 普通实参隐式转换 |
| 结论 | 不做隐式、不做 C cast 糖；保留 as_str/to_string；cast 到 struct/未知类型是缺陷 |
| 证据 | `battle/string-cast-1/verify.json`（25 evidence；1500 调泄漏、ASan UAF、C99 cast 非法） |
| 进入 | SH-124 cast 拒绝；未来显式命名转换另提案 |
| 不修改 | 源码、规范、测试；只落判决 |
