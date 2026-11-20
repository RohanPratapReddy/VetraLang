# lexical: a candidate lexer against the primitive lexer goldens

`run.sh` runs the CANDIDATE (`CANDIDATE`; default: the debug primitive compiler, which has `--dump-tokens`) as
`CANDIDATE NAME.vtra -o <scratch> --dump-tokens [flags]` over every case of `tests/platform/vdk/seed/lex` (300 programs: 185 token
goldens, 115 error goldens, 21 with `--eol-semicolons`). The goldens and their format are those of
`tests/platform/vdk/seed/lex/FORMAT.md` and are reused in place, never copied. Cases run from the directory that holds them under `env -i`.

| Golden | Candidate must |
| :--- | :--- |
| `NAME.tok` | exit 0, empty stderr, stdout byte-identical to the golden, and the same output again on a second run |
| `NAME.err` | exit 1 and stderr byte-identical to the golden line `[ERR_BOOT_001] <message> (NAME.vtra:<line>)` |

`NAME.flags` holds extra options. `QUICK=1` runs every fourth case (75). Sequential, deterministic, no times or paths in the output;
one line `FAIL lexical/<case>: <detail>` per failure and a last line `lexical: N passed, M failed, K skipped`. A run that checked fewer
than 300 cases (50 with QUICK) fails.

`sh selftest.sh` proves the harness can fail: with the debug primitive compiler it passes; with wrapper candidates that change the EOF
line, change one integer value, drop a token line, change a diagnostic tag or accept a program that must be rejected, it fails with
the matching failure text.
