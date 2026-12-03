# 1. Pipeline and front end

## 1.1 Inputs and outputs

A **translation request** is: a set of source units (a `$lang` block, an imported file, or a build target), the language and dialect, the target triple (always explicit), the profile (`$dev`, `$release`), include roots, macro definitions, and the pin file. Nothing else influences the result.

The output is one VBF module per translation unit, optionally linked into one library module, plus recovery sections when requested. A failed request writes nothing.

## 1.2 Front end: decision

| Option | Verdict | Reason |
| :--- | :--- | :--- |
| **pinned `clang` / `clang++` provider, spawned as a process, facts read from its text outputs, lowering written in Vetra** | **chosen default** | full C and C++ semantic analysis (overload resolution, template instantiation, constant evaluation) is not reimplemented; keeps all Vetra code in Vetra; process boundary isolates a front-end crash |
| a LibTooling shim linked against Clang | not chosen | needs C++ code in the Vetra tree, which the Vetra-only code rule forbids |
| consume LLVM IR | rejected | the IR already encodes undefined behaviour, `undef` and `poison`, target lowering of ABIs, and has lost source facts needed for recovery |
| own C and C++ parser in Vetra | later option, C first | removes the trust in a foreign tool; C++ semantic analysis is a project of its own |
| `gcc` / `g++` as second front end | used as **differential oracle**, not as a source of facts, in the first phase | its dumps are a different format; translational-engine 26.1.2 names gcc a secondary provider (open question OQ-CCL-02) |

This is the "foreign tool parse output" of translational-engine Section 1.4. Presence, version and hash follow Section 24: provider rows `tool_id` 1 `clang`, 2 `gcc`, 3 `gxx`; hash policy 0 or 2 in release builds; `PATH` is not consulted; a missing provider is `ERR_TRANSLATE_FRONTEND_MISSING` and there is **no fallback** to another compiler. Minimum versions: clang 18.1, gcc 13.1 (the stricter of the two figures in the engine document).

## 1.3 Invocation contract

The provider is started by argument vector (never through a shell), with an empty environment plus `LC_ALL=C`, `TZ=UTC` and `SOURCE_DATE_EPOCH=0`, with `--no-default-config`, `-nostdinc` followed by the explicit include roots of the pinned toolchain and sysroot, an explicit `--target`, an explicit `-std=`, no network, a read-only view of the inputs and one private output directory.

| Fact needed | Provider output | Consumed how |
| :--- | :--- | :--- |
| resolved declarations, types, implicit conversions, mangled names, constant values | `-fsyntax-only -Xclang -ast-dump=json` | streaming JSON reader, one top-level declaration at a time |
| record layout | `-Xclang -fdump-record-layouts-complete` | cross-checked against the layout computed by the lowering |
| vtable layout and indices | `-Xclang -fdump-vtable-layouts` with object emission | used to build vtable data |
| macros and includes for recovery | `-E -dD -dI` | `RFRC` items, include list |
| diagnostics | `-fdiagnostics-format=sarif` or the stable `file:line:col` text | mapped to engine errors |
| layout and constant probes | generated `_Static_assert` translation unit | proves that the lowering's numbers equal the provider's |

Observed on the development host (clang 21.1.8, **MEASURED** 2026-12-03): the JSON dump of a 25-line C file that includes `stdint.h`, `stdio.h` and `string.h` is 893,423 bytes; the dump of a 28-line C++ file that includes `<cstdio>` and `<stdexcept>` is 151,825,814 bytes. Consequences, all normative:

1. The reader MUST be streaming and MUST discard a subtree as soon as it knows the declaration is neither defined in a user file nor referenced. A two-pass scheme is used: pass one records the identifiers referenced from user declarations; pass two materialises only those, closed transitively.
2. The reader MUST handle location compression: the dump omits `file` and `line` when they equal the previously printed ones.
3. The JSON dump is **not a stable interface**. The provider is therefore pinned by exact version and hash, the reader rejects an unknown node kind with `ERR_TRANSLATE_LOWERING_UNSUPPORTED`, and every supported node kind has a fixture per pinned version.
4. A fact that the dump does not carry (some implicit semantic details are not printed) MUST NOT be guessed. The construct is refused until a probe or another dump supplies it. This is the main technical risk of the choice (OQ-CCL-01).

Per-declaration JSON subtrees live only while that declaration is lowered. No module-wide syntax tree is retained (translational-engine Section 0).

## 1.4 Translation phases

The provider performs the standard phases; the lowering only observes their results.

| Phase (C; C++ analogous) | Behaviour required of the translation |
| :--- | :--- |
| 1 source mapping | UTF-8 input only; other source encodings are refused; trigraphs are honoured only in dialects older than C23 and C++17, with a diagnostic |
| 2 line splicing | provider; spans in `RFMP` refer to **physical** byte offsets of the original file |
| 3 preprocessing tokens | provider |
| 4 preprocessing | provider; limits PGX-8: include depth 64, macro expansion 1 MiB |
| 5, 6 literal encoding and concatenation | the execution character set is UTF-8; `L""` follows the target `wchar_t`; the resulting bytes are copied to `DATA` exactly |
| 7 translation, instantiation | provider performs semantic analysis and instantiation; the lowering consumes the instantiated result |
| 8 linking | Section 1.7 |

C++ differs by having the instantiation units and module units of `[lex.phases]`; both are completed by the provider before facts are read.

## 1.5 Preprocessor and headers

