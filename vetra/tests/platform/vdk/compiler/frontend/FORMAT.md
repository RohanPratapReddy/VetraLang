# frontend: the check-only bootstrap compiler against the primitive compiler

`run.sh` builds the CHECK-ONLY compiler (the front-end parts of `platform/vdk/compiler/parts` up to `driver_check`, plus a one-line `main` that calls `dc_run`; compiled by the primitive compiler with `--arena-mb 48`) and compares it with the primitive compiler (`REFERENCE`, default: the release build) in four sections. The candidate is run as `CANDIDATE <source> --no-emit [flags]`: it must not need `-o`, writes nothing, and decides only whether the program is accepted.

## 1. The primitive corpus (`corpus/...`)

The programs of `tests/platform/vdk/seed/{codegen,diag,disasm,end_to_end,lex,parse,selfhost}` (reused in place) and the arithmetic programs `tests/platform/vdk/seed/arith/gen.sh` generates (seed 1, 120 pairs; `ARITH_SEED`, `ARITH_NRAND`). `NAME.flags` holds extra options. Each program is compiled by the reference as `REFERENCE NAME.vtra -o <scratch> [flags]` and by the candidate as `CANDIDATE NAME.vtra --no-emit [flags]`, both from the directory of the file under `env -i` with a 30 second timeout.

| Reference outcome | Candidate must |
| :--- | :--- |
| exit 0 | exit 0 and print nothing on stdout or stderr |
| exit 1 | exit 1 and print exactly one line that is **byte-identical** to the reference's diagnostic (tag, message, source name, line) |
| exit 1 with `ERR_BOOT_002` | exit 1, one line, the same tag and the same `name:line` (waiver W2: capacity message texts and thresholds may differ) |
| any other status | the same status and identical stderr |

This is stricter than the differential layer, which compares messages only where a golden exists: here the message text of every rejected program must equal the primitive compiler's.

## 2. The layer's own cases (`cases/...`)

`cases/NAME.vtra` with the expected outcome in `cases/NAME.expect`: the single word `ok`, or the exact diagnostic line the PRIMITIVE compiler prints for that file (the goldens were produced by the primitive compiler, the oracle, and the run checks the reference against them as well, so a golden cannot drift). `NAME.flags` holds extra options. The cases cover symbol-table collisions and namespaces (`names_*`), block scoping (`scope_*`), parameters, arguments and arity (`params_*`, `args_*`), the nesting limits with generated bodies at and beyond the limit (`nest_*`), pre-scan edge cases (`prescan_*`), typing rules (`typing_*`), statements and the return rule (`stmt_*`), declarations (`decl_*`) and generated symbol-table stress programs with thousands of symbols (`stress_*`).

## 3. Unit tests of the front end's own functions (`units/...`)

`units/NAME.vtra` is a test main (functions named `t_*`, one-word locals) that is appended to the amalgamated parts, compiled by the primitive compiler and run; its stdout must equal `units/NAME.out` byte for byte. `symbol_tables` checks the global and local tables (thousands of names, names with one forced hash, scopes, block visibility, struct fields, function names), `types_attribution` checks type words, the operator precedence table, the result type of every operator over every pair of kinds the spec distinguishes, and the signedness and shift decisions, `tree_dump` prints the whole syntax tree of a small program with every node kind (the interface of `FRONTEND_INTERFACES.md`). Every check prints `ok <label>`; the expected files were derived mechanically from the labels, the expected values are written in the tests from the language document and the table sizes, not computed by the code under test.

## 4. Fuzz differential

`FUZZ_ITER` iterations (default 300, `0` skips) of the generators of `tests/platform/vdk/seed/fuzz` (mutated corpus programs, generated programs, random bytes, token soup; `FUZZ_SEED`, default 1) compare both compilers as in section 1. `FUZZ_KEEP_DIR` keeps the input of a divergence. `QUICK=1` runs every eighth corpus file and no arithmetic programs.

## Output

One line `FAIL frontend/<section>/<name>: <detail>` per failure and a last line `frontend: N passed, M failed, K skipped`. Exit status 0 only when nothing failed; a corpus run that compared fewer than 100 files fails.

## Proof that the harness can fail

`sh selftest.sh` builds the check-only compiler once and runs `run.sh` with wrapper candidates around it: one changes the tag of a diagnostic, one the line, one the message text, one accepts everything, one rejects everything, one prints on stdout, one prints two lines; and with a corrupted case golden and a corrupted unit expectation. Each must make `run.sh` fail with the matching failure text; the faithful candidate must pass.
