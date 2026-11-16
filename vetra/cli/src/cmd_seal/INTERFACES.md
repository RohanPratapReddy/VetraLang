# cmd_seal: interfaces and conventions

Facade `../cmd_seal.vtra`, part `commands.vtra` in this folder. Level `$lang: 3;`. Export: `cmd_seal_register()`, called by `command_registry/dispatch`. Argument tables follow docs/cli/vetra-seal-keys-and-vbf-cli.md section 4.1 (seal, verify, inspect, rewrap, materialize, cache list/verify/prune/purge, audit, export). Exit map 0,1,2,8,65,66,130; an unreadable container is 66. `seal` is a mixed group: `vetra seal <artifact>` or a subcommand; every row carries its exit map (`CliCmd.exits`). Handlers have the type `$fn(&CliCtx) -> int64`.
