# cmd_checkpoint_load: interfaces and conventions

Facade `../cmd_checkpoint_load.vtra`, part `commands.vtra`. Level `$lang: 3;`. Export: the register function(s) named in the part header, called by `command_registry/dispatch`. Rows: load_from checkpoint, checkpoint {list,inspect,verify,prune,export,import,extend}. Argument tables follow docs/cli/vetra-debug-execute-and-checkpoint-cli.md section 4. Handlers have the type `$fn(&CliCtx) -> int64`; documented flag rules answer exit 2 (`CLI_ERR_BAD_FLAG`); everything else answers `ERR_CLI_NOT_IMPLEMENTED` (exit 1).
