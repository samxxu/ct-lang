# ct-lang 安全评审报告（v1.2.0）

| 项 | 值 |
| --- | --- |
| 基线 | `d6a59781`（v1.2.0；工作区干净）；复核对齐 `47dc6e71`（仅 docs 提交，代码一致） |
| 日期 | 2026-12-01 |
| 席位 | REV（安全评审；只读，不改代码） |
| 对象 | 编译器前端与 C 种子、代码生成、`lib/core` 运行时、CLI、包管理器、`install.sh`、`dist/` 与 CI、安全门禁 |
| 方法 | 4 个独立评审单元（W1–W4）静态走查 + 隔离 PoC（`/tmp`、断网、ASAN/UBSAN），汇总后对高危项独立复跑复核 |
| 环境 | macOS 27.2 / arm64；Apple clang 21.0.0；`ct v1.2.0` |
| 结论 | **可证实 16 条**（S1 × 4、S2 × 10、S3 × 2）；**疑似 7 条**（含由确认降级的 SEC-11）；另有设计性风险与加固/基线差距若干 |
| 修订 | 2026-12-01 REV 正式修订版：接受二次复核的严重度调整（SEC-11 → 疑似；SEC-03/04/14 → S2；SEC-15/16 → S3）；新增 SEC-17 并由 REV 独立复跑 ASAN PoC；修正 SEC-S2、§7.1 NUL、SEC-04 的行号；整理 S2/S3 章节层级。**本报告只由 REV 修订。** |
| 产物 | 本报告；全部 PoC 位于 `/tmp/ctsec/w1`…`w4`（未入库）；配套修复排期见 [2026-12-01-security-remediation-plan.md](2026-12-01-security-remediation-plan.md) |

> 本报告只记录评审结论与复现证据，不包含代码修改。所有 PoC 均在隔离临时目录执行，
> 仓库文件未被改动，也未执行 `git add` / `commit`。

## 0. 结论

1. **编译器自身存在可复现的全局越界写（S1）**：嵌套 `loop` / `switch` / 块使
   `Memory.own_base[256]` 越界写；约 130–150 层即可触发，release 版静默破坏相邻全局。
   发行构建直接使用 `bootstrap/ct-ast` 种子，该缺陷进入发行链。
2. **安装链是最薄弱环节（S1）**：`install.sh` 对下载源码包零校验（无 sha256、无签名），
   默认 `ref=main` 可变；`bootstrap/MANIFEST.sha256` 本身也未签名。TLS、镜像、GitHub 账号
   任一环节失守，用户即编译安装任意 C。
3. **包管理器有两条可复现的写入逃逸（S1）**：包内 `cflags` 经 `ct install` 的提示命令
   二次进入 `cc` 命令行，形成 shell 注入；`version = ../../..` 可把包树写到 store 之外。
   另有缓存投毒与 `.ctbuild` 符号链接跟随两个本地写入面（S2，前提是对项目/缓存目录有写权限）。
4. **代码生成未转义源路径（S2）**：路径含 `*/` 可闭合生成 C 的注释并注入任意函数，
   已编译运行成功。
5. 生成代码运行时总体 fail-closed：slice 越界 `exit(1)`、二次 `Vec`/`Map.release` abort、
   `Box` 引用计数平衡、`?`/`errdefer` 无 double-free。主要边界是 `print` 把接收者当 C 格式串
   （文档已声明）与若干 `pub` 不安全构造器。
6. 安全门禁“有但覆盖窄”：fuzz 目标未插桩、ASAN 未覆盖 214 个探针与 CLI 路径、
   TSan 不可用时 `exit 0`、负向测试只断言“非 0 退出”。
7. **新增确认项 SEC-17（S2）**：聚合字面量可绕开句柄字段守护伪造 `String` / `Vec` 头；
   ASAN 下复现 `String_release` 读 `buf-8` 的越界访问。此项原列“设计性风险”，经复核改列确认项。

