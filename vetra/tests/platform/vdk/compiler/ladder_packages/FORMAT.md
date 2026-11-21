# ladder_packages: the layer of language level 5 (directory packages)

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed unit built by the primitive compiler) over `cases/<name>.case/`, a directory tree whose root unit is `main.vtra`. Specification: `platform/vdk/compiler/spec/level_five_packages.md`, contract `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_G.md`. Expectations are hand values, the specification text or a byte comparison with a hand written single file twin; never the compiler under test.

| File in a case | Meaning |
| :--- | :--- |
| `main.vtra` | the root unit; the rest of the tree is the case (facades `vpi.vtra`, files, plain folders) |
| `main.flags` | replaces the default options `--lang 5` |
| `main.rej` | the program must be rejected: one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE` (`-` for `main.vtra`); exit 1, no output, exactly `[TAG] MESSAGE (FILE:LINE)` |
| `main.warn` | accepted with exactly these stderr lines (warnings); without it stderr must be empty |
| `main.twin.vtra` | single file twin: the compiled bytes must equal those of the tree (this is how unit order is proved) |
| `main.rc` | the compiled program runs and exits with this status |

Every accepted case is compiled twice (identical bytes). The last group `unchanged/` runs `unchanged_five.sh` over a sample (`QUICK=1`, every `QSTEP`-th case, default 24) of the categories below level 5 of `../ladder_levels/cases`; without `QUICK` the whole corpus (about 6100 cases, several minutes). `allow_five.list`: the cases whose result at `--lang 5` differs on purpose.

Case names: lowercase words joined by underscores, prefix `reject_` for a rejected tree, `feature_off_` for a feature that is off; no digits or hyphens.

A file stored as `<name>.keep` is renamed to `<name>` in a scratch copy of the case before it runs: the trees that break a layout or naming rule on purpose (two facades, a missing child, a `$pkg` header in a nested facade) are kept under that name so that `lint_names.sh` and `check_layout.sh` stay clean.
