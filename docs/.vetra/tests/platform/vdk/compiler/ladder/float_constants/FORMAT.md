# ladder_float_constants: the layer of language level 13 (the std profile for floats)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over the groups below. Specification: `platform/vdk/compiler/spec/level_thirteen_float_constants.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_O.md`.

| Group | What it proves |
| :--- | :--- |
| `case/<name>` | `cases/<name>.vtra` compiled with `--lang 13` (or the `.flags` file; a case with `--feat` has no `$lang` line, the level pragma is a feature): with `<name>.rej` (one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `-` for the case file) the exact diagnostic, exit status 1 and no output; with `<name>.rc` the program runs and exits with that status, with `<name>.hex` the bytes the program writes to standard output (hexadecimal, no separators; the values come from a host IEEE 754 oracle kept out of the repository); otherwise it only compiles |
| `option/<name>` | the option `--profile`: `std` is accepted, any other or a missing value is a usage error (exit 2), `--profile std` alone changes no byte |
| `unchanged/...` | `unchanged_thirteen.sh` over a sample of the corpus below level 13 (`QUICK=1`, every `QSTEP`-th case, default 24); without `QUICK` the whole corpus; allowed differences in `allow_thirteen.list` |
| `unchanged_profile` | `unchanged_profile.sh`: every case of levels 1 to 12 compiles to the same bytes and the same diagnostic with and without `--profile std` (`allow_profile.list`: the two cases whose float literal forms are now lexed) |

Case names: lowercase words joined by underscores; `reject_` for a rejected program, `feature_off_` for a feature that is off, `mutation_` for a pair of programs that differ in one literal, `profile_` for a program that needs `--profile std`, `demonstration_` for a std family written as a template. The corpus is small on purpose (rigorous tests come with the module waves).
