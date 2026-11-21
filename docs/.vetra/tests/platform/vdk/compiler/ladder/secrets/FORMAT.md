# ladder_secrets: the layer of language level 4 (constant time and secrets)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_four_*.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_F.md`. Every expectation comes from GNU `as`, `objdump`, hand values or shell arithmetic.

| Group | What it proves |
| :--- | :--- |
| `row/<id>` | the bytes of every row of `spec/ladder_templates_f.table` equal the text column assembled by `as` |
| `branch_free/<id>` | `objdump` decodes the row without `j*`, `call`, `ret`, `loop*` or `cmov*` |
| `rows_used/<id>` | the bytes of every row occur in the code of the compiled corpus |
| `generator_*` | the generator rejects a tampered table, notices a stale part and finds the committed part current |
| `case/<name>` | `cases/<name>.vtra`: with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic and exit status 1 and no output; with `<name>.rc` the compiled program runs and exits with that status; otherwise it must compile. `<name>.flags` replaces the default `--lang 4` |
| `timing` | informational: cycle counts of a constant time compare and an early exit compare for equal and unequal inputs (`programs/timing_compare.vtra`); never fails on the numbers |
| `unchanged/...` | `unchanged_four.sh` over a sample of the corpus below level 4 (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off. The positive cases are few on purpose (the rigorous end to end files come in a later pass: `GAPS` of `std/crypto/crypto_core`).
