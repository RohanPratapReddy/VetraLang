# devtools_cli: status of the document sections

`done`, `subset`, `blocked`. Rigorous pass done (tests/stdlib/devtools rigorous_*): seeded differential tests against an independent oracle (zlib, hashing formula, CSS specificity, source map VLQ, Kahn order, optimal string alignment), edge corpora, mutation_check.sh. Still open: reference tool comparison and the blocked sections. Known subset: tui_wcwidth is a range table and misses most of the wide characters of the Unicode tables (for example everything above U+2FFFF).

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

## Update 2026-12-19: terminal size and pager

`terminal.vtra` replaces the stubs: `cli_terminal_size` reads the window size of stdout, stdin or stderr, then the COLUMNS and LINES variables, else answers ERR_CLI_NOT_A_TTY; `open_pager` runs `$PAGER` (default `less -FRX`) through `/bin/sh` with the text on its standard input when stdout is a terminal, writes the text plainly otherwise, and answers ERR_CLI_PAGER_SPAWN_FAILED after writing plainly when the pager does not exist. Tested under a pseudo terminal with real pagers (`tests/vdk/vlib_run/data/cli_terminal_check.py`). The prompts and the repl line reader were already real (`_base/stdio/direct`). The sections marked blocked above are unchanged.
