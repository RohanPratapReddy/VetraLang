# devtools_cli: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, edge corpora, comparison with reference tools, property tests.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 7.1 CliError, exit codes | done | codes and exit mapping |
| 1.2 typo matcher | subset | OSA distance, 32 byte limit |
| 8.2 width | subset | UTF-8 lead byte count, no wide table |
| 1.1 derive decorators, builder, validators, parsing algorithm | blocked | needs attributes, lists, maps, closures |
| 2 layered config, help, manpages, completions | blocked | needs strings as values, files |
| 3 rich output, tables, progress, diff, prompts | blocked | needs terminal I/O; prompts are stubs |
| 4, 6 repl and line editor | blocked | stub; needs terminal |
| 7.2 tree renderer, 8.1 terminal control | blocked | needs I/O |
