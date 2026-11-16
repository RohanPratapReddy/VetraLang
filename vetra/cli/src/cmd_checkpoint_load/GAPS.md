# cmd_checkpoint_load: gaps

| Item | State |
| :--- | :--- |
| argument tables of load_from checkpoint, checkpoint {list,inspect,verify,prune,export,import,extend} | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the checkpoint zone is not built |
| duration and size values (`30m`, `4G`, ...) | taken as text, not validated |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
