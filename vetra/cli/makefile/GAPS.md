# cmd_makefile: gaps

| Section (docs/cli makefile 2.x) | State |
| :--- | :--- |
| 2.1 discovery and `-f` | done |
| 2.2 `$mk_target` and `$mk_depends` rows | done as a scan (comments and strings skipped); at most 96 targets and 512 dependency entries; other `$mk_*` directives are ignored |
| 2.4 build order and cycles | done: depth-first order from `all` (or the named targets), `ERR_CLI_DEPENDS_CYCLE` exit 1 |
| 2.5 `--dump-dag=text|dot|json` | done (`mermaid`, `--dump-commands`, `--explain-rebuild`, `--timings` not built) |
| 2.5 `-B` | parsed and ignored |
| the top-of-file dunders, `$mk_var`, includes, patterns, rule execution, SHA-256 build database, `$BuildGraphFSM`, `-j` scheduling, `KEY=VALUE` | not built (blocked on the language features of the rule bodies and on process spawning) |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
