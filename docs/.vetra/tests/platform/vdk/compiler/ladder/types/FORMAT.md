# ladder_types: unit tests of the parts of language level 1a that own types and constants

`run.sh` tests the parts `sized_integers` and `constants_evaluator` (and the pre-scan hooks into them) of `platform/vdk/compiler/parts/` without the parsers: test mains are assembled with `../core/mkunit.sh` (a subset of the parts plus the main), compiled by the primitive compiler and run on inputs whose expected output comes from an awk model of the specification. The end-to-end conformance of the same features is the corpus `../ladder_levels/` (categories `constants`, `sized`, `casts`); this layer runs the generated part of that corpus too, because the generated files are produced at test time and never committed.

```sh
sh tests/platform/vdk/compiler/ladder_types/run.sh        # about 30 seconds
sh tests/platform/vdk/compiler/ladder_types/selftest.sh   # proves the layer can fail (mutants and wrong oracles), about 4 minutes
sh tests/platform/vdk/compiler/run.sh ladder_types        # through the single runner
```

Environment: `PRIMITIVE` (release primitive compiler, built when unset), `TMPDIR`, `PARTS_DIR` (part directory under test), `CANDIDATE` (a ready compiler for the generated corpora; default: built from the parts), `LADDER_TYPES_NO_GENERATED=1` (skip the generated corpora). Output: one `FAIL ladder_types/<check>: <detail>` line per failed check and a last line with the counts.

## Files

| File | Role |
| :--- | :--- |
| `run.sh` | the runner: builds the test programs, runs the sections, then the generated corpora |
| `selftest.sh` | mutation check of the layer: ten broken parts, one broken oracle, one wrong hand expectation |
| `probes/sized_probe.vtra` | test main of `sized_integers`: one command per line (fit and extension, operators with decisions, conversion and cast rules, unary kinds, suffix types, kind properties) |
| `probes/const_probe.vtra` | test main of `constants_evaluator` and the pre-scan: constant statements, declarations used before they are declared, lenient buffer sizes, diagnostics |
| `oracle/sized_unit.awk` | writes the commands and expected lines of the sized probe from `../ladder_levels/gen/model.awk` (and `tests/platform/vdk/seed/arith/u_sixty_four.awk`) |
| `oracle/const_unit.awk` | writes random constant statements and expected output from `../ladder_levels/gen/exprgen.awk` |
| `cases/*.src` | hand cases of the constants probe: `.want` the expected output, `.err` the expected diagnostic line (the probe must then exit 1) |

## Oracles

* `u64.awk` (exact 64-bit arithmetic, shared with `tests/platform/vdk/seed/arith`) and `model.awk` (widths, canonical extension, fit, operators with the signed and arithmetic-shift decisions): written from `platform/vdk/compiler/spec/level_one_a_semantics.md`, not from the compiler.
* `exprgen.awk`: random constant expressions (precedence, associativity, casts, the typing rules of `typ1.unary` and `typ1.binary`), evaluated by the model; used by the unit layer (8 seeds, about 3,500 expressions) and by the corpus generator `ladder_levels/gen/constants.sh` (400 expressions).
* `ladder_levels/gen/sized.sh`: 7 types x 12 operators over every pair of boundary operands, about 42,000 operator checks, each printed as a decimal by a generated program.
* The probe of the constants evaluator has no language-level lexer: it lexes with the level-zero lexer and turns the identifiers `as` and `const_kw` into the cast and constant keywords. Suffixes and character literals are exercised by the corpus.

## Rules

* A deliberately wrong expectation must fail the layer (`selftest.sh`).
* Nothing is written outside `$T_DIR`; no timestamps or unseeded randomness (the generators use a fixed LCG seed per program).
