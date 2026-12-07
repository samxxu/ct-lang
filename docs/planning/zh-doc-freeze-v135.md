# v1.3.5 中文文档冻结基线

| 项 | 值 |
| --- | --- |
| 冻结提交 | `ea2a3f0d1` |
| 日期 | 2026-12-07 |
| 版本 | 1.3.4 |
| 范围 | README / language-spec / tutorial / guide-for-c-programmers |
| 用途 | DOC-116 英文全文重译的 E1 基线 |

> **冻结规则**：本清单生成后，中文源文档不再为英文重译做措辞性改动。
> 若中文必须修改，改动者需在提交正文登记“冻结后变更”，并通知 DOC-116 重译对应节；
> 不得静默让英文镜像落后。

## 文件基线

| 文件 | 行数 | sha256 |
| --- | ---: | --- |

| `README.md` | 365 | `ebf985c935caa1c17d811109f836e46d0899ca70e7d0252121a61fa74d0dbbf1` |
| `docs/language-spec.md` | 4664 | `b6ee75070924312cf730d273675107a5e7cdf0a514c0b830c96d8621373a4cfb` |
| `docs/tutorial.md` | 2653 | `61db42073467f50b210a5a07e8663fe732eb3cb2ccef2a92273b411649adcb1c` |
| `docs/guide-for-c-programmers.md` | 620 | `90b536edb97accc83cf28f49e95bacfe5dc556b470260a5fa4a9b43044d4f74b` |

## 英文范围

DOC-116 按 [DOC-106](../../issues/docs/doc-106-english-docs-parity.md) 的配对规则重译所有 `*.en.md`；
本清单只冻结中文源，不冻结英文现有内容。

## 验收

- `sha256` 与上表一致（重译前复核一次）；
- 中文若变更，必须在 DOC-116 处理记录里登记并重译对应节；
- 英文完成后 `check-docs` EN 配对/链接/outline 断言绿。
