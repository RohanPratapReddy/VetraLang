# ladder_string_values: the layer of language level 14 (string values)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_fourteen_string_values.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_P.md`.

| Group | What it proves |
| :--- | :--- |
| `row/<id>`, `rows_used/<id>`, `generator_*` | the rows of `spec/ladder_templates_p.table` equal their text assembled by `as`, their bytes occur in the compiled corpus, the generator rejects a tampered table and notices a stale part |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 14` (or the `.flags` file; a case with `--feat` has no `$lang` line, the level pragma is a feature): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it only compiles |
| `unchanged/...` | `unchanged_fourteen.sh` over a sample of the corpus below level 14 (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_fourteen.list` |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `mutation_` for a pair of programs that differ in one literal, `profile_` for a program that needs `--profile std`, `demonstration_` for a std family written as a template. The corpus is small on purpose (rigorous tests come with the module waves).
