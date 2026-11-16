# cmd_keys: interfaces and conventions

Facade `../cmd_keys.vtra`, part `commands.vtra` in this folder. Level `$lang: 3;`. Export: `cmd_keys_register()`, called by `command_registry/dispatch`. Argument tables follow docs/cli/vetra-seal-keys-and-vbf-cli.md section 4.2 (fifteen subcommands). Exit map 0,1,2,8,65,66,130. Rules enforced: `trust --yes` needs `--fingerprint`; `rotate` needs exactly one of `--installation`, `--publisher`; there is no `export-private`; every row carries its exit map (`CliCmd.exits`). Handlers have the type `$fn(&CliCtx) -> int64`.
