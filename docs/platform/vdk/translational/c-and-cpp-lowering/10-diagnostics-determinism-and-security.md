# 10. Diagnostics, determinism and security

## 10.1 Error bands

C and C++ lowering raises `PolyglotError` (`E1-1000` to `E1-1079`, translational-engine Part 29) and, for the binding layer, `TranslateError` (`E9880` to `E9899`). Module verification failures are `ERR_INTERP_BYTECODE_VERIFY` (`E9467`); recovery failures are `DcvbfError` (`E7680` to `E7699`). As a word, an error is `[0x00 | namespace:24 | local:32]`.

| Condition | Error | Word |
| :--- | :--- | :--- |
| provider missing | `ERR_TRANSLATE_FRONTEND_MISSING` `E1-1000` | `0x00_000001_000003E8` |
| provider version, hash, probe, capability | `E1-1001` to `E1-1004` | `0x00_000001_000003E9` to `3EC` |
| unsupported construct (St `R` or not yet enabled, unknown AST node) | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` `E1-1018` | `0x00_000001_000003FA` |
| forbidden construct (`setjmp`, `longjmp`, `gets`, `system`, `popen`, `dlopen` of a runtime string, resuming signal handler, reflection, assembly below L3) | `ERR_TRANSLATE_LOWERING_FORBIDDEN` `E1-1019` | `0x00_000001_000003FB` |
| unknown runtime import | `ERR_TRANSLATE_RUNTIME_IMPORT_UNKNOWN` `E1-1020` | `0x00_000001_000003FC` |
| computed layout differs from the provider | `ERR_TRANSLATE_LAYOUT_MISMATCH` `E1-1021` | `0x00_000001_000003FD` |
| exception shape that cannot be expressed | `ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED` `E1-1022` | `0x00_000001_000003FE` |
| type or call not statically known | `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` `E1-1023` | `0x00_000001_000003FF` |
| payload hash | `E1-1024` | `0x00_000001_00000400` |
| duplicate or conflicting symbol, ODR | `ERR_TRANSLATE_LINK_SYMBOL_CONFLICT` `E1-1025` | `0x00_000001_00000401` |
| ABI disagreement | `ERR_TRANSLATE_LINK_ABI_MISMATCH` `E1-1026` | `0x00_000001_00000402` |
| cache key | `E1-1028` | `0x00_000001_00000404` |
| two runs differ | `ERR_TRANSLATE_NONDETERMINISTIC` `E1-1029` | `0x00_000001_00000405` |
| limits (include depth, expansion, instantiation, block text, module) | `ERR_TRANSLATE_LIMIT_EXCEEDED` `E1-1015` | `0x00_000001_000003F7` |
| source does not compile; header does not parse; symbol absent; no toolchain in the binding layer | `ERR_TRN_BLOCK_TYPE_ERROR`, `ERR_TRN_HEADER_PARSE`, `ERR_TRN_SYMBOL_NOT_FOUND`, `ERR_TRN_TOOLCHAIN_MISSING` (`E9881`) | `ns` 0, local the number (`E9881` is `0x00_000000_00002699`) |

Proposed variants in the sub-range `E1-1040..E1-1059` for C and C++ (not allocated; the engine document leaves `1040` to `1079` free and the Java lowering set takes `1060` to `1079`):

| Id | Number | Word | Name |
| :--- | :--- | :--- | :--- |
| CCL-P30 | `E1-1040` | `0x00_000001_00000410` | `ERR_TRANSLATE_FRONTEND_OUTPUT_INVALID` (unreadable or inconsistent provider facts) |
| CCL-P31 | `E1-1041` | `0x00_000001_00000411` | `ERR_TRANSLATE_LOWERING_STATIC_UB` (certain undefined behaviour in reachable code) |
| CCL-P32 | `E1-1042` | `0x00_000001_00000412` | `ERR_TRANSLATE_LINK_SYMBOL_UNNAMED` (an external reference that the module format cannot name) |
| CCL-P33 | `E1-1043` | `0x00_000001_00000413` | `ERR_TRANSLATE_LINK_INIT_ORDER` (dynamic initialisation with no initialisation point) |

Until allocation (OQ-CCL-15) the nearest existing variant is raised (`E1-1018` or `E1-1025`) with the detail text.

## 10.2 Diagnostic content

Every diagnostic carries: error word, language, logical file, line, column, byte span, the construct name in this set's terms, the level at which it was refused, and one sentence saying what to change. Provider diagnostics are attached verbatim as data, truncated at 64 KiB. All refusals of one unit are collected in one pass (bounded at 200) before the translation fails. Warnings never change the output.

## 10.3 Determinism

1. Same request, same provider pin and same lowering build give byte-identical word form and byte form on every host.
2. Provider processes run with the fixed environment of Section 1.3; absolute paths are removed with the provider's prefix-map options and by the logical-path rule.
3. No host property is read: the target is explicit.
4. Iteration order over provider facts is source order; no hash-table order reaches the output; provider node identifiers (addresses) are never copied or ordered by.
5. Names invented by the lowering (static locals, thunks, closures, blobs) derive from the mangled name and an ordinal in source order.
6. Constant folding that can differ between hosts (floating arithmetic) is taken from the provider's target-accurate values, printed with all digits, and re-checked bit for bit by probe.
7. Release builds require provider hash policy 0 or 2. The verification build translates twice and compares; a difference is `E1-1029`.

## 10.4 Security

| Threat | Control |
| :--- | :--- |
| hostile source attacking the provider | provider in a sandbox: no network, read-only inputs, one output directory, process, memory (2 GiB) and time limits; provider plugins and `-fplugin`, `-load`, response files from sources are refused |
| hostile source attacking the reader | bounded nesting and sizes before allocation; the JSON reader is fuzzed; provider output is untrusted input |
| compile-time execution | only the language's own constant evaluation; no build scripts are run by translation |
| header injection, path escape | includes resolve only under declared roots; symbolic links leaving a root are refused |
| memory corruption at run time | chapter 4: checks of the memory-safety engine; C and C++ blocks are `$unsafe` domains; safe callers see boundary types only |
| control-flow hijack | `call.ind` only through typed pointers from `faddr`; vtable targets verified; no computed branch; no run-time code |
| reflection and dynamic loading | refused (PGX-2) |
| supply chain | provider and library pins; include list and hashes in the cache key and in recovery |
| secrets in recovery data | recovery is encrypted by tier; a plain module carries no names, paths or comments |
| compiler-inserted dead-store removal of secrets | `memset_explicit`, `explicit_bzero` map to `mem.wipe` |
| timing channels | no constant-time guarantee is given for C or C++ source (limit CCL-L5) |

Rules PGX-1 to PGX-9 of the engine document apply unchanged. Capabilities of a translated module: files (1), memory (2), exit (3); process, network and environment classes are pending, so code needing them is refused outside L0 bridges that declare them.
