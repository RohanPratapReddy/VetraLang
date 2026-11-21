# chain: the bootstrap chain and the self-hosting fixed point

`run.sh` runs `platform/vdk/compiler/build_chain.sh` and checks what a reproducible bootstrap needs. The chain builds the primitive compiler (assembly, GNU `as` and `ld`), the gate programs (`sha256sum`, `compare_files`, `verify_reproducibility`, compiled by the primitive compiler only), then the first generation of the bootstrap compiler (built by the primitive compiler from `platform/vdk/compiler/unit/compiler.vtra`), the second generation (built by the first) and the third generation (built by the second), and verifies with the gate programs that the three are byte-identical. Exit status of the chain: 0 verified, 7 reproducibility mismatch, 2 usage error, 1 any other failure. `--verify-only FIRST SECOND THIRD` skips the builds and only verifies three given executables (used here for the tamper checks); `--out DIR` keeps the products, `--arena-mb N` is handed to every compiler.

Independent oracles: coreutils `sha256sum` and `cmp` against the gate programs' digests and comparison; flipped bytes made by `dd`.

## Checks

| Group | Names | Check |
| :--- | :--- | :--- |
| chain | `build_chain_succeeds`, `step_named.*`, `three_digests_equal`, `success_line` | exit 0; the seven named steps are printed; three equal 64-digit digests; the closing line |
| gate agreement | `digest_matches_coreutils.*`, `bytes_equal.*` | the digest printed by the Vetra-0 `sha256sum` equals coreutils' for each generation, and `cmp` finds the generations identical |
| determinism | `chain_repeatable_*`, `chain_report_deterministic`, `chain_arena_independent.*`, `chain_under_empty_environment`, `chain_from_another_directory` | a second chain in another output directory, with `--arena-mb 17` and `64`, under `env -i` and from another working directory builds the same bytes and prints the same digests; the printed report is identical once the build directory is normalised |
| fixed point | `fixed_point.*` | the first generation compiles its own unit again under `env -i`, in another working directory, under `setarch -R`, with `--arena-mb 17 33 48 64`, under umask 000 022 077 777, from a renamed source file: every result equals the first generation (gate `compare_files` and `sha256sum` and `cmp`) |
| cross compile | `third_generation_matches_primitive_on_a_program` | the third generation and the primitive compiler produce the same bytes for a program |
| tamper | `tamper_*`, `truncated_second_detected`, `extended_second_detected`, `missing_file_fails`, `verify_only_accepts_identical` | one flipped byte (first, header, middle, last) in a copy of the second generation, a flipped byte in the first or the third, a truncated and an extended copy: the chain exits 7 and prints `FAIL`; the untouched copies pass; a missing file fails |
| usage | `usage_error_status`, `arena_out_of_range_status`, `verify_only_needs_three_files` | exit 2 |

## Output

One line `FAIL chain/<name>: <detail>` per failure and a last line `chain: N passed, M failed, K skipped`. Exit status 0 only when nothing failed. `T_VERBOSE=1` also prints the passes. The run takes about ten seconds.

The differential layer (`../differential/run.sh`, all 1,060 programs) runs with the first generation as the compiler under test, its quick subset and the fuzz differential (`CHAIN_FUZZ_ITER`, default 300, seed 1) with the third generation (`differential_first_generation`, `differential_third_generation_quick`, `fuzz_differential_third_generation`).
