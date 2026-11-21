# driver: the command line and the pipeline of the bootstrap compiler

`run.sh` checks `platform/vdk/compiler/parts/driver/driver.vtra` through the finished compiler (the committed unit built by the primitive compiler, or `CANDIDATE`). The reference is the primitive compiler; every expectation either equals the reference's behaviour exactly or is a documented property of the driver.

| Group | Names | Check |
| :--- | :--- | :--- |
| command line | `usage.*`, `options.*` | 40 argument vectors (no arguments, `-o` missing or misplaced, unknown options, `--arena-mb` without a value, below 17, above 64, not a number, empty, signed, with leading zeros, repeated options, option values that look like options, case): exit status, standard output, standard error (the usage text included) and the existence and bytes of the output file equal the primitive compiler's exactly |
| host errors | `host.*`, `source.empty`, `source.nul_byte`, `diagnostics.rejected_program` | missing source, directory as source, unwritable output path, directory as output, empty source name, empty and NUL-containing sources, a rejected program: identical text |
| check-only | `no_emit.*` | `--no-emit` runs the whole pipeline and creates no file; a rejected program prints the primitive compiler's diagnostic; `--dump-code` still prints |
| output rule | `output.*` | the output is created only after a fully successful compile: a diagnostic or a host error leaves a pre-existing output file untouched; a success replaces it; `/dev/null` is accepted |
| mode (waiver W1) | `mode.*` | the output mode is `0755 & ~umask` for umask 022 002 000 077, and the file runs |
| source cap | `source.arena_hint_is_exact`, `source.too_big_for_any_arena` | a 5 MB source is accepted or rejected with an arena size that is exact (that size accepts, one less rejects); a source no arena holds names its byte count |
| dumps | `dump.*` | `--dump-tokens` and `--dump-code` output, exit status and diagnostics equal the primitive debug build's over the codegen, lex, end_to_end, parse, diag and selfhost programs (about 1,000 runs; `QUICK=1` every eighth program); skipped without `PRIMITIVE_DEBUG` |

Options beyond the primitive compiler's release build: `--dump-tokens`, `--dump-code` (the primitive debug build's options, same output) and `--no-emit`. `--dump-symbols`, `--dump-source-len` and `--write-source` are not offered (the symbol dump is in the primitive's table-slot order, waiver W3).

`selftest.sh` proves the layer can fail: wrapper candidates that change the usage status, ignore the umask, corrupt the code dump or write the output after a diagnostic must each make `run.sh` fail with the matching check name; the faithful wrapper must pass.

Output: one line `FAIL driver/<name>: <detail>` per failure and a last line `driver: N passed, M failed, K skipped`; exit status 0 only when nothing failed.
