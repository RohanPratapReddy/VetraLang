# ladder_options: the options and limits of the language levels

`run.sh` checks the command-line side of `platform/vdk/compiler/spec/language_ladder.md` (`lev.option`, `lev.feat`, `lev.effective`) and the unit count limit of `level_one_a_semantics.md` through the finished compiler (the committed unit built by the primitive compiler, or `CANDIDATE`). Cases that need program text live in `../ladder_levels/cases`; this layer holds what a case file cannot express: exit status 2, the usage text, options that are absent, options that repeat, and a 4096-unit tree.

| Group | Names | Check |
| :--- | :--- | :--- |
| usage | `usage.*` | a bad value of `--lang`, `--feat` or `--root` (word, sign, hex, blank, empty, 3 or more, unknown or empty feature item, bad root name, missing directory, a seventeenth entry), an unknown option or an option before `-o`: exit status 2, empty standard output, standard error equal to the primitive compiler's usage text, no output file |
| accept | `accept.*` | valid values and combinations (last `--lang` wins, `--feat` ids and names of both rungs (F1.01 to F1.12 and F1.20 to F1.26, `pointers buffers arrays slices strings sizeof foreach`, and of level 2: F2.01 to F2.07, `payloadenums constructors matches exhaustiveness preludes methods overloads`; one program per feature with the feature on and off), sixteen roots, any option order); the compiled program runs and exits with the expected status |
| reject | `reject.*` | exact diagnostic line and exit status 1 for programs whose acceptance depends on the options |
| pragma | `accept.pragma_*`, `reject.pragma_*`, `dump.*` | the pragma selects the level without `--lang`; against `--lang 0` it is an error; under `--eol-semicolons` it may end at the line end; `--dump-tokens` starts after it |
| bytes | `bytes.*` | a level-0 program compiled with no option, `--lang 0`, `--lang 1`, `--feat`, `--root`, with a pragma of 0 or 1: all binaries equal the primitive compiler's |
| roots | `accept.root_*`, `reject.root_*` | `--root` directories spelled plain, with a trailing slash, with a dot prefix, absolute, with `..`; an unknown name; a missing directory |
| limits | `accept.units_exactly_at_the_limit`, `reject.units_one_beyond_the_limit`, `accept.same_unit_*` | 4096 units load, the 4097th is `more than 4096 units` at the import line (the tree is generated here, not committed); one unit imported 6000 times counts once |

`selftest.sh` proves the layer can fail: wrapper candidates that change the usage status, drop `--root`, accept a bad `--lang` value or change an output byte must each make `run.sh` fail; the faithful candidate must pass.

Output: one line `FAIL ladder_options/<name>: <detail>` per failure and a last line `ladder_options: N passed, M failed, K skipped`; exit status 0 only when nothing failed.
