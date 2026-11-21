# cli_main: gaps against docs/cli/vetra-cli-architecture-and-commands.md section 4

| Section | State |
| :--- | :--- |
| 4.1 `$CliDispatchFSM` (`$stmac`) | not built: straight-line sequence in `main` |
| 4.2 `$main` entry spelling, async routines, scheduler | not built: the bootstrap compiler has `main` and no routines |
| `vetrac` entry | not built (`compiler/driver/src/vetrac_main.vtra` delegates here when it exists) |
| standard output flush on signals | not built |
