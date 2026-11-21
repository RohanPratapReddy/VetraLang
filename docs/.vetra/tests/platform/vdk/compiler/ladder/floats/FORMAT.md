# ladder_floats: the layer of language level 6 (floating-point numbers)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_six_floats.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_H.md`. Every expectation comes from GNU `as`, hand values or a host oracle (the IEEE 754 arithmetic of the host language, run outside the repository; the results are stored as the `.hex` files).

| Group | What it proves |
| :--- | :--- |
| `row/<id>` | the bytes of every row of `spec/ladder_templates_h.table` equal the text column assembled by `as` |
| `rows_used/<id>` | the bytes of every row occur in the code of the compiled corpus |
| `generator_*` | the generator rejects a tampered table, notices a stale part and finds the committed part current |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 6` (or the `.flags` file): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status; with `<name>.hex` the program runs and the bytes it writes to standard output (hexadecimal, no separators) equal the file; otherwise it must compile. A case with `--feat` has no `$lang` line (the level pragma is a feature). |
| `unchanged/...` | `unchanged_six.sh` over a sample of the corpus below level 6 (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_six.list` |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off. The corpus is small on purpose (the rigorous end to end files of the math library come in a later pass: `GAPS` of `std/math`).
