# 4. Constants, globals, linkage and initialization

## 4.1 Constants

| LLVM constant | VBF form | St |
| :--- | :--- | :-: |
| integer literal | `iconst.8` to `iconst.64`, `iconst`, `iconst.wide`, or an immediate form when canonical | A |
| `true`, `false` | `iconst` of `int` 1 | A |
| float literal, including hexadecimal forms | `fconst` with the exact bit pattern | A |
| `null` | `iconst.ptr 0` then `inttoptr`; in data, zero bytes | A |
| `zeroinitializer` | `zero`; `ZEROINIT` global | A |
| `undef`, `poison` | the zero value of the type (chapter 6); in data, zero bytes | A |
| `c"..."`, constant arrays, structs, vectors | `DATA` blob, `CNST` aggregate, or `cref` | A |
| `splat (T x)` | `vec.splat` or an aggregate constant | A |
| address of a global or function | `gaddr`, `faddr` (then `ptrcast` to `ptr<i8>` for a function) | A |
| `blockaddress` | a small integer label id (chapter 6) | E |
| `dso_local_equivalent`, `no_cfi` | the function address | E |
| `ptrauth` constants | | R |
| `token none` | none | E |

## 4.2 Constant expressions

The pinned release keeps `trunc`, `ptrtoint`, `inttoptr`, `bitcast`, `addrspacecast`, `getelementptr`, `add`, `sub` and `xor` as constant expressions; older ones are upgraded to instructions by the reader tools.

| Position | Rule |
| :--- | :--- |
| operand in a function body | materialised as instructions at the use (before the terminator of the predecessor for a `phi` input), then reused within the block |
| initializer, value computable without addresses | folded at translation |
| initializer, `address + constant offset` of a data blob or function | a relocation of the `DATA` blob |
| initializer, anything else (address of a mutable global, difference of two symbols as in relative tables, truncated address, `xor` of addresses) | computed by the module initialization function (Section 4.6) |

## 4.3 Global variables

| LLVM | VBF form |
| :--- | :--- |
| `global` | `GLOBAL` entity, `MUTABLE` |
| `constant` | `GLOBAL`, `READONLY`; a store traps, which refines the LLVM undefined behaviour |
| initializer | `CNST` index (`HAS_INIT`) or `ZEROINIT` |
| `align n` | `HAS_ALIGN` |
| `thread_local` with any TLS model | `THREAD_LOCAL`; the model is a back end matter and is dropped; access through `llvm.threadlocal.address` becomes `gaddr` |
| `externally_initialized` | `MUTABLE`; no value of the initializer is assumed |
| `unnamed_addr`, `local_unnamed_addr` | permits merging equal constant data; without it two globals stay distinct entities even with equal bytes |
| `section "..."` | D with a diagnostic, except sections that carry meaning (`.init_array`, `.ctors`, linker set names used by the link environment): R |
| `partition`, `sanitize_*` markers, `code_model` | R for `partition`; the others D |
| `addrspace(n)` | R for n not 0 |

**Gap (LLV-G01).** A `DATA` relocation can target a data blob offset or a function uid ([`vbf/4`](../../../vbf/4-pools-types-and-symbol-tables.md) Section 6, C and C++ set Section 9.14), not a `GLOBAL` entity. An initializer holding the address of a mutable or exported global therefore moves into the initialization function. A `constant` global whose address is never required to be distinct can be represented as the blob itself.

## 4.4 Linkage

Linkage is resolved at translation-link over the closed set of the request (chapter 13). Plain VBF has no symbol names.

| Linkage | Rule | VBF result |
| :--- | :--- | :--- |
| `external` (definition) | strong definition | local entity in `EXPT`; spelling in `RFNM` and the link environment |
| `external` (declaration) | resolved by the set or the link environment | local entity, import, or refusal |
| `private`, `internal` | file local | local entity, not exported |
| `available_externally` | a copy for inlining; the real definition is elsewhere | the body is discarded and the symbol is treated as a declaration |
| `linkonce`, `weak` | replaceable: a strong definition wins; otherwise the first in request order | one entity, `WEAK` if exported |
| `linkonce_odr`, `weak_odr` | all copies equivalent | one entity; copies are compared by canonical body hash and a difference is reported (`ERR_LLVM_LINK_ODR_MISMATCH`, a warning for copies that differ only by optimisation level when the request allows it) |
| `common` | tentative definition | one `ZEROINIT` global with the largest size and alignment; a strong definition wins |
| `appending` | only the LLVM special arrays | Section 4.6 |
| `extern_weak` | may be absent | if the closed set defines it, the address; if not, `null`, with a diagnostic |

| Visibility and storage class | Rule |
| :--- | :--- |
| `default` | exported if the linkage allows |
| `hidden` | visible inside the translation-link, removed from the final `EXPT` |
| `protected` | as default; interposition does not exist in a closed set |
| `dllimport` | must be satisfied by a link environment entry |
| `dllexport` | forces an `EXPT` entry |
| `dso_local`, `dso_preemptable` | D |

## 4.5 Comdat, aliases, ifuncs

| Construct | Rule |
| :--- | :--- |
| comdat `any` | keep one group, the first in request order, whole: all members or none |
| `exactmatch`, `samesize` | compare before discarding; mismatch is `ERR_LLVM_LINK_COMDAT_MISMATCH` |
| `largest` | keep the group whose leader is largest |
| `nodeduplicate` | a second definition is `ERR_TRANSLATE_LINK_SYMBOL_CONFLICT` |
| `alias` | uses are replaced by the aliasee plus the constant offset; an exported alias adds a second name for the same uid in the link environment (`EXPT` lists each uid once); a replaceable alias follows its linkage |
| `ifunc` | R by default. Extended: call the resolver once in the initialization function and store the result in a function pointer global; every use becomes a load. Resolvers that probe processor features need foreign calls and are refused |

Comdat has no VBF representation; it is spent at translation-link.

## 4.6 Special globals and initialization

| Global | Rule |
| :--- | :--- |
| `llvm.global_ctors` | calls in ascending priority, equal priority in link order, placed in a generated initialization function that the entry function calls first. The `associated data` field removes the entry when that comdat member is discarded |
| `llvm.global_dtors` | called in descending priority from a generated exit function; a library module without an entry point exports both functions and the link environment records who calls them; a request that records nobody is refused (`ERR_LLVM_INIT_NO_POINT`) |
| `llvm.used`, `llvm.compiler.used` | members get the `KEEP` flag |
| `llvm.global.annotations` | D, text to recovery |
| `llvm.metadata` section globals | D |
| other `llvm.*` globals | R |

Order inside the initialization function: first the address stores of Section 4.2 (they have no side effects beyond the stores), then the constructors. The module initializer convention itself is pending (**R6-VVM-12**).

A function with `prefix`, `prologue` or `gc` data is refused.
