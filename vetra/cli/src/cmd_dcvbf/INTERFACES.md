# cmd_dcvbf: interfaces and conventions

Facade `../cmd_dcvbf.vtra`, part `commands.vtra` in this folder. Level `$lang: 3;`. Export: `cmd_dcvbf_register()`, called by `command_registry/dispatch`. Argument tables follow docs/cli/vetra-seal-keys-and-vbf-cli.md section 4.4 (emit decompile inspect verify strip-recovery rewrap approve). Exit map 0,1,2,4,65,130. Rule enforced: `decompile --stdout` excludes `-o`; every row carries its exit map (`CliCmd.exits`). Handlers have the type `$fn(&CliCtx) -> int64`.
