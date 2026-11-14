# Build and check tools of the bootstrap compiler (POSIX sh and awk only)

| Tool | Purpose |
| :--- | :--- |
| `subst_consts.awk` | Replaces ALL-CAPS constant names by their values from a constants table, skipping strings and comments; rejects unknown constant-like words. Format documented in its header. |
| `amalgam.sh` | Joins the part files in `order.txt` order into `src/bootstrap_compiler.vtra` (after constant substitution), checks headers, duplicate names and the part order, prints the symbol budget, `--check` verifies the committed unit is current. |
| `lint_names.sh` | Naming rules over the whole tree (no numeric prefixes, no ordinal or milestone words in names or text outside `tests/`, no references to the private notes folder) and the primitive-level style rules over the part files. Exceptions live in `lint_names.allow`. |
| `decls.awk`, `amalgam_check.awk` | Helpers: declaration lister shared by `amalgam.sh` and `lint_names.sh`; cross-part checks and symbol counting. |

Tests: `sh ../../tests/bootstrap_compiler/tools/run.sh` (also run by `sh ../../tests/bootstrap_compiler/run.sh`).
