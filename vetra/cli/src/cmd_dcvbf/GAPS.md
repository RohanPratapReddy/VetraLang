# cmd_dcvbf: gaps

| Section (docs/cli seal-keys-and-vbf 4.4) | State |
| :--- | :--- |
| argument tables of the seven subcommands | done |
| rule: decompile --stdout excludes -o | done |
| all operations | blocked: `ERR_CLI_NOT_IMPLEMENTED`; `platform/dcvbf/src` does not exist yet |
| `vetrac emit-dcvbf`, `seal rewrap --recovery` | not built / see cmd_seal |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.
