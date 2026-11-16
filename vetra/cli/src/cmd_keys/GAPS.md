# cmd_keys: gaps

| Section (docs/cli seal-keys-and-vbf 4.2) | State |
| :--- | :--- |
| argument tables of the fifteen subcommands | done |
| documented argument rules | done (trust --yes, rotate one-of) |
| key store operations | blocked: `ERR_CLI_NOT_IMPLEMENTED` (exit 1); `platform/seal/src/seal_keystore` and `platform/vc/src/vc_keystore` exist without a command-level binding; interactive confirmation of `trust` has no terminal probe |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
