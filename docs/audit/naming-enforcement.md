# Naming rules in the tools (2026-12-14)

The language rules are `docs/conventions/vetra_variable_naming_rules.md` (they are the rules for the Vetra code and files of the users of the language, not the house style used to build this tree). compl, mvc, pbc and vcmd enforce them. Written and committed (`9a6842bdb`); built for compl and mvc, the mvc and vcmd test runs are not complete (see the end).

## Where the rules are

`vetra/vdk/tools/vetrac/pbc/shared/base/name_rules.vtra`, shared by compl, mvc and pbc (the dialect of those three). `vcmd/matrix/naming.vtra` is the same rules in the dialect of vcmd. A name that is registered may use the reserved forms: the closed registry of the engine (`kernels/priority/registry.vtra`, 109 names), the kernel names that the compiler itself recognises, the 20 package folders under `kernels/priority`, and four platform names that the library declares (`__runtime_stack_limit`, `__sigaction_siginfo`, `__sigaction_sigtramp`, `__sigaltstack14`).

| Code | Meaning |
| :--- | :--- |
| E11112 | a character that a name may not hold |
| E11113 | `$` anywhere but once at the start, once at the end, or both |
| E11114 | a name that starts with a digit |
| E11115 | exactly two underscores at the start or the end of a name that is not registered |
| E11116 | a file, package or directory name that breaks the rules (characters `a-z A-Z 0-9 _ -`, no leading digit, no reserved form unless a registered package; a dot inside the name is refused: dots are the import operator and extensions are not part of a name) |

## What each tool checks

| Tool | Checks |
| :--- | :--- |
| compl | every identifier in the lexer (the prelude is exempt from E11115); every component of an import path; the file name of the main input (the folders above it are the caller's) |
| mvc | every identifier in its lexer; the written path of a module; the file name of the source |
| pbc | the file name of every `.vbf`, `.dcvbf` or `.vtra` word of the command line |
| vcmd | the file name and the parent folder of the input of `compile`, `build`, `check`, `run`, `exec`, `debug` and `profile`. Reported as E11116 with status 2 (`ERR_CLI_NAME_INVALID`); the CLI band E9230 to E9269 is full and E9290 belongs to the regex engine |

## Tree state

All `.vtra` files under `vetra/` and `tests/` satisfy the rules. The only names that did not were the three seed folders `v0.0.0`, `v0.0.1`, `v0.0.2`; they are now `v_0_0_0`, `v_0_0_1`, `v_0_0_2` and every path to them was changed. Names that break the rules on purpose are the test cases `err_name_*` and `import_name_*` in `tests/vetrac/compl`.

## Not done

- the vcmd front end was not built after the change; `vetra compile 9x.vtra` and the other words are untested
- the mvc suite did not finish: a program of it (`development_time`) did not end, and 280 cases fail on `unmarked_function` before the naming check is reached (the runner now adds the tag; not run again)
- `tests/vdk/tools/mvc/bootstrap.sh` (another session's file) was not touched
