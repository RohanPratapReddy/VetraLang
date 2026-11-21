# ladder_sum_front: unit tests of the parsing and attribution parts of language level 2

`run.sh` tests `sum_expressions`, `method_calls`, `match_patterns`, `sum_declarations` and the hooks that the existing parsers call into them (`expression_parser`, `aggregate_expressions`, `memory_expressions`, `statement_extensions`, `aggregate_statements`, `declaration_parser`, `aggregate_declarations`) of `platform/vdk/compiler/parts/`. The test main `dump/tree_dump.vtra` is appended to the amalgam of every part, compiled by the primitive compiler and run once per case. It lexes the case file, runs the front end declaration by declaration (`pd_init`, `pd_next`, `pd_finish`, with the code generator initialised so that the data pool exists) and prints what was built. Nothing is generated; no code is emitted.

```sh
sh tests/platform/vdk/compiler/ladder_sum_front/run.sh        # about 15 seconds
sh tests/platform/vdk/compiler/ladder_sum_front/selftest.sh   # proves the layer can fail, about 35 seconds
sh tests/platform/vdk/compiler/run.sh ladder_sum_front        # through the single runner
```

Environment: `PRIMITIVE` (release primitive compiler, built when unset), `TMPDIR`, `PARTS_DIR` (part directory under test), `CASES` (case directory). Output: one `FAIL ladder_sum_front/cases/<name>: <detail>` line per failure and a last line with the counts.

## Cases

A case is `cases/<name>.vtra` compiled with `--lang 2` and every feature (the default of level 2) unless `<name>.flags` holds options (`--feat LIST`, `--lang N`, passed to the test main as they are to the compiler; a `--lang` in the file replaces the default). Names describe the behaviour; a rejected program starts with `reject_`, a program that turns a feature off ends in or starts with `feature_off_`.

| File | Meaning |
| :--- | :--- |
| `<name>.vtra` | the program; it needs a function `main` (the end-of-unit check of the front end) |
| `<name>.tree` | the expected standard output of the test main (exit 0) |
| `<name>.rej` | the program must be rejected: one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `FILE` is `-` for the case file; the test main must exit 1 and print exactly `[TAG] MESSAGE (FILE:LINE)` on standard error |

## Output format

One line per fact, declarations in source order, a last line `done`. The lines of level 1c (`STRUCT`, `ENUM`, `STATIC` with its `LEAF` lines, `FUNCTION`, ` PARAM`, one line per node) are those of `ladder_aggregate_front/FORMAT.md`, with two changes: a `CALL` line also carries `label=<n>` (the code label of the callee, so that the member chosen from an overload set is visible), and a type prints as `sum(Name)` for a payload enum.

| Line | Meaning |
| :--- | :--- |
| `SUM <name> size=<n> align=<n> variants=<n>` | a payload enum with the layout of `level_two_semantics.md` section 2.2 |
| `  VARIANT <name> tag=<n> shape=<unit,tuple,named> fields=<n>` | a variant in declaration order |
| `    FIELD <name> type=<type> offset=<n>` | a payload field (a tuple field is named by its decimal position, the offset counts from the start of the object) |
| `SUM_LIT type=sum(E) tag=<n> count=<n> slot=<k>` then `ITEM type=<type> offset=<n>` | the construction of a variant: the tag, the number of values, the first frame slot of the temporary; the items in source order |
| `MATCH type=void arms=<n> agg=<0,1> wild=<0,1> slot=<k>` | a `$match` statement: arm count, the scrutinee is an aggregate, an arm is `_`, the hidden slot of the scrutinee; then the scrutinee node, then the arms |
| `ARM kind=<1,2,3> value=<v>` | an arm: pattern kind 1 variant (value = the tag), 2 literal (value = the 64-bit pattern, a fieldless enum variant is a literal of its discriminant, `bool` is 0 or 1), 3 wildcard (value 0) |
| `BIND type=<type> offset=<n> slot=<k> blocks=<m>` | a binding of the arm in pattern order: the type, the byte offset of the field from the start of the object, the first frame slot and the slots of its block; then the arm's `BLOCK` |

A method call or an overloaded call has no node of its own: it is the `CALL` of the chosen function with the receiver (unchanged, an `ADDRESS` of it, or the `DEREF` of it, copied by `AGG_COPY` for an aggregate parameter) first.

## Oracles

Every expected text is derived by hand from the node table of `LADDER_INTERFACES_D.md` section 6.4, the layout rules (`level_two_semantics.md` section 2.2), the slot rules (aggregate parameters take one slot, the hidden result pointer slot 0, the block of a local aggregate is reserved before its initializer, the hidden temporaries of constructors, copies and matches follow in parse order, the hidden slot of a `$match` is taken after its scrutinee) and the diagnostics table (`level_two_diagnostics.md`, the line column: for example a constructor with the wrong number of values is reported at the closing parenthesis, a missing named field at the closing brace, `match.missing` at the closing brace, `match.pattern.shape` at the token after the variant name), never by running the code under test.

## Rules

* A deliberately wrong expectation must fail the layer (`selftest.sh` puts a digit after the first equals sign of every tree line that has one and appends a character to every rejection).
* Nothing is written outside `$T_DIR`; no timestamps, paths or addresses in any output.

## Generated cases

`sh gen.sh` writes the cases that are too long to write by hand (a `$match` one arm over the limit, with the line of the diagnostic computed from the layout of the generated text); `REGEN_CHECK=1 sh gen.sh` fails when a committed file differs from the generator.
