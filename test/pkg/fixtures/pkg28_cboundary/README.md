# PKG-28 `c-boundary` 清单键 fixture

本目录是 [PKG-28](../../../../issues/packages/pkg-28-c-boundary-unknown-key-warning.md)
的最小包夹具：每个子目录是一个只含 `ct.pkg` + 一个 `.c` 的包，用来钉住
`ct get` 清单解析对 `c-boundary` 的处理。

| 目录 | 键/值 | 期望 |
| --- | --- | --- |
| `allow/` | `c-boundary = allow` | `ct get` 退出 0，stderr 为空 |
| `strict/` | `c-boundary =   strict`（值两侧留白） | `ct get` 退出 0，stderr 为空 |
| `bogus/` | `c-boundary = bogus` | 退出 0，固定诊断 `has invalid value 'bogus' for key 'c-boundary'`，不得再报 unknown key |
| `unknown/` | `c-boundry = allow`（真正未知的键） | 退出 0，仍报 `has unknown key 'c-boundry'` |

- 探针：`test/pkg/pkg28_cboundary.sh`（由 `test/pkg/run.sh` 调用）；探针把本目录复制到
  `mktemp -d` 后再安装，因此 fixture 本身不被写入。
- 包名 `cballow` / `cbstrict` / `cbbogus` / `cbunknown` 各自唯一，避免 store 串包；
  `publisher = ct` 只用于离线路径，不代表官方发布。
- 夹具只证明清单解析边界，不含 `c-boundary` 的构建语义；后者由 `test/ast/p65_policy.sh`
  覆盖。
