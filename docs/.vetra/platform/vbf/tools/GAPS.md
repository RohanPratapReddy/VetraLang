# vbf_tools: status against docs/platform/vbf/19-tooling-and-cli-commands.md

| Part of the document | Status |
| :--- | :--- |
| the whole document (the library side of the vbf CLI commands) | blocked: stub only, not built in this pass; needs the module model and the writer, reader and verifier that exist now |
| rigorous tests | open |

Done in `vbf_logic::tools`: the twelve-command table, lookup, closure dispatch and the exit code contract; the command bodies stay open.
