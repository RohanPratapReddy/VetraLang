# cmd_pkg: gaps

| Item | State |
| :--- | :--- |
| argument tables of new, init, pkg {add,remove,update,sync,tree,audit,publish,search,info,why,outdated,verify,vendor,fetch,yank,owner,login,logout,cache,facades} | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the package manager (MVS, pkg.lock, registry) is not built; `pkg facades` would list vpi.vtra packages and rewrite facades, needs directory listing |
| duration and size values (`30m`, `4G`, ...) | done for `<dur>` and `<size>` options (`cli_parse_duration`, `cli_parse_size`; stored in the option number as ms or bytes); positional durations stay text |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
