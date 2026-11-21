# ladder_packs: the layer of language level 12 (packs, splat calls, lockstep for, pop, untyped $var)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_twelve_packs.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_N.md`.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 12` (or the `.flags` file): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it only compiles. The three rule functions of the owner (`superposition_rule`, `multivariate_product_rule`, `chain_rule`, section 30.7.8) are the `owner_rule_` cases with concrete callables; every refusal of the pack expander has a `reject_` case. |
| `unchanged/...` | `unchanged_twelve.sh` over a sample of the corpus below level 12 (`ladder_levels`, `ladder_floats`, `ladder_generics`, `ladder_traits`, `ladder_async`, `ladder_callables`; `QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_twelve.list` (the same rows as `allow_eleven.list`, no new row). |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `mutation_` for a pair of programs that differ in one keyword entry. The corpus is small on purpose (rigorous tests come with the module waves).
