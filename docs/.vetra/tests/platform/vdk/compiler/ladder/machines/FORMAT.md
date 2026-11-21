# ladder_machines: the layer of language level 10 (state machines)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_ten_machines.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_L.md`.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 10` (or the `.flags` file): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; otherwise it only compiles. |
| `unchanged/...` | `unchanged_ten.sh` over a sample of the corpus below level 10 (`ladder_levels`, `ladder_floats`, `ladder_generics`, `ladder_traits`, `ladder_async`; `QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_ten.list`. |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `mutation_` for a pair of machines that differ in one rule. The corpus is small on purpose (rigorous tests come with the module waves).
