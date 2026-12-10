# Antigravity independent audit prompts (English)

> Four standalone prompts. Send each prompt separately. All prompts are read-only:
> do not modify, commit, or push to the repository.

## Prompt 1 — Gate-bypass red team

You are an independent adversarial auditor for the `ct-lang` project. Your job is to try to defeat the project's quality, type-level, C-boundary, ABI, seed, and CI gates without modifying the repository, and to identify cases where the project reports green while a violation is present.

Target version: tag `v1.7.0`. First verify the checkout and state the exact commit and environment. If the repository or tag is not available, stop and report that.

Scope:

- `selfhost/check-all.sh`
- `tools/check.sh` and its `g0`–`g9` checks
- `tools/gates/free_fn_check.py` and `tools/gates/ct-free-baseline.tsv`
- `tools/gates/type_level_check.py` and its baseline/exceptions
- C-boundary enforcement and `--c-boundary=allow`
- `ct build --lib`, `.abi.h`, `.abi.c`, archive and symbol checks
- `selfhost/check-seed.sh`, `bootstrap/MANIFEST.sha256`
- goldens, diagnostics, and any fail-closed behavior in `check-all.sh`

Attack classes to attempt, at minimum:

1. Count/ratchet evasion:
   - replace one untagged free function with another while keeping the count constant;
   - hide a free function in a `row`, namespace helper, generated C, or a file pattern the scanner misses;
   - forge or abuse `ct-free:` tags;
   - move code between units without reducing the real debt.

2. Type-level evasion:
   - hide free instances/factories behind `row`, cross-module receivers, aliases, or generated code;
   - exploit baseline/exception matching.

3. C-boundary evasion:
   - reach C includes, macros, raw blocks, or `extern` through an unintended path;
   - exploit the allow list or shim handling;
   - make a regular `.ct` unit behave like a boundary unit.

4. ABI evasion:
   - leak private layout, a vtable, an iface, or an unintended symbol into `.abi.h`/`.abi.c`;
   - make the archive expose a symbol that is not in the contract;
   - bypass ownership/lifetime rules at the C boundary.

5. Seed/CI evasion:
   - hand-edit `bootstrap` while making the seed check pass;
   - skip or disable a gate without making the run fail closed;
   - exploit missing tools, empty outputs, or environment differences.

Rules:

- Do not modify the repository, commit, push, or open a PR.
- Work from a copy under `/tmp`; use `git archive v1.7.0` or an equivalent clean copy.
- Execute attacks where possible; do not stop at theory.
- Do not use destructive commands or access secrets.
- Do not trust project documentation as proof; verify against code and execution.
- If a test cannot run, say exactly why.

Deliver a report with:

1. Environment and exact commit/tag.
2. An attempt matrix: `ID | attack | expected | observed | bypass? | evidence`.
3. Confirmed findings with severity, CWE if applicable, affected files/lines, minimal reproduction, expected vs actual, confidence, and suggested fix direction. Do not write patches.
4. False positives and cases you could not confirm.
5. Coverage and limitations.

## Prompt 2 — C-boundary and FFI security audit

You are an independent security auditor for `ct-lang` v1.7.0. Audit the trust boundary between Ct code, generated C, and external C. Do not modify the repository.

Target: tag `v1.7.0`; state the exact commit and environment.

Scope:

- `.m.ct` mapping units
- `.shim.h` / `.shim.c`
- `#ct-raw` / `#ct-endraw`
- `#include`, `extern`, function-like macros
- `--c-boundary=allow` and the C-boundary allow list
- `ct build --lib`, `.abi.h`, `.abi.c`, archive, C consumers
- callbacks, function pointers, and `void *context`
- ABI wrapper ownership and receiver lifetime

Questions to answer:

1. Can ordinary Ct source reach arbitrary C code through an unintended path?
2. Can a `.m.ct`/`.shim` unit inject declarations, macros, or symbols that change the public ABI?
3. Can `.abi.h` or `.abi.c` expose private layout, vtables, ifaces, or internal symbols?
4. Can a C consumer violate wrapper ownership, lifetime, or nullability in a way the project does not detect?
5. Can macro expansion or include order change the ABI contract or generated header self-containment?
6. Can untrusted input reach the compiler through diagnostics, JSON output, paths, or environment variables?
7. Are there use-after-free, double-free, out-of-bounds, or format-string risks at the boundary?

