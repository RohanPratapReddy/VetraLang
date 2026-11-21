# Cli args module: status per section of std-cli-args-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | done | as functions (text constants are not allowed at level 1) |
| 3 functions | subset | `get_action_name`, `copy_items`, `tr` not built (generic) |
| 4.1 ArgumentParser | subset | add_argument checks, parse, parse_known, defaults, required, abbreviations, usage, help, error text; no parents, fromfile, intermixed split, exit |
| 4.2 groups | subset | mutually exclusive groups by id; argument groups and nesting blocked |
| 4.3 Namespace | subset | slots and pool; no dynamic `Any` store, no `$repr` |
| 4.4 actions | subset | store, store_const, store_true, store_false, append, append_const, count, help, version, extend, boolean_optional; user actions and sub parsers blocked |
| 4.5 types | subset | str, int, uint, bool, float (`numbers`: `cli_parse_float`, carried as millionths in the value pool, level 6), choices; FileType blocked (stub) |
| 4.6 formatters | subset | one layout; the five formatter classes, color and width options blocked; `%(name)s` expansion done |
| 5 optparse | subset | abbreviation match, checkers, constants; OptionParser rides on the argparse engine, callbacks and Values blocked |
| 6 getopt | done | getopt and gnu_getopt including `+` and long prefixes; opt of a short option is the bare character |
| 7 error band | subset | numbers PENDING in the doc; 14630..14654 taken here |
| tests | later | nargs combinations, abbreviations, clustered shorts, negative numbers, error exits, help layout widths |
