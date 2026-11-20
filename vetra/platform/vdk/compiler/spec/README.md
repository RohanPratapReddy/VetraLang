# Specifications of the bootstrap compiler

This folder holds the written contracts the bootstrap compiler is built and tested against. A document appears here when the component that needs it is written; nothing in this folder is generated. Until then this file is the only content and explains what each document will define.

| Document | What it defines |
| :--- | :--- |
| `ladder_levels.md` | The language levels above the primitive level (typed memory, sum types, generics and results): every feature, its syntax, the level that introduces it and the conformance programs that prove it. |
| `codegen_contract.md` | The code-generation contract between the primitive compiler and the bootstrap compiler: the bootstrap compiler emits byte-identical machine code for every level-0 construct, so the two compilers can be compared byte for byte. Lists the allowed deviations. |
| `codegen_templates.tbl` | The table of machine-code templates (one row per construct) extracted from the primitive compiler's output; the bootstrap compiler's emitter reads it, and a verifier checks that the table still matches the primitive compiler. |
| `diagnostic_parity.md` | How the bootstrap compiler's error messages relate to the primitive compiler's: which texts must be identical, which differences are waived and why. |
| `diagnostic_map.tbl` | One row per primitive-compiler diagnostic, naming the bootstrap compiler's message id, so the differential tests can compare diagnostics. |
| `level0_typing.md` | Every typing decision of the primitive level (flexible integer literals, narrowing sites, comparison signedness, pointer arithmetic, scoping), each with the primitive compiler test that evidences it. |
| `memory_layout.md` | The memory model of the bootstrap compiler: the regions, their element sizes and capacities, the table layouts, and the exhaustion diagnostics. |

The file formats used by the build tools (constants table, part order file, part headers) are documented in the header comments of `../tools/subst_consts.awk` and `../tools/amalgam.sh`, and summarised in `../src/compiler/README.md`.

Tables extracted from the primitive compiler by the extraction tools (`../tools/extract_messages.sh`, `../tools/extract_templates.sh`) are generated files that live here too: `primitive_messages.table` (the primitive compiler's diagnostic texts) and `primitive_templates.table` (its code templates). They are owned by the extraction tools, not written by hand.
