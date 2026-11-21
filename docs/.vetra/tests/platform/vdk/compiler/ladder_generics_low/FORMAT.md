# ladder_generics_low: the layer of language level 15 (generics at the lowest levels)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_fifteen_low_generics.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_Q.md`.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 15` (or the `.flags` file; a case with `--feat` has no `$lang` line, the level pragma is a feature): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it only compiles |
| `twin/<name>` | `<name>.twin.vtra` (the hand written function with the mangled name of the instance) compiles to the same bytes as `<name>.vtra` |
| `corpus_seven/<name>` | every case of `../ladder_generics` without flags, twins and feature-off cases, with the pragma replaced by level 2 and `--profile std`, gives its `.rc` or its `.rej` |
| `unchanged/...` | `unchanged_fifteen.sh` over a sample of the corpus below level 15 (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_fifteen.list` |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `mutation_` for a pair of programs that differ in one literal, `profile_` for a program that needs `--profile std`, `demonstration_` for a std family written as a template. The corpus is small on purpose (rigorous tests come with the module waves).
