# cmd_pkg: gaps

| Item | State |
| :--- | :--- |
| argument tables of new, init, pkg {add,remove,update,sync,tree,audit,publish,search,info,why,outdated,verify,vendor,fetch,yank,owner,login,logout,cache,facades} | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: the package manager (MVS, pkg.lock, registry) is not built; `pkg facades` would list pk.vtra packages and rewrite facades, needs directory listing |
| duration and size values (`30m`, `4G`, ...) | taken as text, not validated |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
