# ladder_aggregate_front: unit tests of the parsing and attribution parts of language level 1c

`run.sh` tests `aggregate_expressions`, `aggregate_statements`, `aggregate_declarations` and the hooks that the existing parsers call into them (`expression_parser`, `statement_parser`, `statement_extensions`, `declaration_parser`, `memory_expressions`, `memory_statements`, `memory_declarations`) of `platform/vdk/compiler/parts/`. The test main `dump/tree_dump.vtra` is appended to the amalgam of every part, compiled by the primitive compiler and run once per case. It lexes the case file, runs the front end declaration by declaration (`pd_init`, `pd_next`, `pd_finish`, with the code generator initialised so that the data pool exists) and prints what was built. Nothing is generated; no code is emitted.

```sh
sh tests/platform/vdk/compiler/ladder_aggregate_front/run.sh        # about 10 seconds
sh tests/platform/vdk/compiler/ladder_aggregate_front/selftest.sh   # proves the layer can fail, about 20 seconds
sh tests/platform/vdk/compiler/run.sh ladder_aggregate_front        # through the single runner
```

Environment: `PRIMITIVE` (release primitive compiler, built when unset), `TMPDIR`, `PARTS_DIR` (part directory under test), `CASES` (case directory). Output: one `FAIL ladder_aggregate_front/cases/<name>: <detail>` line per failure and a last line with the counts.

## Cases

A case is `cases/<name>.vtra` with `--lang 1` and every feature (the default of level 1c) unless `<name>.flags` holds options (`--feat LIST`, `--lang N`, passed to the test main as they are to the compiler). Names describe the behaviour; a rejected program starts with `reject_`.

| File | Meaning |
| :--- | :--- |
| `<name>.vtra` | the program; it needs a function `main` (the end-of-unit check of the front end) |
| `<name>.tree` | the expected standard output of the test main (exit 0) |
| `<name>.rej` | the program must be rejected: one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`, `FILE` is `-` for the case file; the test main must exit 1 and print exactly `[TAG] MESSAGE (FILE:LINE)` on standard error |

## Output format

One line per fact, declarations in source order, a last line `done`.

| Line | Meaning |
| :--- | :--- |
| `STRUCT <name> size=<n> align=<n> fields=<n>` then `  FIELD <name> type=<type> offset=<n>` | a struct with its natural layout (declaration order of the fields) |
| `ENUM <name> under=<type> variants=<n>` then `  VARIANT <name> value=<n>` | an enum with its underlying type and the discriminants (signed decimal) |
| `STATIC <name> type=<type> offset=<n> size=<n>` then `  LEAF offset=<n> width=<n> kind=<k> value=<n>` | a static with its segment offset and the leaf records its initializer produced (kind 0 integer, 1 data pool address, 2 code label, 3 segment address; zero integers are not stored) |
| `FUNCTION <name> ret=<type> slots=<n>` | a function: frame slots of parameters (the hidden result pointer included), locals and temporaries |
| ` PARAM type=<type> slot=<n>` | a parameter (an aggregate parameter takes one slot) |
| statements and expressions | one node per line in preorder, one more space per depth, `<KIND> type=<type>` followed by the operands that matter |

Types print as `int64 uint8 ... lit`, `struct(Name)`, `enum(Name)`, `ref(T)`, `slice(T)` (a `str` is `slice(uint8)`), `array(T,N)`, `fnptr(P1,P2->R)`, `arrlit`. Node kinds and operands (`LADDER_INTERFACES_C.md` section 6.3): `SFIELD offset`, `AGG_LIT count slot`, `ITEM offset`, `ARRAY_LIT count slot`, `ARRAY_REPEAT count size slot`, `AGG_COPY slot`, `FNADDR callee`, `CALL_INDIRECT argc result` (result is the first frame slot of the result temporary plus one, 0 for none), `CALL callee argc result`, `PARAMREF slot` (a use of a parameter of aggregate type), `LOCAL slot`, `BUF offset`, `DEREF`, `ADDRESS`, `INDEX ib n`, `MEM_STORE`, `MEM_STORE_OP op`, `ASSIGN slot`, `VAR slot`, `SWITCH arms else` with `CASE`, `LABEL lo hi signed` and `ELSE`.

## Oracles

Every expected text is derived by hand from the node table, the layout rules (`level_one_c_semantics.md` section 2.3), the slot rules (aggregate parameters take one slot, the hidden result pointer slot 0, a local aggregate block is reserved before its initializer, hidden temporaries follow in parse order) and the diagnostics table (`level_one_c_diagnostics.md`, the line column), never by running the code under test.

## Rules

* A deliberately wrong expectation must fail the layer (`selftest.sh` corrupts a number of every tree and a word of every rejection).
* Nothing is written outside `$T_DIR`; no timestamps, paths or addresses in any output.
