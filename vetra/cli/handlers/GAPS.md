# cli_handlers: status

Pure handler layer over the cmd_* modules: trait, Result exit mapping, chaining, table lookup (the stub rows "typed handler interface" of the command modules). The cmd_* bodies stay blocked on the engines they bind (`ERR_CLI_NOT_IMPLEMENTED`); cli_main stays at level three and is not wired to this package. Smoke test: `tests/cli/handlers/handlers_vectors.vtra`.
