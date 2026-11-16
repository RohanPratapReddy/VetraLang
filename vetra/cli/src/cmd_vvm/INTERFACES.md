# cmd_vvm: interfaces and conventions

Facade `../cmd_vvm.vtra`, part `commands.vtra`. Level `$lang: 3;`. Export: the register function(s) named in the part header, called by `command_registry/dispatch`. Rows: vvm {run,verify,dis,debug,canon,rehash,sha256,crc32c,fuzz,version}. Argument tables follow docs/cli/vetra-cli-architecture-and-commands.md section 7.2. Handlers have the type `$fn(&CliCtx) -> int64`; documented flag rules answer exit 2 (`CLI_ERR_BAD_FLAG`); everything else answers `ERR_CLI_NOT_IMPLEMENTED` (exit 1).
