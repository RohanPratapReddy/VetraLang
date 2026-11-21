# dcvbf_cli: status against docs/platform/dcvbf/13

The document was not read; the table follows the scaffolding row of `platform/dcvbf`.

| Part of the document | Status |
| :--- | :--- |
| subcommand table | subset: names and readiness only |
| argument parsing, output formats, exit codes | blocked: `cli/dcvbf.vtra` and the argument parser |
| `emit` (needs the front end), `approve` and `rewrap` (authorization and wraps) | blocked |

Update: `lookup` adds `dcv_cli_find -> Option[uint64]`, `dcv_cli_run_class` and `dcv_cli_exit` (exit status table of document 13 section 10). Argument parsing and output formats stay in `cli/dcvbf.vtra`.
