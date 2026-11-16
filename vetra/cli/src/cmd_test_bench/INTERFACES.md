# cmd_test_bench: interfaces and conventions

Facade `../cmd_test_bench.vtra`, part `commands.vtra`. Level `$lang: 3;`. Export: the register function(s) named in the part header, called by `command_registry/dispatch`. Rows: test, bench, fuzz. Argument tables follow docs/cli/vetra-cli-architecture-and-commands.md section 3.4. Handlers have the type `$fn(&CliCtx) -> int64`; documented flag rules answer exit 2 (`CLI_ERR_BAD_FLAG`); everything else answers `ERR_CLI_NOT_IMPLEMENTED` (exit 1).
