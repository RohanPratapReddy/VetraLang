# Build and check tools of the bootstrap compiler (POSIX sh and awk only)

| Tool | Purpose |
| :--- | :--- |
| `subst_consts.awk` | Replaces ALL-CAPS constant names by their values from a constants table, skipping strings and comments; rejects unknown constant-like words. Format documented in its header. |
| `amalgam.sh` | Joins the part files in `order.txt` order into `src/bootstrap_compiler.vtra` (after constant substitution), checks headers, duplicate names and the part order, prints the symbol budget, appends the unit's `main` (`--entry`, default `dr_run` for the committed tree), `--check` verifies the committed unit is current. |
| `lint_names.sh` | Naming rules over the whole tree (no numeric prefixes, no ordinal or milestone words in names or text outside `tests/`, no references to the private notes folder) and the primitive-level style rules over the part files. Exceptions live in `lint_names.allow`. |
| `decls.awk`, `amalgam_check.awk` | Helpers: declaration lister shared by `amalgam.sh` and `lint_names.sh`; cross-part checks and symbol counting. |
| `gen_messages.sh` | Generates the diagnostic message part `src/compiler/messages.vtra` and the message constants block of `constants.tbl` from `spec/primitive_messages.table` and `src/compiler/messages_extra.table`; `--check` verifies both are current. |
| `generate_templates.sh` | Generates `src/compiler/templates.vtra` (the fixed instruction byte sequences) after verifying each against `spec/primitive_templates.table`, `template_extensions.vtra` (functions `xt_<id>`) from `spec/ladder_templates.table` and `memory_templates.vtra` (functions `xv_<id>`, options `--memory-table`, `--memory-out`, `--memory-stdout`) from `spec/ladder_templates_b.table` and `aggregate_templates.vtra` (functions `xa_<id>`, options `--aggregate-table`, `--aggregate-out`, `--aggregate-stdout`) from `spec/ladder_templates_c.table` and `intrinsic_templates.vtra` (functions `xn_<id>`, options `--intrinsic-table`, `--intrinsic-out`, `--intrinsic-stdout`) from `spec/ladder_templates_e.table`; `--check` verifies all five are current. and `secret_templates.vtra` (functions `cn_<id>`, options `--secret-table`, `--secret-out`, `--secret-stdout`) from `spec/ladder_templates_f.table` |
| `extract_messages.sh`, `extract_templates.sh` | Derive `spec/primitive_messages.table` and `spec/primitive_templates.table` from the primitive compiler (its sources and the debug build); `--check` verifies the committed tables. |

Tests: `sh ../../tests/bootstrap_compiler/tools/run.sh` (also run by `sh ../../tests/bootstrap_compiler/run.sh`).

The chain script is `../build_chain.sh` (one level up): primitive compiler, gate programs, first, second and third generation of the bootstrap compiler, verification with the gate programs (exit 7 on a reproducibility mismatch); its test is `../../tests/bootstrap_compiler/chain/`.