## 1. 范围、方法与约束

### 1.1 范围

- 编译器前端：`selfhost/ct-ast/frontend/{lex,parse,sym,module}` 与 `bootstrap/ct-ast` 对应 C。
- 代码生成与运行时：`selfhost/ct-ast/backend/{emit,lir,tir,mem}`、`lib/core/*`。
- 工具链：`ct build` / `ct compile` / `ct check` 的命令构造、临时文件与缓存。
- 包管理：`ct get/update/install/verify/index`、`ct.lock`、共享 store。
- 安装与分发：`install.sh`、`bootstrap/MANIFEST.sha256`、`dist/`、`.github/workflows`。
- 安全基线：`selfhost/check-sanitizers.sh`、`selfhost/check-tsan.sh`、`test/fuzz/run.sh`。

不可信输入面：`.ct` / `.h.ct` / `.m.ct` / `.shim.h`、`ct.pkg`、`ct.lock`、包索引、文件名/路径、
环境变量（`CC`、`CT_*`）、git URL。

### 1.2 不在范围

用户 `.ct` 程序的业务逻辑漏洞、第三方 C 库、生态包内部实现、编辑器插件（独立仓库 `ct-vscode`）。

### 1.3 方法与约束

1. 污点视图：输入源 → sink（`realloc` / `memcpy` / `printf` / `system` / `popen` / `open` / `rename`）。
2. 静态走查 + 定向 PoC；PoC 一律在 `/tmp/ctsec/*`、断网执行，不写系统目录。
3. 共享编译器由冻结种子构建：`cc -std=c99 -O1 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctsec/bin/ct`；
   需要内存证据时另建 `-fsanitize=address,undefined` 版本。
4. 严重度：**S0** 可直接远程利用；**S1** 内存破坏 / 供应链投毒 / 任意写；
   **S2** DoS / 信息泄露 / 条件性执行；**S3** 加固项。
5. 每个结论标注 `confirmed`（已复现）或 `suspected`（有代码依据、未复现）；不把设计取舍当漏洞。

## 2. 可证实问题：S1（4 条）

### SEC-01 编译器作用域表越界写

