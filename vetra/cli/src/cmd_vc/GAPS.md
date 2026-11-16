# cmd_vc: gaps

| Section (docs/cli seal-keys-and-vbf 4.3) | State |
| :--- | :--- |
| argument tables (issue csr verify revoke show export import list vrl*) | done |
| rules | done: issue one-of, revoke one-of |
| issuing, validation, revocation, VRL, store | blocked: `ERR_CLI_NOT_IMPLEMENTED`; `platform/vc/src` has chain, issue, revoke, format, keystore modules with INTERFACES.md but no command-level entry points; signature, trust and revocation class failures will exit 65 (`CLI_ERR_REJECTED`), others 1 |
| 4.3.9 configuration keys | not built |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), the exit map of every row, the error paths of each library call once bound.

| typed handler interface | done in `cli_handlers` (trait, Result exit mapping, closures); bodies remain blocked |
