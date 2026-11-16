# cmd_vre: gaps

| Section | State |
| :--- | :--- |
| argument tables (run info verify list-modules check-policy config* rematerialize) | done; the shared run flags of doc 7.2 (`--env`, `--timeout`, `--clones`, ...) are not registered |
| all operations | blocked: `ERR_CLI_NOT_IMPLEMENTED`; `platform/vre/src` does not exist yet; `exit_origin` in the JSON record of a launcher result is not built |
| `vvm` front door | planned row only |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
