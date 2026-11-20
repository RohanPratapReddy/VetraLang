# cli_main: interfaces and conventions

`../cli_main.vtra` holds `main(argc, argv)` and no parts; the folder holds only these documents. Level `$lang: 3;`.

Sequence: `cli_out_init`, `cli_registry_init`, `cli_args_set`, `cfg_init_env`, `cli_prescan` (JSON mode before parsing), `cli_parse`, `cli_resolve`, `cli_dispatch`, `cli_out_flush`; the return value of `main` is the exit status. Build: `sh tests/cli/build_cli.sh OUTPUT` with `BOOT_COMPILER` set to the bootstrap compiler; tests: `sh tests/cli/run.sh`.
