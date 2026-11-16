# seal_cli: gaps against docs/platform/seal/5

| Section | State |
| :--- | :--- |
| scope toggles internal, share, cross | done as masks and a default policy |
| the commands (seal, verify, inspect, materialize, rewrap, export, cache, audit, keys) and `seal.yml` | not built; they call the seal library through `cli/src/cmd_seal.vtra` and `cmd_keys.vtra` |
| exit codes, `--json` diagnostics | not built |

Rigorous tests still to write: every toggle and its parsing, policy defaults against `seal.yml`.
