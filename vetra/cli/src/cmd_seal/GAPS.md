# cmd_seal: gaps

| Section (docs/cli seal-keys-and-vbf 4.1) | State |
| :--- | :--- |
| argument tables of all subcommands | done (names, kinds, enums, repeatable options) |
| input checks and option-combination rules | done (unreadable container 66, rewrap one-of, export needs a grant) |
| sealing, verify, inspect, rewrap, materialize, cache, audit, export | blocked: answers `ERR_CLI_NOT_IMPLEMENTED` (exit 1); `platform/seal` has library parts with INTERFACES.md (container, verify, keystore, rematerialize) but no command-level calls; `--replace-recipient <old> <new>` takes the new key as the second positional |
| `--seal-*` build-side options on other commands | not built (those commands are planned rows) |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
