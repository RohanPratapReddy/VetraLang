# tests

Every test layer and the tools that check the tree. Everything is POSIX `sh` and `awk`; a layer is started with its own `run.sh`.

| Folder | Layers and how to start |
| :--- | :--- |
| `platform/vdk/seed/` | the primitive compiler: base, lex, parse, symtab, bytes, codegen, disasm, end_to_end, arith, diag, limits, fuzz, determinism, selfhost, scale; `sh platform/vdk/seed/run.sh` |
| `platform/vdk/compiler/` | the bootstrap compiler: lexical, frontend, backend, driver, chain, differential, the ladder layers and more; `sh platform/vdk/compiler/run.sh [layer ...]` |
| `platform/vvm/interpreter/` | the interpreter engine: arithmetic, bytecode_compiler, container, debugger, determinism, differential, fuzz, machine, random_programs, selfcheck, tables, verifier; `sh platform/vvm/interpreter/run.sh` |
| `stdlib/` | one folder per std module (`stdlib/<module>/run.sh`, `--selftest` where the module has one), the shared folders `support_runtime/`, `support_platform/`, `support_text/`, the trace folder and the document example manifest; `core/run.sh` runs the text modules together |
| `tools/` | the tools of the tree: layout check, document coverage, document example extraction, stamp check, test harness; `sh tools/run.sh` runs their tests | The `vpi.vtra` layout rules have their own folder: `sh tools/vpi_package/run.sh`. |

## Conventions

- Test case names are snake_case; a case is `NAME.vtra` with `NAME.expect` (stdout), `NAME.rc` (exit status), `NAME.err` or `NAME.tok` where the layer needs them.
- Generated cases and goldens come with their generator (`gen_cases.sh`, `gen_*.sh`); `--check` or a byte comparison proves that the committed files are what the generator writes.
- Every suite has a way to fail: wrong expectations and mutated sources must make it fail (`--selftest`, `selftest.sh`, `mutation.table`).
- Run with standard input from `/dev/null`.

## Executable bit

Scripts are started through the interpreter (`sh path/to/script.sh`), never by path, so the executable bit has no meaning in this tree. The bit is set on a minority of the scripts only by history; it is neither required nor checked, and a new script does not need it. Documents write `sh script.sh`.