| Item | Lowering rule |
| :--- | :--- |
| object-like and function-like macros, `#`, `##`, variadic macros, `__VA_OPT__` (C++20, C23) | expanded by the provider; the expanded form is lowered |
| macro that is part of a bound interface (`#define N 64`) | a `$const` is exported when the replacement is a single constant expression; otherwise no entity; spelling kept in `RFRC` item `0x21` |
| conditional inclusion, `#elifdef`, `#elifndef` (C23, C++23), `__has_include`, `__has_c_attribute` | resolved for the one explicit target; the module is specialised to it |
| `#include` | only from declared roots; every file read is hashed into the cache key; the include list is `RFRC` item `0x20` |
| `#embed` (C23) | base: refused. Extended: accepted when the resource is a declared input; the bytes become one `DATA` blob and the file hash enters the cache key (proposal CCL-P20) |
| `#line` | affects `__LINE__` and `__FILE__` values only; recovery spans keep physical positions |
| `#error` | `ERR_TRN_HEADER_PARSE` with the message; `#warning` is recorded |
| `#pragma pack` | honoured through the layout dump |
| `#pragma STDC FP_CONTRACT` | honoured as the `contract` flag of floating operations |
| `#pragma STDC FENV_ACCESS ON`, `#pragma STDC FENV_ROUND` other than nearest-even | refused (no floating environment in VBF) |
| `#pragma STDC CX_LIMITED_RANGE ON` | ignored (full-range complex arithmetic is always used) |
| `#pragma omp`, `#pragma acc` | base: refused with a diagnostic naming the directive; never silently ignored |
| unknown pragma | refused unless listed in the allow list of the request (diagnostic pragmas are on the list) |
| `__DATE__`, `__TIME__`, `__TIMESTAMP__` | fixed by `SOURCE_DATE_EPOCH=0`; a diagnostic is emitted |
| `__FILE__` | the logical path relative to the include root, never an absolute path |
| `__COUNTER__` | deterministic because one unit is processed in one provider run |

Header-only declarations that are never referenced produce nothing. A system header contributes only types, constants, inline functions actually used and external declarations actually referenced.

## 1.6 Intermediate form

There is no retained AST and no new intermediate language. Each function is lowered directly into the compiler's per-function SSA form (blocks with parameters, explicit terminators, `invoke` with an unwind edge), the same shape as a `FLOW` body.

Construction rules:

1. One pass over the function's statements builds blocks. Local variables whose address is never taken and that are not `volatile` and not live across an `invoke` unwind edge in a way that needs memory become SSA values (on-the-fly SSA construction with sealed blocks, which also handles `goto` and irreducible graphs). All others get an `alloca` in the entry block, in declaration order.
2. Every `alloca` is zero-initialised (`zero` plus `store.n`) unless the first access on all paths is a complete store. This replaces indeterminate values.
3. Cleanup (destructors, `__attribute__((cleanup))`) is a scope stack: every exit edge of a scope (fall through, `break`, `continue`, `return`, `goto` out, unwind) passes through the cleanup blocks of the scopes it leaves.
4. After construction the graph is reduced to minimal pruned SSA, laid out in reverse postorder visiting successors in reverse operand order, and encoded as 64-bit words (chapter 9): a head word per instruction followed by operand words. The byte `FLOW` form is transcoded from the words.
5. Unreachable blocks are removed; a pure instruction without a use is removed; loads, divisions, `bounds`, `trap.if` and calls are never removed.

The lowering performs **no optimisation** that needs a language assumption. Optimisation is the consumer's job, on VBF semantics, which have no undefined behaviour.

## 1.7 Units, linkage and linking

| C / C++ linkage | VBF form |
| :--- | :--- |
| external definition | local entity listed in `EXPT` |
| internal linkage (`static`, anonymous namespace) | local entity, not exported; spelling kept in `RFRC` item `0x25` and `RFNM` |
| `inline` (C99 and C++ rules) | the definition the standard selects is emitted; C++ vague-linkage duplicates are merged at translation-link time by mangled name and identical body hash; differing bodies are an ODR violation, `ERR_TRANSLATE_LINK_SYMBOL_CONFLICT` |
| `weak`, `selectany` | `WEAK` entity flag |
| tentative definitions (C) | one zero-initialised global; two units with tentative definitions of one name is a link conflict (the `-fno-common` rule) |
| thread storage | `THREAD_LOCAL` global flag |
| external declaration satisfied by another translated unit | resolved at translation-link; the result is one module |
| external declaration satisfied by a foreign object or the C library | an imported entity or a boundary stub (chapter 8); plain VBF stores no symbol names, so the mapping lives in the link environment and `RNAM`/`RFNM` (limit CCL-L11) |

Default: **a whole program or library is translated as a closed set** and emitted as one module. Separate-module output uses `IMPI` identities (`core_hash` plus export ordinal) and requires the dependency to be translated first; cycles between translation units force them into one module.

Symbol identity during translation-link is the provider's mangled name together with the signature type. ABI disagreement on one symbol is `ERR_TRANSLATE_LINK_ABI_MISMATCH`.

## 1.8 Cache key

SHA-256 over: every source and header byte read (in order of first use), the flags, the target triple, the profile, the dialect, the provider pin, the lowering version and the runtime-support version (translational-engine Section 1.3). A hit is verified before use; a mismatch is `ERR_TRANSLATE_CACHE_KEY_MISMATCH`. **Current state**: the module computes FNV-1a rows only; SHA-256 is required before any cache is trusted.
