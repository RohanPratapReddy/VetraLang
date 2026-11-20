# vetra

The Vetra language toolchain and its standard library, built from the primitive compiler upward.

| Folder | Role |
| :--- | :--- |
| `platform/vdk/` | the VDK: assembly seed compiler (`seed/`), the compiler written in Vetra (`compiler/`), `gate/`, `lib/`, `tools/`, and the compilation and translational engines; `platform/vdk/compiler/README.md` |
| `platform/vvm/` | the VVM: the interpreter engine (`interpreter/`), the execution engine (`executor/`) and the debug engine (`debugger/`) |
| `engines/` | the other engines; `engines/README.md` |
| `std/` | the standard library as module facades with parts folders; `std/README.md` |
| `tests/` | every test layer and the tools that check the tree; `tests/README.md` |

## Rules for the tree

- Names are lowercase snake_case; the only capitalised names are the document names `README.md`, `INTERFACES.md`, `GAPS.md`, `FORMAT.md`, `RENAMES.md`, `RESULTS.md` and the tool inputs `VERSION`, `CATEGORY`, `GENERATORS`.
- Source is Vetra, POSIX `sh`, `awk` and, for the primitive compiler, GNU assembler text. There is no Python and no C.
- No stray files at this level: only this README and the four folders above.
- `sh platform/vdk/tools/lint_names.sh` checks the naming and style rules, `sh tests/tools/check_layout.sh` checks the tree against the scaffolding document.
