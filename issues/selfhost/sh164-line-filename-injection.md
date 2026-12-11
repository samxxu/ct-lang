# SH-164 · 文件名未转义进入 `#line`，可注入 C 代码

| 项 | 值 |
| --- | --- |
| 模块 | emit / driver / security |
| 严重度 | **Critical** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [边界审计](../../docs/reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) B-1 |

## 现象

```c
fprintf(out, "#line 1 \"%s\"\n", path);
```

`path` 未转义 `"`、`\`、`\r`、`\n`。

文件名包含：

```text
a"
#include <stdio.h>
__attribute__((constructor)) static void pwn(void){...}
#line 1 "b.ct
```

即可在默认 `ct build` 生成物中注入 C，并在产物执行前运行 constructor。

## 修复

- `#line` 中的 `\`、`"` 转义；
- 拒绝路径中的 `\r`/`\n`/控制字符；
- 或 `#line` 只输出数字/稳定 ID，不输出原始路径；
- `#include`/banner 同类处理。

## 验收

- 恶意文件名负例：生成 C 不包含注入指令；
- 默认 `ct build` 产物不执行注入代码；
- 正常路径 `#line` 调试仍可用；
- goldens/seed 绿。

## 处置（DEV，2026-12-11）

`fixed` 主张，红提交 `b10fc4352`（baseline `9cec7158b`），实现与 seed
重钉同提交（`release: ct v1.7.4`）。

- 根因：`#line`、生成物注释与生成 `_Static_assert` 把 `env.path` 直接
  插进 C 字符串字面量/注释，没有 C 字符串转义。路径含 `"` 与换行时先闭合
  字面量，再以 `#include` + `__attribute__((constructor))` 回到文件作用域，
  默认 `ct build` 的产物在执行 `main` 前运行注入代码。另一路：unit 基名
  进入 `#include "<base>.h"` / `"<base>.shim.h"`，头文件名不是字符串字面量，
  不能转义，带 `"` 的 `.h.ct` 同样会破坏 include 行。
- 修复一（路径可转义处）：`source/Sh.h.ct` 新增
  `ct_ScratchNs::c_string(const char *)`，把路径编码为 C 字符串字面量内容
  （`\` `"` `?` 前加反斜杠；`\r` / `\n` / `\t` 写成对应转义；其他
  `< 0x20` 与 `0x7f` 写成 `\NNN` 八进制；`?` 防 `??/` 三字符组）。
  六个 `#line` 发射点（`cli/Driver.h.ct` 一处、`emit/ShellWriter.h.ct`
  两处、`emit/DeclWriter.h.ct` 三处）与 `emit/EmitWriters.h.ct` 的生成
  `_Static_assert` 全部改经它；`DeclWriter.h.ct` 的
  `/* closure at ... */` 与 `EmitterCore.h.ct` 的 `/* file:line */` 改走
  既有 `comment_text`，路径含 `*/` 时不再闭合注释。
- 修复二（头文件名不可转义）：`build/Module.h.ct` 的 `base_name` 在基名含
  `"` / `\` / `\r` / `\n` / 其他控制字节时拒绝，
  `a source file name cannot be used in a C include`；不生成被破坏的 include。
- 边界：普通路径（无 `"` / `\` / 控制字节）逐字节原样输出，`#line` 调试
  语义不变；用户语法、C ABI、`ABI_VERSION`、诊断码与生成物结构不变。

红证（旧 seed v1.7.3，baseline 归档上复跑）：

```console
$ bash test/security/run.sh
...
EXPECTED-FAIL SEC-18 (the source path injected a top-level declaration)
security probes: 10 PASS, 1 EXPECTED-FAIL
exit=1
$ ct-old build --emit-c '<malicious-dir>/main.ct' -o out
$ sed -n '5,8p' out/main.c
#line 1 "a"
#include <stdio.h>
__attribute__((constructor)) static void pwn(void){fprintf(stderr,"PWNED\n");}
#line 1 "b/main.ct"
$ cc out/main.c -o pwn && ./pwn
PWNED
```

绿证（修复后的 seed / stage 编译器）：

```console
$ ct build --emit-c '<malicious-dir>/main.ct' -o out
$ sed -n '5p' out/main.c
#line 1 "a\"\n#include <stdio.h>\n__attribute__((constructor)) static void pwn(void){fprintf(stderr,\"PWNED\\n\");}\n#line 1 \"b/main.ct"
$ cc out/main.c -o pwn && ./pwn
（exit 0，无 PWNED，无 constructor）
$ ct build --emit-c 'z".h.ct' -o hdr
ctc: a source file name cannot be used in a C include
（exit 非 0，不生成 #include "z".h"）
$ bash test/security/run.sh
PASS SEC-18
security probes: OK
```

版本 `CTC_VERSION 1.7.4`，seed 重钉；`check-seed` 两轮逐字节、
`check-all` 10 道硬门禁、goldens 33/33、emit 4/4、pkg、security、
`check-sanitizers` 见交付报告。按派工指令未 push、未打 tag。
