# C Shim Contract (DOC-91)

> English · [中文](c-shim-contract.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Audience**: authors of handwritten C shims (`<base>.shim.h` / `<base>.shim.c`), `.m.ct`
> static mapping units, and bare-metal board adaptation (including ISR and DMA). **Not covered**:
> the internal ABI of compiler outputs ([§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only)
> specifies `--lib` separately), C++, and full vendor-SDK compatibility.
>
> **Authority**: the C boundary and the strict rules are governed by
> [language-spec §4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only);
> this document specifies only the naming, ownership, error codes, contexts, ABI and testing
> obligations a shim author must follow. Where the two conflict, the language specification
> wins and this document is corrected.
>
> **Evidence level**: a host mock and a Renode smoke test are **not** equal to a real board;
> real DMA transfer still belongs to
> [TEST-22（中文）](../issues/testing/test22-dma-real-transfer-hardware-gated.md) (hardware-gated).
> This document adds no language keyword; `isr_safe` / `no_alloc` / `no_block` are comment tags
> only.
>
> **Item-by-item semantic boundaries** (whether a given C spelling passes through, is a strict
> no-go, or must go through a shim) are in the
> [C Interop Semantics Matrix](c-interop-semantics-matrix.en.md); this document covers only the
> author obligations on the shim side.

## 1. Files and naming

| # | Clause | Criterion |
| --- | --- | --- |
| N-1 | The shim and the mapping unit share **the same directory and the same base name**: `<base>.m.ct` + `<base>.shim.h` + optional `<base>.shim.c`; if `.shim.c` exists, `.shim.h` must exist | `a shim source needs a matching .shim.h` |
| N-2 | Both `.m.ct` and `.h.ct` probe the sibling `<base>.shim.h`: the shim of `.m.ct` goes onto the consumer's compile line, the shim of `.h.ct` enters the public header automatically; the build-output directory copies that shim along with the build, so `--emit-c` is self-contained | [§4.10](language-spec.en.md#410-map-new-in-phase-11--sh-20-extension-ct-ast-only), [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only) |
| N-3 | Function names are `<domain>_<verb>`; board-level public entry points use `board_*` (`board_init` / `board_idle` / `board_dma_submit`). Peripherals use `uart_*` / `dma_*` / `clock_*`; existing samples are registered as they are and are not renamed | The prefix is consistent within one shim; exported names must not collide with N-4 |
| N-4 | Shim export names must not occupy Ct's reserved surface: `ct_*`, `_ct_*`, `core_*`, `std_*`, `String_*`, `Str_*`, `Vec_*`, `Map_*`, `Result_*`, `*_iface`, `*_vtbl`, `*_Drop_drop`, `main` | Generated artefacts and Ct runtime symbols must not be shadowed |
| N-5 | The header must have an include guard (`<BASE>_SHIM_H`) and be includable by C99 on its own; include only C headers, never `.h.ct` or generated output | `cc -std=c99 -fsyntax-only` passes for it alone |
| N-6 | A shim header must not contain Ct-internal types: `Str` / `String` / slices / `box<T>` / `Vec` / `Map` / `Option` / `Result` / interface values / vtable / `own` | Any out-of-bounds type is changed to a C scalar, `const char *` + length, or an opaque `struct` |
| N-7 | Strings across the boundary: the C side uses `const char *` + `size_t len` and does not assume NUL termination; on the Ct side only `to_char_str(buf, cap)` is an explicit exit, and passing `.data` directly is a hard error | [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only), `test/ast/p80_cstr` |
| N-8 | Under strict, `.ct` / `.h.ct` may only `#include "<this unit>.shim.h"`; `extern` prototypes, raw C declarations, function-like macros and `#ct-raw` are all hard errors, and the exit is `.m.ct` or `.shim.c` | [§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only); `test/ast/p65_include.sh`, `p65_raw_extern.sh` |

**strict is a guardrail, not a sandbox.** The contents of a shim, and a `.c` linked in through
`--ldflags`, can still bypass the file boundary (D65-8). N-5…N-7 are therefore **author
obligations**, not compiler guarantees.

**The const contract for read-only views (LANG-47, v1.2.6).** `Str` is a borrowed read-only UTF-8
view, so in the generated C `struct Str.ptr` is `const char *` while the owner `String`'s `ptr`
stays `char *`. A shim must not recover a writable pointer from a `Str`: read-only entries always
take `const char *` + length (N-7), and writing bytes requires an explicit `char *out` + capacity
(O-1), with the caller supplying the owner or an independent copy. The layout and calling
convention of `Str` / `String` are unchanged (16 bytes on LP64), but the generated read-only
prototypes carry `const`, which is a source/header-level incompatibility:
translation units built against an old header must all be rebuilt, and old `.o` files must not be
reused.

**Internal-layer manifest exception (D-032).** `selfhost/ct-ast/ct.pkg` and `lib/core/ct.pkg`
each write `c-boundary = allow`, resolved as "the package root covers the subtree": the scope of
one manifest is the whole subtree from its directory down to the root the unit belongs to, so
`lib/core` covers the subtree that includes `utf16/`, and subdirectories carry no manifest of
their own; when a subdirectory does carry one, the nearest wins. Consumers (ordinary directories
with no manifest) and the scope of `leaks` come from the same source and still default to
strict / warn; outside the two internal manifests there is no allow window.
[§4.66](language-spec.en.md#466-c-boundary-c-boundary-and-shims-phase-65-ct-ast-only)

## 2. Ownership

Every pointer/length/handle that crosses the boundary must be annotated in the shim header with
one of the three kinds below; a missing annotation is treated as undefined:

| Annotation | Meaning | Who frees it |
| --- | --- | --- |
| `/* borrow */` | Read/write only for the duration of this call | The caller; the shim must not keep it, free it or use it across threads |
| `/* transfer-in */` | Owned by the shim/driver after the call returns | The shim; the Ct side must not touch it until the agreed return point |
| `/* transfer-out */` | Owned by Ct after the call returns | Ct; must use the paired `<domain>_free` / `release`; a direct `free()` is forbidden |

| # | Clause | Criterion |
| --- | --- | --- |
| O-1 | `const` only means the shim **does not write**; any write requires `T *`, and the comment must state the written length | The header signature matches the comment |
| O-2 | Lengths are always passed explicitly, never derived from NUL or a sentinel value; a returned length uses an out parameter, and `-1` is not reused as "error" | See §3 |
| O-3 | Borrowed views (`Str`, slices, `box.at()`, `Map.get()` results) must not be kept across a shim call; crossing the boundary requires `to_char_str(buf, cap)` first or a copy into an owning handle | [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only) |
| O-4 | A `transfer-out` return value must have a paired free function; `pkt_open` ↔ `pkt_free`, `board_alloc` ↔ `board_free`, the names paired and declared in the same header | `examples/tour/15_memory/manual_shim` |
| O-5 | A borrowed-view return (`pkt_peek`) does not bump the reference count; the caller must not free it, and the original handle dangles after it is freed | `examples/tour/15_memory/manual_shim_wrong` is the negative case |
| O-6 | A hidden buffer that the shim itself `malloc`s may be dismantled only by the shim's free function; `free(p)` on the Ct side is a contract violation | The same negative case |
| O-7 | Global/static state belongs to the shim; the Ct side must not assume it is thread-safe; sharing across tasks must declare a lock or a single-thread constraint in the header comment | Header comment `/* ctx: ... */` |
| O-8 | Ct's `own` / `Drop` do not automatically call the shim's free function unless the wrapper type explicitly implements `impl Drop` | [§4.9](language-spec.en.md#49-autodrop-new-in-phase-5-ct-line-only) |

## 3. Error codes

| # | Clause | Criterion |
| --- | --- | --- |
| E-1 | C return values use an `int` status: `0` success, a negative `BOARD_E_*` failure; a legal value range and error codes must not share the same number (lengths, indices and handle values are never sentinels) | The header gives `#define BOARD_E_*` and its meaning |
| E-2 | `NULL` is returned only when "no object" is itself a legal state; if `NULL` can also mean failure, a separate status or out parameter must disambiguate | The header comment states `can be NULL` |
| E-3 | `errno` is captured **immediately** inside the shim and converted to `BOARD_E_*`; it must not be left for the caller to read, nor kept across calls | `ct_sock_errno` in `test/bindings/posix-socket/posix/socket.shim.h` |
| E-4 | Recoverable errors must not be expressed with `abort()` / `longjmp()`; `abort()` is for invariant violations only | The error path returns a status |
| E-5 | The Ct wrapper converts the status into `Result<T, CtError>` in `.h.ct`; `Result` does not cross the C ABI, and the C side never sees `Result` | [§4.61](language-spec.en.md#461-return-err-payload-type-contract-phase-43-ct-ast-only), [§4.62](language-spec.en.md#462-postfix--error-propagation-phase-44-ct-ast-only); `examples/45_error_return_contract` |
| E-6 | Error-code values are only appended, never reused; deleting or redefining one must bump the shim's ABI version (§6 A-5) | The header's version macro |

**The conversion boundary in one sentence**: the C side passes only "a status + out parameters";
the Ct side translates them into `Result` in `.h.ct`; never let a `Result`, a `String` error
message or an exception cross the shim boundary.

## 4. DMA / async: five hard clauses

The following five are **hard clauses**, not recommendations. Violating one fails the shim
contract; "the test did not blow up" is not a reason to let it pass.

| # | Clause | Meaning |
| --- | --- | --- |
| D-1 | **Submit transfers ownership** | After `board_dma_submit(buf, len, cb, ctx)` returns, `buf` belongs to the driver; the Ct side must not `release`, reallocate, write or move the buffer until the completion callback returns |
| D-2 | **Completion returns ownership** | Ownership returns to Ct once the completion callback returns; only then may the buffer be freed, reused or submitted again. When the callback runs in an ISR, "return" is only an ownership state, and the free must be deferred to task context |
| D-3 | **The callback context must be declared** | Every callback is marked `/* ctx: isr */` or `/* ctx: task */` in the header; an undeclared context is a violation and must not default to `task`; an ISR must not call an entry not marked `isr` |
| D-4 | **Borrowed views must not cross the submit point** | Do not keep a borrowed view of a `Str`, a slice, `box.at()` or `Map.get()` past the submit; data that must cross the async boundary has to be an owning handle whose lifetime covers the completion callback's return |
| D-5 | **Free only after completion** | Freeing or reusing the buffer before the callback returns is a use-after-free; after the callback returns, read the status first, then decide whether to reuse or free; error paths also return ownership inside the callback |

**Ownership state machine**

| Point in time | Buffer owner | Ct side may | Ct side must not |
| --- | --- | --- | --- |
| Before calling `board_dma_submit` | Ct | read, write, free | — |
| From submit returning until the callback returns | Driver | read metadata only, post events | `release`, reallocate, write, move, keep a borrowed view |
| After the callback returns | Ct | free, reuse, handle errors by status | submit the same buffer to a transfer that has not finished |

**Callback signature and semantics** (suggested shape; the shim picks the names, the
responsibilities do not change):

```c
/* ctx: isr */
typedef void (*board_dma_done)(void *ctx, int status);

/* transfer-in: buf 在返回后归驱动；完成回调返回后归还。
   ctx: task（提交本身可在任务上下文调用） */
int board_dma_submit(void *buf, size_t len, board_dma_done cb, void *ctx);
```

- status reuses the error codes of §3; `0` means the transfer completed, a negative value means
  an error.
- A failed submit (a negative return) means **no transfer happened**; the buffer still belongs to
  Ct, and the callback must not be called.
- The callback must be called exactly once; do not submit the same buffer again from inside the
  callback.
- Inside an ISR callback do only: read/write `volatile` MMIO, fixed-length copies, set/clear
  flags, post events; **forbidden**: heap allocation, blocking, `Drop`, reference-count release,
  `printf`, locks, and task APIs that may block.
- When work must be deferred, only post an event; the task context frees/reuses.

**Evidence boundary**: `test/ast/p67_dma.sh` only proves that the DMA1 Stream6
`PAR/M0AR/NDTR/CR` descriptor writes read back consistently (EN stays 0, **it does not claim that
any byte was moved**); Renode's DMA model does not guarantee the data stream. Real transfer still
belongs to TEST-22; this document constrains only the API responsibilities.

## 5. Context: ISR / task / boot

Contexts are expressed with comment tags, **no new language keyword** is added, and the compiler
does not verify them:

```
/* ctx: boot, no_alloc */         启动阶段；禁止阻塞，分配能力由平台声明
/* ctx: task */                   任务上下文；可按文档分配/阻塞
/* ctx: isr, no_alloc, no_block, isr_safe */   ISR；只允许有界、非阻塞操作
/* ctx: any */                    与上下文无关的纯函数
```

| # | Clause | Criterion |
| --- | --- | --- |
| C-1 | Every shim entry carries one `ctx:` at its declaration in the header; a callback marks its own context separately | The header comment is greppable |
| C-2 | `boot` implies `no_block`; any heap allocation must explicitly write `alloc: heap`, and the platform allocator must already be initialised | The boot path does not call the scheduler |
| C-3 | `task` may allocate/block, but the comment must state a bound or "may block"; a `task` entry not marked `isr` must not be called from an ISR | The call graph is one-directional |
| C-4 | The `isr` allowed set: `volatile` MMIO reads/writes, fixed-length memory copies, flags, event posting, returning; for the forbidden set see D-3 and the ISR entries of §4 | Code review + ASan/real-board evidence |
| C-5 | An ISR must not `Drop` / `retain` / `release` reference counts; when work must be deferred, only post an event | The async boundary of [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only) |
| C-6 | `isr_safe` / `no_alloc` / `no_block` are **documentation labels**, not type-system promises; the compiler does not prove them, and tests plus the real board provide the evidence | [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only) |

**Submit-point check**: before calling `board_dma_submit`, the Ct side must confirm that the
buffer is an owning handle, or is static/stack-allocated with a lifetime covering the callback;
the `{ptr,len}` of a `Str`, a slice view, or the `.data` of a temporary `String` must not be
handed to an asynchronous transfer.

## 6. ABI

| # | Clause | Criterion |
| --- | --- | --- |
| A-1 | Integers crossing the boundary use fixed widths from `<stdint.h>` (`int32_t` / `uint32_t` / `uint64_t`); do not use `int` / `long` to express registers, descriptors or protocol fields | No bare `long` field in the header |
| A-2 | `size_t` is only for memory lengths; persisted/wire lengths use a fixed width plus range checks | The length parameter types are consistent |
| A-3 | Handles use an opaque `struct <domain>_handle *`; the layout stays in `.shim.c`, and the header exposes no fields | The caller cannot `sizeof(*h)` |
| A-4 | Alignment: DMA/MMIO buffers are aligned to the peripheral requirement (`_Alignas` or a linker script); shared ABI structs carry no `packed`/bit-fields; padding is not assumed to be zero | `_Alignas` pass-through is in [§4.35](language-spec.en.md#435-c11-alignment-and-generic-selection-ct-ast) |
| A-5 | The calling convention is the C default; `__attribute__((…))` is allowed only in a shim/`#ct-raw`, and must be accepted by the target C compiler; no C++ ABI promise | [§4.36](language-spec.en.md#436-gnu-__attribute__-ct-ast) |
| A-6 | Versioning: `#define <BASE>_ABI_VERSION <n>` + `uint32_t <domain>_abi_version(void)`; within the same major only append (struct fields appended at the tail, functions added but never removed); renaming/removing a field or changing semantics bumps the major | The version function is implemented and called by tests |
| A-7 | Variadics cross the boundary only with explicit documentation; methods may be variadic (both T template literals and V variadic methods are supported; the vtable slot is `ret (*)(void *, <named...>, ...)`, see §4.83), but a variadic C API should still be wrapped by a shim with fixed parameters when crossing the boundary; the variadic tail is not type- or count-checked, so it is the caller's responsibility | [§4.22](language-spec.en.md#422-variadic-functions-ct-ast), [§4.31](language-spec.en.md#431-variadic-function-pointers-ct-ast), [§4.83](language-spec.en.md#483-variadic-methods-lang-32--d-035-ct-ast-only) |
| A-8 | Shared structs must not contain a vptr/interface value; a Ct struct with `use Trait` has a different layout from a pure C struct, so a cross-ABI mirror must use explicit fields | [§4.2](language-spec.en.md#42-struct--use--append-a-vptr-field), `test/bindings/README.md` §4 |

## 7. Testing and registration

### 7.1 host mock (no hardware, repeatable)

```bash
# owned vs borrowed：shim.c 拥有 malloc，Ct 只用 pkt_open/pkt_free
CT_C_BOUNDARY=allow CT=$(command -v ct) bash examples/tour/run.sh 15_memory/manual_shim
# 期望：ok 15_memory/manual_shim、ok 15_memory/manual_shim_wrong，退出码 0

# header-only 与 .shim.c 两种形态
CT_C_BOUNDARY=allow CT=$(command -v ct) bash examples/tour/run.sh 08_shim
# 期望：ok 08_shim/header_inline、ok 08_shim/compiled_source，退出码 0

# strict 只允许本单元 shim；同名 base 两个 shim 是硬错
bash test/ast/p65_include.sh "$(command -v ct)"     # OK p65/include
bash test/ast/p65_hdr_shim.sh "$(command -v ct)"    # OK p65/hdr-shim
```

`CT_C_BOUNDARY=allow` is for host mocks only: `examples/tour/run.sh` `cd`s into the case
directory, so paths no longer carry the `examples/` prefix; a production shim should not use this
switch to bypass strict.

### 7.2 Renode smoke test (no new hardware dependency)

```bash
sh test/baremetal-renode/run.sh "$(command -v ct)"
# 0 通过；77 跳过（缺少 arm-none-eabi / Renode / 宿主权限）；1 失败
# 通过时 UART 逐字节等于 test/baremetal-renode/prog.expected.out：
#   boot ok / clk=168 / btn=0 / dma=1 / tick=3
```

Renode's USART does not sample the baud rate, and buttons default to released; this is pre-pilot
evidence, not a real-board conclusion. DMA descriptors can be checked separately:

```bash
sh test/ast/p67_dma.sh "$(command -v ct)"   # OK p67/dma（只验寄存器，不验搬运）
```

### 7.3 Shim change regression checklist

| # | Check | Command/evidence |
| --- | --- | --- |
| R-1 | Naming, guard, same base name, `.shim.c` has a paired header | N-1…N-6 of this document; `p65_hdr_shim.sh` |
| R-2 | The header contains no Ct-internal type; strings use `const char *` + length | Manual review + `cc -std=c99 -fsyntax-only` |
| R-3 | Every pointer/handle has a `borrow` / `transfer-in` / `transfer-out` annotation | The header diff |
| R-4 | status and `errno` are converted immediately; `Result` exists only in `.h.ct` | `test/bindings/posix-socket`, `examples/45_error_return_contract` |
| R-5 | Every entry has a `ctx:`; an ISR has no allocation/blocking/`Drop` | Header comments + code review |
| R-6 | The DMA path satisfies D-1…D-5; no borrowed view after the submit | host mock + `p67_dma.sh` + the TEST-22 boundary statement |
| R-7 | The ABI version is bumped (when something was removed or changed); a shared struct has no vptr/bit-field/packed | A-1…A-8 |
| R-8 | Both the host mock and Renode (or a recorded 77 skip) have run; the document links still resolve | `tools/check.sh g4` |

### 7.4 Registered shims

| shim | Form | Clauses |
| --- | --- | --- |
| [examples/tour/08_shim/header_inline](../examples/tour/08_shim/header_inline/csv/fields.shim.h) | header-only, `static inline` + macros | N-1, N-5, R-1 |
| [examples/tour/08_shim/compiled_source](../examples/tour/08_shim/compiled_source/tick/tick.shim.c) | `.shim.c` holds the state | N-1, O-7, R-1 |
| [examples/tour/15_memory/manual_shim](../examples/tour/15_memory/manual_shim/pkt/pkt.shim.h) | hidden payload, owned/borrowed | O-4…O-6, R-3 |
| [examples/47_chain_factory/src/http](../examples/47_chain_factory/src/http/http.shim.h) | `.m.ct` + header-only adapter layer | N-1, N-6 |
| [test/baremetal-renode](../test/baremetal-renode/board.h) | bare-metal `board_*` / `uart_*` / `dma_*`, SysTick ISR | N-3, C-2…C-5, D-1…D-5 |
| [test/bindings/posix-socket](../test/bindings/posix-socket/posix/socket.shim.h) | POSIX wrapper, `errno` captured immediately | E-2, E-3 |

## 8. Prohibitions (one page)

1. Writing `#include <...>`, `extern` prototypes, function-like macros or `#ct-raw` in `.ct` /
   `.h.ct` (strict).
2. Putting `Str` / `String` / slices / `box` / `Vec` / `Map` / interface values into a shim
   header.
3. Using `NULL`, `-1` or a zero length as both an error and a legal value.
4. `release`, reallocating, writing or moving a DMA buffer after submitting it; freeing inside an
   ISR callback.
5. Keeping a borrowed view until after async completion; treating `.data` as a NUL-terminated
   string.
6. Freeing a `transfer-out` handle with `free()`; freeing a `borrow` view.
7. Exposing an ABI struct layout, bit-fields, `packed` or C++ types in a shim header.
8. Changing shim semantics without bumping the ABI version; changing a strict boundary without
   going through a language proposal.
