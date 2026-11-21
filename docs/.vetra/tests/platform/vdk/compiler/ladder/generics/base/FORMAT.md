# ladder_generics: the layer of language level 7 (generics)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_seven_generics.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_I.md`. There are no byte rows at this level (generics add no instruction): every expectation is a hand value, an exact diagnostic text or a hand written twin program.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 7` (or the `.flags` file): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it must compile. |
| `twin/<name>` | `cases/<name>.vtra` and `cases/<name>.twin.vtra` (the same program written by hand with the mangled names `Name__arg`, the instances after the main declarations in the order of the first request) compile to identical bytes: this pins the mangling, the instance order, the deduplication and the substitution. |
| `unchanged/...` | `unchanged_seven.sh` over a sample of the corpus below level 7 (`QUICK=1`, every `QSTEP`-th case, default 24) and of `ladder_floats/cases`; without `QUICK` the whole corpus; allowed differences in `allow_seven.list`. |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `twin_` for a twin pair. The corpus is small on purpose (the rigorous generic library tests come with the module waves).
