# cmd_test_bench: gaps

| Item | State |
| :--- | :--- |
| argument tables of test, bench, fuzz | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the testing engine is not built |
| duration and size values (`30m`, `4G`, ...) | done for `<dur>` and `<size>` options (`cli_parse_duration`, `cli_parse_size`; stored in the option number as ms or bytes); positional durations stay text |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
