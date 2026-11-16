# cmd_vre: interfaces and conventions

Facade `../cmd_vre.vtra`, part `commands.vtra` in this folder. Level `$lang: 3;`. Export: `cmd_vre_register()`, called by `command_registry/dispatch`. Argument tables follow docs/cli/vetra-cli-architecture-and-commands.md section 7.2 and docs/cli/vetra-seal-keys-and-vbf-cli.md section 6.7 (run info verify list-modules check-policy config get/list/path/validate rematerialize). Exit map 0,1,2,5,6,65,66,67,124,130; every row carries its exit map (`CliCmd.exits`). Handlers have the type `$fn(&CliCtx) -> int64`.
