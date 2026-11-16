# cmd_vc: interfaces and conventions

Facade `../cmd_vc.vtra`, part `commands.vtra` in this folder. Level `$lang: 3;`. Export: `cmd_vc_register()`, called by `command_registry/dispatch`. Argument tables follow docs/cli/vetra-seal-keys-and-vbf-cli.md section 4.3 (issue csr verify revoke show export import list vrl build/verify/import/show). Exit map 0,1,2,65,130. Rules enforced: `issue` needs exactly one of `--csr`, `--self`; `revoke` exactly one of `--serial`, `--key`; every row carries its exit map (`CliCmd.exits`). Handlers have the type `$fn(&CliCtx) -> int64`.
