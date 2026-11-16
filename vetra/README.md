# vetra

The Vetra language toolchain and its standard library, built from the primitive compiler upward.

| Folder | Role |
| :--- | :--- |
| `bootstrap/` | the primitive compiler (x86-64 assembly), the bootstrap compiler written in Vetra, the gate programs, the libraries and the language contracts; `bootstrap/README.md` |
| `engines/` | the execution engines; `engines/interpreter/` is built, `engines/README.md` |
| `std/` | the standard library as module facades with parts folders; `std/README.md` |
| `tests/` | every test layer and the tools that check the tree; `tests/README.md` |

## Rules for the tree

- Names are lowercase snake_case; the only capitalised names are the document names `README.md`, `INTERFACES.md`, `GAPS.md`, `FORMAT.md`, `RENAMES.md`, `RESULTS.md` and the tool inputs `VERSION`, `CATEGORY`, `GENERATORS`.
- Source is Vetra, POSIX `sh`, `awk` and, for the primitive compiler, GNU assembler text. There is no Python and no C.
- No stray files at this level: only this README and the four folders above.
- `sh bootstrap/tools/lint_names.sh` checks the naming and style rules, `sh tests/tools/check_layout.sh` checks the tree against the scaffolding document.
