# cmd_compile: gaps

| Item | State |
| :--- | :--- |
| argument tables of build, check, fmt, lint, doc, bootstrap | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the compiler driver is not linked into the CLI (`emit-ir`, `emit-asm`, `compile` of `vetrac` are not rows) |
| duration and size values (`30m`, `4G`, ...) | done for `<dur>` and `<size>` options (`cli_parse_duration`, `cli_parse_size`; stored in the option number as ms or bytes); positional durations stay text |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
