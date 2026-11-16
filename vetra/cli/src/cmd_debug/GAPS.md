# cmd_debug: gaps

| Item | State |
| :--- | :--- |
| argument tables of debug, profile | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the debug and profile engines are not built; `--leaks[=fail]` is a plain string option |
| duration and size values (`30m`, `4G`, ...) | taken as text, not validated |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
