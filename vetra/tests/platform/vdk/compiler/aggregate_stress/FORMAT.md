# aggregate_stress: adversarial stress layer of language level 1c

An independent attack on the by-value structs, aggregate and array literals, static data, function pointers and enums of the bootstrap compiler. Everything is generated at run time by shell and awk from fixed seeds (nothing is committed except the generators), so a run is deterministic. `run.sh` compiles with the candidate (`CANDIDATE`, default the committed unit built by the primitive compiler) and checks against oracles that never come from the code under test.

```sh
sh tests/platform/vdk/compiler/aggregate_stress/run.sh            # all families, 20000 fuzz iterations, chain fixed point (about 15 minutes)
sh tests/platform/vdk/compiler/aggregate_stress/run.sh diag enum  # chosen families
sh tests/platform/vdk/compiler/aggregate_stress/selftest.sh       # proves the layer can fail
sh tests/platform/vdk/compiler/run.sh aggregate_stress            # through the single runner
```

Environment: `CANDIDATE`, `PRIMITIVE`, `STRESS_SCALE` (percent of the generated program counts, default 100), `STRESS_FUZZ_N` (default 20000), `STRESS_FUZZ_SEED`, `STRESS_NO_CHAIN` (skip the chain), `STRESS_CORRUPT` (selftest), `TMPDIR`. Output: one `FAIL aggregate_stress/<family>/<case>: <detail>` line per failure, a `fuzz:` count line and a last line with the totals. awk must keep NUL bytes inside strings (gawk).

## Families and oracles

| Family | Generator | Content | Oracle |
| :--- | :--- | :--- | :--- |
| `structs` | `gen/gen_structs.awk` | random nested structs (every scalar width, arrays, nested structs, arrays of structs), a random script over variables, array elements, wrapper fields and pointer aliases: construction by field stores and by literals (random field order, trailing commas), copy, self copy, copy through an alias, by-value argument mutated by the callee, by-value result, store through a pointer, swap, initialised statics | an awk model of every storage cell; `$sizeof`/`$alignof` from the natural layout rules |
| `big` | `gen/gen_big.awk` | by-value pass, return, copy and storage of structs of 1 to 4096 bytes with odd alignments, canary bytes around a field copy | awk sums of the fill pattern, layout arithmetic |
| `params` | `gen/gen_params.awk` | 1 to 255 parameters mixing scalars and structs, direct calls, calls through pointers, struct fields, tables, a struct result (hidden pointer), 256 and more parameters rejected | weighted sums computed by awk |
| `fnptr` | `gen/gen_fnptr.awk` | pointers in variables, static tables, struct fields, parameters, results and pointers to pointers, struct arguments and results, argument-before-callee evaluation order | awk replays the arithmetic |
| `enum` | `gen/gen_enum.awk` | explicit and implicit underlying types, negative discriminants, width boundaries, implicit continuation, switch over every variant, fields and arrays | the underlying-type rule and layout computed by awk |
| `expr` | `gen/gen_expr.awk` | random call trees with struct arguments and results inside arithmetic | awk evaluates the tree |
| `recur` | `gen/gen_recur.awk` | recursion passing and returning structs at every level, mutual recursion, branching recursion | awk recurrences |
| `diag` | `gen/gen_diag.awk` | every message of `level_one_c_diagnostics.md` plus the lower-level messages aggregates reach, at random depth, in a root file and in an imported unit (the file column), also as the last declaration of a unit | line of the `>>` marker of the template, text from the specification |
| `limits` | `gen/gen_limits.awk` | static initializer at 65536 stored words and one over, frame 65536 bytes and one over, 255 and 256 parameters, nesting, wide structs and enums, garbage bytes | stated limits; hostile cases accept or reject but never crash |
| `hand` | `gen/fuzz_seed_mixed.vtra` | one program using every construct, exit status computed by hand | hand arithmetic |
| `fuzz` | `gen/mutate.awk` | byte level mutants of valid sources (fixed seeds), garbage files, the hand seed truncated at every length | exit 0 or 1 only, one diagnostic line, no output file on error, accepted mutants deterministic |
| `chain` | `platform/vdk/compiler/build_chain.sh` | fixed point of the three generations | the chain's own verification |

Case kinds inside a generated family: `.out` program output (exit status in `.rc`), `.rej` exact diagnostic (`TAG TAB FILE TAB LINE TAB MESSAGE`, `-` is the source itself), `.rejmsg` tag and text with any line, `.tol` accept or reject but never crash. Every accepted program is compiled twice, the second time from another working directory with an absolute path, and the bytes must be identical.

## Rules

* A wrong expectation must fail the layer (`selftest.sh`: corrupted expectations in every family, a lenient candidate, one leaving an output file, a crashing one, a nondeterministic one).
* Nothing is written outside `$T_DIR`; no timestamps, paths or addresses in any output.
