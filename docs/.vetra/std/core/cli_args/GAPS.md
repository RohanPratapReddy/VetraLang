# Cli args module: status per section of std-cli-args-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | done | as functions (text constants are not allowed at level 1) |
| 3 functions | subset | `get_action_name`, `copy_items`, `tr` not built (generic) |
| 4.1 ArgumentParser | subset | add_argument checks, parse, parse_known, defaults, required, abbreviations, usage, help, error text; `argument_files` (fromfile_prefix_chars, recursive, line per argument), `intermixed` (contract check then the interleaving engine), `exit_process` (`cli_exit_status`, `cli_exit_process`), `color` (can_colorize rules, bold blue usage label and headings); no parents, no `exit_on_error` result type, no `suggest_on_error`, no `conflict_handler resolve` |
| 4.2 groups | subset | mutually exclusive groups by id; `groups`: `cli_group_nest_check` (nested groups rejected as the doc says); argument groups as headings blocked |
| 4.3 Namespace | subset | slots and pool; no dynamic `Any` store, no `$repr` |
| 4.4 actions | subset | store, store_const, store_true, store_false, append, append_const, count, help, version, extend, boolean_optional; `subcommands` (`cli_add_subparsers`, parsing stops at the subcommand name, `cli_subcommand_rest`): the sub parser is parsed by a second `cli_parse` call, positionals before the subcommand must have a fixed count, no namespace merge, no aliases table beyond the name list, no `deprecated`; `registry` (`cli_register`, `cli_resolve_action`) maps names to ids: user callback actions are not dispatched by `cli_parse` |
| 4.5 types | subset | str, int, uint, bool, float (`numbers`: `cli_parse_float`, millionths in the value pool, level 6), choices; `file_type`: `cli_file_type_open` (modes r w a x b +, `-` is stdin or stdout, CLI_E_FILE_OPEN) |
| 4.6 formatters | subset | one layout; the five formatter classes, color and width options blocked; `%(name)s` expansion done |
| 5 optparse | subset | abbreviation match, checkers, constants; OptionParser rides on the argparse engine, callbacks and Values blocked |
| 6 getopt | done | getopt and gnu_getopt including `+` and long prefixes; opt of a short option is the bare character |
| 7 error band | subset | numbers PENDING in the doc; 14630..14653 taken here (the not-implemented code was removed with its stubs) |
| tests | later | nargs combinations, abbreviations, clustered shorts, negative numbers, error exits, help layout widths |
