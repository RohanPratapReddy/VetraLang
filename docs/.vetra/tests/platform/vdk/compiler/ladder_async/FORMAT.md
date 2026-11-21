# ladder_async: the layer of language level 9 (async functions and await)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_nine_async.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_K.md`. There are no byte rows at this level (a lowered program is the program written by hand): every expectation is a hand value, an exact diagnostic text or a hand written twin program.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 9` (or the `.flags` file): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it must compile. The programs carry a tiny hand written executor (`block_on`, `join_two`) that polls the generated state machines to completion and a hand written future (`Tick`). |
| `twin/<name>` | `cases/<name>.vtra` and `cases/<name>.twin.vtra` (the lowering written by hand with the generated names and the generated declarations in place of the async function) compile to identical bytes: this pins the state layout, the block numbers and the declaration order. |
| `unchanged/...` | `unchanged_nine.sh` over a sample of the corpus below level 9, of `ladder_floats/cases`, `ladder_generics/cases` and `ladder_traits/cases` (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_nine.list`. |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `twin_` for a twin pair. The corpus is small on purpose (rigorous tests come with the module waves).
