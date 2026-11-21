# ladder_traits: the layer of language level 8 (traits, methods and closures)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_eight_traits.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_J.md`. There are no byte rows at this level (a lowered program is the program written by hand): every expectation is a hand value, an exact diagnostic text or a hand written twin program.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 8` (or the `.flags` file): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it must compile. |
| `twin/<name>` | `cases/<name>.vtra` and `cases/<name>.twin.vtra` (the lowering written by hand with the generated names, the generated declarations after the main stream) compile to identical bytes: this pins impl lowering, default methods, closure environments, closure types and the order of the generated declarations. |
| `unchanged/...` | `unchanged_eight.sh` over a sample of the corpus below level 8, of `ladder_floats/cases` and of `ladder_generics/cases` (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_eight.list`. |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `twin_` for a twin pair. The corpus is small on purpose (rigorous tests come with the module waves).
