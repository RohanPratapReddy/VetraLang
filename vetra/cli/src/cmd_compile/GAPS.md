# cmd_compile: gaps

| Item | State |
| :--- | :--- |
| argument tables of build, check, fmt, lint, doc, bootstrap | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the compiler driver is not linked into the CLI (`emit-ir`, `emit-asm`, `compile` of `vetrac` are not rows) |
| duration and size values (`30m`, `4G`, ...) | taken as text, not validated |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
