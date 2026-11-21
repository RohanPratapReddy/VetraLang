# cmd_debug: gaps

| Item | State |
| :--- | :--- |
| argument tables of debug, profile | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the debug and profile engines are not built; `--leaks[=fail]` is a plain string option |
| duration and size values (`30m`, `4G`, ...) | done for `<dur>` and `<size>` options (`cli_parse_duration`, `cli_parse_size`; stored in the option number as ms or bytes); positional durations stay text |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