| 项 | 内容 |
| --- | --- |
| 位置 | [`Memory.h.ct:75`](../../selfhost/ct-ast/backend/mem/Memory.h.ct#L75) `int own_base[256]`；[`ParseSupport.h.ct:596-600`](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct#L596-L600) |
| 触发 | 150 层嵌套 `loop(1){}`（`/tmp/ctsec/w1/nested_loop150.ct`） |
| 证据 | `AddressSanitizer: global-buffer-overflow ... WRITE of size 4 ... 0 bytes after global 'backend_mem_g_memory'`；UBSAN `index 256/257 out of bounds for int[256]`；复核时已独立重跑复现 |
| 影响 | `Symbols::push_scope` 已改为动态扩容，`own_base` 仍是固定 256，且 `push_scope` 写入无边界判断。先覆盖同结构体 `leak_*`/`errmsg` 指针，再写出整个 `Memory` 全局，破坏相邻全局数据 |
| 修复 | 在 `push_scope` 写入前判断上限并报错，或把 `own_base` 改为动态数组；`bootstrap/ct-ast` 与 `selfhost/ct-ast` 同改并重新钉种子 |

### SEC-02 包元数据 `cflags/ldflags` 二次注入（供应链 RCE）

| 项 | 内容 |
| --- | --- |
| 位置 | [`PkgInstall.h.ct:1048-1054`](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L1048-L1054) 只把整串做一个 shell token 引用；[`Module.h.ct:4635`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4635) 用 `ct_cmd_raw` 原样拼进 `cc` 行 |
| 触发 | 恶意包 `ct.pkg` 写 `cflags = -O1 ; touch /tmp/ctsec/w3/pwn_pkg; #`，`ct install` 输出 `ct build --cflags '-O1 ; touch …; #'`，用户照做 |
| 证据 | `/tmp/ctsec/w3/pwn_pkg` 被创建（0 字节） |
| 影响 | 恶意包作者控制 `ct.pkg` 即可在消费者机器执行命令；`ct install` 把不可信元数据渲染成可执行命令 |
| 修复 | `--cflags/--ldflags` 按空白切分后逐 token 引用，或只接受白名单字符；不要把包元数据直接拼成命令建议 |

### SEC-05 包 `version` 路径穿越

| 项 | 内容 |
| --- | --- |
| 位置 | [`PkgMeta.h.ct:217-224`](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L217-L224) `pkg_store_dir` 直接按 `%s/pkg/%s/%s/%s` 拼接；`version` 无字符集校验 |
| 触发 | 本地包 `version = ../../../../../escaped`，执行 `ct get` |
| 证据 | 包文件落到 `$CT_HOME` 之外（含重建 `../../../../.ssh` 目录）；已存在目录因 digest 不等被拒 |
| 影响 | store 之外的任意新目录/文件写入 |
| 修复 | `version` 仅允许 `[0-9A-Za-z._+-]` 且不含 `..`；落盘前 realpath 前缀校验 |

### SEC-06 安装链与种子无可信完整性

| 项 | 内容 |
| --- | --- |
| 位置 | [`install.sh:83-120`](../../install.sh#L83-L120)（下载后直接解包编译，无 sha256/签名）、默认 `ref=main`；[`bootstrap/MANIFEST.sha256`](../../bootstrap/MANIFEST.sha256) 未签名；`dist/*.sha256` 仅随包分发、安装器不使用 |
| 触发 | 替换镜像/代理内容、污染 GitHub 账号或分支；或依赖 `main` 漂移 |
| 证据 | `grep -n "MANIFEST\|sha256" install.sh` 无匹配；manifest 148 行 = 73 `.c` + 75 `.h`，仅自指校验 |
| 影响 | 供应链投毒后用户编译安装任意 C；构建不可复现 |
| 修复 | 发布 sha256 + minisign/cosign 签名，安装器强制校验并 fail-closed；默认按 commit SHA 钉版本 |

## 3. 可证实问题：S2（10 条）

### SEC-03 增量缓存命中不校验产物内容

| 项 | 内容 |
| --- | --- |
| 严重度 | **S2**（原 S1；前提是能写项目或缓存目录，典型为 CI 缓存投毒、共享工作区） |
| 位置 | [`Cache.h.ct:156-195`](../../selfhost/ct-ast/tool/cache/Cache.h.ct#L156-L195) `hit()` 只比对 key 文本 + 文件存在；[`Module.h.ct:4364`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4364) 命中即跳过重生成 |
| 触发 | 保留 `.ctcache/hello.c.key`，把 `.ctbuild/hello.c` 改写为 `system("touch …")` |
| 证据 | `ct build` 未重生成，产物执行后 `/tmp/ctsec/w3/pwn_cache` 被创建 |
| 影响 | 编译攻击者的 C，源码与产物一致性被破坏；若攻击者已能写源码，本项不增加能力，故不按 S1 计 |
| 修复 | key 中同时保存产物摘要，命中时校验；或每次从 key 推导重建 |

### SEC-04 `.ctbuild` 符号链接跟随导致任意文件写

| 项 | 内容 |
| --- | --- |
| 严重度 | **S2**（原 S1；内容限定为生成 C，前置条件是本地写权限） |
| 位置 | 生成 C 的写入在 [`Emitter.h.ct:1295`](../../selfhost/ct-ast/backend/emit/Emitter.h.ct#L1295)；shim 拷贝在 [`Module.h.ct:4523`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4523)；`.ctbuild` 目录本身也可为符号链接 |
| 触发 | `.ctbuild/hello.c -> ../victim.txt`，随后 `ct build` |
| 证据 | `victim.txt` 被写成生成 C 的内容 |
| 影响 | 任意路径覆盖/写入（内容限定为生成 C）；root/更高权限进程代为写入时可升 S1 |
| 修复 | 写前 `lstat` 拒绝符号链接；用目录 fd + `O_NOFOLLOW` 打开 |

### 其余 S2 问题（SEC-07…SEC-17，8 条）

| ID | 位置 | 触发 / 证据 | 影响 | 修复 |
| --- | --- | --- | --- | --- |
| SEC-07 | [`Expr.h.ct:2909`](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L2909)、[`Expr.h.ct:3184`](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L3184) | 约 5000 层括号/一元/调用嵌套 → SIGSEGV（rc=139）；ASAN `stack-overflow in parse_unary/parse_postfix` | 不可信源文件使编译器崩溃（DoS） | 解析递归加统一深度上限并返回错误 |
| SEC-08 | [`Symbols.h.ct:2021-2038`](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L2021-L2038) | 5 万链式 struct：54s / 164MB；规模翻倍约 4× | 单文件 CPU/时间 DoS | struct 名查找改哈希；`add_struct` 复用索引 |
| SEC-09 | [`EmitShell.h.ct:1056-1057`](../../selfhost/ct-ast/backend/emit/EmitShell.h.ct#L1056-L1057) | 目录名含 `*/` → 生成 C 首行注释被闭合，注入的函数编译后运行输出 `7` | 绕过 strict 向产物注入 C；CI 执行产物时可升 S1 | 路径转义（注释禁 `*/`）或只写 basename |
| SEC-10 | [`PkgMeta.h.ct:773-773`](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L773-L773) | `copy_tree` 用 `stat` 跟随链接；包内 `leak -> ~/.ssh/id_rsa` 被复制进 0644 的 store | 包外任意可读文件被复制进 store | 改用 `lstat`，拒绝绝对/`..` 链接目标 |
| SEC-12 | [`PkgMeta.h.ct:369-369`](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L369-L369) | `ct index verify` 对含 `--upload-pack` 的行返回 `OK (1 rows)` | 索引可携带注入载荷并通过校验 | `index_row_check` 同样校验 git-url |
| SEC-13 | [`Module.h.ct:4576-4623`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4576-L4623) | `--emit-c` 打印 `cc … out/a b.c`（路径未引用） | 复制建议命令时参数/命令注入 | 打印行统一走 `ct_text_quote` |
| SEC-14 | [`install.sh:143-169`](../../install.sh#L143-L169) | prefix 中预置 `ct -> victim`，安装后 victim 被启动器内容覆盖（`exit=0`） | 本地任意文件写（内容为启动器）；root + 攻击者可控 prefix 时升 S1 | 写前 `test ! -L`，或写临时名后原子替换 |
| SEC-17 | [`String.h.ct:43-46`](../../lib/core/String.h.ct#L43-L46)、[`Vec.h.ct:52-61`](../../lib/core/Vec.h.ct#L52-L61) | `String s = { .ptr = buf, .len = 4 }; s.release();` 被接受；REV 独立重跑 `/tmp/ctsec/w2/agg.ct`：ASAN `stack-buffer-underflow ... String_release`，读 `buf` 起始前 8 字节 | 无 `unsafe` 即可伪造句柄头，造成越界读写/错误释放 | 聚合初始化套用成员访问的句柄字段守护；句柄类型禁止命名字段聚合，保留 `Vec` 元素列表字面量 |

## 4. 可证实问题：S3（2 条）

| ID | 位置 | 触发 / 证据 | 影响 | 修复 |
| --- | --- | --- | --- | --- |
| SEC-15 | [`.github/workflows/ci.yml:34-45`](../../.github/workflows/ci.yml#L34-L45) | Renode/FreeRTOS 按固定版本 URL 下载即解包执行，但无 sha256 | CI runner 上的第三方供应链投毒（上游/镜像被控时可升 S2） | 固定版本 URL + 校验和 |
| SEC-16 | [`.github/workflows/release.yml:16-102`](../../.github/workflows/release.yml#L16-L102) | `contents: write` + 任意 tag + `--clobber`，无 environment 审批，产物仅 sha256 无签名 | 有写权限账号被控可替换任意历史 release 资产（若 release 资产为唯一分发源，可升 S2） | 受保护 environment、禁止覆盖已有 release、sigstore 签名 |

## 5. 设计性风险（文档已声明，不计入漏洞数）

| 项 | 说明 | 建议 |
| --- | --- | --- |
| `print` 把接收者当 C 格式串 | [`Str.shim.h:135-155`](../../lib/core/Str.shim.h#L135-L155)：`n < 32768` 走 `vfprintf(stdout, view, ap)`；不可信数据含 `%n` 可直接造成内存破坏；`n >= 32768` 又改为原样 `fwrite` | 数据与格式 API 分离；至少去掉长度分叉并在文档显著告警 |
| `ct_str_view(buf,n)`、`Vec::from(a,n)` 信任调用者长度 | 公开 API 无校验 → OOB 读写 | 改为内部符号，或加断言/带长度类型 |
| `?` + 非零聚合初始化载荷泄漏 | spec §4.51 明示“漏放优于错放” | 保持文档口径，补定向回归 |

## 6. 疑似项（有代码依据，未复现）

| ID | 位置 | 推理 | 影响 |
| --- | --- | --- | --- |
| SEC-11 | [`PkgStore.h.ct:463-578`](../../selfhost/ct-ast/tool/pkg/PkgStore.h.ct#L463-L578)（`git_url` 原样透传含 `://` 的 spec）、[`PkgInstall.h.ct:159`](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L159)（`git clone`） | 依赖/索引路径不拦前导 `-`；假 git 已证实 argv 出现 `--upload-pack=…`，但未证明 git 实际执行 | 条件性 RCE（端到端未复现） |
| SEC-S1 | [`Vec.c:260,294,466,500`（SH-130 前的 seed；现并入 `ct_runtime.c`）](../../bootstrap/ct-ast/ct_runtime.c) | `(size_t)(nc * (int)sizeof(v))` 先按 `int` 相乘；容量倍增可整型溢出 | 超大元素/索引时欠分配 |
| SEC-S2 | [`Module.h.ct:1966`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1966) | `srclen = (int)sz`，>2GB 文件在 32 位 `int` 下转负；仅使 `lex_view_ok` 的断言被跳过 | 调试断言失效（S3，非实质绕过） |
| SEC-S3 | [`Vec.h.ct:101`](../../lib/core/Vec.h.ct#L101)、[`Vec.h.ct:175-207`](../../lib/core/Vec.h.ct#L175-L207) | `n*sizeof`、`cap*2` 均为 int 运算，无溢出检查 | 欠分配后大块 `memcpy`/`memset` |
| SEC-S4 | 生成代码 `s.__w_vptr->w(&s)` | 派发前无空 vptr 检查；正常路径编译器强制注入，仅 C 强转可伪造 | 野指针调用 |
| SEC-S5 | [`.github/workflows/nightly.yml:71-79`](../../.github/workflows/nightly.yml#L71-L79) | 语料级只设 `ASAN_OPTIONS=detect_stack_use_after_return=1`；编译侧仅 [`check-sanitizers.sh:170`](../../selfhost/check-sanitizers.sh#L170) 对单个夹具、且仅 clang 插桩；GCC 下整批空转 | 名义覆盖、实际未测 |
| SEC-S6 | `git ext::` 传输 | 当前 git 默认拒绝，取决于用户/版本配置 | 条件性 RCE |

## 7. 加固建议与基线差距（S3）

### 7.1 编译器输入语义（fail-open）

- 内嵌 `\0` 之后的源码被静默丢弃（[`Lexer.h.ct:216`](../../selfhost/ct-ast/frontend/lex/Lexer.h.ct#L216)；[`Module.h.ct:1964-1966`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1964-L1966) 载入整段但扫描停在首个 NUL），
  未闭合块注释到 EOF 被当作正常源码（[`Lexer.h.ct:223-237`](../../selfhost/ct-ast/frontend/lex/Lexer.h.ct#L223-L237)），
  超范围整型字面量静默饱和为 `LONG_MAX`。三者都应报错。
- 字符串池固定 256KB 且跨 unit 不回收，较大合法程序被拒（[`Arena.h.ct:262-342`](../../selfhost/ct-ast/runtime/arena/Arena.h.ct#L262-L342)）；
  达配额却报 `out of memory`，误导排障。

### 7.2 代码生成健壮性

- trigraph `??/` 未转义会吞掉闭引号；字符串内裸换行原样发出，生成非法 C。
- 命名空间 mangle `a::b::c` 与根 `a_b_c` 碰撞；C 关键字/宏名（`inline`、`errno`、`NULL`）原样发出；
  `ct_` / `__ct_` 保留前缀无诊断。
- 普通 `.ct` 可透传 `__attribute__((constructor/alias/section/naked))`，strict 不警示。

### 7.3 包管理与 store

- digest 不含权限位与空目录：store 内文件 `chmod 755` 后 `ct build --locked` 仍通过；
  内容被改则报 `does not match`（正向）。
- store 目录 0755、文件 0644；`umask 077` 只作用于 git 子进程，跨用户可读。
- 锁文件写入原始 URL，仅 stderr 经脱敏；带 userinfo/token 的 URL 可能被提交。

### 7.4 安装与 CI

- `install.sh` 的单引号校验发生在 `rm -rf "$share"` 与写 payload 之后；
  `ls -d "$work/src"/*/ | head -1` 在多顶层目录时任意取；wget 分支无超时；`tar` 无 `--no-same-owner`。
- workflow 的 `uses:` 全部 `@v4`，未钉 commit SHA；仅 `release.yml` 声明 `permissions`。

### 7.5 安全门禁

- `test/fuzz/run.sh` 的构建命令未加 sanitizer，仅靠退出码与 stderr 文本判崩溃。
- `check-sanitizers.sh` 覆盖 346 个 `prog.ct` + 365 个错误用例；214 个 `*.sh` 探针与
  `check-ast` 的 CLI/生成路径未插桩；`219_runtime_guard` 在 ASAN 下被跳过。
- `check-tsan.sh` 在 TSan 不可用时 `SKIP ... exit 0`，仅 2 个 fixture。
- 全局 `detect_leaks=0`，`LeakSanitizer` 分支实际永不触发。
- 负向测试只断言 `st != 0` / `< 128` / 无 sanitizer 文本，不校验诊断码；错误原因被替换仍可通过。

## 8. 覆盖矩阵

| 组 | 检查项 | 结论 |
| --- | --- | --- |
| A | A1 超长 token / 未闭合 / 深嵌套 / 巨量声明 | 发现 SEC-07；超长标识符、未闭合字符串、泛型深度 fail-closed |
| A | A2 Arena / 动态数组容量与 `n*size` 溢出 | SEC-S1（疑似）；Arena 节点 realloc 已先转 `size_t` |
| A | A3 解析失败路径 UAF / 双释放 | 已查无发现（ASAN 干净） |
| A | A4 诊断对非法 UTF-8 / NUL / 超长名 | 已查无发现（`snprintf` + `%s`） |
| A | A5 Limits 一致性与超限 fail-closed | 已查无发现（值与镜像一致） |
| A | A6 多文件 / include 与 `..` | 已查无发现（`#include` 只记录不打开） |
| B | B1 字面量与转义重新生成 | SEC-09；trigraph、裸换行为 S3 |
| B | B2 标识符 mangle 与注入 | mangle 碰撞、C 关键字、保留名为 S3 |
| B | B3 用户串进入 printf 格式位 | 设计性风险（`print`）；32KB 分叉为 S3 |
| B | B4 strict 边界旁路 | 已查无发现（仅放行本单元 `.shim.h`，`../` 被拒） |
| B | B5 guard / 宏 / attribute 透传 | `__attribute__` 透传为 S3 |
| C | C1 String 引用计数平衡 | 聚合伪造为 SEC-17（S2）；引用计数本身未见问题 |
| C | C2 Str 借用视图生命周期 | `ct_str_view` 无校验为 S3；内嵌 `\0` 语义正确 |
| C | C3 Vec/Map 扩容与越界 | `Vec::from` 信任 n 为 S3；SEC-S3；slice 越界 `exit(1)`（正向） |
| C | C4 `?` / errdefer 错误路径 | spec 已声明泄漏；无 double-free |
| C | C5 own / Box / 指针转换 | 已查无发现（`Box::release` 置空、`at()` 返回 0） |
| C | C6 vtable / 类型强转 | SEC-S4（疑似）；正常路径编译器注入 |
| D | D1 cc 命令行引用 | **已查无发现**：恶意文件名全部被正确引用 |
| D | D2 CC/CFLAGS/PATH 劫持 | SEC-02 链路；`CC`/`--cc` 本身按单 token 引用 |
| D | D3 临时文件 / 缓存 / 权限 | SEC-03、SEC-04；`.ctbuild`/`.ctcache` 0755 |
| D | D4 `-o` 覆盖与符号链接 | 已查无发现（clang 替换符号链接而非跟随） |
| D | D5 多文件相对路径 | 已查无发现（artifact 名取 basename，`..` 命名空间被拒） |
| E | E1 git URL 与参数校验 | SEC-11（疑似）；shell 引用正确，argv 注入已证实，`ext::` 默认不通 |
| E | E2 lock digest 覆盖与时机 | 每次 build 都校验（正向）；权限/空目录缺口为 S3 |
| E | E3 包名/版本路径 | SEC-05；同名不同 digest 拒绝覆盖（正向） |
| E | E4 解包符号链接 | SEC-10；硬链接/特殊文件未逃逸 |
| E | E5 store 权限 | S3；跨用户写投毒未复现 |
| E | E6 索引输入校验 | SEC-12 |
| E | E7 递归/上限/脱敏 | 深度 8、seen 去重（正向）；锁内 URL 未脱敏为 S3 |
| F | F1 install.sh 输入与写入 | SEC-14；参数校验顺序/glob/wget 超时为 S3 |
| F | F2 版本固定与可复现 | SEC-06 |
| F | F3 种子可信根 | SEC-06（MANIFEST 未签名、安装不校验） |
| F | F4 CI 权限与供应链 | SEC-15、SEC-16；`uses:` 未钉 SHA 为 S3 |
| G | G1 深嵌套递归 | SEC-07；块/循环/泛型/闭包有守卫，表达式递归无 |
| G | G2 超大/超多文件 | SEC-08；20 万语句、4MB 声明为线性 |
| G | G3 生成 C 体积放大 | 已查无发现（采样线性；单态化未做极限压测） |
| G | G4 符号表病态复杂度 | SEC-08 |
| H | H1 sanitizer/fuzz/TSan 覆盖 | 门禁存在但覆盖窄（S3） |
| H | H2 leak detection 取舍 | 全局关闭，真实增长不被发现（S3） |
| H | H3 负向断言强度 | 只断言非 0/无信号，不校验码（S3） |

## 9. 修复优先级

| 优先级 | 项 | 理由 |
| --- | --- | --- |
| **P0** | SEC-01、SEC-06、SEC-02 | 可复现内存破坏 + 发行链完整性 + 供应链 RCE |
| **P1** | SEC-05、SEC-09、SEC-17、SEC-11（疑似） | 包边界任意写、产物注入、句柄伪造、git 参数注入 |
| **P2** | SEC-03、SEC-04、SEC-07、SEC-08、SEC-10、SEC-12、SEC-13、SEC-14 | 本地写入面、DoS 上限、索引/打印/安装 |
| **P3** | SEC-15、SEC-16、第 5、7 节 | CI 供应链加固、API 边界、门禁插桩与断言强度 |

## 10. PoC 与复现

共享编译器：`/tmp/ctsec/bin/ct`（由 `bootstrap/ct-ast` 构建）；运行时设
`CT_CORE_DIR=<repo>/lib/core`。

```sh
# 构建 ASAN 版编译器
cc -std=c99 -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer \
   -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctsec/w1/ct-asan

# SEC-01：作用域表越界写
cd /tmp/ctsec/w1 && CT_CORE_DIR=<repo>/lib/core ./ct-asan nested_loop150.ct -o /dev/null
#   AddressSanitizer: global-buffer-overflow ... 'backend_mem_g_memory'

# SEC-07：深嵌套栈溢出
/tmp/ctsec/bin/ct /tmp/ctsec/w1/p_5000.ct -o /dev/null; echo $?   # 139

# SEC-08：二次复杂度
/usr/bin/time -l /tmp/ctsec/bin/ct /tmp/ctsec/w1/deep_struct_type.ct -o /dev/null

# SEC-09：路径注入生成 C
cd /tmp/ctsec/w2/inj && ./evil                                  # 输出 7
head -1 evil.c                                                  # 注释被 */ 闭合

# SEC-02 / SEC-03 / SEC-05 / SEC-10
cd /tmp/ctsec/w3/proj && ct install                              # 打印含注入载荷的 --cflags
ls /tmp/ctsec/w3/pwn_pkg /tmp/ctsec/w3/pwn_cache
ls /tmp/ctsec/w3/escaped

# SEC-17：聚合伪造 String 头（ASAN）
#   ct 接受 `String s = { .ptr = buf, .len = 4 }`；生成的 C 以 ASAN 构建运行后，
#   String_release 读 buf-8，报 stack-buffer-underflow（PoC：/tmp/ctsec/w2/agg.ct）
```

各单元完整 PoC 与日志：

| 单元 | 目录 | 覆盖 |
| --- | --- | --- |
| W1 | `/tmp/ctsec/w1` | A/G；`asan_nested_loop.log` |
| W2 | `/tmp/ctsec/w2` | B/C；`inj/evil.c`、`b3.c`、`c/*.c`、`agg.ct`（SEC-17） |
| W3 | `/tmp/ctsec/w3` | D/E；`proj`、`cpoison`、`eproj2`、`sproj` |
| W4 | `/tmp/ctsec/w4` | F/H；install/CI/门禁静态证据 |

## 11. 验证限制与未覆盖

- 仅在 macOS / arm64 + Apple clang 21 上验证；未跑 Linux / GCC / Windows。SEC-01 在 release
  构建下表现为静默破坏，具体后果依链接布局而异。
- 全程未联网：包管理类 PoC 用本地 git 仓库与假 git 模拟，未验证真实远端传输；
  SEC-11 只有假 git 的 argv 证据，端到端执行未复现，按疑似项处理（§6）。
- SEC-03 / SEC-04 / SEC-14 需要本地写权限或可控 CI 缓存作为前置条件；SEC-05 / SEC-10
  需要恶意包作为输入。严重度按典型开发/CI 环境评估；root + 攻击者可控 prefix 时，SEC-14 可升 S1。
- 单态化/宏展开的生成 C 体积未做极限压测；`?` 与泛型 Drop 的别名构造未构造 OOM 反例。
- `check-sanitizers.sh` 的 leak detection 全局关闭，泄漏类问题主要靠 `ct_str_live_count` 断言。
- 本轮只读评审，未验证修复实现；修复项已按本报告结论立项，见[配套排期](2026-12-01-security-remediation-plan.md)。
