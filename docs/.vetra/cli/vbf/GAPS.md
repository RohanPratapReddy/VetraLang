# cmd_vbf: gaps

| Section (docs/cli seal-keys-and-vbf) | State |
| :--- | :--- |
| 6.3 `verify` | done for levels hash, safe, canonical over a file up to one mebibyte; `--limits`, `--features-allowed`, `--skip-debug` are parsed and ignored |
| 6.3 `inspect`, 6.4 `dis asm canon strip hash link`, 6.5 `diff patch`, 6.6 `lower`, 6.7 `upgrade` | argument tables and input checks (readable, VBF magic: exit 2 `ERR_CLI_EXEC_BINARY_INVALID`) done; the work answers `ERR_CLI_NOT_IMPLEMENTED` (exit 1) because `vbf_tools` is a stub (reader, text, canonical, link, lowering modules exist and can be bound next) |
| 6.8 `--json` output of verify | result record only (`file`, `level`, `bytes`, `ok`); the failure is the diagnostic line with the doc 13 text |
| 6.2 `vetrac emit-vbf` | not built (compiler driver) |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
