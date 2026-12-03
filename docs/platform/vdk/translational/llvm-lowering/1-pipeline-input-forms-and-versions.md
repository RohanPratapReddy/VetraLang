# 1. Pipeline, input forms and version policy

## 1.1 Request

A translation request is: one or more input files; the declared **form** of each; the declared LLVM major version (textual input); the target triple (explicit); the profile (`$dev`, `$release`); the link environment (which external symbols are satisfied by what, [`13-linking-lto-and-other-front-ends.md`](13-linking-lto-and-other-front-ends.md)); the pin file. Nothing else may influence the result. The output is one VBF module per input module, or one linked module for a closed set, plus recovery sections on request. A failed request writes nothing.

## 1.2 Input forms

| Form | Recognition | St | Handling |
| :--- | :--- | :-: | :--- |
| raw bitcode (`.bc`) | magic `42 43 C0 DE` | A | identification check, then `llvm-dis` |
| wrapped bitcode (Apple targets) | magic `DE C0 17 0B`, then little-endian version, offset, size, CPU type (OBSERVED for `arm64-apple-macos14`: offset `0x14`) | A | the wrapper is parsed by Vetra with every field bounds checked; the inner stream is handled as raw bitcode; trailing bytes other than zero padding are refused |
| textual IR (`.ll`) | declared by the request, valid UTF-8 | A | `llvm-as`, then as bitcode. The user text is never read directly by the lowering |
| ThinLTO and full LTO object (`-flto`) | raw bitcode (OBSERVED: `-flto=thin -c` writes magic `42 43 C0 DE`) | A | summaries are ignored (chapter 13) |
| archive of bitcode members | `ar` magic | A (extended) | strict member reader; every member must be bitcode; member names are not paths |
| native object with embedded bitcode (`.llvmbc`, `.llvm.lto`) | ELF, COFF, Mach-O magic | R | the user extracts the bitcode with a named tool; the engine does not guess which section is authoritative |
| bitcode inside an executable or shared library | | R | as above |
| MIR (`.mir`) | YAML with `body:` | R at L1 | chapter 12 Section 12.6 |
| SelectionDAG dumps, assembly, object code | | R | not LLVM IR |
| MLIR | | R | lower to the LLVM dialect and translate it to LLVM IR with the producer's own tools first |

## 1.3 Provider tools

Proposed provider rows (extension procedure of translational-engine Section 27.2; ids `52` to `127` are free in [`vbf/32`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) Section 15, subject to the shared allocation of OQ-LLV-02):

| Id | Proposal | Name | Role | Use |
| :--- | :--- | :--- | :--- | :--- |
| LLV-P01 | `lang_id` 33 | `llvm_ir` | language | `PGLM` rows, `LANG` header fields; `dialect` = LLVM major (21) |
| LLV-P02 | `tool_id` 52 | `llvm_dis` | front end | bitcode to canonical text |
| LLV-P03 | `tool_id` 53 | `llvm_as` | assembler | user text to bitcode |
| LLV-P04 | `tool_id` 54 | `llvm_opt` | verifier and the one permitted transformation (coroutine split) | `-passes=verify` and the fixed pipeline of chapter 9 |
| LLV-P05 | `tool_id` 55 | `llvm_link` | linker (optional) | only for a request that asks for provider linking |

Presence, version, probe and hash rules are those of translational-engine Section 24: no `PATH` lookup, no fallback to another version, `ERR_TRANSLATE_FRONTEND_MISSING` when absent. Providers are started by argument vector, with an empty environment plus `LC_ALL=C`, no network, a read-only input directory, one private output directory, and CPU time and memory limits (PGX-1, PGX-6 to PGX-8). No plugin option (`-load`, `-load-pass-plugin`) and no `-mllvm` option is ever passed, and no option comes from the input.

Existing provider `clang` (`tool_id` 1) is **not** used on this path: IR is input, not something the engine compiles.

## 1.4 Version policy

Facts:

1. LLVM's developer policy states that the textual format is **not** backwards compatible, and that the current release loads bitcode from 3.0 on; upgrading may drop debug metadata and other metadata (`llvm.org/docs/DeveloperPolicy.html`, section on IR backwards compatibility, read 2026-12-03). No promise exists that an older release reads newer bitcode.
2. Opaque pointers are the only pointer type since LLVM 17. OBSERVED: `llvm-as` 21.1.8 still **accepts** the old spelling `i32*` in a parameter list and silently prints `ptr`; it also auto-upgrades the old five argument `llvm.memcpy` into the four argument form with `align` attributes.
3. OBSERVED: a textual module carries **no version stamp**; a bitcode module carries an identification block with a producer string (`LLVM21.1.8`) and an epoch (0).
4. OBSERVED: `llvm-as` followed by `llvm-dis` does not reproduce the input text byte for byte (module id comment, order of the `preds` comments), and re-assembled bitcode differs from the compiler's bitcode, although two runs of `llvm-as` on the same text are identical.

Policy:

| Case | Rule |
| :--- | :--- |
| pinned release | one exact LLVM release per pin file (default major 21). It defines the accepted language |
| bitcode, producer major equals the pin | accepted |
| bitcode, producer major 17 up to the pin minus 1 | accepted; the module is upgraded by the pinned reader; a diagnostic records the upgrade; debug information that the upgrade drops is reported |
| bitcode, producer major below 17 (typed pointers possible) | refused by default (`ERR_LLVM_VERSION_UNSUPPORTED`); a request flag `llvm_allow_upgrade` accepts it and records the flag in `PGLM` pins and the cache key |
| bitcode, producer major above the pin, unknown epoch, no identification block | refused; there is no "try anyway" |
| producer is not LLVM's own writer (other identification string) | the epoch decides; the string is recorded as data |
| textual IR | the request declares the major; it must equal the pin; the text goes through `llvm-as` and `llvm-dis`, so every spelling the lowering sees is the canonical printer's |
| text printed by the pinned `llvm-dis` | the only grammar of the Vetra reader; an unknown keyword, instruction, attribute or specialised metadata node is refused, never skipped |
| moving the pin | a new LLVM major requires: reader fixtures regenerated, the instruction, attribute, metadata and intrinsic tables diffed against the new headers, conformance rerun |

The producer string is attacker controlled. It selects a policy; it proves nothing.

## 1.5 Pipeline

| Step | Component | Content |
| :-: | :--- | :--- |
| 1 | Vetra | size limits, magic, wrapper, identification block |
| 2 | `llvm-as` | textual inputs only |
| 3 | `llvm-opt` | `-passes=verify`; a failure stops with the provider text attached as data |
| 4 | `llvm-opt` | only if a function carries `presplitcoroutine`: the fixed coroutine pipeline, then verify again |
| 5 | `llvm-dis` | canonical text |
| 6 | Vetra | index pass: types, global and function headers, attribute groups, metadata offsets, comdats |
| 7 | Vetra | per function: parse, own checks, legalise, build VBF SSA, release the parsed function |
| 8 | Vetra | module tables, canonical numbering, verification of the written module |
| 9 | Vetra | recovery sections |

No optimisation pass runs. An optimiser would be a second, unpinned semantic transformation, and the user's IR is the specification.

## 1.6 Later option: a Vetra bitcode reader

Reading the bitstream in Vetra would remove `llvm-dis` from the trusted path and allow lazy function loading. It is not the first choice: the bitstream format is version dependent in ways that only the LLVM reader upgrades correctly. Recorded as OQ-LLV-01.
