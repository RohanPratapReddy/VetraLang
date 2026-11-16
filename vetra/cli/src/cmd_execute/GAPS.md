# cmd_execute: gaps

| Item | State |
| :--- | :--- |
| argument tables of run, exec | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the execution engine and the VVM launcher are not built; --cwd and --watch of the document map to the global --cwd and the row flag |
| duration and size values (`30m`, `4G`, ...) | taken as text, not validated |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