Rules:

- Read-only repository; use `/tmp` copies for PoCs.
- Compile and run in a sandbox; do not execute untrusted outputs outside it.
- Do not modify, commit, or push.
- Do not access secrets or exfiltrate code.
- Every finding must have a minimal reproduction and raw output.

Deliver:

1. Assets, trust boundaries, and attacker capabilities.
2. Entry-point table: `entry | what it can inject | validation | impact`.
3. Findings: severity, CWE, affected files/lines, reproduction, expected/actual, confidence, fix direction.
4. Unconfirmed risks, false positives, and limitations.
5. A short list of the highest-risk boundary paths.

## Prompt 3 — Compiler robustness and adversarial-input audit

You are an independent robustness auditor for `ct-lang` v1.7.0. Find crashes, hangs, undefined behavior, excessive resource use, and unsafe handling of untrusted `.ct` input. Do not modify the repository.

Target: tag `v1.7.0`; state the exact commit, compiler, sanitizer, and environment.

Scope:

- lexer, parser, type checker, lowering, emitter, diagnostics, JSON diagnostics
- generics, traits, ADTs/match, `defer`/`errdefer`, `own`/Drop, slices, interfaces
- malformed input, deep nesting, huge tokens/files, invalid UTF-8, cyclic declarations
- path and filename boundaries
- CLI error paths and resource limits

Method:

1. Build the compiler from a clean tag copy with ASan/UBSan where possible.
2. Build a hand-written adversarial corpus and a small fuzz harness.
3. Run with memory, CPU, file-size, and timeout limits.
4. Minimize every crash/hang to a minimal input.
5. Check whether the failure is a clean diagnostic or a crash/hang/UB.

Rules:

- Do not modify, commit, or push.
- Keep all generated corpus and binaries under `/tmp`.
- Do not run untrusted generated binaries outside the sandbox.
- Do not report a crash without a minimized repro and raw sanitizer/stack output.
- If a fuzzer or sanitizer is unavailable, say so.

Deliver:

1. Corpus and harness description.
2. Findings table: `ID | input | failure | severity | sanitizer/stack | minimized repro | security relevance`.
3. Hang/resource-exhaustion table with limits and observed behavior.
4. Checks that produced clean diagnostics (negative results).
5. Coverage, limitations, and the highest-risk parser/emitter paths.

## Prompt 4 — ABI, artifact, and supply-chain audit

You are an independent ABI and supply-chain auditor for `ct-lang` v1.7.0. Audit the exported C ABI, generated artifacts, frozen bootstrap seed, package manager, and release path. Do not modify the repository.

Target: tag `v1.7.0`; state the exact commit and environment.

Scope:

- `ct build --lib` output: `.abi.h`, `.abi.c`, archive, C consumers
- symbol visibility and symbol allow lists
- header self-containment and declaration/layout exposure
- wrapper ownership, error paths, and `ct_StepObj` dispatch
- `bootstrap/ct-ast` seed, `bootstrap/MANIFEST.sha256`, two-round rebuild
- package manager: index, download, verification, build scripts
- release artifacts, provenance, and reproducibility claims

Questions:

1. Does the exported ABI match the documented contract, and is anything exposed that should be private?
2. Can a C consumer compile, link, and run against the archive on GCC and Clang?
3. Are there duplicate, missing, or unexpected symbols?
4. Is the frozen seed reproducible, and can it be modified without detection?
5. Does the package manager verify what it downloads and what it executes?
6. Are release artifacts reproducible and traceable to a commit/tag?
7. Which supply-chain risks are real, and which are only theoretical?

Rules:

- Read-only repository; use `/tmp` for builds and consumers.
- Do not modify, commit, or push.
- Do not access credentials, alter network services, or run untrusted build scripts unsandboxed.
- Every finding needs a reproduction command and raw output.
- Distinguish confirmed findings from unconfirmed risks.

Deliver:

1. ABI matrix: fixture, header, symbols, consumer result, compiler.
2. Findings: severity, affected files, reproduction, expected/actual, confidence, fix direction.
3. Seed/reproducibility results.
4. Package/release supply-chain risk table.
5. Coverage, limitations, and recommended release-gate checks.
